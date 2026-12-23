package main

import (
	"context"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

func TestCrashReports(t *testing.T) {
	f := setup(t, true)
	const log = "ERROR: before\n   at: x (res://a.gd:1)\n       [0] early (res://a.gd:1)\nCrashHandlerException: Program crashed with signal 11\nGDScript backtrace (most recent call first):\n    [0] boom (res://b.gd:2)\n    [1] top (res://c.gd:3)"
	send := func(code int, change func(map[string]any)) {
		t.Helper()
		data := map[string]any{"channel": "main", "build": "0.17", "launcher": "1.1.1", "windows": "11", "graphics": "RTX 3060", "memory": "16 GB", "exit": "3 (stopped after an error)", "log": log, "note": ""}
		if change != nil {
			change(data)
		}
		expect(t, f.request("POST", "/v1/crashes", "", data), code)
	}
	send(201, nil)
	send(201, func(d map[string]any) { d["note"] = "<script>alert(1)</script>"; d["channel"] = "beta" })
	send(201, func(d map[string]any) { d["exit"], d["log"] = "1", "" })
	send(400, func(d map[string]any) { d["channel"] = "other" })
	send(400, func(d map[string]any) { d["log"] = strings.Repeat("x", 33<<10) })
	send(400, func(d map[string]any) { d["log"] = strings.Repeat("x", 100<<10) })
	groups, _, e := f.s.crashGroups()
	if e != nil || len(groups) != 2 || groups[0].Count != 2 || groups[0].Place != "boom (res://b.gd:2)" || groups[1].Place != "" || len(groups[0].Builds) != 2 {
		t.Fatalf("groups: %v %+v", e, groups)
	}

	// Only an administrator can read them.
	if w := f.request("GET", "/admin/crashes", "", nil); w.Code != 302 || strings.Contains(w.Body.String(), "boom") {
		t.Fatal("the page opened without sign-in")
	}
	session := adminCookie(t, f)
	page := func() *httptest.ResponseRecorder {
		r := httptest.NewRequest("GET", "/admin/crashes", nil)
		r.AddCookie(session)
		w := httptest.NewRecorder()
		f.h.ServeHTTP(w, r)
		return w
	}
	w := page()
	expect(t, w, 200)
	if b := w.Body.String(); !strings.Contains(b, "boom (res://b.gd:2)") || !strings.Contains(b, "&lt;script&gt;") || strings.Contains(b, "<script") {
		t.Fatal("page: ", b)
	}
	f.s.cfg.admins = nil
	expect(t, page(), 403)

	// The sender's address isn't kept, and old reports go.
	var stored string
	if e := f.s.db.QueryRow("SELECT group_concat(report||cause||place) FROM crashes").Scan(&stored); e != nil || strings.Contains(stored, "192.0.2") {
		t.Fatal("stored: ", e, stored)
	}
	f.time = f.time.Add((crashDays + 1) * 24 * time.Hour)
	if e := f.s.cleanup(context.Background(), f.time.Unix()); e != nil {
		t.Fatal(e)
	}
	if groups, _, _ := f.s.crashGroups(); len(groups) != 0 {
		t.Fatal("old reports were kept")
	}
}

func TestCrashSubmissionRetry(t *testing.T) {
	f := setup(t, true)
	data := map[string]any{"channel": "main", "submission_id": strings.Repeat("a", 22)}
	// Discard the first response, just as if the connection had dropped.
	f.request("POST", "/v1/crashes", "", data)
	expect(t, f.request("POST", "/v1/crashes", "", data), 201)
	data["submission_id"] = strings.Repeat("b", 22)
	expect(t, f.request("POST", "/v1/crashes", "", data), 201)
	delete(data, "submission_id")
	for range 2 {
		expect(t, f.request("POST", "/v1/crashes", "", data), 201)
	}
	var n int
	if err := f.s.db.QueryRow("SELECT COUNT(*) FROM crashes").Scan(&n); err != nil || n != 4 {
		t.Fatalf("got %d reports, want four: %v", n, err)
	}
	if _, err := f.s.db.Exec("DELETE FROM crashes"); err != nil {
		t.Fatal(err)
	}
	if err := f.s.db.QueryRow("SELECT COUNT(*) FROM crash_submissions").Scan(&n); err != nil || n != 0 {
		t.Fatalf("retained %d retry IDs: %v", n, err)
	}
}

func TestCrashReportLimits(t *testing.T) {
	f := setup(t, true)
	post := func() int {
		r := httptest.NewRequest("POST", "/v1/crashes", strings.NewReader(`{"channel":"main"}`))
		r.RemoteAddr = "198.51.100.1:5"
		w := httptest.NewRecorder()
		f.h.ServeHTTP(w, r)
		return w.Code
	}
	for range 5 {
		if post() != 201 {
			t.Fatal("refused too early")
		}
	}
	if post() != 429 {
		t.Fatal("no limit per address")
	}
	if _, e := f.s.db.Exec("UPDATE crashes SET id=id+? WHERE id=5", crashRows); e != nil {
		t.Fatal(e)
	}
	f.time = f.time.Add(time.Minute)
	post()
	var n int
	if f.s.db.QueryRow("SELECT COUNT(*) FROM crashes").Scan(&n); n != 2 {
		t.Fatalf("%d rows kept", n)
	}

	// A day's worth from one address, counting the refused ones.
	for f.s.allowCrash("198.51.100.1") {
	}
	f.time = f.time.Add(time.Minute)
	if f.s.crashes.count["198.51.100.1"] != crashDaily+1 || post() != 429 {
		t.Fatal("no daily limit")
	}
	if !f.s.allowCrash("2001:db8::1") || !f.s.allowCrash("2001:db8::2") || f.s.crashes.count["2001:db8::/64"] != 2 {
		t.Fatal("IPv6 homes are counted by address")
	}
	f.time = f.time.Add(24 * time.Hour)
	if post() != 201 {
		t.Fatal("refused the next day")
	}
}
