package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/http/httptest"
	"slices"
	"strings"
	"sync"
	"testing"
	"time"
)

const (
	buyPath  = "/v1/me/purchase?channel=dev"
	devState = "/v1/me/progress?channel=dev"
	oneSkin  = "vesper_test_gown"
)

// paypalFake is PayPal's sandbox: it keeps the orders and takes the money.
type paypalFake struct {
	mu       sync.Mutex
	orders   map[string]*fakeOrder
	tokens   int
	captures int
	down     bool
	refuse   bool   // the next captures fail like a declined card
	capture  string // the state a new payment gets
	last     map[string]any
	refunded string // what "PayPal sent back so far" is, for part of the money
	webhook  string
}

type fakeOrder struct{ status, custom, capture string }

func (p *paypalFake) order(id string) map[string]any {
	o := p.orders[id]
	captures := []any{}
	if o.capture != "" {
		captures = append(captures, map[string]any{"id": "CAP-" + id, "status": o.capture, "custom_id": o.custom})
	}
	return map[string]any{"id": id, "status": o.status, "purchase_units": []any{map[string]any{"custom_id": o.custom, "payments": map[string]any{"captures": captures}}},
		"links": []any{map[string]string{"rel": "self", "href": "https://api-m.sandbox.paypal.com/x"}, map[string]string{"rel": "payer-action", "href": "https://www.sandbox.paypal.com/checkoutnow?token=" + id}}}
}

func (p *paypalFake) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	p.mu.Lock()
	defer p.mu.Unlock()
	if p.down {
		w.WriteHeader(503)
		return
	}
	raw, _ := io.ReadAll(r.Body)
	if r.URL.Path == "/v1/oauth2/token" {
		if id, secret, _ := r.BasicAuth(); id != "client" || secret != "hush" || string(raw) != "grant_type=client_credentials" {
			respond(w, 401, map[string]string{"error": "invalid_client"})
			return
		}
		p.tokens++
		respond(w, 200, map[string]any{"access_token": "T", "expires_in": 32400})
		return
	}
	if r.Header.Get("Authorization") != "Bearer T" {
		w.WriteHeader(401)
		return
	}
	id := strings.TrimSuffix(strings.TrimPrefix(r.URL.Path, "/v2/checkout/orders/"), "/capture")
	switch {
	case r.URL.Path == "/v2/checkout/orders":
		p.last = map[string]any{}
		_ = json.Unmarshal(raw, &p.last)
		unit := p.last["purchase_units"].([]any)[0].(map[string]any)
		if r.Header.Get("PayPal-Request-Id") != unit["custom_id"] {
			respond(w, 400, map[string]string{"name": "INVALID_REQUEST"})
			return
		}
		id = fmt.Sprintf("ORDER%d", len(p.orders)+1)
		p.orders[id] = &fakeOrder{status: "PAYER_ACTION_REQUIRED", custom: unit["custom_id"].(string)}
		respond(w, 200, p.order(id))
	case r.URL.Path == "/v1/notifications/verify-webhook-signature":
		// The event has to come back byte for byte.
		status := "FAILURE"
		if strings.HasSuffix(string(raw), `,"webhook_event":`+p.webhook+"}") && strings.Contains(string(raw), `"transmission_sig":"good"`) && strings.Contains(string(raw), `"webhook_id":"HOOK"`) {
			status = "SUCCESS"
		}
		respond(w, 200, map[string]string{"verification_status": status})
	case strings.HasPrefix(r.URL.Path, "/v2/payments/captures/CAP-"):
		id = strings.TrimPrefix(r.URL.Path, "/v2/payments/captures/CAP-")
		respond(w, 200, map[string]string{"id": "CAP-" + id, "status": p.orders[id].capture})
	case strings.HasPrefix(r.URL.Path, "/v2/payments/refunds/"):
		respond(w, 200, map[string]any{"seller_payable_breakdown": map[string]any{"total_refunded_amount": map[string]string{"currency_code": "USD", "value": p.refunded}}})
	case p.orders[id] != nil && p.orders[id].status == "unavailable":
		w.WriteHeader(404)
	case p.orders[id] == nil:
		respond(w, 404, map[string]string{"name": "RESOURCE_NOT_FOUND"})
	case strings.HasSuffix(r.URL.Path, "/capture"):
		o := p.orders[id]
		if o.status != "APPROVED" || p.refuse {
			respond(w, 422, map[string]any{"name": "UNPROCESSABLE_ENTITY", "details": []any{map[string]string{"issue": "INSTRUMENT_DECLINED"}}})
			return
		}
		p.captures++
		o.status, o.capture = "COMPLETED", p.capture
		respond(w, 201, p.order(id))
	default:
		respond(w, 200, p.order(id))
	}
}

