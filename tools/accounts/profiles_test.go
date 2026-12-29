package main

import (
	"encoding/json"
	"strings"
	"testing"
)

type profileView struct {
	ID, Name, Title, Banner, Who string
	Level                        int
	Friend, Private              bool
	Badge                        badge
	Badges                       []badge
	Mastery                      map[string]int
	Played                       []playedVoyager
	Matches                      []map[string]any
}

func (f *fixture) profile(p sessionResult, query string, code int) (profileView, string) {
	f.t.Helper()
	w := f.request("GET", "/v1/profile?channel=dev"+query, p.JWT, nil)
	expect(f.t, w, code)
	var out profileView
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		f.t.Fatal(e)
	}
	return out, w.Body.String()
}

func TestProfile(t *testing.T) {
	f := setup(t, true)
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	for i := range 9 {
		f.play("beta", a.Account.ID, 0, 30, func(me, other map[string]any) {
			me["replay"] = "secret"
			if i < 3 {
				me["name"], me["champion"] = "Keel", "res://data/keel.tres"
			}
		})
	}
	f.play("main", a.Account.ID, 0, 30, func(me, other map[string]any) { me["name"] = "Rime" })
	clear(f.s.limits)

	p, raw := f.profile(b, "&id="+a.Account.ID, 200)
	if p.Name != "Ada" || p.Private || p.Friend || p.Who != "" || p.Level < 1 {
		t.Fatal(raw)
	}
	if len(p.Played) != 2 || p.Played[0] != (playedVoyager{"Vesper", 6}) || p.Played[1] != (playedVoyager{"Keel", 3}) {
		t.Fatal("most played", p.Played)
	}
	if len(p.Matches) != profileMatches || p.Matches[0]["kills"] != 1.0 || p.Matches[0]["champion"] == nil {
		t.Fatal("matches", p.Matches)
	}
	for _, secret := range []string{"match_id", "replay", "protocol", "credits", "keys", "discord"} {
		if strings.Contains(raw, `"`+secret) {
			t.Fatal("a profile shows", secret)
		}
	}
	if byName, _ := f.profile(b, "&name=aDa", 200); byName.ID != a.Account.ID {
		t.Fatal("not found by name")
	}
	if own, _ := f.profile(a, "", 200); own.ID != a.Account.ID || own.Who != "everyone" {
		t.Fatal("own", own)
	}
	f.profile(b, "&id=nobody", 404)
	expect(t, f.request("GET", "/v1/profile?channel=dev&id="+a.Account.ID, "", nil), 401)
	expect(t, f.request("GET", "/v1/profile?id="+a.Account.ID, b.JWT, nil), 400)
}

func TestProfilePrivacy(t *testing.T) {
	f := setup(t, true)
	a, b := f.as("1", "Ada"), f.as("2", "Bix")
	f.play("beta", a.Account.ID, 0, 30, nil)
	clear(f.s.limits)
	who := func(choice string, code int) {
		t.Helper()
		expect(t, f.request("POST", "/v1/me/profile", a.JWT, fields{"who": choice}), code)
	}
	private := func(want bool, when string) {
		t.Helper()
		p, raw := f.profile(b, "&id="+a.Account.ID, 200)
		if p.Private != want || p.Name != "Ada" || p.Level < 1 || strings.Contains(raw, `"matches"`) == want || strings.Contains(raw, `"played"`) == want || strings.Contains(raw, `"badges"`) == want || strings.Contains(raw, `"mastery"`) == want {
			t.Fatal(when, raw)
		}
	}
	private(false, "everyone at first")
	live := f.request("GET", "/v1/profile?channel=main&id="+a.Account.ID, b.JWT, nil)
	if expect(t, live, 200); !strings.Contains(live.Body.String(), `"private":true`) || strings.Contains(live.Body.String(), `"matches"`) {
		t.Fatal("open on LIVE, where nobody can close theirs yet", live.Body.String())
	}
	who("nonsense", 400)
	who("friends", 200)
	private(true, "friends only, to a stranger")
	f.act(b, "request", id(a), 200)
	f.act(a, "accept", id(b), 200)
	private(false, "friends only, to a friend")
	who("me", 200)
	private(true, "only me, to a friend")
	if own, raw := f.profile(a, "", 200); own.Private || own.Who != "me" || len(own.Matches) != 1 {
		t.Fatal("own profile", raw)
	}
	who("everyone", 200)
	private(false, "everyone again")
	f.act(a, "block", id(b), 200)
	private(true, "to someone they blocked")
}

func TestProfileOfCreator(t *testing.T) {
	f := setup(t, true)
	admin := f.login()
	b := f.as("2", "Bix")
	f.s.cfg.creator = "1471679016632189105"
	if _, e := f.s.db.Exec("UPDATE accounts SET discord_id=? WHERE id=?", f.s.cfg.creator, admin.Account.ID); e != nil {
		t.Fatal(e)
	}
	if _, e := f.s.db.Exec("INSERT INTO mastery(account_id,channel,voyager,xp) VALUES(?,'dev','vesper',999999)", admin.Account.ID); e != nil {
		t.Fatal(e)
	}
	p, raw := f.profile(b, "&id="+admin.Account.ID, 200)
	if p.Level != 0 || len(p.Mastery) != 0 || p.Badge.ID != "creator" {
		t.Fatal(raw)
	}
}
