package main

import (
	"context"
	"database/sql"
	"fmt"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
	"time"
)

func TestAdminBrowser(t *testing.T) {
	f := setup(t, true)
	start := func() (*http.Cookie, string) {
		w := f.request("GET", "/auth/discord/start?mode=web", "", nil)
		expect(t, w, 302)
		u, _ := url.Parse(w.Header().Get("Location"))
		cookies := w.Result().Cookies()
		if len(cookies) != 1 || !cookies[0].Secure || !cookies[0].HttpOnly {
			t.Fatal("browser binding cookie")
		}
		return cookies[0], u.Query().Get("state")
	}
	callback := func(n string, c *http.Cookie) *httptest.ResponseRecorder {
		r := httptest.NewRequest("GET", "/auth/discord/callback?code="+randomToken(16)+"&state="+n, nil)
		if c != nil {
			r.AddCookie(c)
		}
		w := httptest.NewRecorder()
		f.h.ServeHTTP(w, r)
		return w
	}
	_, n := start()
	expect(t, callback(n, nil), 400)
	c, n := start()
	w := callback(n, c)
	expect(t, w, 302)
	var session *http.Cookie
	for _, cookie := range w.Result().Cookies() {
		if cookie.Name == "ra_session" {
			session = cookie
		}
	}
	if session == nil || !session.HttpOnly || !session.Secure || session.SameSite != http.SameSiteLaxMode {
		t.Fatal("admin cookie")
	}
	a, e := f.s.identity(f.s.db, session.Value)
	if e != nil || !a.admin {
		t.Fatal("admin identity")
	}
	post := func(origin string) *httptest.ResponseRecorder {
		v := url.Values{"id": {a.ID}, "name": {"Admin Pilot"}}
		r := httptest.NewRequest("POST", "/admin/api/rename", strings.NewReader(v.Encode()))
		r.AddCookie(session)
		r.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		r.Header.Set("Origin", origin)
		w := httptest.NewRecorder()
		f.h.ServeHTTP(w, r)
		return w
	}
	delete(f.s.cfg.admins, a.did)
	expect(t, post(f.s.cfg.publicURL), 403)
	c, n = start()
	expect(t, callback(n, c), 403)
	current, err := f.s.getAccount(f.s.db, a.ID)
	if err != nil || current.admin {
		t.Fatal("revocation was not persisted")
	}
	f.s.cfg.admins[a.did] = true
	expect(t, post("https://elsewhere.invalid"), 403)
	origin := f.s.cfg.publicURL
	for _, path := range []string{"/admin", "/admin/servers", "/auth/discord/start"} {
		r := httptest.NewRequest("GET", path, nil)
		r.AddCookie(session)
		page := httptest.NewRecorder()
		f.h.ServeHTTP(page, r)
		policy := page.Header().Get("Referrer-Policy")
		if path == "/auth/discord/start" {
			if policy != "no-referrer" {
				t.Error("non-admin policy", policy)
			}
			continue
		}
		if policy != "same-origin" {
			t.Error(path, policy)
			origin = "null"
		}
	}
	// A no-referrer form POST uses an opaque origin.
	expect(t, post("null"), 403)
	expect(t, post(origin), 303)
	a, e = f.s.getAccount(f.s.db, a.ID)
	if e != nil || a.Name != "Admin Pilot" {
		t.Fatal("admin rename")
	}
	r := httptest.NewRequest("GET", "/admin", nil)
	r.AddCookie(session)
	w = httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	if w.Code != 302 || w.Header().Get("Location") != "/auth/discord/start?mode=web" {
		t.Fatal("stale name cookie did not return to login")
	}
	cookies := w.Result().Cookies()
	if len(cookies) != 1 || cookies[0].Name != "ra_session" || cookies[0].MaxAge >= 0 {
		t.Fatal("stale admin cookie was not expired")
	}
	if e = f.s.act(context.Background(), "cli", "signout", actionArgs{ID: a.ID}); e != nil {
		t.Fatal(e)
	}
	expect(t, post(f.s.cfg.publicURL), 401)
}
func TestExpiredRowsAndLogout(t *testing.T) {
	f := setup(t, true)
	a := f.login()
	w := f.request("POST", "/v1/logout", "", map[string]string{"refresh_token": a.Refresh})
	expect(t, w, 204)
	expect(t, f.request("POST", "/v1/session", "", map[string]string{"refresh_token": a.Refresh}), 401)
	f.time = f.time.Add(91 * 24 * time.Hour)
	if e := f.s.cleanup(context.Background(), f.time.Unix()); e != nil {
		t.Fatal(e)
	}
	var count int
	read := func(q string) int {
		t.Helper()
		if e := f.s.db.QueryRow(q).Scan(&count); e != nil {
			t.Fatal(e)
		}
		return count
	}
	if read("SELECT count(*) FROM handoffs") != 0 || read("SELECT count(*) FROM refresh_tokens") != 1 {
		t.Fatal("cleanup retention")
	}
	f.time = f.time.Add(7 * 24 * time.Hour)
	if e := f.s.cleanup(context.Background(), f.time.Unix()); e != nil {
		t.Fatal(e)
	}
	if read("SELECT count(*) FROM refresh_tokens") != 0 {
		t.Fatal("expired refresh retention")
	}
	if e := f.s.transact(context.Background(), func(tx *sql.Tx) error {
		_, e := tx.Exec("INSERT INTO pending_auth(nonce,expires_at) VALUES(?,?)", randomToken(24), f.time.Unix()-1)
		return e
	}); e != nil {
		t.Fatal(e)
	}
	if e := f.s.cleanup(context.Background(), f.time.Unix()); e != nil {
		t.Fatal(e)
	}
	if read("SELECT count(*) FROM pending_auth") != 0 {
		t.Fatal("expired nonce retained")
	}
}

func TestAdminPagesSignIn(t *testing.T) {
	f := setup(t, true)
	player := f.as("2", "Bix")
	for _, path := range []string{"/admin", "/admin/cup", "/admin/reports", "/admin/crashes"} {
		for cookie, want := range map[string]int{"": 302, "stale": 302, player.JWT: 403} {
			r := httptest.NewRequest("GET", path, nil)
			f.ip++
			r.RemoteAddr = fmt.Sprintf("192.0.2.%d:1234", f.ip)
			if cookie != "" {
				r.AddCookie(&http.Cookie{Name: "ra_session", Value: cookie})
			}
			w := httptest.NewRecorder()
			f.h.ServeHTTP(w, r)
			if w.Code != want || want == 302 && w.Header().Get("Location") != "/auth/discord/start?mode=web" {
				t.Fatal(path, want, w.Code)
			}
		}
	}
}
