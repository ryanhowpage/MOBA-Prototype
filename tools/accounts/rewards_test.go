package main

import (
	"encoding/json"
	"slices"
	"testing"
	"time"
)

type rewardsReply struct {
	XP, Keys, Credits int
	Mastery           struct {
		XP map[string]int
	}
	Missions struct {
		Daily, Weekly []struct {
			ID             string
			Goal, Progress int
			Done           bool
		}
	}
	Skins struct {
		Owned   []string
		Worn    map[string]string
		Returns map[string]struct {
			Credits int
			Until   int64
		}
	}
	Last struct {
		Missions   []string
		WeeklyKeys int `json:"weekly_keys"`
		Mastery    masteryEarned
	}
}

func (f *fixture) rewards(method, path, token string, data any, code int) rewardsReply {
	f.t.Helper()
	w := f.request(method, path, token, data)
	expect(f.t, w, code)
	var out rewardsReply
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		f.t.Fatal(e)
	}
	return out
}

func TestMissions(t *testing.T) {
	f := setup(t, true)
	f.s.prog.foundersBefore = 1 // so Keys don't turn into Credits
	p := &f.s.prog.Missions
	p.Daily = []mission{{ID: "a", Text: "Win", Goal: 1, Metric: "win"}, {ID: "b", Text: "Wards", Goal: 8, Metric: "wards_placed"}, {ID: "c", Text: "Play", Goal: 3, Metric: "match"}}
	p.Weekly = []mission{{ID: "d", Text: "Classes", Goal: 2, Metric: "win", Different: "class"}, {ID: "e", Text: "Voyagers", Goal: 2, Metric: "match", Different: "voyager"}, {ID: "f", Text: "Assists", Goal: 5, Metric: "assists"}}
	a := f.player()
	v := f.rewards("GET", mainProgress, a.JWT, nil, 200)
	if len(v.Missions.Daily) != 3 || len(v.Missions.Weekly) != 3 {
		t.Fatal("three of each on the first look", v.Missions)
	}
	id := a.Account.ID
	wards := func(me, _ map[string]any) { me["wards_placed"] = 5; me["assists"] = 3 }
	f.play("main", id, 0, 30, wards)
	v = f.rewards("GET", mainProgress, a.JWT, nil, 200)
	// 300 for the match, 60 for the win mission.
	if v.XP != 360 || !slices.Equal(v.Last.Missions, []string{"Win"}) || v.Mastery.XP["vesper"] != 300 || v.Last.Mastery.Rank != 1 {
		t.Fatal("the first mission", v)
	}
	// The same class and Voyager don't count twice.
	f.play("main", id, 0, 30, wards)
	v = f.rewards("GET", mainProgress, a.JWT, nil, 200)
	if v.XP != 360+200+60 || v.Last.WeeklyKeys != 0 || v.Keys != 4 {
		t.Fatal("the ward mission", v.XP, v.Keys, v.Last)
	}
	f.play("main", id, 0, 30, func(me, other map[string]any) { me["champion"] = "res://data/rivet.tres" })
	v = f.rewards("GET", mainProgress, a.JWT, nil, 200)
	if v.XP != 620+200+60 || v.Last.WeeklyKeys != 1 || len(v.Last.Missions) != 3 {
		t.Fatal("the week's set gives a Key", v.XP, v.Last)
	}
	for _, m := range slices.Concat(v.Missions.Daily, v.Missions.Weekly) {
		if !m.Done || m.Progress != m.Goal {
			t.Fatal("all six are done", m)
		}
	}
	f.play("main", id, 0, 30, wards)
	if v = f.rewards("GET", mainProgress, a.JWT, nil, 200); v.Last.WeeklyKeys != 0 || len(v.Last.Missions) != 0 {
		t.Fatal("a finished set pays once", v.Last)
	}
	f.time = f.time.Add(8 * 24 * time.Hour)
	a = f.player()
	v = f.rewards("GET", mainProgress, a.JWT, nil, 200)
	if len(v.Missions.Daily) != 3 || len(v.Missions.Weekly) != 3 || v.Missions.Weekly[0].Done || v.Missions.Daily[0].Done {
		t.Fatal("a new week starts over", v.Missions)
	}
}

func TestDailyMissionsWait(t *testing.T) {
	f := setup(t, true)
	a := f.player()
	open := map[string]bool{}
	for day, want := range []int{3, 6, 6, 6} {
		a = f.player()
		v := f.rewards("GET", mainProgress, a.JWT, nil, 200)
		again := f.rewards("GET", mainProgress, a.JWT, nil, 200)
		if len(v.Missions.Daily) != want || len(again.Missions.Daily) != want {
			t.Fatal("day", day, "has", len(v.Missions.Daily))
		}
		clear(open)
		for _, m := range v.Missions.Daily {
			if open[m.ID] {
				t.Fatal("the same mission twice", m.ID)
			}
			open[m.ID] = true
		}
		f.time = f.time.Add(24 * time.Hour)
	}
}