func (p *paypalFake) set(id, status, capture string) {
	p.mu.Lock()
	defer p.mu.Unlock()
	p.orders[id].status, p.orders[id].capture = status, capture
}

func (f *fixture) store() *paypalFake {
	f.t.Helper()
	p := &paypalFake{orders: map[string]*fakeOrder{}, capture: "COMPLETED"}
	server := httptest.NewServer(p)
	f.t.Cleanup(server.Close)
	f.s.paypal.api = map[string]string{"dev": server.URL, "main": server.URL}
	f.s.paypalApps = map[string]paypalKeys{"dev": {"client", "hush", "HOOK"}}
	f.s.prog.Skins = append(slices.Clone(f.s.prog.Skins), skin{ID: oneSkin, Voyager: "vesper", Tier: 2}, skin{ID: "vesper_plain", Voyager: "vesper"})
	return p
}

type purchaseReply struct{ ID, URL, State string }

func (f *fixture) buy(token string, code int) purchaseReply {
	f.t.Helper()
	w := f.request("POST", buyPath, token, map[string]any{"skin": oneSkin, "agree": true})
	expect(f.t, w, code)
	var out purchaseReply
	_ = json.Unmarshal(w.Body.Bytes(), &out)
	return out
}

func (f *fixture) bought(token, id, state string) {
	f.t.Helper()
	w := f.request("GET", buyPath+"&id="+id, token, nil)
	expect(f.t, w, 200)
	var out purchaseReply
	if json.Unmarshal(w.Body.Bytes(), &out) != nil || out.State != state {
		f.t.Fatal("expected the purchase to be ", state, ", got ", out.State)
	}
}

func (f *fixture) has(token string, want bool) {
	f.t.Helper()
	if got := slices.Contains(f.rewards("GET", devState, token, nil, 200).Skins.Owned, oneSkin); got != want {
		f.t.Fatal("owns the skin: ", got)
	}
}

func (f *fixture) page(path string, code int, says string) {
	f.t.Helper()
	w := f.request("GET", path, "", nil)
	expect(f.t, w, code)
	if !strings.Contains(w.Body.String(), says) {
		f.t.Fatalf("the page doesn't say %q: %s", says, w.Body)
	}
}

func (f *fixture) event(p *paypalFake, signature, kind string, resource any, code int) {
	f.t.Helper()
	b, _ := json.Marshal(resource)
	// Odd spacing and an unescaped &, as only the original bytes have them.
	raw := fmt.Sprintf(`{"event_type": "%s",  "summary":"a & b", "resource":%s}`, kind, b)
	p.mu.Lock()
	p.webhook = raw
	p.mu.Unlock()
	r := httptest.NewRequest("POST", "/v1/paypal/dev", bytes.NewReader([]byte(raw)))
	r.RemoteAddr = "192.0.2.200:1"
	r.Header.Set("PAYPAL-TRANSMISSION-SIG", signature)
	w := httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	expect(f.t, w, code)
}

func TestPurchase(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	f.has(a.JWT, false)
	got := f.buy(a.JWT, 200)
	if got.URL != "https://www.sandbox.paypal.com/checkoutnow?token=ORDER1" || got.State != "open" {
		t.Fatal("the page to pay on", got)
	}
	unit, _ := json.Marshal(p.last["purchase_units"])
	for _, want := range []string{`"value":"10.00"`, `"currency_code":"USD"`, `"category":"DIGITAL_GOODS"`, `"description":"Test Gown skin for Vesper"`} {
		if !strings.Contains(string(unit), want) {
			t.Fatal("the order misses ", want, string(unit))
		}
	}
	f.bought(a.JWT, got.ID, "open")
	f.has(a.JWT, false)
	// Asking again is the same order, not a second one.
	if again := f.buy(a.JWT, 200); again != got {
		t.Fatal("a second order", again)
	}
	p.set("ORDER1", "APPROVED", "")
	f.page("/pay/done?token=ORDER1&PayerID=X", 200, "Thank You!")
	f.has(a.JWT, true)
	f.page("/pay/done?token=ORDER1", 200, "Thank You!")
	f.bought(a.JWT, got.ID, "paid")
	if p.captures != 1 || p.tokens != 1 {
		t.Fatal("paid once with one sign-in", p.captures, p.tokens)
	}
	f.buy(a.JWT, 409)
	// Only on the channel it was bought on.
	if slices.Contains(f.rewards("GET", mainProgress, a.JWT, nil, 200).Skins.Owned, oneSkin) {
		t.Fatal("test money bought a LIVE skin")
	}
	b := f.as("777", "Other")
	expect(t, f.request("GET", buyPath+"&id="+got.ID, b.JWT, nil), 404)
}

