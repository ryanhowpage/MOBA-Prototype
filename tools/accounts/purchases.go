package main

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"html"
	"io"
	"log"
	"net/http"
	"net/url"
	"slices"
	"strings"
	"sync"
	"time"
)

// Skins sold for money through PayPal. The game asks for an order, the player
// pays on PayPal's page in their browser, and the skin is handed over once
// PayPal says the money was taken. Nothing the browser or a webhook says is
// taken as proof of payment: settle always asks PayPal itself.
//
// Each channel has its own PayPal app. DEV talks to PayPal's sandbox, where no
// money moves, and what is bought there is only owned on DEV. A channel sells
// nothing without its keys and "open" in progression.json (store).

const purchasesSchema = `CREATE TABLE IF NOT EXISTS purchases(id TEXT PRIMARY KEY,account_id TEXT NOT NULL REFERENCES accounts(id),channel TEXT NOT NULL,item TEXT NOT NULL,cents INTEGER NOT NULL,state TEXT NOT NULL,order_id TEXT NOT NULL UNIQUE,capture_id TEXT NOT NULL DEFAULT '',url TEXT NOT NULL,created_at INTEGER NOT NULL,paid_at INTEGER NOT NULL DEFAULT 0,refunded_at INTEGER NOT NULL DEFAULT 0);
CREATE INDEX IF NOT EXISTS purchase_account ON purchases(account_id,channel,item);
CREATE INDEX IF NOT EXISTS purchase_capture ON purchases(capture_id);
`

// addPurchaseColumns brings a table from before skins could be returned up to
// date: worn is 1 once the skin was in an online match, credits what returning
// it paid, back the cents PayPal sent back so far.
func addPurchaseColumns(db *sql.DB) error {
	for _, col := range []string{"worn", "credits", "back", "returned_at", "unpayable"} {
		var there bool
		if e := db.QueryRow("SELECT EXISTS(SELECT 1 FROM pragma_table_info('purchases') WHERE name=?)", col).Scan(&there); e != nil {
			return e
		}
		if !there {
			if _, e := db.Exec("ALTER TABLE purchases ADD COLUMN " + col + " INTEGER NOT NULL DEFAULT 0"); e != nil {
				return e
			}
		}
	}
	return nil
}

// A purchase goes through these states.
const (
	purchaseOpen     = "open"     // the player hasn't paid yet
	purchaseDeclined = "declined" // PayPal couldn't take the money; they can try again
	purchasePending  = "pending"  // paid, but PayPal still holds the money
	purchasePaid     = "paid"
	purchaseClosed   = "closed"   // they got the skin another way first; not charged
	purchaseRefunded = "refunded" // the money went back, and so did the skin
	purchaseReturned = "returned" // the player gave the skin back for Credits (returns.go)
)

const (
	// How long the same unpaid order is offered again for the same skin.
	purchaseReuse = 30 * 60
	// Unpaid orders are forgotten after this. PayPal's own expire in hours.
	purchaseKept = 7 * 86400
)

type storeRules struct {
	Open map[string]bool `json:"open"`
	// Cents is the price in US dollars of each skin tier.
	Cents map[int]int `json:"cents"`
	// PerDollar is how many Credits a returned skin pays for each dollar.
	PerDollar int `json:"credits_per_dollar"`
	// ReturnDays is how long a skin can be returned.
	ReturnDays int `json:"return_days"`
}

func (r storeRules) check() error {
	if r.PerDollar < 0 || r.ReturnDays < 0 {
		return errors.New("invalid returns")
	}
	for tier, cents := range r.Cents {
		if tier < 1 || cents < 100 {
			return fmt.Errorf("invalid price for tier %d", tier)
		}
	}
	return nil
}

type paypalKeys struct {
	Client  string `json:"client"`
	Secret  string `json:"secret"`
	Webhook string `json:"webhook"`
}

type paypalToken struct {
	client, token string
	until         time.Time
}

type paypal struct {
	api    map[string]string // by channel
	buying accountLocks
	mu     sync.Mutex
	tokens map[string]paypalToken
}

func newPaypal() *paypal {
	return &paypal{api: map[string]string{"dev": "https://api-m.sandbox.paypal.com", "main": "https://api-m.paypal.com"}, tokens: map[string]paypalToken{}}
}

func (s *service) paypalKeys(channel string) (paypalKeys, bool) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	k := s.paypalApps[channel]
	return k, k.Client != "" && k.Secret != "" && k.Webhook != ""
}

