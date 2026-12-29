package main

import (
	"encoding/json"
	"strings"
	"testing"
	"time"
)

func TestJoinTicket(t *testing.T) {
	f := setup(t, true)
	session := f.login()
	body := map[string]string{"aud": "Play.Example:07777"}
	issue := func() (string, ticketClaims) {
		t.Helper()
		w := f.request("POST", "/v1/ticket", session.JWT, body)
		expect(t, w, 200)
		var reply struct {
			Ticket    string
			ExpiresIn int `json:"expires_in"`
		}
		if err := json.Unmarshal(w.Body.Bytes(), &reply); err != nil {
			t.Fatal(err)
		}
		now := f.time.Unix()
		c, ok := f.s.keys.verifyType(reply.Ticket, now, "join")
		jti, err := raw64.DecodeString(c.JTI)
		if !ok || c.Aud != "play.example:7777" || c.Sub != session.Account.ID || c.Did != "1234" || c.Name != session.Account.Name || c.Iat != now || c.Exp != now+120 || reply.ExpiresIn != 120 || err != nil || len(jti) != 16 {
			t.Fatal("incorrect join ticket claims")
		}
		if _, ok := f.s.keys.verifyType(reply.Ticket, c.Exp, "join"); ok {
			t.Fatal("expired ticket accepted")
		}
		return reply.Ticket, c
	}
	token, first := issue()
	_, second := issue()
	if first.JTI == second.JTI {
		t.Fatal("ticket ID reused")
	}
	if _, ok := f.s.keys.verifyType(session.JWT, f.time.Unix(), "join"); ok {
		t.Fatal("session accepted as join ticket")
	}
	expect(t, f.request("POST", "/v1/ticket", token, body), 401)
	expect(t, f.request("GET", "/v1/me", token, nil), 401)
	expect(t, f.request("POST", "/v1/ticket", "", body), 401)
	if _, err := f.s.db.Exec("UPDATE accounts SET banned_until=-1 WHERE id=?", session.Account.ID); err != nil {
		t.Fatal(err)
	}
	expect(t, f.request("POST", "/v1/ticket", session.JWT, body), 403)
	if _, err := f.s.db.Exec("UPDATE accounts SET banned_until=NULL,tokens_valid_after=? WHERE id=?", f.time.Unix()+1, session.Account.ID); err != nil {
		t.Fatal(err)
	}
	expect(t, f.request("POST", "/v1/ticket", session.JWT, body), 401)
}

func TestTicketAudienceAndLimit(t *testing.T) {
	f := setup(t, true)
	session := f.login()
	issue := func(aud, token string, code int) {
		t.Helper()
		expect(t, f.request("POST", "/v1/ticket", token, map[string]string{"aud": aud}), code)
	}
	for _, bad := range []string{"", ":7777", "play.example", "name:0", "name:65536", "name:abc", "name:1.5", "name:+7", "[example]:7", "https://game:7", "a..b:7", strings.Repeat("a", 255) + ":7"} {
		issue(bad, session.JWT, 400)
	}
	for i := 0; i < 30; i++ {
		issue("[2001:db8::1]:7781", session.JWT, 200)
	}
	issue("127.0.0.1:7777", session.JWT, 429)
	f.discordID.Store("9876")
	other := f.login()
	issue("localhost:7777", other.JWT, 200)
	f.time = f.time.Add(time.Minute)
	issue("localhost:7777", session.JWT, 200)
}

func TestTicketNormalForm(t *testing.T) {
	for raw, want := range map[string]string{"PLAY.example.:07777": "play.example:7777", "[2001:0DB8:0:0:0:0:0:1]:7": "[2001:db8::1]:7", "[::ffff:c000:201]:7": "[::ffff:192.0.2.1]:7"} {
		if got, ok := ticketAudience(raw); !ok || got != want {
			t.Fatal(raw, got)
		}
	}
}