func TestPurchaseNotForSale(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	for id, code := range map[string]int{"vesper_plain": 404, "nothing": 404, "": 404} {
		expect(t, f.request("POST", buyPath, a.JWT, map[string]any{"skin": id, "agree": true}), code)
	}
	// The box about no money back has to be ticked.
	expect(t, f.request("POST", buyPath, a.JWT, map[string]string{"skin": oneSkin}), 409)
	expect(t, f.request("POST", buyPath, "", map[string]any{"skin": oneSkin, "agree": true}), 401)
	// LIVE is closed, even with keys.
	live := "/v1/me/purchase?channel=main"
	expect(t, f.request("POST", live, a.JWT, map[string]any{"skin": oneSkin, "agree": true}), 404)
	f.s.paypalApps["main"] = f.s.paypalApps["dev"]
	expect(t, f.request("POST", live, a.JWT, map[string]any{"skin": oneSkin, "agree": true}), 404)
	var state struct{ Store *struct{ Test bool } }
	for path, open := range map[string]bool{mainProgress: false, devState: true} {
		state.Store = nil
		if json.Unmarshal(f.request("GET", path, a.JWT, nil).Body.Bytes(), &state) != nil || (state.Store != nil) != open || open && !state.Store.Test {
			t.Fatal("prices on ", path, state)
		}
	}
	// Without PayPal keys nothing is sold.
	f.s.paypalApps = nil
	f.buy(a.JWT, 404)
	if len(p.orders) != 0 {
		t.Fatal("an order was opened")
	}
}

func TestPurchaseClosedBrowser(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	got := f.buy(a.JWT, 200)
	p.set("ORDER1", "APPROVED", "")
	approved := map[string]string{"id": "ORDER1"}
	f.event(p, "bad", "CHECKOUT.ORDER.APPROVED", approved, 403)
	f.has(a.JWT, false)
	p.down = true
	f.event(p, "good", "CHECKOUT.ORDER.APPROVED", approved, 502)
	f.page("/pay/done?token=ORDER1", 502, "PayPal Didn")
	expect(t, f.request("GET", buyPath+"&id="+got.ID, a.JWT, nil), 502)
	p.down = false
	f.event(p, "good", "CHECKOUT.ORDER.APPROVED", approved, 200)
	f.has(a.JWT, true)
	f.event(p, "good", "CHECKOUT.ORDER.APPROVED", map[string]string{"id": "UNKNOWN"}, 200)
	if p.captures != 1 {
		t.Fatal("captures", p.captures)
	}
}

func TestPurchaseDeclinedAndHeld(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	got := f.buy(a.JWT, 200)
	p.set("ORDER1", "APPROVED", "")
	p.refuse = true
	f.page("/pay/done?token=ORDER1", 200, "Try Again On PayPal")
	f.bought(a.JWT, got.ID, "declined")
	f.has(a.JWT, false)
	// They pick another way to pay, and PayPal holds that payment first.
	p.refuse, p.capture = false, "PENDING"
	f.page("/pay/done?token=ORDER1", 200, "Payment On Its Way")
	f.has(a.JWT, false)
	f.buy(a.JWT, 409)
	p.set("ORDER1", "COMPLETED", "COMPLETED")
	f.event(p, "good", "PAYMENT.CAPTURE.COMPLETED", map[string]string{"id": "CAP-ORDER1", "custom_id": got.ID}, 200)
	f.has(a.JWT, true)
}

