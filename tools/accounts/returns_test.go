package main

import (
	"database/sql"
	"path/filepath"
	"testing"
	"time"
)

const backPath = "/v1/me/return-skin?channel=dev"

func (f *fixture) paid(p *paypalFake, token, order string) purchaseReply {
	f.t.Helper()
	got := f.buy(token, 200)
	p.set(order, "APPROVED", "")
	f.page("/pay/done?token="+order, 200, "Thank You!")
	f.has(token, true)
	return got
}

func (f *fixture) giveBack(token string, code int) rewardsReply {
	f.t.Helper()
	return f.rewards("POST", backPath, token, map[string]string{"skin": oneSkin}, code)
}

func (f *fixture) credits(token string, want int) {
	f.t.Helper()
	if got := f.rewards("GET", devState, token, nil, 200).Credits; got != want {
		f.t.Fatalf("%d Credits, expected %d", got, want)
	}
}

// moneyBack is PayPal sending money back: all of it, or value dollars so far.
func (f *fixture) moneyBack(p *paypalFake, order, value string) {
	f.t.Helper()
	state := "REFUNDED"
	if value != "" {
		state = "PARTIALLY_REFUNDED"
	}
	p.set(order, "COMPLETED", state)
	p.mu.Lock()
	p.refunded = value
	p.mu.Unlock()
	f.event(p, "good", "PAYMENT.CAPTURE.REFUNDED", map[string]any{"id": "REFUND", "links": []any{map[string]string{"rel": "up", "href": "https://api-m.sandbox.paypal.com/v2/payments/captures/CAP-" + order}}}, 200)
}

func (f *fixture) devMatch(account string, player map[string]any) {
	f.t.Helper()
	row := map[string]any{"account": account, "name": "A", "champion": "res://data/vesper.tres"}
	for k, v := range player {
		row[k] = v
	}
	expect(f.t, f.request("POST", "/v1/matches", "", map[string]any{"match_id": newUUID(), "instance": "beta", "map": "prime", "build": "x", "finished_at": f.time.UTC().Format(time.RFC3339), "team_size": 5, "duration_seconds": 60, "winner": 0, "protocol": 1,
		"teams": []any{map[string]any{"team": 0, "players": []any{row}}}}), 201)
}

func TestReturnSkin(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	f.giveBack(a.JWT, 409)
	got := f.paid(p, a.JWT, "ORDER1")
	state := f.rewards("POST", "/v1/me/skin?channel=dev", a.JWT, map[string]string{"voyager": "vesper", "skin": oneSkin}, 200)
	if x := state.Skins.Returns[oneSkin]; x.Credits != 1000 || x.Until != f.time.Unix()+14*86400 {
		t.Fatal("what returning it pays", x)
	}
	after := f.giveBack(a.JWT, 200)
	if after.Credits != 1000 || len(after.Skins.Returns) != 0 || len(after.Skins.Worn) != 0 {
		t.Fatal("after the return", after)
	}
	f.has(a.JWT, false)
	f.bought(a.JWT, got.ID, "returned")
	f.page("/pay/done?token=ORDER1", 200, "Returned This Skin")
	f.giveBack(a.JWT, 409)
	f.credits(a.JWT, 1000)
	// It can be bought and returned again.
	f.paid(p, a.JWT, "ORDER2")
	f.giveBack(a.JWT, 200)
	f.credits(a.JWT, 2000)
}

