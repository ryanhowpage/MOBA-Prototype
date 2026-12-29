package main

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"strings"
	"testing"
	"time"
)

type messagesReply struct {
	Messages []message
	Unread   map[string]int
	Last     int64
	More     bool
	CanRead  bool `json:"can_read"`
	message
}

func (f *fixture) messages(p sessionResult, path string, data any, code int) messagesReply {
	f.t.Helper()
	clear(f.s.limits)
	w := f.request("POST", "/v1/messages"+path+"?channel=dev", p.JWT, data)
	expect(f.t, w, code)
	var out messagesReply
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		f.t.Fatal(e)
	}
	return out
}

// write sends a message, waiting out the spam limit first.
func (f *fixture) write(from, to sessionResult, text string) int64 {
	f.t.Helper()
	f.time = f.time.Add(messageGap)
	return f.messages(from, "/send", fields{"id": to.Account.ID, "text": text}, 200).ID
}

func (f *fixture) news(p sessionResult, after int64) messagesReply {
	f.t.Helper()
	return f.messages(p, "", fields{"after": after}, 200)
}

func (f *fixture) friends(a, b sessionResult) {
	f.t.Helper()
	clear(f.s.limits)
	f.act(a, "request", id(b), 200)
	f.act(b, "accept", id(a), 200)
}

func texts(list []message) string {
	out := []string{}
	for _, m := range list {
		out = append(out, m.Text)
	}
	return strings.Join(out, "|")
}

func TestMessages(t *testing.T) {
	f := setup(t, true)
	a, b, c := f.as("1", "Ada"), f.as("2", "Bix"), f.as("3", "Cyd")
	f.messages(a, "/send", fields{"id": b.Account.ID, "text": "hi"}, 403)
	f.messages(a, "/list", id(b), 403)
	expect(t, f.request("POST", "/v1/messages?channel=dev", "", fields{}), 401)
	f.friends(a, b)
	f.friends(b, c)

	start := f.news(b, -1)
	if len(start.Unread) != 0 {
		t.Fatal("nothing waits yet", start)
	}
	if f.messages(b, "/list", id(a), 200).CanRead {
		t.Fatal("a friend whose game never asked for messages can't read them yet")
	}
	f.news(a, -1)
	if !f.messages(b, "/list", id(a), 200).CanRead {
		t.Fatal("now it did")
	}
	first := f.write(a, b, "  one\n\u202etwo\t three ")
	f.write(c, b, "from Cyd")
	last := f.write(a, b, "second")
	got := f.news(b, start.Last)
	if texts(got.Messages) != "one two three|from Cyd|second" || got.Messages[0].From != a.Account.ID || got.Last != last {
		t.Fatal(got)
	}
	if len(f.news(b, got.Last).Messages) != 0 || len(f.news(a, 0).Messages) != 0 {
		t.Fatal("only new messages, and only the friend's")
	}
	if u := f.news(b, -1).Unread; u[a.Account.ID] != 2 || u[c.Account.ID] != 1 {
		t.Fatal("unread", u)
	}
	f.messages(b, "/seen", fields{"id": a.Account.ID, "seen": first}, 200)
	if u := f.news(b, -1).Unread; u[a.Account.ID] != 1 {
		t.Fatal("one was read", u)
	}
	f.messages(b, "/seen", fields{"id": a.Account.ID, "seen": 1 << 40}, 200)
	f.messages(b, "/seen", fields{"id": a.Account.ID, "seen": first}, 200)
	f.write(a, b, "third")
	if u := f.news(b, -1).Unread; u[a.Account.ID] != 1 {
		t.Fatal("reading never reaches past what was written, or back", u)
	}
	f.write(b, a, "answer")
	for _, p := range [][2]sessionResult{{a, b}, {b, a}} {
		if l := f.messages(p[0], "/list", id(p[1]), 200); texts(l.Messages) != "one two three|second|third|answer" || l.More {
			t.Fatal(l)
		}
	}

	// Nothing readable on the disk.
	var raw []byte
	if e := f.s.db.QueryRow("SELECT text FROM messages WHERE id=?", last).Scan(&raw); e != nil || bytes.Contains(raw, []byte("second")) {
		t.Fatal("stored in the open", e)
	}
	// One that can't be opened doesn't hold up the rest.
	if _, e := f.s.db.Exec("UPDATE messages SET text='broken' WHERE id=?", last); e != nil {
		t.Fatal(e)
	}
	if l := f.messages(a, "/list", id(b), 200); texts(l.Messages) != "one two three|third|answer" {
		t.Fatal(l)
	}
}

