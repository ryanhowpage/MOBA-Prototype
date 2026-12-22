package main

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

func (f *fixture) report(from sessionResult, data fields, code int) {
	f.t.Helper()
	clear(f.s.limits)
	expect(f.t, f.request("POST", "/v1/reports?channel=dev", from.JWT, data), code)
}

// reportsAdmin asks the reports page's API as the administrator.
func (f *fixture) reportsAdmin(token, method, path, origin string, data any) *httptest.ResponseRecorder {
	f.t.Helper()
	clear(f.s.limits)
	b, _ := json.Marshal(data)
	r := httptest.NewRequest(method, "/admin/reports"+path, strings.NewReader(string(b)))
	r.RemoteAddr = "127.0.0.1:1"
	r.AddCookie(&http.Cookie{Name: "ra_session", Value: token})
	r.Header.Set("Origin", origin)
	w := httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	return w
}

func (f *fixture) cases(token string, handled int) []reportCase {
	f.t.Helper()
	w := f.reportsAdmin(token, "GET", fmt.Sprintf("/api/list?handled=%d", handled), "", nil)
	expect(f.t, w, 200)
	var out []reportCase
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		f.t.Fatal(e)
	}
	return out
}

func (f *fixture) playChat(a, b sessionResult, chat []any) string {
	matchNumber++
	clear(f.s.limits)
	match := fmt.Sprintf("00000000-0000-4000-8000-%012d", matchNumber)
	row := func(p sessionResult, left bool) map[string]any {
		return map[string]any{"account": p.Account.ID, "name": "Vesper", "human": !left, "left": left, "deaths": 9}
	}
	expect(f.t, f.request("POST", "/v1/matches", "", map[string]any{"match_id": match, "instance": "beta", "map": "prime", "finished_at": f.time.UTC().Format(time.RFC3339), "team_size": 5, "duration_seconds": 1800, "winner": 0, "protocol": 1, "chat": chat,
		"teams": []any{map[string]any{"team": 0, "players": []any{row(a, false)}}, map[string]any{"team": 1, "players": []any{row(b, true)}}}}), 201)
	return match
}