// selling says whether skins can be bought with money on a channel.
func (s *service) selling(channel string) bool {
	_, ok := s.paypalKeys(channel)
	return ok && s.prog.Store.Open[channel]
}

// storeReply is what the game needs to show prices, nil while nothing is sold.
func (s *service) storeReply(channel string) any {
	if !s.selling(channel) {
		return nil
	}
	return map[string]any{"cents": s.prog.Store.Cents, "test": channel != "main", "credits_per_dollar": s.prog.Store.PerDollar, "return_days": s.prog.Store.ReturnDays}
}

func dollars(cents int) string { return fmt.Sprintf("%d.%02d", cents/100, cents%100) }

// ---------------------------------------------------------------- PayPal

// paypalError is an answer that says no. Any other error leaves open whether
// the call did something.
type paypalError struct {
	status int
	issue  string
}

func (e paypalError) Error() string { return fmt.Sprintf("PayPal answered %d %s", e.status, e.issue) }

func (s *service) paypalSend(r *http.Request, out any) error {
	res, e := s.client.Do(r)
	if e != nil {
		return e
	}
	defer res.Body.Close()
	b, e := io.ReadAll(io.LimitReader(res.Body, 1<<20))
	if e != nil {
		return e
	}
	if res.StatusCode < 200 || res.StatusCode > 299 {
		var v struct {
			Name    string
			Error   string
			Details []struct{ Issue string }
		}
		_ = json.Unmarshal(b, &v)
		issue := v.Name + v.Error
		if len(v.Details) > 0 {
			issue = v.Details[0].Issue
		}
		return paypalError{res.StatusCode, clip(issue, 60)}
	}
	return json.Unmarshal(b, out)
}

func (s *service) paypalToken(ctx context.Context, channel string) (string, error) {
	k, ok := s.paypalKeys(channel)
	if !ok {
		return "", errors.New("PayPal isn't set up")
	}
	s.paypal.mu.Lock()
	t := s.paypal.tokens[channel]
	s.paypal.mu.Unlock()
	if t.client == k.Client && s.now().Before(t.until) {
		return t.token, nil
	}
	r, e := http.NewRequestWithContext(ctx, "POST", s.paypal.api[channel]+"/v1/oauth2/token", strings.NewReader("grant_type=client_credentials"))
	if e != nil {
		return "", e
	}
	r.SetBasicAuth(k.Client, k.Secret)
	r.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	var v struct {
		Token   string `json:"access_token"`
		Expires int    `json:"expires_in"`
	}
	if e = s.paypalSend(r, &v); e != nil {
		// A token error says nothing about the order.
		return "", fmt.Errorf("PayPal token: %v", e)
	}
	if v.Token == "" {
		return "", errors.New("PayPal sent no token")
	}
	s.paypal.mu.Lock()
	s.paypal.tokens[channel] = paypalToken{k.Client, v.Token, s.now().Add(time.Duration(v.Expires-60) * time.Second)}
	s.paypal.mu.Unlock()
	return v.Token, nil
}

// paypalCall sends one request. A call with a once id has the same result when
// it is sent again with the same id.
func (s *service) paypalCall(ctx context.Context, channel, method, path, once string, in []byte, out any) error {
	token, e := s.paypalToken(ctx, channel)
	if e != nil {
		return e
	}
	r, e := http.NewRequestWithContext(ctx, method, s.paypal.api[channel]+path, bytes.NewReader(in))
	if e != nil {
		return e
	}
	r.Header.Set("Authorization", "Bearer "+token)
	r.Header.Set("Content-Type", "application/json")
	r.Header.Set("Prefer", "return=representation")
	if once != "" {
		r.Header.Set("PayPal-Request-Id", once)
	}
	e = s.paypalSend(r, out)
	var no paypalError
	if errors.As(e, &no) && no.status == 401 {
		s.paypal.mu.Lock()
		delete(s.paypal.tokens, channel)
		s.paypal.mu.Unlock()
	}
	return e
}

type paypalLink struct{ Href, Rel string }

type paypalCapture struct{ ID, Status string }

type paypalOrder struct {
	ID, Status string
	Units      []struct {
		Payments struct{ Captures []paypalCapture }
	} `json:"purchase_units"`
	Links []paypalLink
}