func TestReturnTooLateOrWorn(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	f.paid(p, a.JWT, "ORDER1")
	// A match in another look or by someone else doesn't count.
	f.devMatch(a.Account.ID, map[string]any{"skin": ""})
	f.devMatch(a.Account.ID, nil)
	f.devMatch(f.as("777", "Other").Account.ID, map[string]any{"skin": oneSkin})
	if len(f.rewards("GET", devState, a.JWT, nil, 200).Skins.Returns) != 1 {
		t.Fatal("never worn, and it can't be returned")
	}
	if _, e := f.s.db.Exec("UPDATE purchases SET paid_at=?", f.time.Add(-14*24*time.Hour).Unix()); e != nil {
		t.Fatal(e)
	}
	f.giveBack(a.JWT, 409)

	for name, row := range map[string]map[string]any{"reported": {"skin": oneSkin, "left": true}, "older server": nil} {
		f = setup(t, true)
		p = f.store()
		a = f.player()
		f.paid(p, a.JWT, "ORDER1")
		if row == nil {
			f.rewards("POST", "/v1/me/skin?channel=dev", a.JWT, map[string]string{"voyager": "vesper", "skin": oneSkin}, 200)
		}
		f.devMatch(a.Account.ID, row)
		if f.giveBack(a.JWT, 409); len(f.rewards("GET", devState, a.JWT, nil, 200).Skins.Returns) != 0 {
			t.Fatal(name, ": worn in a match, and it can be returned")
		}
		f.has(a.JWT, true)
	}
}

// Nobody keeps both the money and the Credits.
func TestReturnThenMoneyBack(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	f.paid(p, a.JWT, "ORDER1")
	f.giveBack(a.JWT, 200)
	f.moneyBack(p, "ORDER1", "2.50")
	f.credits(a.JWT, 750)
	f.moneyBack(p, "ORDER1", "2.50") // a second copy of the same news
	f.credits(a.JWT, 750)
	f.rewards("POST", "/v1/me/buy-skin?channel=dev", a.JWT, map[string]string{"skin": "vesper_plain"}, 200)
	f.credits(a.JWT, 250)
	f.moneyBack(p, "ORDER1", "")
	f.credits(a.JWT, 0)
	state := f.rewards("GET", devState, a.JWT, nil, 200)
	if len(state.Skins.Owned) != 0 {
		t.Fatal("the skin bought with those Credits stayed", state.Skins.Owned)
	}
	f.event(p, "good", "PAYMENT.CAPTURE.REVERSED", map[string]string{"id": "CAP-ORDER1"}, 200)
	f.credits(a.JWT, 0)
	// Skins that went back can be bought again.
	if _, e := f.s.db.Exec("UPDATE progress SET credits=500 WHERE account_id=?", a.Account.ID); e != nil {
		t.Fatal(e)
	}
	f.rewards("POST", "/v1/me/buy-skin?channel=dev", a.JWT, map[string]string{"skin": "vesper_plain"}, 200)
	f.credits(a.JWT, 0)
}

// Credits spent on something that can't go back leave a balance below zero.
func TestReturnMoneyBackWhenSpent(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	f.paid(p, a.JWT, "ORDER1")
	f.giveBack(a.JWT, 200)
	if _, e := f.s.db.Exec("UPDATE progress SET credits=0 WHERE account_id=?", a.Account.ID); e != nil {
		t.Fatal(e)
	}
	f.event(p, "good", "PAYMENT.CAPTURE.REVERSED", map[string]string{"id": "CAP-ORDER1"}, 200)
	f.credits(a.JWT, -1000)
	f.rewards("POST", "/v1/me/buy-skin?channel=dev", a.JWT, map[string]string{"skin": "vesper_plain"}, 409)
}

// Part of the money first, then the return: it pays for the rest only.
func TestReturnAfterPartOfTheMoney(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	f.paid(p, a.JWT, "ORDER1")
	f.moneyBack(p, "ORDER1", "4.00")
	f.has(a.JWT, true)
	f.giveBack(a.JWT, 200)
	f.credits(a.JWT, 600)
	f.moneyBack(p, "ORDER1", "")
	f.credits(a.JWT, 0)
}

// The first news of a payment is that part of it went back.
func TestReturnWhenPartOfTheMoneyIsTheFirstNews(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	got := f.buy(a.JWT, 200)
	p.set("ORDER1", "COMPLETED", "PARTIALLY_REFUNDED")
	p.refunded = "4.00"
	f.event(p, "good", "PAYMENT.CAPTURE.REFUNDED", map[string]string{"id": "REFUND", "custom_id": got.ID}, 200)
	f.has(a.JWT, true)
	f.giveBack(a.JWT, 200)
	f.credits(a.JWT, 600)
}

