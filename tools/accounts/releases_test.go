package main

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"slices"
	"testing"
	"time"
)

type shownReply struct {
	Skins  struct{ All, Later, Owned []string }
	Styles map[string]styleReply
}

func (f *fixture) shown(channel, token string) shownReply {
	f.t.Helper()
	w := f.request("GET", "/v1/me/progress?channel="+channel, token, nil)
	expect(f.t, w, 200)
	var out shownReply
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		f.t.Fatal(e)
	}
	return out
}

func (f *fixture) release(token, origin, channel, state string, at int64, skins ...string) int {
	f.t.Helper()
	clear(f.s.limits)
	b, _ := json.Marshal(map[string]any{"skins": skins, "state": state, "at": at})
	r := httptest.NewRequest("POST", "/admin/releases/api/set?channel="+channel, bytes.NewReader(b))
	r.AddCookie(&http.Cookie{Name: "ra_session", Value: token})
	r.Header.Set("Origin", origin)
	w := httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	return w.Code
}

func TestSkinReleases(t *testing.T) {
	f := setup(t, true)
	admin := f.login()
	f.store()
	a := f.player()
	site := f.s.cfg.publicURL
	const flagship = "corona_sun_king"
	is := func(channel, id string, all, later bool) {
		t.Helper()
		x := f.shown(channel, a.JWT)
		if slices.Contains(x.Skins.All, id) != all || slices.Contains(x.Skins.Later, id) != later {
			t.Fatal(channel, id, "shown or later is wrong")
		}
	}
	// Until someone says otherwise: all on DEV, no paid skins on LIVE.
	is("dev", oneSkin, true, false)
	is("main", oneSkin, false, false)
	is("main", "vesper_plain", true, false)
	is("main", "glass_first_light", true, false)
	if slices.Contains(f.shown("main", a.JWT).Styles["banner"].All, flagship) {
		t.Fatal("the banner gives a hidden skin away")
	}
	// Only an administrator on the page can change it.
	if f.release(a.JWT, site, "main", "on", 0, oneSkin) != 403 || f.release(admin.JWT, "https://elsewhere.example", "main", "on", 0, oneSkin) != 403 || f.release("", site, "main", "on", 0, oneSkin) != 401 {
		t.Fatal("someone else changed a release")
	}
	now := f.time.Unix()
	for _, c := range []struct {
		channel, state, skin string
		at                   int64
		code                 int
	}{{"other", "on", oneSkin, 0, 400}, {"main", "maybe", oneSkin, 0, 400}, {"main", "off", oneSkin, now, 400}, {"main", "on", oneSkin, now + 60, 400}, {"main", "off", oneSkin, now + 9e8, 400}, {"main", "on", "nothing", 0, 404}, {"main", "off", "glass_first_light", 0, 404}} {
		if got := f.release(admin.JWT, site, c.channel, c.state, c.at, c.skin); got != c.code {
			t.Fatal(c, got)
		}
	}
	if f.release(admin.JWT, site, "main", "soon", now+3600, oneSkin, flagship) != 200 {
		t.Fatal("a release was refused")
	}
	is("main", oneSkin, true, true)
	is("dev", oneSkin, true, false)
	if !slices.Contains(f.shown("main", a.JWT).Styles["banner"].All, flagship) {
		t.Fatal("a shown skin has no banner")
	}
	// It goes on by itself on its day.
	f.time = f.time.Add(time.Hour)
	is("main", oneSkin, true, false)

	// What is off can't be bought, for money or Credits, and owners keep it.
	if f.release(admin.JWT, site, "dev", "off", 0, oneSkin, "vesper_plain") != 200 {
		t.Fatal("a release was refused")
	}
	is("dev", oneSkin, false, false)
	f.buy(a.JWT, 404)
	if _, e := f.s.db.Exec("INSERT INTO progress(account_id,channel,credits) VALUES(?,'dev',5000)", a.Account.ID); e != nil {
		t.Fatal(e)
	}
	credits := map[string]string{"skin": "vesper_plain"}
	expect(t, f.request("POST", "/v1/me/buy-skin?channel=dev", a.JWT, credits), 404)
	if f.release(admin.JWT, site, "dev", "soon", 0, oneSkin, "vesper_plain") != 200 {
		t.Fatal("a release was refused")
	}
	f.buy(a.JWT, 404)
	expect(t, f.request("POST", "/v1/me/buy-skin?channel=dev", a.JWT, credits), 404)
	if f.release(admin.JWT, site, "dev", "on", 0, oneSkin, "vesper_plain") != 200 {
		t.Fatal("a release was refused")
	}
	f.buy(a.JWT, 200)
	expect(t, f.request("POST", "/v1/me/buy-skin?channel=dev", a.JWT, credits), 200)
	if f.release(admin.JWT, site, "dev", "off", 0, "vesper_plain") != 200 {
		t.Fatal("a release was refused")
	}
	is("dev", "vesper_plain", true, false)
	if !slices.Contains(f.shown("dev", a.JWT).Skins.Owned, "vesper_plain") {
		t.Fatal("switching a skin off took it from its owner")
	}
}

func TestReleasePlan(t *testing.T) {
	f := setup(t, true)
	seen := map[string]bool{}
	for _, d := range f.s.releasePlan.Drops {
		if _, e := time.Parse(time.DateOnly, d.Date); e != nil || d.Title == "" {
			t.Fatal("drop", d.Title, e)
		}
		for _, id := range d.Skins {
			k, ok := f.s.prog.skin(id)
			if !ok || seen[id] || k.Tier == 0 || f.s.releasePlan.Names[id] == "" {
				t.Fatal("skin in the plan", id)
			}
			seen[id] = true
		}
	}
}

// Switching a skin off while someone pays for it must not cost them the skin.
func TestReleaseOffWhilePaying(t *testing.T) {
	f := setup(t, true)
	admin := f.login()
	p := f.store()
	a := f.player()
	got := f.buy(a.JWT, 200)
	if f.release(admin.JWT, f.s.cfg.publicURL, "dev", "off", 0, oneSkin) != 200 {
		t.Fatal("a release was refused")
	}
	f.buy(a.JWT, 404)
	p.set("ORDER1", "APPROVED", "")
	f.page("/pay/done?token=ORDER1&PayerID=X", 200, "Thank You!")
	f.has(a.JWT, true)
	f.bought(a.JWT, got.ID, "paid")
	if !slices.Contains(f.shown("dev", a.JWT).Skins.All, oneSkin) {
		t.Fatal("the buyer doesn't see the skin")
	}
}
