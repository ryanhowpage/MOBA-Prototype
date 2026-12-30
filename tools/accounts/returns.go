package main

import (
	"context"
	"database/sql"
	"errors"
	"log"
	"math"
	"net/http"
	"net/url"
	"strconv"
)

// Returning a skin that was bought for money (purchases.go). The player gets
// Credits for it, never the money, within the store's return days and only if
// the skin was never in an online match. If PayPal or a bank sends the money
// back anyway, the Credits go back too, so nobody keeps both.

// returnCredits is what a returned skin pays for the money that wasn't sent back.
func (s *service) returnCredits(p purchase) int {
	return (p.Cents - p.Back) * s.prog.Store.PerDollar / 100
}

// returnable is the purchases a player can still return.
func (s *service) returnable(q queryAll, account, channel string) (map[string]purchase, map[string]int64, error) {
	found, until := map[string]purchase{}, map[string]int64{}
	keep := int64(s.prog.Store.ReturnDays) * 86400
	e := rowsOf(q, func(r *sql.Rows) error {
		var p purchase
		var paid int64
		if e := r.Scan(&p.ID, &p.Item, &p.Cents, &p.Back, &paid); e != nil {
			return e
		}
		p.Account, p.Channel, p.State = account, channel, purchasePaid
		if s.returnCredits(p) > 0 {
			found[p.Item], until[p.Item] = p, paid+keep
		}
		return nil
	}, "SELECT id,item,cents,back,paid_at FROM purchases WHERE account_id=? AND channel=? AND state='paid' AND worn=0 AND paid_at>? AND EXISTS(SELECT 1 FROM owned_items o WHERE o.account_id=purchases.account_id AND o.channel=purchases.channel AND o.kind='skin' AND o.item=purchases.item)", account, channel, s.now().Unix()-keep)
	return found, until, e
}

// playing is true while the player is in an online match: which skin they wear
// is only known once it ends.
func (s *service) playing(q queryOne, account, channel string) (bool, error) {
	match, e := currentMatch(q, account, channel)
	if e != nil || match.id != "" {
		return true, e
	}
	s.social.mu.Lock()
	defer s.social.mu.Unlock()
	here := s.social.presence[account]
	return here.channel == channel && here.Status == "match" && here.online(s.now().Unix()), nil
}

// returnsOf is what the game shows: how many Credits each skin pays, until when.
func (s *service) returnsOf(q queryAll, a account, channel string) (map[string]any, error) {
	found, until, e := s.returnable(q, a.ID, channel)
	out := map[string]any{}
	for id, p := range found {
		out[id] = map[string]any{"credits": s.returnCredits(p), "until": until[id]}
	}
	return out, e
}

// returnSkin gives a skin back for Credits.
func (s *service) returnSkin(w http.ResponseWriter, r *http.Request) error {
	var input struct{ Skin string }
	if e := body(w, r, &input); e != nil {
		return e
	}
	who, _, e := s.player(s.db, r)
	if e != nil {
		return e
	}
	// PayPal's news about the same purchase waits its turn.
	lock := s.paypal.buying.of(who.ID)
	lock.Lock()
	defer lock.Unlock()
	return s.change(w, r, func(tx *sql.Tx, a account, channel string) error {
		busy, e := s.playing(tx, a.ID, channel)
		if e != nil {
			return e
		}
		if busy {
			return fail(409, "no_return", "You can return a skin once your match is over.")
		}
		found, _, e := s.returnable(tx, a.ID, channel)
		if e != nil {
			return e
		}
		p, ok := found[input.Skin]
		if !ok {
			return fail(409, "no_return", "This skin can't be returned.")
		}
		credits := s.returnCredits(p)
		if _, e = tx.Exec("UPDATE purchases SET state=?,credits=?,returned_at=? WHERE id=?", purchaseReturned, credits, s.now().Unix(), p.ID); e != nil {
			return e
		}
		if e = dropSkin(tx, a.ID, channel, p.Item); e != nil {
			return e
		}
		return s.moveCredits(tx, a.ID, channel, "return_skin", p.ID, credits)
	})
}

func dropSkin(tx *sql.Tx, account, channel, skin string) error {
	_, e := tx.Exec("DELETE FROM owned_items WHERE account_id=? AND channel=? AND kind='skin' AND item=?", account, channel, skin)
	if e == nil {
		_, e = tx.Exec("DELETE FROM equipped WHERE account_id=? AND channel=? AND slot LIKE 'skin:%' AND item=?", account, channel, skin)
	}
	return e
}

// moveCredits changes a balance and writes down why.
func (s *service) moveCredits(tx *sql.Tx, account, channel, kind, ref string, credits int) error {
	if _, e := tx.Exec("INSERT INTO progress_ledger(account_id,channel,kind,ref,at,credits) VALUES(?,?,?,?,?,?)", account, channel, kind, ref, s.now().Unix(), credits); e != nil {
		return e
	}
	_, e := tx.Exec("INSERT INTO progress(account_id,channel,credits) VALUES(?,?,?) ON CONFLICT(account_id,channel) DO UPDATE SET credits=credits+excluded.credits", account, channel, credits)
	return e
}

