package main

import (
	"encoding/json"
	"slices"
	"testing"
	"time"
)

type seasonView struct {
	XP, Credits int
	Styles      map[string]styleReply
	Season      *struct {
		XP, Tier int
		Ends     int64
	}
	Last struct {
		Credits int
		Season  *seasonEarned
	}
}

func (f *fixture) season(method, path, token string, data any) seasonView {
	f.t.Helper()
	w := f.request(method, path, token, data)
	expect(f.t, w, 200)
	var out seasonView
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		f.t.Fatal(e)
	}
	return out
}

func TestSeason(t *testing.T) {
	f := setup(t, true)
	f.s.prog.foundersBefore = 1 // so Keys don't turn into Credits
	x := &f.s.prog.Season
	x.Tiers, x.TierXP = 4, 100
	x.Rewards = []seasonReward{{Tier: 1, Kind: "title", ID: "night_shift"}, {Tier: 2, Kind: "credits", Credits: 100}, {Tier: 4, Kind: "ward", ID: "lighthouse"}}
	x.starts = map[string]int64{"dev": f.time.Unix() - 1}
	a := f.player()
	id := a.Account.ID
	const style = "/v1/me/style?channel=dev"
	put := func(kind, id string) map[string]string { return map[string]string{"kind": kind, "id": id} }
	expect(t, f.request("POST", style, a.JWT, put("title", "night_shift")), 403)
	expect(t, f.request("POST", style, a.JWT, put("hat", "night_shift")), 400)
	f.play("beta", id, 1, 30, nil) // 150 XP and maybe a mission
	v := f.season("GET", devProgress, a.JWT, nil)
	if v.Season == nil || v.Season.XP != v.XP || v.Season.Tier != min(4, v.XP/100) || v.Last.Season.TierBefore != 0 || !slices.Equal(v.Styles["title"].Owned, []string{"night_shift"}) {
		t.Fatal("a match fills the pass", v)
	}
	for range 3 {
		f.play("beta", id, 1, 30, nil)
	}
	v = f.season("GET", devProgress, a.JWT, nil)
	if v.Season.Tier != 4 || v.Credits != 100 || len(v.Styles["ward"].Owned) != 1 || len(v.Last.Season.Rewards) > 1 {
		t.Fatal("every reward is paid once", v)
	}
	if v = f.season("POST", style, a.JWT, put("title", "night_shift")); v.Styles["title"].Worn != "night_shift" {
		t.Fatal("wear a title", v.Styles)
	}
	st, e := f.s.identity(f.s.db, a.JWT)
	if e != nil {
		t.Fatal(e)
	}
	if c, e := f.s.ticketFor(st, "dev"); e != nil || c.Title != "night_shift" || c.Ward != "" {
		t.Fatal("the ticket carries it", c, e)
	}
	if v = f.season("POST", style, a.JWT, put("title", "")); v.Styles["title"].Worn != "" {
		t.Fatal("take it off", v.Styles)
	}
	// LIVE has no season yet, and one that is over pays nothing.
	f.play("main", id, 1, 30, nil)
	if v = f.season("GET", mainProgress, a.JWT, nil); v.Season != nil || v.Last.Season != nil {
		t.Fatal("no season on LIVE", v)
	}
	f.time = f.time.Add(time.Duration(x.Weeks) * 7 * 24 * time.Hour)
	a = f.player()
	f.play("beta", id, 1, 30, nil)
	if v = f.season("GET", devProgress, a.JWT, nil); v.Season != nil || v.Last.Season != nil || len(v.Styles["title"].Owned) != 1 {
		t.Fatal("rewards stay after the season", v)
	}
}

func TestCreatorHasEveryStyle(t *testing.T) {
	f := setup(t, true)
	f.s.cfg.creator = "1234"
	f.s.prog.Styles["title"] = append(f.s.prog.Styles["title"], "later")
	boss := f.login()
	if v := f.season("GET", mainProgress, boss.JWT, nil); !slices.Contains(v.Styles["title"].Owned, "later") || len(v.Styles["ward"].Owned) != 1 {
		t.Fatal(v.Styles)
	}
}
