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
	x.Tiers, x.TierXP, x.Bonus.XP = 4, 100, 1e6
	x.Chapters, f.s.prog.Mastery.Rewards = nil, nil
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
	if v := f.season("GET", mainProgress, boss.JWT, nil); !slices.Contains(v.Styles["title"].Owned, "later") || !slices.Contains(v.Styles["title"].Owned, "ace:rivet") || len(v.Styles["ward"].Owned) != len(v.Styles["ward"].All) || len(v.Styles["map"].Owned) == 0 {
		t.Fatal(v.Styles)
	}
}

type chapterView struct {
	Credits int
	Season  struct {
		Tier     int
		Bonus    struct{ Earned int }
		Chapters []struct {
			Done     bool
			Missions []struct {
				ID       string
				Progress int
				Done     bool
			}
		}
	}
	Styles map[string]styleReply
	Last   struct {
		Chapters []chapterEarned
		Missions []string
		Season   seasonEarned
	}
}

func (f *fixture) chapters(token string) chapterView {
	f.t.Helper()
	w := f.request("GET", devProgress, token, nil)
	expect(f.t, w, 200)
	var out chapterView
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		f.t.Fatal(e)
	}
	return out
}

func TestSeasonChapters(t *testing.T) {
	f := setup(t, true)
	f.noMissions()
	f.s.prog.foundersBefore = 1
	x := &f.s.prog.Season
	x.starts = map[string]int64{"dev": f.time.Unix() - 1}
	x.Tiers, x.TierXP, x.Bonus.XP, x.Bonus.Credits, x.Rewards = 1, 100, 100, 7, nil
	x.Chapters = []seasonChapter{
		{Name: "One", Missions: []mission{{ID: "s1_a", Text: "Play", Goal: 1, Metric: "match"}, {ID: "s1_b", Text: "Delta", Goal: 1, Metric: "match", Map: "delta"}}, Reward: seasonReward{Kind: "title", ID: "pathfinder"}},
		{Name: "Two", Missions: []mission{{ID: "s1_c", Text: "Play", Goal: 1, Metric: "match"}}, Reward: seasonReward{Kind: "credits", Credits: 30}},
	}
	a := f.player()
	id := a.Account.ID
	f.play("beta", id, 0, 30, nil) // 300 XP: one tier, two bonuses
	v := f.chapters(a.JWT)
	one := v.Season.Chapters[0]
	if one.Done || !one.Missions[0].Done || one.Missions[1].Progress != 0 || v.Season.Chapters[1].Missions[0].Progress != 0 || v.Season.Bonus.Earned != 2 || v.Credits != 14 || v.Last.Season.Bonus != 14 {
		t.Fatal("a mission for another map and a closed chapter don't move", v)
	}
	x.Chapters[0].Missions[1].Map = "prime"
	f.play("beta", id, 1, 10, nil)
	if v = f.chapters(a.JWT); !v.Season.Chapters[0].Done || len(v.Last.Chapters) != 1 || !slices.Contains(v.Styles["title"].Owned, "pathfinder") {
		t.Fatal("a finished chapter gives its reward", v)
	}
	f.time = f.time.Add(7 * 24 * time.Hour)
	a = f.player()
	before := f.chapters(a.JWT).Credits
	f.play("beta", id, 1, 10, nil) // 50 XP: no new bonus, or one
	v = f.chapters(a.JWT)
	if len(v.Last.Chapters) != 1 || v.Last.Chapters[0].Name != "Two" || v.Credits != before+30+v.Last.Season.Bonus {
		t.Fatal("the next chapter opens a week later and pays Credits", v)
	}
	f.play("beta", id, 1, 10, nil)
	if v = f.chapters(a.JWT); len(v.Last.Chapters) != 0 {
		t.Fatal("a chapter pays once", v)
	}
	f.time = f.time.Add(time.Duration(x.Weeks) * 7 * 24 * time.Hour)
	a = f.player()
	f.play("beta", id, 1, 10, nil)
	if v = f.chapters(a.JWT); len(v.Season.Chapters) != 0 || len(v.Last.Missions) > 6 {
		t.Fatal("chapters end with the season", v)
	}
}

func TestReplacedChapterMission(t *testing.T) {
	f := setup(t, true)
	f.noMissions()
	x := &f.s.prog.Season
	x.starts = map[string]int64{"dev": f.time.Unix() - 1}
	x.Rewards = nil
	one := mission{ID: "s1_a", Text: "Win", Goal: 9, Metric: "win"}
	x.Chapters = []seasonChapter{{Name: "One", Missions: []mission{one, {ID: "s1_b", Text: "Win", Goal: 9, Metric: "win"}}, Reward: seasonReward{Kind: "credits", Credits: 30}}}
	a := f.player()
	f.play("beta", a.Account.ID, 1, 10, nil)
	x.Chapters[0].Missions = []mission{one, {ID: "s1_new", Text: "Play", Goal: 2, Metric: "match"}}
	f.play("beta", a.Account.ID, 1, 10, nil)
	if v := f.chapters(a.JWT); v.Season.Chapters[0].Missions[1].Progress != 1 {
		t.Fatal("a mission that replaced another one counts", v)
	}
}

// A Deep Space skin brings its banner and title, a Flagship its ward too.
func TestStylesComeWithASkin(t *testing.T) {
	f := setup(t, true)
	f.s.prog.Skins = append(f.s.prog.Skins, skin{ID: "rivet_deep", Voyager: "rivet", Tier: 3}, skin{ID: "vesper_flag", Voyager: "vesper", Tier: 4}, skin{ID: "rivet_orbit", Voyager: "rivet", Tier: 2})
	a := f.player()
	st, e := f.s.identity(f.s.db, a.JWT)
	if e != nil {
		t.Fatal(e)
	}
	v := f.season("GET", mainProgress, a.JWT, nil)
	if all := v.Styles["title"].All; !slices.Contains(all, "rivet_deep") || !slices.Contains(all, "vesper_flag") || slices.Contains(all, "rivet_orbit") || slices.Contains(v.Styles["ward"].All, "rivet_deep") || slices.Contains(v.Styles["map"].All, "vesper_flag") {
		t.Fatal("what each tier brings", v.Styles)
	}
	if len(v.Styles["title"].Owned)+len(v.Styles["banner"].Owned)+len(v.Styles["ward"].Owned) != 0 {
		t.Fatal("nothing without the skin", v.Styles)
	}
	const style = "/v1/me/style?channel=main"
	expect(t, f.request("POST", style, a.JWT, map[string]string{"kind": "banner", "id": "rivet_deep"}), 403)
	for _, id := range []string{"rivet_deep", "vesper_flag"} {
		if _, e := f.s.db.Exec("INSERT INTO owned_items(account_id,channel,kind,item,at) VALUES(?,'main','skin',?,0)", st.ID, id); e != nil {
			t.Fatal(e)
		}
	}
	v = f.season("POST", style, a.JWT, map[string]string{"kind": "banner", "id": "rivet_deep"})
	if v.Styles["banner"].Worn != "rivet_deep" || len(v.Styles["title"].Owned) != 2 || !slices.Equal(v.Styles["ward"].Owned, []string{"vesper_flag"}) {
		t.Fatal("the skin brings them", v.Styles)
	}
}
