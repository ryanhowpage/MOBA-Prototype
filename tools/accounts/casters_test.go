package main

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"strings"
	"testing"
)

func (f *fixture) ticketCaster(session string) bool {
	f.t.Helper()
	w := f.request("POST", "/v1/ticket", session, map[string]string{"aud": "localhost:9000"})
	expect(f.t, w, 200)
	var reply struct{ Ticket string }
	if json.Unmarshal(w.Body.Bytes(), &reply) != nil {
		f.t.Fatal("no ticket")
	}
	raw, _ := base64.RawURLEncoding.DecodeString(strings.Split(reply.Ticket, ".")[1])
	var c struct{ Caster bool }
	if json.Unmarshal(raw, &c) != nil {
		f.t.Fatal("bad ticket")
	}
	return c.Caster
}

func TestCasterMark(t *testing.T) {
	f := setup(t, true)
	session := f.login()
	if f.ticketCaster(session.JWT) {
		t.Fatal("a caster without the mark")
	}
	mark := func(op string) {
		t.Helper()
		if e := f.s.act(context.Background(), "admin", op, actionArgs{ID: session.Account.ID}); e != nil {
			t.Fatal(e)
		}
	}
	mark("give-caster")
	mark("give-caster") // twice is fine
	if rows, e := f.s.search(session.Account.ID); e != nil || len(rows) != 1 || !rows[0].Caster {
		t.Fatal("the admin page doesn't show the mark", e)
	}
	if !f.ticketCaster(session.JWT) {
		t.Fatal("the ticket doesn't carry the mark")
	}
	mark("take-caster")
	if f.ticketCaster(session.JWT) {
		t.Fatal("the mark stayed")
	}
	f.s.cfg.creator = "1234"
	if !f.ticketCaster(session.JWT) {
		t.Fatal("the Creator is always a caster")
	}
}
