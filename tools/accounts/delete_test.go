package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
	"time"
)

// nowhere checks that nothing in the whole database still holds the id.
func (f *fixture) nowhere(id string) {
	f.t.Helper()
	tables := []string{}
	if e := rowsOf(f.s.db, func(r *sql.Rows) error {
		var name string
		e := r.Scan(&name)
		tables = append(tables, name)
		return e
	}, "SELECT name FROM sqlite_master WHERE type='table'"); e != nil {
		f.t.Fatal(e)
	}
	for _, table := range tables {
		columns := []string{}
		if e := rowsOf(f.s.db, func(r *sql.Rows) error {
			var name string
			e := r.Scan(&name)
			columns = append(columns, name)
			return e
		}, "SELECT name FROM pragma_table_info(?)", table); e != nil {
			f.t.Fatal(e)
		}
		for _, column := range columns {
			n, e := count(f.s.db, `SELECT COUNT(*) FROM "`+table+`" WHERE instr("`+column+`",?)>0`, id)
			if e != nil || n != 0 {
				f.t.Fatal("left behind in", table, column, n, e)
			}
		}
	}
}

// Every table that names an account loses its rows, and what the others keep
// no longer says who it was.
func TestDeleteAccount(t *testing.T) {
	f := setup(t, true)
	admin := f.login()
	f.discordID.Store("2001")
	a := f.login()
	f.discordID.Store("2002")
	b := f.login()
	chat := []any{map[string]any{"t": 5, "all": true, "account": a.Account.ID, "text": "mine"}, map[string]any{"t": 6, "all": true, "account": b.Account.ID, "text": "theirs"}}
	match := f.playChat(a, b, chat)
	f.report(b, fields{"id": a.Account.ID, "reason": "chat", "match": match}, 201)
	f.act(a, "request", fields{"id": b.Account.ID}, 200)
	f.act(b, "accept", fields{"id": a.Account.ID}, 200)
	f.write(a, b, "from the one who leaves")
	f.write(b, a, "to the one who leaves")
	f.messages(a, "/list", id(b), 200)
	f.time = f.time.Add(time.Hour)
	f.report(b, fields{"id": a.Account.ID, "reason": "chat", "messages": true}, 201)
	if n, e := count(f.s.db, "SELECT COUNT(*) FROM report_messages"); e != nil || n != 1 {
		t.Fatal("the report keeps the messages", n, e)
	}

	post := func(id, confirm string) int {
		clear(f.s.limits)
		v := url.Values{"id": {id}, "confirm": {confirm}}
		r := httptest.NewRequest("POST", "/admin/api/delete", strings.NewReader(v.Encode()))
		r.AddCookie(&http.Cookie{Name: "ra_session", Value: admin.JWT})
		r.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		r.Header.Set("Origin", f.s.cfg.publicURL)
		w := httptest.NewRecorder()
		f.h.ServeHTTP(w, r)
		return w.Code
	}
	stored := func(id string) (n int) {
		if e := f.s.db.QueryRow("SELECT COUNT(*) FROM accounts WHERE id=?", id).Scan(&n); e != nil {
			t.Fatal(e)
		}
		return
	}
	if post(a.Account.ID, "someone else") != 400 || stored(a.Account.ID) != 1 {
		t.Fatal("the name has to match")
	}
	f.sync(a, fields{"status": "match", "server": "127.0.0.1:7777"})
	if post(a.Account.ID, a.Account.Name) != 409 {
		t.Fatal("not while they are on a server")
	}
	f.sync(a, inMenu)
	if e := f.s.act(context.Background(), "cli", "ban", actionArgs{ID: a.Account.ID, Reason: "x", Duration: "7d"}); e != nil {
		t.Fatal(e)
	}
	if post(a.Account.ID, a.Account.Name) != 409 {
		t.Fatal("a banned account stays until the ban ends")
	}
	if e := f.s.act(context.Background(), "cli", "unban", actionArgs{ID: a.Account.ID}); e != nil {
		t.Fatal(e)
	}
	key := rankedKey("dev", a.Account.ID)
	f.s.ranked.parties[key] = &queueParty{members: []string{a.Account.ID, b.Account.ID}}
	if post(a.Account.ID, a.Account.Name) != 409 {
		t.Fatal("not while they are in a party")
	}
	delete(f.s.ranked.parties, key)
	if _, e := f.s.db.Exec("INSERT INTO reports(at,reporter_id,target_id,target_name,channel,reason,note,handled_by) VALUES(1,?,?,'x','dev','chat','',?)", b.Account.ID, admin.Account.ID, a.Account.ID); e != nil {
		t.Fatal(e)
	}
	if code := post(a.Account.ID, a.Account.Name); code != 303 {
		t.Fatal("deleting", code)
	}

	f.nowhere(a.Account.ID)
	var lines string
	if e := f.s.db.QueryRow("SELECT lines FROM match_chat WHERE match_id=?", match).Scan(&lines); e != nil || !strings.Contains(lines, "theirs") || strings.Contains(lines, "mine") {
		t.Fatal("chat", lines, e)
	}
	var result string
	if e := f.s.db.QueryRow("SELECT result_json FROM matches WHERE id=?", match).Scan(&result); e != nil || strings.Count(result, `"deleted":true`) != 1 || !strings.Contains(result, b.Account.ID) {
		t.Fatal("result", result, e)
	}
	expect(t, f.request("GET", "/v1/me", a.JWT, nil), 401)
	details := func(match string) {
		t.Helper()
		w := f.request("GET", "/v1/me/matches/"+match, b.JWT, nil)
		expect(t, w, 200)
		var d struct {
			Teams []struct{ Players []map[string]any }
		}
		if e := json.Unmarshal(w.Body.Bytes(), &d); e != nil {
			t.Fatal(e)
		}
		if p := d.Teams[0].Players[0]; p["player"] != "Deleted Player" || p["name"] != "Vesper" || p["bot"] != false {
			t.Fatal("their row", p)
		}
		if p := d.Teams[1].Players[0]; p["player"] != b.Account.Name || p["you"] != true {
			t.Fatal("the other row", p)
		}
	}
	details(match)
	// They left a match that ends after the account is gone.
	late := f.playChat(a, b, chat)
	f.nowhere(a.Account.ID)
	details(late)
	if e := f.s.db.QueryRow("SELECT lines FROM match_chat WHERE match_id=?", late).Scan(&lines); e != nil || !strings.Contains(lines, "theirs") || strings.Contains(lines, "mine") {
		t.Fatal("late chat", lines, e)
	}
	// The row of someone who had left early, with a card.
	raw, e := forgetInResult([]byte(`{"n":12345678901234567,"ranked":{"away":{"x":40,"y":2}},"teams":[{"players":[{"account":"x","name":"Vesper","human":false,"card":["creator","note",3]},{"account":"y","card":["k"]}]}]}`), "x")
	if e != nil || string(raw) != `{"n":12345678901234567,"ranked":{"away":{"y":2}},"teams":[{"players":[{"account":"","deleted":true,"human":false,"name":"Vesper"},{"account":"y","card":["k"]}]}]}` {
		t.Fatal(string(raw), e)
	}
	if len(f.sync(b, fields{"status": "menu"}).Friends) != 0 {
		t.Fatal("the friend is gone from the list")
	}
	if post(admin.Account.ID, admin.Account.Name) == 303 && f.s.cfg.creator != "" {
		t.Fatal("the Creator stays")
	}
	f.discordID.Store("2001")
	if again := f.login(); again.Account.ID == a.Account.ID {
		t.Fatal("signing in again makes a new account")
	}
}