// capture is the order's payment, nil while there is none. One that went
// through counts before one that was declined.
func (o paypalOrder) capture() *paypalCapture {
	if len(o.Units) == 0 || len(o.Units[0].Payments.Captures) == 0 {
		return nil
	}
	all := o.Units[0].Payments.Captures
	for i := range all {
		if all[i].Status != "DECLINED" && all[i].Status != "FAILED" {
			return &all[i]
		}
	}
	return &all[0]
}

// payPage is where the player pays. The game opens it in a browser, so it has
// to be PayPal's.
func (o paypalOrder) payPage() string {
	for _, l := range o.Links {
		u, e := url.Parse(l.Href)
		if e == nil && l.Rel == "payer-action" && u.Scheme == "https" && u.User == nil && (u.Host == "www.paypal.com" || u.Host == "www.sandbox.paypal.com") {
			return l.Href
		}
	}
	return ""
}

// --------------------------------------------------------------- buying

type purchase struct {
	ID, Account, Channel, Item, State, Order, Capture, URL string
	Cents, Credits, Back                                   int
	Created                                                int64
}

func (s *service) purchaseWhere(q queryOne, where string, args ...any) (purchase, bool, error) {
	var p purchase
	e := q.QueryRow("SELECT id,account_id,channel,item,cents,state,order_id,capture_id,url,created_at,credits,back FROM purchases WHERE "+where+" ORDER BY created_at DESC LIMIT 1", args...).Scan(&p.ID, &p.Account, &p.Channel, &p.Item, &p.Cents, &p.State, &p.Order, &p.Capture, &p.URL, &p.Created, &p.Credits, &p.Back)
	if errors.Is(e, sql.ErrNoRows) {
		return p, false, nil
	}
	return p, e == nil, e
}

// spoken turns an id into a name for the receipt: "deep_hatch" is "Deep Hatch".
func spoken(id string) string {
	words := strings.Split(id, "_")
	for i, w := range words {
		if w != "" {
			words[i] = strings.ToUpper(w[:1]) + w[1:]
		}
	}
	return strings.Join(words, " ")
}

func (k skin) receiptName() string {
	return clip(fmt.Sprintf("%s skin for %s", spoken(strings.TrimPrefix(k.ID, k.Voyager+"_")), spoken(k.Voyager)), 120)
}

func (s *service) ownsSkin(q queryAll, a account, channel, id string) (bool, error) {
	st, e := s.progress(q, a, channel)
	if e != nil {
		return false, e
	}
	owned, e := s.skinsOf(q, a, st, channel)
	return slices.Contains(owned, id), e
}

var errHeld = fail(409, "pending", "You already paid for this skin. It unlocks as soon as PayPal releases the payment.")

// startPurchase opens a PayPal order for a skin and answers with the page to
// pay on.
func (s *service) startPurchase(w http.ResponseWriter, r *http.Request) error {
	var input struct {
		Skin string
		// Agree is the box about getting the skin at once and no money back.
		Agree bool
	}
	if e := body(w, r, &input); e != nil {
		return e
	}
	a, channel, e := s.player(s.db, r)
	if e != nil {
		return e
	}
	if !s.selling(channel) {
		return fail(404, "not_selling", "Skins aren't sold for money yet.")
	}
	now := s.now().Unix()
	k, ok := s.prog.skin(input.Skin)
	cents := s.prog.Store.Cents[k.Tier]
	out := slices.ContainsFunc(s.prog.Voyagers, func(v progressionVoyager) bool { return v.ID == k.Voyager && v.released(channel, now) })
	if !ok || cents == 0 || k.Season != "" || !out {
		return fail(404, "unknown_skin", "That skin isn't for sale.")
	}
	if ok, e = s.released(s.db, k, channel); e != nil {
		return e
	} else if !ok {
		return fail(404, "unknown_skin", "That skin isn't for sale yet.")
	}
	if !input.Agree {
		return fail(409, "agree", "Agree to the terms first. If you don't see them, update the game in the launcher.")
	}
	lock := s.paypal.buying.of(a.ID)
	lock.Lock()
	defer lock.Unlock()
	owned, e := s.ownsSkin(s.db, a, channel, k.ID)
	if e != nil {
		return e
	}
	if owned {
		return fail(409, "owned", "You already have this skin.")
	}
	held, e := count(s.db, "SELECT COUNT(*) FROM purchases WHERE account_id=? AND channel=? AND item=? AND state='pending'", a.ID, channel, k.ID)
	if e != nil {
		return e
	}
	if held > 0 {
		return errHeld
	}
	// A declined payment uses its order up, so that one isn't offered again.
	p, found, e := s.purchaseWhere(s.db, "account_id=? AND channel=? AND item=? AND cents=? AND state IN('open','declined') AND unpayable=0 AND capture_id='' AND created_at>?", a.ID, channel, k.ID, cents, now-purchaseReuse)
	if e != nil {
		return e
	}
	if !found {
		if !s.allowAt("buy:"+a.ID, 5) {
			return fail(429, "rate_limit", "Please wait a minute before trying again.")
		}
		p = purchase{ID: randomToken(12), Account: a.ID, Channel: channel, Item: k.ID, State: purchaseOpen, Cents: cents, Created: now}
		// If the game gives up waiting, the order is still there for the next try.
		ctx, stop := context.WithTimeout(context.WithoutCancel(r.Context()), 25*time.Second)
		defer stop()
		// An earlier order may have been paid without anyone telling us.
		state, e := s.paidBefore(ctx, purchase{Account: a.ID, Channel: channel, Item: k.ID})
		if e != nil {
			log.Print("earlier purchase could not be checked: ", e)
			return fail(502, "paypal", "PayPal didn't answer. Try again in a moment.")
		}
		if state == purchasePaid {
			return fail(409, "owned", "You already have this skin.")
		}
		if state == purchasePending {
			return errHeld
		}
		if e = s.openOrder(ctx, &p, k); e != nil {
			log.Print("purchase could not start: ", e)
			return fail(502, "paypal", "PayPal didn't answer. Try again in a moment.")
		}
		if _, e = s.db.Exec("INSERT INTO purchases(id,account_id,channel,item,cents,state,order_id,url,created_at) VALUES(?,?,?,?,?,?,?,?,?)", p.ID, p.Account, p.Channel, p.Item, p.Cents, p.State, p.Order, p.URL, p.Created); e != nil {
			return e
		}
	}
	respond(w, 200, map[string]any{"id": p.ID, "url": p.URL, "state": p.State})
	return nil
}