func TestReportPlayer(t *testing.T) {
	f := setup(t, true)
	admin := f.as("1234", "Boss")
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	abuse := fields{"name": "bix", "reason": "chat", "note": " <b>rude</b> ", "when": "match"}
	f.report(a, abuse, 201)
	f.report(a, abuse, 409)
	f.report(a, fields{"name": "Ada", "reason": "chat"}, 400)
	f.report(a, fields{"name": "Bix", "reason": "ugly"}, 400)
	f.report(a, fields{"name": "Nobody", "reason": "chat"}, 404)
	f.report(b, fields{"name": "Ada", "reason": "other", "note": strings.Repeat("é", maxReportNote+1)}, 400)
	if got := f.cases(admin.JWT, 0); len(got) != 1 || got[0].Name != "Bix" || got[0].Reports[0].Match != "" || got[0].Reports[0].Note != "<b>rude</b>" {
		t.Fatalf("waiting %+v", got)
	}

	// The match ends: the report is tied to it, with what Bix typed.
	f.time = f.time.Add(20 * time.Minute)
	match := f.playChat(a, b, []any{fields{"t": 61.5, "all": true, "account": b.Account.ID, "text": "you all stink"}, fields{"t": 70, "account": a.Account.ID, "text": "calm down"}})
	c := f.cases(admin.JWT, 0)[0]
	if c.Reports[0].Match != match || c.Reports[0].Ally || len(c.Matches) != 1 {
		t.Fatalf("not tied %+v", c)
	}
	if m := c.Matches[0]; !m.Left || m.Deaths != 9 || len(m.Chat) != 1 || m.Chat[0].Text != "you all stink" || !m.Chat[0].All {
		t.Fatalf("match %+v", m)
	}
	var stored string
	if e := f.s.db.QueryRow("SELECT result_json FROM matches WHERE id=?", match).Scan(&stored); e != nil || strings.Contains(stored, "stink") || !strings.Contains(stored, `"team_size":5`) {
		t.Fatal("the stored result keeps no chat", stored, e)
	}
	// Reporting again on the results screen is the same report.
	f.time = f.time.Add(time.Minute)
	f.report(a, fields{"name": "Bix", "reason": "away", "when": "after"}, 409)
	f.report(b, fields{"name": "Ada", "reason": "other", "when": "after"}, 201)

	// Nobody but an administrator reads or decides, and only from the page.
	home := f.s.cfg.publicURL
	expect(t, f.reportsAdmin(a.JWT, "GET", "/api/list", "", nil), 403)
	ban := fields{"ID": b.Account.ID, "Reports": []int64{c.Reports[0].ID}, "Reason": "Abusive chat", "Duration": "7d"}
	expect(t, f.reportsAdmin(a.JWT, "POST", "/api/ban", home, ban), 403)
	expect(t, f.reportsAdmin(admin.JWT, "POST", "/api/ban", "https://elsewhere.invalid", ban), 403)
	if now, _ := f.s.getAccount(f.s.db, b.Account.ID); now.check(f.time.Unix()) != nil {
		t.Fatal("a report alone never penalizes")
	}
	ban["Reason"] = ""
	expect(t, f.reportsAdmin(admin.JWT, "POST", "/api/ban", home, ban), 400)
	if len(f.cases(admin.JWT, 0)) != 2 {
		t.Fatal("a refused ban closes nothing")
	}
	ban["Reason"] = "Abusive chat"
	expect(t, f.reportsAdmin(admin.JWT, "POST", "/api/ban", home, ban), 200)
	if now, _ := f.s.getAccount(f.s.db, b.Account.ID); now.check(f.time.Unix()) == nil {
		t.Fatal("not banned")
	}
	open := f.cases(admin.JWT, 0)
	if len(open) != 1 || open[0].Name != "Ada" {
		t.Fatalf("still waiting %+v", open)
	}
	expect(t, f.reportsAdmin(admin.JWT, "POST", "/api/dismiss", home, fields{"ID": a.Account.ID, "Reports": []int64{open[0].Reports[0].ID}}), 200)
	if done := f.cases(admin.JWT, 1); len(done) != 2 || len(f.cases(admin.JWT, 0)) != 0 {
		t.Fatalf("handled %+v", done)
	}
}

func TestReportLimitsAndChatExpiry(t *testing.T) {
	f := setup(t, true)
	a, b, c := f.as("1", "Ada"), f.as("2", "Bix"), f.as("3", "Cyd")
	say := []any{fields{"t": 1, "account": b.Account.ID, "text": "hi"}}
	f.playChat(a, b, say)
	f.playChat(c, b, say)
	// From the friends list, days later: the match they shared.
	f.time = f.time.Add(48 * time.Hour)
	a = f.as("1", "Ada")
	f.report(a, fields{"id": b.Account.ID, "reason": "griefing"}, 201)
	kept := func() int {
		if e := f.s.dropOldChat(context.Background()); e != nil {
			t.Fatal(e)
		}
		n, e := count(f.s.db, "SELECT COUNT(*) FROM match_chat")
		if e != nil {
			t.Fatal(e)
		}
		return n
	}
	if kept() != 2 {
		t.Fatal("chat dropped early")
	}
	f.time = f.time.Add((chatDays - 1) * 24 * time.Hour)
	if kept() != 1 {
		t.Fatal("only the reported match keeps its chat")
	}
	a = f.as("1", "Ada")
	for i := range reportsPerDay {
		p := f.as(fmt.Sprint(100+i), fmt.Sprintf("Pilot %d", i))
		f.report(a, fields{"id": p.Account.ID, "reason": "name"}, 201)
	}
	f.report(a, fields{"id": c.Account.ID, "reason": "name"}, 429)
}