func TestMessageLimits(t *testing.T) {
	f := setup(t, true)
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	f.friends(a, b)
	send := func(text string, code int) {
		t.Helper()
		f.messages(a, "/send", fields{"id": b.Account.ID, "text": text}, code)
	}
	send(" \n ", 400)
	send(strings.Repeat("é", maxMessage+1), 400)
	send(strings.Repeat("é", maxMessage), 200)
	for range messageBurst - 1 {
		send("x", 200)
	}
	send("x", 429)
	f.time = f.time.Add(messageGap)
	send("x", 200)
	send("x", 429)
	if _, e := f.s.db.Exec("WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<?) INSERT INTO messages(from_id,to_id,at,text) SELECT ?,?,?,'' FROM n", messagesPerDay, a.Account.ID, b.Account.ID, f.time.Unix()); e != nil {
		t.Fatal(e)
	}
	f.time = f.time.Add(time.Minute)
	send("x", 429)
	f.time = f.time.Add(25 * time.Hour)
	a = f.as("1", "Ada")
	send("x", 200)
}

func TestMessagePages(t *testing.T) {
	f := setup(t, true)
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	f.friends(a, b)
	for i := range messagePage + 5 {
		if i%2 == 0 {
			f.write(a, b, fmt.Sprint(i))
		} else {
			f.write(b, a, fmt.Sprint(i))
		}
	}
	page := f.messages(a, "/list", id(b), 200)
	if len(page.Messages) != messagePage || !page.More || page.Messages[0].Text != "5" {
		t.Fatal(page)
	}
	page = f.messages(a, "/list", fields{"id": b.Account.ID, "before": page.Messages[0].ID}, 200)
	if texts(page.Messages) != "0|1|2|3|4" || page.More {
		t.Fatal(page)
	}
}

func TestChatEnds(t *testing.T) {
	for _, how := range []string{"remove", "block"} {
		f := setup(t, true)
		a, b := f.as("1", "Ada"), f.as("2", "Bix")
		f.friends(a, b)
		f.write(a, b, "insult")
		clear(f.s.limits)
		f.act(a, how, id(b), 200)
		f.messages(a, "/send", fields{"id": b.Account.ID, "text": "x"}, 403)
		f.messages(b, "/send", fields{"id": a.Account.ID, "text": "x"}, 403)
		if n := f.news(b, 0); len(n.Messages) != 0 || len(f.news(b, -1).Unread) != 0 {
			t.Fatal("it is out of sight", n)
		}
		// It can still be reported, so removing someone doesn't hide it.
		f.report(b, fields{"id": a.Account.ID, "reason": "chat", "messages": true}, 201)
		if n, e := count(f.s.db, "SELECT COUNT(*) FROM report_messages"); e != nil || n != 1 {
			t.Fatal(n, e)
		}
		if how == "block" {
			f.act(a, "unblock", id(b), 200)
		}
		f.friends(a, b)
		f.write(b, a, "fresh start")
		for _, p := range [][2]sessionResult{{a, b}, {b, a}} {
			if l := f.messages(p[0], "/list", id(p[1]), 200); texts(l.Messages) != "fresh start" {
				t.Fatal(l)
			}
		}
	}
}