func TestPurchaseRefunds(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	pay := func(order string) purchaseReply {
		f.t.Helper()
		got := f.buy(a.JWT, 200)
		p.set(order, "APPROVED", "")
		f.page("/pay/done?token="+order, 200, "Thank You!")
		f.has(a.JWT, true)
		return got
	}
	pay("ORDER1")
	refund := map[string]any{"id": "REFUND1", "links": []any{map[string]string{"rel": "up", "href": "https://api-m.sandbox.paypal.com/v2/payments/captures/CAP-ORDER1"}}}
	p.set("ORDER1", "COMPLETED", "PARTIALLY_REFUNDED")
	f.event(p, "good", "PAYMENT.CAPTURE.REFUNDED", refund, 200)
	f.has(a.JWT, true)
	p.set("ORDER1", "COMPLETED", "REFUNDED")
	f.event(p, "good", "PAYMENT.CAPTURE.REFUNDED", refund, 200)
	f.has(a.JWT, false)
	// Buying it again works, and a late copy of the old refund changes nothing.
	pay("ORDER2")
	f.event(p, "good", "PAYMENT.CAPTURE.REFUNDED", refund, 200)
	f.page("/pay/done?token=ORDER1", 200, "Refunded")
	f.has(a.JWT, true)
	f.event(p, "good", "PAYMENT.CAPTURE.REVERSED", map[string]string{"id": "CAP-ORDER2"}, 200)
	f.has(a.JWT, false)
}

func TestPurchaseTwoOrders(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	first := f.buy(a.JWT, 200)
	f.time = f.time.Add(time.Hour)
	second := f.buy(a.JWT, 200)
	if first.ID == second.ID {
		t.Fatal("an old order was offered again")
	}
	p.set("ORDER1", "APPROVED", "")
	p.set("ORDER2", "APPROVED", "")
	// The browser, the game and PayPal's event all arrive at once.
	var all sync.WaitGroup
	for range 4 {
		for _, id := range []string{first.ID, second.ID} {
			all.Go(func() { _, _ = f.s.settle(t.Context(), id, true) })
		}
	}
	all.Wait()
	f.has(a.JWT, true)
	if p.captures != 1 {
		t.Fatal("charged ", p.captures, " times")
	}
	// Unpaid ones are forgotten, paid ones and their refunds aren't.
	f.time = f.time.Add(8 * 24 * time.Hour)
	if e := f.s.dropUnpaid(t.Context()); e != nil {
		t.Fatal(e)
	}
	if n, e := count(f.s.db, "SELECT COUNT(*) FROM purchases"); e != nil || n != 1 {
		t.Fatal("purchases kept", n, e)
	}
}

func TestPurchasePayPage(t *testing.T) {
	for href, ok := range map[string]bool{"https://www.paypal.com/checkoutnow?token=1": true, "https://www.sandbox.paypal.com/x": true, "http://www.paypal.com/x": false, "https://paypal.com.example/x": false, "https://a@www.paypal.com/x": false, "file:///etc": false} {
		if got := (paypalOrder{Links: []paypalLink{{href, "payer-action"}}}).payPage(); (got == href) != ok {
			t.Fatal(href, got)
		}
	}
}

// Two orders for one skin, opened an hour apart, and the first payment is held
// or its answer got lost: the second must never be charged as well.
func TestPurchaseNeverTwice(t *testing.T) {
	for _, first := range []string{"PENDING", "COMPLETED"} {
		f := setup(t, true)
		p := f.store()
		a := f.player()
		one := f.buy(a.JWT, 200)
		f.time = f.time.Add(time.Hour)
		two := f.buy(a.JWT, 200)
		if first == "PENDING" {
			p.capture = "PENDING"
			p.set("ORDER1", "APPROVED", "")
			f.page("/pay/done?token=ORDER1", 200, "Payment On Its Way")
		} else {
			p.set("ORDER1", "COMPLETED", "COMPLETED") // taken, and nobody told us
		}
		p.captures = 0
		p.set("ORDER2", "APPROVED", "")
		f.page("/pay/done?token=ORDER2", 200, "weren&#39;t charged for it again")
		if p.captures != 0 {
			t.Fatal(first, ": charged a second time")
		}
		f.bought(a.JWT, two.ID, "closed")
		p.set("ORDER1", "COMPLETED", "COMPLETED")
		f.bought(a.JWT, one.ID, "paid")
		f.has(a.JWT, true)
	}
}

