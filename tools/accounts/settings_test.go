package main

import (
	"encoding/json"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestSettings(t *testing.T) {
	f := setup(t, true)
	a := f.login()
	f.discordID.Store("5678")
	b := f.login()
	const main, dev = "/v1/me/settings?channel=main", "/v1/me/settings?channel=dev"
	read := func(w *httptest.ResponseRecorder, code int) savedSettings {
		t.Helper()
		expect(t, w, code)
		var v savedSettings
		if e := json.Unmarshal(w.Body.Bytes(), &v); e != nil {
			t.Fatal(e)
		}
		return v
	}
	save := func(path, token string, rev int, data any) *httptest.ResponseRecorder {
		return f.request("PUT", path, token, map[string]any{"rev": rev, "data": data})
	}
	if v := read(f.request("GET", main, a.JWT, nil), 200); v.Rev != 0 || string(v.Data) != "null" {
		t.Fatal("a new account has saved settings")
	}
	one, two := map[string]any{"audio/SFX": "f:0.5"}, map[string]any{"audio/SFX": "f:0.7"}
	if v := read(save(main, a.JWT, 0, one), 200); v.Rev != 1 {
		t.Fatal("first save")
	}
	// Another computer that never saw revision 1.
	if v := read(save(main, a.JWT, 0, two), 409); v.Rev != 1 || string(v.Data) != `{"audio/SFX":"f:0.5"}` {
		t.Fatal("a conflict must return the newer copy")
	}
	if v := read(save(main, a.JWT, 1, two), 200); v.Rev != 2 {
		t.Fatal("second save")
	}
	if v := read(f.request("GET", main, a.JWT, nil), 200); v.Rev != 2 || v.Updated != f.time.Unix() || string(v.Data) != `{"audio/SFX":"f:0.7"}` {
		t.Fatal("load after save")
	}
	if v := read(f.request("GET", dev, a.JWT, nil), 200); v.Rev != 0 {
		t.Fatal("DEV and main share a copy")
	}
	if v := read(f.request("GET", main, b.JWT, nil), 200); v.Rev != 0 {
		t.Fatal("accounts share a copy")
	}
	for _, path := range []string{"/v1/me/settings", "/v1/me/settings?channel=other"} {
		expect(t, f.request("GET", path, a.JWT, nil), 400)
		expect(t, save(path, a.JWT, 0, one), 400)
	}
	for _, bad := range []any{nil, "text", []int{1}, 5} {
		expect(t, save(main, a.JWT, 2, bad), 400)
	}
	expect(t, f.request("PUT", main, a.JWT, map[string]any{"data": one}), 400)
	expect(t, save(main, a.JWT, 2, map[string]string{"x": strings.Repeat("a", settingsLimit)}), 413)
	expect(t, save(main, a.JWT, 2, map[string]string{"x": strings.Repeat("a", settingsLimit-100)}), 200)
	expect(t, f.request("GET", main, "", nil), 401)
	expect(t, save(main, "", 0, one), 401)
	if _, e := f.s.db.Exec("UPDATE accounts SET banned_until=-1 WHERE id=?", a.Account.ID); e != nil {
		t.Fatal(e)
	}
	expect(t, f.request("GET", main, a.JWT, nil), 403)
	expect(t, save(main, a.JWT, 3, one), 403)
}