func (s *service) openOrder(ctx context.Context, p *purchase, k skin) error {
	money := map[string]any{"currency_code": "USD", "value": dollars(p.Cents)}
	site := strings.TrimRight(s.cfg.publicURL, "/")
	in, e := json.Marshal(map[string]any{
		"intent": "CAPTURE",
		"purchase_units": []any{map[string]any{
			"custom_id":   p.ID,
			"invoice_id":  "relay-" + p.ID,
			"description": k.receiptName(),
			"amount":      map[string]any{"currency_code": "USD", "value": dollars(p.Cents), "breakdown": map[string]any{"item_total": money}},
			"items":       []any{map[string]any{"name": k.receiptName(), "quantity": "1", "unit_amount": money, "category": "DIGITAL_GOODS", "sku": k.ID}},
		}},
		"payment_source": map[string]any{"paypal": map[string]any{"experience_context": map[string]any{
			"brand_name": "The Relay", "shipping_preference": "NO_SHIPPING", "user_action": "PAY_NOW",
			"return_url": site + "/pay/done", "cancel_url": site + "/pay/canceled",
		}}},
	})
	if e != nil {
		return e
	}
	var o paypalOrder
	if e = s.paypalCall(ctx, p.Channel, "POST", "/v2/checkout/orders", p.ID, in, &o); e != nil {
		return e
	}
	if p.Order, p.URL = o.ID, o.payPage(); p.Order == "" || p.URL == "" {
		return errors.New("PayPal sent no page to pay on")
	}
	return nil
}

// look asks PayPal for a purchase's order and notes the payment if there is
// one. It never takes money. The caller holds the account's lock.
func (s *service) look(ctx context.Context, p purchase) (purchase, paypalOrder, error) {
	var o paypalOrder
	e := s.paypalCall(ctx, p.Channel, "GET", "/v2/checkout/orders/"+url.PathEscape(p.Order), "", nil, &o)
	if e != nil {
		return p, o, e
	}
	c := o.capture()
	if c == nil {
		return p, o, nil
	}
	state := purchaseDeclined
	switch c.Status {
	case "COMPLETED", "PARTIALLY_REFUNDED":
		state = purchasePaid
	case "PENDING":
		state = purchasePending
	case "REFUNDED":
		state = purchaseRefunded
	}
	p, e = s.record(ctx, p, state, c.ID)
	return p, o, e
}

// gone is true when PayPal no longer knows an order: nobody paid it in time.
func gone(e error) bool {
	var no paypalError
	return errors.As(e, &no) && no.status == 404 && (no.issue == "RESOURCE_NOT_FOUND" || no.issue == "INVALID_RESOURCE_ID")
}