func TestSkins(t *testing.T) {
	f := setup(t, true)
	f.noMissions()
	f.s.prog.foundersBefore = 1
	f.s.prog.Skins = []skin{{ID: "vesper_test", Voyager: "vesper"}, {ID: "rime_test", Voyager: "rime"}, {ID: "rime_top", Voyager: "rime", Tier: 4}}
	f.s.cfg.creator = "1234"
	boss := f.login()
	if v := f.rewards("POST", "/v1/me/skin?channel=main", boss.JWT, map[string]string{"voyager": "rime", "skin": "rime_top"}, 200); len(v.Skins.Owned) != 3 || v.Skins.Worn["rime"] != "rime_top" {
		t.Fatal("the Creator has every cosmetic", v.Skins)
	}
	a := f.player()
	const wear, buy = "/v1/me/skin?channel=main", "/v1/me/buy-skin?channel=main"
	put := func(voyager, id string) map[string]string { return map[string]string{"voyager": voyager, "skin": id} }
	expect(t, f.request("POST", wear, a.JWT, put("vesper", "vesper_test")), 403)
	expect(t, f.request("POST", wear, a.JWT, put("vesper", "rime_test")), 404)
	expect(t, f.request("POST", wear, a.JWT, put("vesper", "nope")), 404)
	expect(t, f.request("POST", buy, a.JWT, put("", "rime_test")), 409)
	expect(t, f.request("POST", buy, a.JWT, put("", "rime_top")), 404)
	// 300 + 8 x 200 XP with Vesper passes rank 3 (1,800).
	for range 9 {
		f.play("main", a.Account.ID, 0, 30, nil)
	}
	v := f.rewards("GET", mainProgress, a.JWT, nil, 200)
	if v.Mastery.XP["vesper"] != 1900 || v.Last.Mastery.Rank != 3 || !slices.Equal(v.Skins.Owned, []string{"vesper_test"}) {
		t.Fatal("rank 3 gives the basic skin", v.Mastery, v.Skins)
	}
	if v = f.rewards("POST", wear, a.JWT, put("vesper", "vesper_test"), 200); v.Skins.Worn["vesper"] != "vesper_test" {
		t.Fatal("wear it", v.Skins)
	}
	f.s.db.Exec("UPDATE progress SET credits=700 WHERE account_id=?", a.Account.ID)
	if v = f.rewards("POST", buy, a.JWT, put("", "rime_test"), 200); v.Credits != 200 || len(v.Skins.Owned) != 2 {
		t.Fatal("Credits open a basic skin", v)
	}
	expect(t, f.request("POST", buy, a.JWT, put("", "rime_test")), 409)
	acc, _ := f.s.getAccount(f.s.db, a.Account.ID)
	if c, e := f.s.ticketFor(acc, "main"); e != nil || len(c.Skins) != 1 || c.Skins["vesper"] != "vesper_test" {
		t.Fatal("the ticket carries worn skins", c, e)
	}
	if v = f.rewards("POST", wear, a.JWT, put("vesper", ""), 200); len(v.Skins.Worn) != 0 {
		t.Fatal("back to the default look", v.Skins)
	}
}

func TestSwapMission(t *testing.T) {
	f := setup(t, true)
	a := f.player()
	const swap = "/v1/me/swap-mission?channel=main"
	v := f.rewards("GET", mainProgress, a.JWT, nil, 200)
	had := v.Missions.Daily[0].ID
	put := func(id string) map[string]string { return map[string]string{"mission": id} }
	expect(t, f.request("POST", swap, a.JWT, put("nope")), 404)
	v = f.rewards("POST", swap, a.JWT, put(had), 200)
	if len(v.Missions.Daily) != 3 || slices.ContainsFunc(v.Missions.Daily, func(m struct {
		ID             string
		Goal, Progress int
		Done           bool
	}) bool {
		return m.ID == had
	}) {
		t.Fatal("another mission in its place", v.Missions.Daily)
	}
	expect(t, f.request("POST", swap, a.JWT, put(v.Missions.Daily[0].ID)), 409)
	f.time = f.time.Add(24 * time.Hour)
	a = f.player()
	v = f.rewards("GET", mainProgress, a.JWT, nil, 200)
	if len(v.Missions.Daily) != 6 {
		t.Fatal("a swap doesn't cost the next day's missions", len(v.Missions.Daily))
	}
	expect(t, f.request("POST", swap, a.JWT, put(v.Missions.Daily[0].ID)), 200)
}