// takeReturnCredits notes that back cents of a purchase were sent back in all,
// and takes the same part of the Credits its return paid. If those are spent,
// the newest skins bought with Credits since then go back until the balance is
// covered. What is still missing stays as a balance below zero, which playing
// fills up again.
func (s *service) takeReturnCredits(tx *sql.Tx, p purchase, back int) error {
	if back <= p.Back {
		return nil
	}
	left := p.Credits * (p.Cents - back) / (p.Cents - p.Back)
	if _, e := tx.Exec("UPDATE purchases SET back=?,credits=? WHERE id=?", back, left, p.ID); e != nil {
		return e
	}
	if p.State != purchaseReturned || left == p.Credits {
		return nil
	}
	if e := s.moveCredits(tx, p.Account, p.Channel, "paypal_refund", p.ID+":"+strconv.Itoa(back), left-p.Credits); e != nil {
		return e
	}
	var since int64
	if e := tx.QueryRow("SELECT id FROM progress_ledger WHERE account_id=? AND channel=? AND kind='return_skin' AND ref=?", p.Account, p.Channel, p.ID).Scan(&since); e != nil {
		return e
	}
	// Overlapping returns can cover one another until the last refund.
	// Ledger IDs order purchases made in the same second.
	for {
		var earlier int64
		e := tx.QueryRow(`SELECT COALESCE(MIN(r.id),?3) FROM progress_ledger r
            WHERE r.account_id=?1 AND r.channel=?2 AND r.kind='return_skin' AND r.id<?3
            AND EXISTS (SELECT 1 FROM progress_ledger f WHERE f.account_id=?1 AND f.channel=?2
                AND f.kind='paypal_refund' AND f.id>?3 AND f.credits<0 AND instr(f.ref,r.ref||':')=1)`, p.Account, p.Channel, since).Scan(&earlier)
		if e != nil {
			return e
		}
		if earlier == since {
			break
		}
		since = earlier
	}
	for {
		var credits, paid, row int
		var skin string
		if e := tx.QueryRow("SELECT credits FROM progress WHERE account_id=? AND channel=?", p.Account, p.Channel).Scan(&credits); e != nil || credits >= 0 {
			return e
		}
		e := tx.QueryRow("SELECT id,ref,-credits FROM progress_ledger WHERE account_id=? AND channel=? AND kind='buy_skin' AND id>? ORDER BY id DESC LIMIT 1", p.Account, p.Channel, since).Scan(&row, &skin, &paid)
		if errors.Is(e, sql.ErrNoRows) {
			return nil
		}
		if e != nil {
			return e
		}
		if e = dropSkin(tx, p.Account, p.Channel, skin); e != nil {
			return e
		}
		// Renamed, so the skin can be bought again.
		if _, e = tx.Exec("UPDATE progress_ledger SET kind='undone_skin',ref=ref||':'||id WHERE id=?", row); e != nil {
			return e
		}
		if e = s.moveCredits(tx, p.Account, p.Channel, "undo_skin", strconv.Itoa(row), paid); e != nil {
			return e
		}
	}
}

// refundedCents is how much of a payment was sent back in all, this refund
// included.
func (s *service) refundedCents(ctx context.Context, channel, refund string) (int, error) {
	var v struct {
		Payable struct {
			Total struct{ Value string } `json:"total_refunded_amount"`
		} `json:"seller_payable_breakdown"`
	}
	if e := s.paypalCall(ctx, channel, "GET", "/v2/payments/refunds/"+url.PathEscape(refund), "", nil, &v); e != nil {
		return 0, e
	}
	x, e := strconv.ParseFloat(v.Payable.Total.Value, 64)
	if e != nil {
		// Asking again wouldn't help, and part of the money is no reason to
		// take the skin.
		log.Print("PayPal didn't say how much was refunded: ", refund)
		return 0, nil
	}
	return int(math.Round(x * 100)), nil
}

// woreSkin notes that a bought skin was in an online match, however short.
// Servers from before returns don't report the skin: then it is the one the
// player wears now.
func (s *service) woreSkin(tx *sql.Tx, channel string, p playerResult) error {
	skin := ""
	if p.Skin != nil {
		skin = *p.Skin
	} else {
		e := tx.QueryRow("SELECT item FROM equipped WHERE account_id=? AND channel=? AND slot=?", p.Account, channel, "skin:"+voyagerID(p.Champion)).Scan(&skin)
		if errors.Is(e, sql.ErrNoRows) {
			return nil
		}
		if e != nil {
			return e
		}
	}
	_, e := tx.Exec("UPDATE purchases SET worn=1 WHERE account_id=? AND channel=? AND item=? AND state='paid'", p.Account, channel, skin)
	return e
}