// A payment nobody told us about is found before a new order is opened, and
// before an old one is forgotten.
func TestPurchaseLostPayment(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	f.buy(a.JWT, 200)
	p.set("ORDER1", "COMPLETED", "COMPLETED")
	f.time = f.time.Add(time.Hour)
	f.buy(a.JWT, 409)
	f.has(a.JWT, true)
	if len(p.orders) != 1 {
		t.Fatal("a second order was opened")
	}

	f = setup(t, true)
	p = f.store()
	a = f.player()
	f.buy(a.JWT, 200)
	p.set("ORDER1", "COMPLETED", "COMPLETED")
	f.time = f.time.Add(8 * 24 * time.Hour)
	p.down = true
	if e := f.s.dropUnpaid(t.Context()); e != nil {
		t.Fatal(e)
	}
	p.down = false
	if e := f.s.dropUnpaid(t.Context()); e != nil {
		t.Fatal(e)
	}
	var paid int
	if e := f.s.db.QueryRow("SELECT COUNT(*) FROM owned_items WHERE account_id=? AND item=?", a.Account.ID, oneSkin).Scan(&paid); e != nil || paid != 1 {
		t.Fatal("paid, and the purchase was forgotten", paid, e)
	}
}

// PayPal can answer a capture with a payment that is itself declined. That
// order is used up, so the next try gets a new one.
func TestPurchaseDeadOrder(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	one := f.buy(a.JWT, 200)
	p.capture = "DECLINED"
	p.set("ORDER1", "APPROVED", "")
	f.page("/pay/done?token=ORDER1", 200, "Go Through")
	if two := f.buy(a.JWT, 200); two.ID == one.ID {
		t.Fatal("sent back to an order that can't be paid any more")
	}
}

func TestPurchaseFinalState(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	one := f.buy(a.JWT, 200)
	stale, ok, e := f.s.purchaseWhere(f.s.db, "id=?", one.ID)
	if e != nil || !ok {
		t.Fatal(e)
	}
	p.set("ORDER1", "APPROVED", "")
	f.page("/pay/done?token=ORDER1", 200, "Thank You!")
	f.giveBack(a.JWT, 200)
	for _, state := range []string{purchaseReturned, purchaseRefunded} {
		if state == purchaseRefunded {
			f.moneyBack(p, "ORDER1", "")
		}
		if e := f.s.dropOrder(t.Context(), stale); e != nil {
			t.Fatal(e)
		}
		f.bought(a.JWT, one.ID, state)
		got, e := f.s.record(t.Context(), stale, purchasePaid, "CAP-ORDER1")
		if e != nil || got.State != state {
			t.Fatal(got.State, e)
		}
		f.has(a.JWT, false)
	}
}

func TestPurchaseEarlierOrders(t *testing.T) {
	for _, status := range []string{"missing", "VOIDED", "COMPLETED", "APPROVED", "unknown"} {
		t.Run(status, func(t *testing.T) {
			f := setup(t, true)
			p := f.store()
			a := f.player()
			f.buy(a.JWT, 200)
			switch status {
			case "missing":
				delete(p.orders, "ORDER1")
			case "COMPLETED":
				p.set("ORDER1", status, "DECLINED")
			default:
				p.set("ORDER1", status, "")
			}
			next := purchase{Account: a.Account.ID, Channel: "dev", Item: oneSkin}
			if state, e := f.s.paidBefore(t.Context(), next); e != nil || state != "" {
				t.Fatal(state, e)
			}
			p.down = true
			_, e := f.s.paidBefore(t.Context(), next)
			if (e != nil) != (status == "APPROVED" || status == "unknown") {
				t.Fatal(status, e)
			}
		})
	}
}

func TestPurchaseOrderRetry(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	f.buy(a.JWT, 200)
	p.set("ORDER1", "unavailable", "")
	next := purchase{Account: a.Account.ID, Channel: "dev", Item: oneSkin}
	if _, e := f.s.paidBefore(t.Context(), next); e == nil {
		t.Fatal("expected a retry")
	}
	p.set("ORDER1", "COMPLETED", "COMPLETED")
	if state, e := f.s.paidBefore(t.Context(), next); e != nil || state != purchasePaid {
		t.Fatal(state, e)
	}
}