// Tuning progression.json while players hold missions must be safe.
func TestMissionTuning(t *testing.T) {
	f := setup(t, true)
	p := &f.s.prog.Missions
	a := f.player()
	for range 2 {
		f.rewards("GET", mainProgress, a.JWT, nil, 200)
		f.time = f.time.Add(24 * time.Hour)
		a = f.player()
	}
	p.DailyWaiting = 4
	if v := f.rewards("GET", mainProgress, a.JWT, nil, 200); len(v.Missions.Daily) != 6 {
		t.Fatal("a lower cap keeps what was dealt", len(v.Missions.Daily))
	}
	f = setup(t, true)
	p = &f.s.prog.Missions
	p.Daily = []mission{{ID: "w", Text: "Wards", Goal: 10, Metric: "wards_placed"}}
	a = f.player()
	f.play("main", a.Account.ID, 0, 30, func(me, _ map[string]any) { me["wards_placed"] = 8 })
	p.Daily[0].Goal = 8
	for i, want := range []int{1, 0} {
		f.play("main", a.Account.ID, 1, 30, nil)
		v := f.rewards("GET", mainProgress, a.JWT, nil, 200)
		if n := len(slices.DeleteFunc(v.Last.Missions, func(s string) bool { return s != "Wards" })); n != want {
			t.Fatal("a lowered goal pays once", i, v.Last)
		}
	}
}

func TestMasteryRewards(t *testing.T) {
	f := setup(t, true)
	f.noMissions()
	f.s.prog.foundersBefore = 1
	f.s.prog.Mastery.Rewards = []masteryReward{{Rank: 1, Credits: 5}, {Rank: 2, Title: "adept"}, {Rank: 3, Credits: 9}}
	f.s.prog.Mastery.Ranks = []int{100, 400, 5000}
	f.s.prog.Skins = []skin{{ID: "vesper_s", Voyager: "vesper", Season: "s1"}}
	f.s.prog.Mastery.SkinRank = 1
	a := f.player()
	f.play("main", a.Account.ID, 0, 30, nil)
	f.play("main", a.Account.ID, 0, 30, nil)
	v := f.season("GET", mainProgress, a.JWT, nil)
	if v.Credits != 5 || !slices.Equal(v.Styles["title"].Owned, []string{"adept:vesper"}) {
		t.Fatal("ranks give Credits once and a title", v)
	}
	if r := f.rewards("GET", mainProgress, a.JWT, nil, 200); len(r.Skins.Owned) != 0 {
		t.Fatal("mastery never gives a season skin", r.Skins)
	}
	f.s.db.Exec("UPDATE progress SET credits=9000 WHERE account_id=?", a.Account.ID)
	expect(t, f.request("POST", "/v1/me/buy-skin?channel=main", a.JWT, map[string]string{"skin": "vesper_s"}), 404)
	if v = f.season("POST", "/v1/me/style?channel=main", a.JWT, map[string]string{"kind": "title", "id": "adept:vesper"}); v.Styles["title"].Worn != "adept:vesper" {
		t.Fatal("wear a Voyager title", v.Styles)
	}
	expect(t, f.request("POST", "/v1/me/style?channel=main", a.JWT, map[string]string{"kind": "title", "id": "adept:rime"}), 403)
	acc, _ := f.s.getAccount(f.s.db, a.Account.ID)
	if c, e := f.s.ticketFor(acc, "main"); e != nil || c.Mastery["vesper"] != 2 || c.Title != "adept:vesper" {
		t.Fatal("the ticket carries mastery", c, e)
	}
}

func TestSwapFullBacklog(t *testing.T) {
	f := setup(t, true)
	for range 2 {
		a := f.player()
		f.rewards("GET", mainProgress, a.JWT, nil, 200)
		f.time = f.time.Add(24 * time.Hour)
	}
	a := f.player()
	v := f.rewards("GET", mainProgress, a.JWT, nil, 200)
	if len(v.Missions.Daily) != 6 {
		t.Fatal(v.Missions)
	}
	v = f.rewards("POST", "/v1/me/swap-mission?channel=main", a.JWT, map[string]string{"mission": v.Missions.Daily[0].ID}, 200)
	if len(v.Missions.Daily) != 6 {
		t.Fatal(v.Missions)
	}
	if n, e := count(f.s.db, "SELECT COUNT(*) FROM missions WHERE account_id=? AND kind='daily' AND period=?", a.Account.ID, f.s.prog.day(f.time.Unix())); e != nil || n != 0 {
		t.Fatal(n, e)
	}
	if _, e := f.s.db.Exec("UPDATE missions SET done_at=1 WHERE account_id=? AND mission=? AND kind='daily'", a.Account.ID, v.Missions.Daily[0].ID); e != nil {
		t.Fatal(e)
	}
	v = f.rewards("GET", mainProgress, a.JWT, nil, 200)
	if len(v.Missions.Daily) != 6 {
		t.Fatal("today's deal did not fill the free space")
	}
}