// The purchases table that DEV has had since 12/29 gets the new columns once.
func TestPurchaseColumns(t *testing.T) {
	db, e := sql.Open("sqlite", filepath.Join(t.TempDir(), "old.db"))
	if e != nil {
		t.Fatal(e)
	}
	defer db.Close()
	if _, e = db.Exec("CREATE TABLE accounts(id TEXT PRIMARY KEY);" + purchasesSchema + "INSERT INTO accounts VALUES('a');INSERT INTO purchases(id,account_id,channel,item,cents,state,order_id,url,created_at) VALUES('p','a','dev','s',500,'paid','o','u',1)"); e != nil {
		t.Fatal(e)
	}
	for range 2 {
		if e = addPurchaseColumns(db); e != nil {
			t.Fatal(e)
		}
	}
	var sum int
	if e = db.QueryRow("SELECT worn+credits+back+returned_at+unpayable FROM purchases").Scan(&sum); e != nil || sum != 0 {
		t.Fatal(sum, e)
	}
}

func TestReturnTwoRefunds(t *testing.T) {
	for _, orders := range [][2]string{{"ORDER1", "ORDER2"}, {"ORDER2", "ORDER1"}} {
		t.Run(orders[0], func(t *testing.T) {
			f := setup(t, true)
			p := f.store()
			a := f.player()
			f.paid(p, a.JWT, "ORDER1")
			f.giveBack(a.JWT, 200)
			f.rewards("POST", "/v1/me/buy-skin?channel=dev", a.JWT, map[string]string{"skin": "vesper_plain"}, 200)
			f.time = f.time.Add(time.Minute)
			f.paid(p, a.JWT, "ORDER2")
			f.giveBack(a.JWT, 200)
			f.moneyBack(p, orders[0], "")
			f.credits(a.JWT, 500)
			if len(f.rewards("GET", devState, a.JWT, nil, 200).Skins.Owned) != 1 {
				t.Fatal("covered skin")
			}
			f.moneyBack(p, orders[1], "")
			f.credits(a.JWT, 0)
			if len(f.rewards("GET", devState, a.JWT, nil, 200).Skins.Owned) != 0 {
				t.Fatal("remaining skin")
			}
		})
	}
}

func TestReturnDuringMatch(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	f.paid(p, a.JWT, "ORDER1")
	if _, e := f.s.db.Exec("INSERT INTO ranked_matches(id,channel,season,state,created_at) VALUES('m','dev',1,'live',1)"); e != nil {
		t.Fatal(e)
	}
	if _, e := f.s.db.Exec("INSERT INTO ranked_seats(match_id,account_id,team,seat) VALUES('m',?,0,0)", a.Account.ID); e != nil {
		t.Fatal(e)
	}
	f.giveBack(a.JWT, 409)
	if _, e := f.s.db.Exec("UPDATE ranked_matches SET channel='main' WHERE id='m'"); e != nil {
		t.Fatal(e)
	}
	f.s.social.presence[a.Account.ID] = presence{Status: "match", channel: "dev", at: f.time.Unix()}
	f.giveBack(a.JWT, 409)
	f.time = f.time.Add(151 * time.Second)
	f.giveBack(a.JWT, 200)
}

func TestReturnEarlierSkin(t *testing.T) {
	f := setup(t, true)
	p := f.store()
	a := f.player()
	f.paid(p, a.JWT, "ORDER1")
	if _, e := f.s.db.Exec("INSERT INTO progress(account_id,channel,credits) VALUES(?,'dev',500) ON CONFLICT(account_id,channel) DO UPDATE SET credits=500", a.Account.ID); e != nil {
		t.Fatal(e)
	}
	f.rewards("POST", "/v1/me/buy-skin?channel=dev", a.JWT, map[string]string{"skin": "vesper_plain"}, 200)
	f.giveBack(a.JWT, 200)
	if _, e := f.s.db.Exec("UPDATE progress SET credits=0 WHERE account_id=?", a.Account.ID); e != nil {
		t.Fatal(e)
	}
	f.moneyBack(p, "ORDER1", "")
	if len(f.rewards("GET", devState, a.JWT, nil, 200).Skins.Owned) != 1 {
		t.Fatal("earlier skin")
	}
}
