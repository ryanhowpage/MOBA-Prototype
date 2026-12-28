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

func matchID() string {
	matchNumber++
	return fmt.Sprintf("00000000-0000-4000-8000-%012d", matchNumber)
}

func (f *fixture) playChat(a, b sessionResult, chat []any) string {
	match := matchID()
	f.finish(match, a, b, chat)
	return match
}

func (f *fixture) finish(match string, a, b sessionResult, chat []any, replaced ...any) {
	f.t.Helper()
	clear(f.s.limits)
	row := func(p sessionResult, left bool) map[string]any {
		return map[string]any{"account": p.Account.ID, "name": "Vesper", "human": !left, "left": left, "deaths": 9}
	}
	expect(f.t, f.request("POST", "/v1/matches", "", map[string]any{"match_id": match, "instance": "beta", "map": "prime", "finished_at": f.time.UTC().Format(time.RFC3339), "team_size": 5, "duration_seconds": 1800, "winner": 0, "protocol": 1, "chat": chat, "replaced": replaced,
		"teams": []any{map[string]any{"team": 0, "players": []any{row(a, false)}}, map[string]any{"team": 1, "players": []any{row(b, true)}}}}), 201)
}

func TestReportLatestSharedMatch(t *testing.T) {
	f := setup(t, true)
	a, b, c := f.as("1", "Ada"), f.as("2", "Bix"), f.as("3", "Cyd")
	f.playChat(a, b, nil)
	f.report(a, fields{"id": b.Account.ID, "reason": "chat"}, 201)
	f.time = f.time.Add(time.Minute)
	latest := matchID()
	f.finish(latest, a, c, nil, fields{"account": b.Account.ID, "name": "Comet", "team": 1})
	f.report(a, fields{"id": b.Account.ID, "reason": "chat"}, 201)
	f.report(b, fields{"id": a.Account.ID, "reason": "chat"}, 201)
	if n, e := count(f.s.db, "SELECT COUNT(*) FROM reports WHERE match_id=?", latest); e != nil || n != 2 {
		t.Fatal("reports linked to latest match", n, e)
	}
}