// paidBefore says whether another order of p's account for the same skin is
// already "paid" or "pending", "" if none is. The caller holds the lock.
func (s *service) paidBefore(ctx context.Context, p purchase) (string, error) {
	others, e := s.purchasesWhere(ctx, "account_id=? AND channel=? AND item=? AND id<>? AND (state='pending' OR (unpayable=0 AND state IN('open','declined')))", p.Account, p.Channel, p.Item, p.ID)
	if e != nil {
		return "", e
	}
	for _, o := range others {
		if o.State != purchasePending {
			var order paypalOrder
			o, order, e = s.look(ctx, o)
			c := order.capture()
			exhausted := order.Status == "COMPLETED" && c != nil && (c.Status == "DECLINED" || c.Status == "FAILED")
			if gone(e) || (e == nil && (exhausted || (order.Status == "VOIDED" && c == nil))) {
				_, e = s.db.ExecContext(ctx, "UPDATE purchases SET unpayable=1 WHERE id=? AND state IN('open','declined')", o.ID)
			}
			if e != nil {
				return "", e
			}
		}
		if o.State == purchasePaid || o.State == purchasePending {
			return o.State, nil
		}
	}
	return "", nil
}

func (s *service) purchasesWhere(ctx context.Context, where string, args ...any) ([]purchase, error) {
	rows, e := s.db.QueryContext(ctx, "SELECT id,account_id,channel,item,cents,state,order_id,capture_id,url,created_at,credits,back FROM purchases WHERE "+where, args...)
	if e != nil {
		return nil, e
	}
	defer rows.Close()
	out := []purchase{}
	for rows.Next() {
		var p purchase
		if e = rows.Scan(&p.ID, &p.Account, &p.Channel, &p.Item, &p.Cents, &p.State, &p.Order, &p.Capture, &p.URL, &p.Created, &p.Credits, &p.Back); e != nil {
			return nil, e
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

// settle asks PayPal where a purchase stands, takes the money when the player
// has agreed to pay, and hands over the skin. Safe to call any number of
// times. A declined one is only tried again when the player came back.
func (s *service) settle(ctx context.Context, id string, again bool) (purchase, error) {
	// The money may be taken even if the caller hangs up.
	ctx, stop := context.WithTimeout(context.WithoutCancel(ctx), 40*time.Second)
	defer stop()
	p, found, e := s.purchaseWhere(s.db, "id=?", id)
	if e != nil || !found {
		return p, e
	}
	lock := s.paypal.buying.of(p.Account)
	lock.Lock()
	defer lock.Unlock()
	// Another call may have settled it while this one waited.
	if p, found, e = s.purchaseWhere(s.db, "id=?", id); e != nil || !found {
		return p, e
	}
	if p.State != purchaseOpen && p.State != purchasePending && !(p.State == purchaseDeclined && again) {
		return p, nil
	}
	before := p.State
	p, o, e := s.look(ctx, p)
	if e != nil || o.capture() != nil || o.Status != "APPROVED" {
		return p, e
	}
	a, e := s.getAccount(s.db, p.Account)
	if e != nil {
		return p, e
	}
	owned, e := s.ownsSkin(s.db, a, p.Channel, p.Item)
	if e != nil {
		return p, e
	}
	if !owned {
		// Two orders for one skin: only one of them is ever charged.
		state, e := s.paidBefore(ctx, p)
		if e != nil {
			return p, e
		}
		owned = state != ""
	}
	if owned {
		return s.record(ctx, p, purchaseClosed, "")
	}
	e = s.paypalCall(ctx, p.Channel, "POST", "/v2/checkout/orders/"+url.PathEscape(p.Order)+"/capture", "", []byte("{}"), &paypalOrder{})
	var no paypalError
	refused := errors.As(e, &no) && no.status == 422
	if refused {
		log.Print("purchase not captured: ", no.issue)
	} else if e != nil {
		return p, e
	}
	// An order can only be captured once, so asking again always tells what
	// really happened.
	if p, o, e = s.look(ctx, p); e == nil && o.capture() == nil && refused && before != purchaseDeclined {
		return s.record(ctx, p, purchaseDeclined, "")
	}
	return p, e
}

// record moves a purchase to a state and gives or takes the skin with it.
func (s *service) record(ctx context.Context, p purchase, state, capture string) (purchase, error) {
	now := s.now().Unix()
	e := s.transact(ctx, func(tx *sql.Tx) error {
		current, found, e := s.purchaseWhere(tx, "id=?", p.ID)
		if e != nil {
			return e
		}
		p = current
		if !found || p.State == purchaseRefunded || (p.State == purchaseReturned && state != purchaseRefunded) {
			state, capture = p.State, p.Capture
			return nil
		}
		if capture == "" {
			capture = p.Capture
		}
		if _, e := tx.Exec("UPDATE purchases SET state=?1,capture_id=?2,paid_at=CASE WHEN ?1='paid' AND paid_at=0 THEN ?3 ELSE paid_at END,refunded_at=CASE WHEN ?1='refunded' THEN ?3 ELSE refunded_at END WHERE id=?4", state, capture, now, p.ID); e != nil {
			return e
		}
		switch state {
		case purchasePaid:
			return s.giveCosmetic(tx, p.Account, p.Channel, "skin", p.Item, "paypal", p.ID)
		case purchaseRefunded:
			if p.State == purchaseReturned {
				return s.takeReturnCredits(tx, p, p.Cents)
			}
			other, e := count(tx, "SELECT COUNT(*) FROM purchases WHERE account_id=? AND channel=? AND item=? AND state='paid'", p.Account, p.Channel, p.Item)
			if e != nil || other > 0 || p.State != purchasePaid {
				return e
			}
			if _, e = tx.Exec("DELETE FROM owned_items WHERE account_id=? AND channel=? AND kind='skin' AND item=?", p.Account, p.Channel, p.Item); e != nil {
				return e
			}
			_, e = tx.Exec("INSERT INTO progress_ledger(account_id,channel,kind,ref,at) VALUES(?,?,'paypal_refund',?,?) ON CONFLICT DO NOTHING", p.Account, p.Channel, p.ID, now)
			return e
		}
		return nil
	})
	if e == nil {
		p.State, p.Capture = state, capture
	}
	return p, e
}

// myPurchase tells the game whether a purchase went through. The game asks
// every few seconds while the player is on PayPal's page.
func (s *service) myPurchase(w http.ResponseWriter, r *http.Request) error {
	a, channel, e := s.player(s.db, r)
	if e != nil {
		return e
	}
	p, found, e := s.purchaseWhere(s.db, "id=? AND account_id=? AND channel=?", r.URL.Query().Get("id"), a.ID, channel)
	if e != nil {
		return e
	}
	if !found {
		return fail(404, "unknown_purchase", "That purchase doesn't exist.")
	}
	if p, e = s.settle(r.Context(), p.ID, false); e != nil {
		log.Print("purchase could not be checked: ", e)
		return fail(502, "paypal", "PayPal didn't answer. Try again in a moment.")
	}
	respond(w, 200, map[string]any{"id": p.ID, "state": p.State})
	return nil
}

// refund takes the skin back after the money went back, or the Credits the
// player got for returning it. cents is how much went back so far, -1 for all.
// Part of the money leaves the player the skin, but returning it pays less.
func (s *service) refund(ctx context.Context, id string, cents int) error {
	p, found, e := s.purchaseWhere(s.db, "id=?", id)
	if e != nil || !found {
		return e
	}
	lock := s.paypal.buying.of(p.Account)
	lock.Lock()
	defer lock.Unlock()
	if p, found, e = s.purchaseWhere(s.db, "id=?", id); e != nil || !found || p.State == purchaseRefunded {
		return e
	}
	if cents < 0 || cents >= p.Cents {
		_, e = s.record(ctx, p, purchaseRefunded, "")
		return e
	}
	return s.transact(ctx, func(tx *sql.Tx) error { return s.takeReturnCredits(tx, p, cents) })
}

// --------------------------------------------------- the browser's way back

const payPageHead = `<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>The Relay</title><style>body{margin:0;min-height:100vh;display:grid;place-items:center;background:#0b0f16;color:#e8edf5;font:18px/1.5 system-ui,sans-serif}main{max-width:30rem;padding:2rem}h1{font-size:1.8rem;margin:0 0 .5rem}a{color:#7cc4ff}</style><main>`

func payPage(w http.ResponseWriter, status int, title, text, again string) error {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.WriteHeader(status)
	fmt.Fprintf(w, "%s<h1>%s</h1><p>%s</p>", payPageHead, html.EscapeString(title), html.EscapeString(text))
	if again != "" {
		fmt.Fprintf(w, `<p><a href="%s">Try Again On PayPal</a></p>`, html.EscapeString(again))
	}
	fmt.Fprint(w, "</main>")
	return nil
}

func (s *service) payCanceled(w http.ResponseWriter, r *http.Request) error {
	return payPage(w, 200, "Nothing Was Paid", "You can close this tab and go back to the game.", "")
}

// payDone is where PayPal sends the browser once the player agreed to pay.
func (s *service) payDone(w http.ResponseWriter, r *http.Request) error {
	const later = "Close this tab and look in the game in a few minutes. If your skin isn't there, you weren't charged, or it is still on its way."
	p, found, e := purchase{}, false, error(nil)
	if order := r.URL.Query().Get("token"); order != "" {
		p, found, e = s.purchaseWhere(s.db, "order_id=?", order)
	}
	if e == nil && !found {
		return payPage(w, 404, "Unknown Purchase", "This link doesn't belong to a purchase. Close this tab and try again from the game.", "")
	}
	if e == nil {
		p, e = s.settle(r.Context(), p.ID, true)
	}
	if e != nil {
		log.Print("purchase could not be finished: ", e)
		return payPage(w, 502, "PayPal Didn't Answer", later, "")
	}
	switch p.State {
	case purchasePaid:
		return payPage(w, 200, "Thank You!", "Your skin is unlocked. Close this tab and go back to the game.", "")
	case purchasePending:
		return payPage(w, 200, "Payment On Its Way", "PayPal is still checking your payment. The skin unlocks by itself once it is through. You can close this tab.", "")
	case purchaseClosed:
		return payPage(w, 200, "You Already Have This Skin", "You weren't charged for it again. Close this tab and go back to the game.", "")
	case purchaseReturned:
		return payPage(w, 200, "You Returned This Skin", "You can close this tab.", "")
	case purchaseRefunded:
		return payPage(w, 200, "This Purchase Was Refunded", "You can close this tab.", "")
	}
	if p.Capture != "" {
		return payPage(w, 200, "The Payment Didn't Go Through", "You weren't charged. Close this tab and try again from the game.", "")
	}
	return payPage(w, 200, "The Payment Didn't Go Through", "You weren't charged. You can pick another way to pay.", p.URL)
}

// -------------------------------------------------------------- webhooks

// paypalEvent is PayPal telling us that something happened: a player agreed to
// pay and closed the browser, a held payment came through, money went back.
func (s *service) paypalEvent(w http.ResponseWriter, r *http.Request) error {
	channel := r.PathValue("channel")
	if _, ok := s.paypalKeys(channel); !ok {
		return fail(404, "not_selling", "Nothing is sold here.")
	}
	raw, e := io.ReadAll(http.MaxBytesReader(w, r.Body, 256<<10))
	if e != nil || !json.Valid(raw) {
		return bad()
	}
	ok, e := s.fromPaypal(r, channel, raw)
	if e != nil {
		log.Print("PayPal event could not be checked: ", e)
		return fail(502, "paypal", "Try again later.")
	}
	if !ok {
		return fail(403, "signature", "The signature is wrong.")
	}
	var v struct {
		Type     string `json:"event_type"`
		Resource struct {
			ID     string
			Custom string `json:"custom_id"`
			Links  []paypalLink
			More   struct {
				Related struct {
					Order string `json:"order_id"`
				} `json:"related_ids"`
			} `json:"supplementary_data"`
		}
	}
	if json.Unmarshal(raw, &v) != nil {
		return bad()
	}
	// A payment names its purchase in custom_id, an order is its own id, and a
	// refund links to the payment.
	names := []string{v.Resource.Custom, v.Resource.ID, v.Resource.More.Related.Order}
	for _, l := range v.Resource.Links {
		if l.Rel == "up" {
			names = append(names, l.Href[strings.LastIndex(l.Href, "/")+1:])
		}
	}
	p, found := purchase{}, false
	for _, name := range names {
		if name != "" && !found {
			if p, found, e = s.purchaseWhere(s.db, "channel=?1 AND (id=?2 OR order_id=?2 OR capture_id=?2)", channel, name); e != nil {
				return e
			}
		}
	}
	if found {
		switch v.Type {
		case "CHECKOUT.ORDER.APPROVED", "PAYMENT.CAPTURE.COMPLETED", "PAYMENT.CAPTURE.PENDING", "PAYMENT.CAPTURE.DECLINED", "PAYMENT.CAPTURE.DENIED":
			_, e = s.settle(r.Context(), p.ID, true)
		case "PAYMENT.CAPTURE.REFUNDED":
			if p.State != purchasePaid && p.State != purchaseReturned {
				// The first news of a payment can be that part of it went back.
				if p, e = s.settle(r.Context(), p.ID, true); e != nil || p.State != purchasePaid {
					break
				}
			}
			var c paypalCapture
			if e = s.paypalCall(r.Context(), channel, "GET", "/v2/payments/captures/"+url.PathEscape(p.Capture), "", nil, &c); e != nil {
				break
			}
			if c.Status == "REFUNDED" {
				e = s.refund(r.Context(), p.ID, -1)
			} else if c.Status == "PARTIALLY_REFUNDED" {
				var cents int
				if cents, e = s.refundedCents(r.Context(), channel, v.Resource.ID); e == nil {
					e = s.refund(r.Context(), p.ID, cents)
				}
			}
		case "PAYMENT.CAPTURE.REVERSED":
			e = s.refund(r.Context(), p.ID, -1)
		}
		if e != nil {
			// PayPal sends it again for three days.
			log.Print("PayPal event could not be handled: ", e)
			return fail(502, "paypal", "Try again later.")
		}
	}
	respond(w, 200, map[string]bool{"ok": true})
	return nil
}

// fromPaypal asks PayPal whether it sent this event. The signature covers the
// exact bytes, so they go back untouched.
func (s *service) fromPaypal(r *http.Request, channel string, raw []byte) (bool, error) {
	k, _ := s.paypalKeys(channel)
	in, e := json.Marshal(map[string]string{
		"auth_algo": r.Header.Get("PAYPAL-AUTH-ALGO"), "cert_url": r.Header.Get("PAYPAL-CERT-URL"), "transmission_id": r.Header.Get("PAYPAL-TRANSMISSION-ID"),
		"transmission_sig": r.Header.Get("PAYPAL-TRANSMISSION-SIG"), "transmission_time": r.Header.Get("PAYPAL-TRANSMISSION-TIME"), "webhook_id": k.Webhook,
	})
	if e != nil {
		return false, e
	}
	in = slices.Concat(in[:len(in)-1], []byte(`,"webhook_event":`), raw, []byte("}"))
	var v struct {
		Status string `json:"verification_status"`
	}
	e = s.paypalCall(r.Context(), channel, "POST", "/v1/notifications/verify-webhook-signature", "", in, &v)
	var no paypalError
	if errors.As(e, &no) && (no.status == 400 || no.status == 422) {
		return false, nil // headers PayPal would never send
	}
	return v.Status == "SUCCESS", e
}

// dropUnpaid forgets old orders nobody paid. PayPal is asked a last time about
// each open one, so a payment we never heard of still brings its skin.
func (s *service) dropUnpaid(ctx context.Context) error {
	old := s.now().Unix() - purchaseKept
	if _, e := s.db.ExecContext(ctx, "DELETE FROM purchases WHERE (state='closed' OR (unpayable=1 AND state IN('open','declined'))) AND created_at<?", old); e != nil {
		return e
	}
	list, e := s.purchasesWhere(ctx, "state IN('open','declined') AND created_at<? ORDER BY created_at LIMIT 50", old)
	if e != nil {
		return e
	}
	for _, p := range list {
		if e = s.dropOrder(ctx, p); e != nil {
			log.Print("old purchase could not be checked: ", e)
			return nil // PayPal is away; next hour is soon enough
		}
	}
	return nil
}

func (s *service) dropOrder(ctx context.Context, p purchase) error {
	lock := s.paypal.buying.of(p.Account)
	lock.Lock()
	defer lock.Unlock()
	p, found, e := s.purchaseWhere(s.db, "id=?", p.ID)
	if e != nil || !found || (p.State != purchaseOpen && p.State != purchaseDeclined) {
		return e
	}
	if _, _, e := s.look(ctx, p); e != nil && !gone(e) {
		return e
	}
	_, e = s.db.ExecContext(ctx, "DELETE FROM purchases WHERE id=? AND state IN('open','declined')", p.ID)
	return e
}

func (s *service) purchaseRoutes(mux *http.ServeMux) {
	for route, fn := range map[string]endpoint{"POST /v1/me/purchase": s.startPurchase, "GET /v1/me/purchase": s.myPurchase, "POST /v1/paypal/{channel}": s.paypalEvent, "GET /pay/done": s.payDone, "GET /pay/canceled": s.payCanceled} {
		mux.HandleFunc(route, handle(fn))
	}
}