func TestReportedMessages(t *testing.T) {
	f := setup(t, true)
	admin := f.login()
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	f.friends(a, b)
	f.playChat(a, b, nil)
	for i := range reportMessages + 3 {
		f.write(b, a, fmt.Sprint(i))
	}
	f.write(a, b, "stop")
	f.report(a, fields{"id": b.Account.ID, "reason": "chat"}, 201)
	f.report(a, fields{"id": b.Account.ID, "reason": "chat", "messages": true}, 201)
	cases := f.cases(admin.JWT, 0)
	if len(cases) != 1 || len(cases[0].Reports) != 2 {
		t.Fatal(cases)
	}
	var with, without reportRow
	for _, r := range cases[0].Reports {
		if len(r.Messages) > 0 {
			with = r
		} else {
			without = r
		}
	}
	if without.Match == "" || without.Messages == nil || with.Match != "" {
		t.Fatal("only the report about the chat carries it", with, without)
	}
	m := with.Messages
	if len(m) != reportMessages || !m[0].Target || m[0].Text != "4" || m[len(m)-1].Target || m[len(m)-1].Text != "stop" {
		t.Fatal(m)
	}

	left := func(table string) int {
		t.Helper()
		if e := f.s.dropOldMessages(context.Background()); e != nil {
			t.Fatal(e)
		}
		n, e := count(f.s.db, "SELECT COUNT(*) FROM "+table)
		if e != nil {
			t.Fatal(e)
		}
		return n
	}
	f.time = f.time.Add((messageDays - 1) * 24 * time.Hour)
	if left("messages") != reportMessages+4 {
		t.Fatal("kept for 30 days")
	}
	f.time = f.time.Add(2 * 24 * time.Hour)
	if left("messages") != 0 || left("report_messages") != 1 {
		t.Fatal("then gone, except in an open report")
	}
	if _, e := f.s.db.Exec("UPDATE reports SET handled_at=?", f.time.Unix()); e != nil {
		t.Fatal(e)
	}
	f.time = f.time.Add((handledDays - 1) * 24 * time.Hour)
	if left("report_messages") != 1 {
		t.Fatal("kept a while after it was handled")
	}
	f.time = f.time.Add(2 * 24 * time.Hour)
	if left("report_messages") != 0 || left("reports") != 2 {
		t.Fatal("then gone, but not the report")
	}
}

// A report from the friends list a moment ago doesn't keep the messages out of
// the next one.
func TestMessagesAfterAnotherReport(t *testing.T) {
	f := setup(t, true)
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	f.friends(a, b)
	f.write(b, a, "nasty")
	f.report(a, fields{"id": b.Account.ID, "reason": "cheating"}, 201)
	with := fields{"id": b.Account.ID, "reason": "chat", "messages": true}
	f.report(a, with, 201)
	f.report(a, with, 409)
	f.report(a, fields{"id": b.Account.ID, "reason": "cheating"}, 409)
	if n, e := count(f.s.db, "SELECT COUNT(*) FROM report_messages"); e != nil || n != 1 {
		t.Fatal(n, e)
	}
}

func TestMessageSkippedPage(t *testing.T) {
	f := setup(t, true)
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	f.friends(a, b)
	first := f.write(a, b, "first")
	var last int64
	for range messagePage {
		last = f.write(a, b, "middle")
	}
	if _, e := f.s.db.Exec("UPDATE messages SET text=x'00' WHERE id>?", first); e != nil {
		t.Fatal(e)
	}
	f.write(a, b, "last")
	if n := f.news(b, first); n.Last != last || len(n.Messages) != 0 {
		t.Fatal(n)
	}
	if n := f.news(b, last); texts(n.Messages) != "last" {
		t.Fatal(n)
	}
	page := f.messages(b, "/list", id(a), 200)
	if !page.More || texts(page.Messages) != "last" {
		t.Fatal(page)
	}
	if texts(f.messages(b, "/list", fields{"id": a.Account.ID, "before": page.Messages[0].ID}, 200).Messages) != "first" {
		t.Fatal(page)
	}
}

func TestMessageReportWithoutChat(t *testing.T) {
	f := setup(t, true)
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	with := fields{"id": b.Account.ID, "reason": "chat", "messages": true}
	f.report(a, with, 201)
	f.report(a, with, 409)
	f.friends(a, b)
	f.write(b, a, "hello")
	f.report(a, with, 201)
	f.report(a, with, 409)
}