func TestReportPlayer(t *testing.T) {
	f := setup(t, true)
	admin := f.as("1234", "Boss")
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	match := matchID()
	abuse := fields{"name": "bix", "reason": "chat", "note": " <b>rude</b> ", "match": match}
	f.report(a, abuse, 201)
	f.report(a, abuse, 409)
	f.report(a, fields{"name": "Ada", "reason": "chat"}, 400)
	f.report(a, fields{"name": "Bix", "reason": "ugly"}, 400)
	f.report(a, fields{"name": "Bix", "reason": "chat", "match": "mine"}, 400)
	f.report(a, fields{"name": "Nobody", "reason": "chat"}, 404)
	f.report(b, fields{"name": "Ada", "reason": "other", "note": strings.Repeat("é", maxReportNote+1)}, 400)
	if got := f.cases(admin.JWT, 0); len(got) != 1 || got[0].Name != "Bix" || got[0].Reports[0].Match != "" || got[0].Reports[0].Note != "<b>rude</b>" {
		t.Fatalf("waiting %+v", got)
	}

	// The match ends: the report is tied to it, with what Bix typed.
	f.time = f.time.Add(20 * time.Minute)
	f.finish(match, a, b, []any{fields{"t": 61.5, "all": true, "account": b.Account.ID, "text": "you all stink"}, fields{"t": 70, "account": a.Account.ID, "text": "calm down"}})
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
	f.report(a, fields{"name": "Bix", "reason": "away", "match": match}, 409)
	f.report(b, fields{"name": "Ada", "reason": "other", "match": match}, 201)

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
	// Someone else on an old copy of the page can't act on it again.
	expect(t, f.reportsAdmin(admin.JWT, "POST", "/api/rename", home, fields{"ID": b.Account.ID, "Reports": ban["Reports"], "Name": "Renamed"}), 409)
	if now, _ := f.s.getAccount(f.s.db, b.Account.ID); now.Name != "Bix" {
		t.Fatal("renamed from an old page")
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

func TestReportsKeepTheirMatch(t *testing.T) {
	f := setup(t, true)
	admin := f.as("1234", "Boss")
	a, b, c, d := f.as("1", "Ada"), f.as("2", "Bix"), f.as("3", "Cyd"), f.as("4", "Dex")
	tied := func(from, about sessionResult) string {
		for _, handled := range []int{0, 1} {
			for _, k := range f.cases(admin.JWT, handled) {
				for _, r := range k.Reports {
					if k.ID == about.Account.ID && r.Reporter == from.Account.Name {
						return r.Match
					}
				}
			}
		}
		t.Fatal("no report")
		return ""
	}
	// Two games in a row, both reported, the second before its result is in.
	first, second := matchID(), matchID()
	f.finish(first, a, b, nil)
	f.report(a, fields{"id": b.Account.ID, "reason": "chat", "match": first}, 201)
	f.time = f.time.Add(time.Minute)
	f.report(a, fields{"id": b.Account.ID, "reason": "away", "match": second}, 201)
	f.finish(second, a, b, nil)
	if r := f.cases(admin.JWT, 0)[0].Reports; r[0].Match != second || r[1].Match != first {
		t.Fatalf("each to its own match %+v", r)
	}
	// Much later in the same match, after a reconnect: still the same report.
	f.time = f.time.Add(time.Hour)
	f.report(a, fields{"id": b.Account.ID, "reason": "chat", "match": second}, 409)

	// From the friends list with no shared match, just before they play one.
	f.report(c, fields{"id": d.Account.ID, "reason": "name"}, 201)
	third := matchID()
	// A match the reporter isn't in, named before and after its result.
	f.report(a, fields{"id": d.Account.ID, "reason": "chat", "match": third}, 201)
	// Bix left, and someone else took the seat.
	f.report(c, fields{"id": b.Account.ID, "reason": "away", "match": third}, 201)
	f.finish(third, c, d, nil, fields{"account": b.Account.ID, "name": "Comet", "team": 0}, fields{"account": d.Account.ID, "name": "Comet", "team": 0})
	f.report(b, fields{"id": c.Account.ID, "reason": "chat", "match": third}, 201)
	f.report(a, fields{"id": c.Account.ID, "reason": "chat", "match": third}, 201)
	if tied(c, d) != "" || tied(a, d) != "" || tied(a, c) != "" {
		t.Fatal("tied to a match they weren't both in")
	}
	if tied(c, b) != third || tied(b, c) != third {
		t.Fatal("someone replaced was in the match")
	}
	for _, k := range f.cases(admin.JWT, 0) {
		if k.ID == b.Account.ID && (!k.Matches[0].Replaced || k.Matches[0].Voyager != "Comet" || !k.Reports[0].Ally) {
			t.Fatalf("replaced %+v", k.Matches[0])
		}
	}
	if n, _ := count(f.s.db, "SELECT COUNT(*) FROM match_players WHERE match_id=?", third); n != 2 {
		t.Fatal("a replaced player gets no match on their record")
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
	if _, e := f.s.db.Exec("UPDATE reports SET handled_at=?", f.time.Unix()); e != nil {
		t.Fatal(e)
	}
	f.time = f.time.Add((handledDays - 1) * 24 * time.Hour)
	if kept() != 1 {
		t.Fatal("chat dropped soon after the report was handled")
	}
	f.time = f.time.Add(48 * time.Hour)
	if kept() != 0 {
		t.Fatal("chat of a handled report is kept forever")
	}
	a = f.as("1", "Ada")
	for i := range reportsPerDay {
		p := f.as(fmt.Sprint(100+i), fmt.Sprintf("Pilot %d", i))
		f.report(a, fields{"id": p.Account.ID, "reason": "name"}, 201)
	}
	f.report(a, fields{"id": c.Account.ID, "reason": "name"}, 429)
}

func TestResultsChat(t *testing.T) {
	f := setup(t, true)
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	first := chatLine{Account: a.Account.ID, Text: "before"}
	last := chatLine{Account: b.Account.ID, Text: "after"}
	for _, before := range [][]any{nil, {first}} {
		id := f.playChat(a, b, before)
		post := func(instance string, lines []chatLine, code int) {
			t.Helper()
			clear(f.s.limits)
			expect(t, f.request("POST", "/v1/matches/chat", "", map[string]any{"match_id": id, "instance": instance, "chat": lines}), code)
		}
		post("other", []chatLine{last}, 404)
		post("beta", make([]chatLine, 601), 400)
		post("beta", []chatLine{last}, 200)
		var raw string
		var lines []chatLine
		if err := f.s.db.QueryRow("SELECT lines FROM match_chat WHERE match_id=?", id).Scan(&raw); err != nil || json.Unmarshal([]byte(raw), &lines) != nil || len(lines) != len(before)+1 || lines[len(before)] != last || len(before) > 0 && lines[0] != first {
			t.Fatal("wrong results transcript", raw, err)
		}
	}
}

func TestReportUsesFinishingSeat(t *testing.T) {
	f := setup(t, true)
	b := f.as("2", "Bix")
	id := matchID()
	blue := fields{"account": b.Account.ID, "name": "Vesper", "human": true, "kills": 1}
	red := fields{"account": b.Account.ID, "name": "Comet", "human": false, "left": true}
	expect(t, f.request("POST", "/v1/matches", "", fields{
		"match_id": id, "instance": "beta", "map": "prime", "finished_at": f.time.UTC().Format(time.RFC3339),
		"team_size": 5, "duration_seconds": 1800, "winner": 0, "protocol": 1,
		"teams": []any{fields{"team": 0, "players": []any{blue}}, fields{"team": 1, "players": []any{red}}},
	}), 201)
	m, err := f.s.matchFor(id, b.Account.ID)
	if err != nil || m.Left || m.Idle {
		t.Fatalf("active Blue finisher: %+v, %v", m, err)
	}
}
