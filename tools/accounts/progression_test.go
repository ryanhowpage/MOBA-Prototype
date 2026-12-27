package main

import (
	"database/sql"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"net/url"
	"slices"
	"strings"
	"testing"
	"time"
)

type progressReply struct {
	XP, Level, Into, Need, Keys, Credits int
	Unlocks, Everything                  bool
	AsNew                                bool `json:"as_new"`
	NoLevel                              bool `json:"no_level"`
	Open                                 openVoyagers
	Owned                                []string
	Badges                               []badge
	Badge                                badge
	Last                                 *struct {
		XP     int    `json:"xp"`
		Level  int    `json:"level"`
		Before int    `json:"level_before"`
		Keys   int    `json:"keys"`
		Match  string `json:"match_id"`
		Parts  []xpPart
	}
}

func (f *fixture) progress(method, path, token string, data any, code int) progressReply {
	f.t.Helper()
	w := f.request(method, path, token, data)
	expect(f.t, w, code)
	var out progressReply
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		f.t.Fatal(e)
	}
	return out
}

var matchNumber = 0

// play reports one 30-minute match from `instance` with the account on team 0
// against one other player.
func (f *fixture) play(instance, id string, winner int, minutes float64, change func(me, other map[string]any)) string {
	f.t.Helper()
	return f.playAt(instance, id, winner, minutes, change, f.time)
}

func (f *fixture) playAt(instance, id string, winner int, minutes float64, change func(me, other map[string]any), finished time.Time) string {
	f.t.Helper()
	matchNumber++
	clear(f.s.limits)
	match := fmt.Sprintf("00000000-0000-4000-8000-%012d", matchNumber)
	me := map[string]any{"account": id, "name": "Vesper", "champion": "res://data/vesper.tres", "human": true, "kills": 1, "damage_to_champions": []float64{10, 0, 5}}
	other := map[string]any{"name": "Rime", "human": true}
	if change != nil {
		change(me, other)
	}
	report := map[string]any{"match_id": match, "instance": instance, "map": "prime", "build": "x", "finished_at": finished.UTC().Format(time.RFC3339), "team_size": 5, "duration_seconds": minutes * 60, "winner": winner, "protocol": 1,
		"teams": []any{map[string]any{"team": 0, "players": []any{me}}, map[string]any{"team": 1, "players": []any{other}}}}
	expect(f.t, f.request("POST", "/v1/matches", "", report), 201)
	expect(f.t, f.request("POST", "/v1/matches", "", report), 200)
	return match
}

func (f *fixture) player() sessionResult {
	f.discordID.Store("5678")
	f.roleCase.Store("without")
	return f.login()
}

// noMissions leaves a match's own XP and Credits, for tests that count them.
func (f *fixture) noMissions() {
	f.s.prog.Missions.DailyXP, f.s.prog.Missions.WeeklyKeys = 0, 0
	f.s.prog.Season.MissionXP = 0
	f.s.prog.Mastery.Rewards = nil
}

const mainProgress, devProgress = "/v1/me/progress?channel=main", "/v1/me/progress?channel=dev"

// A player who rejoined in another seat is in the report twice.
func TestMatchPaysAnAccountOnce(t *testing.T) {
	f := setup(t, true)
	f.noMissions()
	p := f.player()
	f.play("main", p.Account.ID, 0, 30, func(me, other map[string]any) {
		other["account"] = p.Account.ID
		other["kills"] = 1
	})
	got := f.progress("GET", mainProgress, p.JWT, nil, 200)
	if got.XP != 300 || got.Last == nil || got.Last.XP != 300 {
		t.Fatalf("paid %d XP", got.XP)
	}
}

func TestProgressionData(t *testing.T) {
	p, e := loadProgression(progressionJSON)
	if e != nil {
		t.Fatal(e)
	}
	for kind, id := range map[string]string{"daily": "towers_3", "weekly": "towers_15", "season": "s1_3a"} {
		m, ok := p.mission(kind, id)
		if !ok || m.Metric != "towers" || !strings.Contains(m.Text, "Towers Or Gates") {
			t.Fatal("structure mission", kind, m)
		}
	}
	classes := map[string]int{}
	for _, v := range p.Voyagers {
		if slices.Contains(p.Starters, v.ID) {
			classes[v.Class]++
		}
	}
	if len(p.Starters) != 8 || len(classes) != 8 {
		t.Fatal("one starter per class", classes)
	}
	total, days := 0, map[int]int{}
	for level := 1; level <= 11; level++ {
		total += p.cost(level)
		days[level] = total
		if l, into, need := p.level(total); l != level+1 || into != 0 || need != p.cost(level+1) {
			t.Fatal(level, l, into, need)
		}
		if l, into, _ := p.level(total - 1); l != level || into != p.cost(level)-1 {
			t.Fatal("one XP short of level", level+1)
		}
	}
	if l, into, _ := p.level(total + 400*5 + 7); l != 17 || into != 7 {
		t.Fatal("flat levels", l, into)
	}
	start := time.Date(2027, 1, 11, 9, 0, 0, 0, time.UTC).Unix() // a Monday
	if p.week(start) != p.week(start-1)+1 || p.weekEnds(start) != start+7*86400 || p.weekEnds(start-1) != start {
		t.Fatal("the rotation must change on Monday at 9:00 UTC")
	}
	seen := map[string]bool{}
	for week := range int64(6) {
		open := p.open("main", start+week*7*86400)
		perClass := map[string]int{}
		for _, id := range open.Rotation {
			seen[id] = true
			for _, v := range p.Voyagers {
				if v.ID == id {
					perClass[v.Class]++
				}
			}
		}
		if len(open.Rotation) != 16 || len(perClass) != 8 || len(slices.Compact(slices.Sorted(slices.Values(open.Rotation)))) != 16 {
			t.Fatal("two per class each week", open.Rotation)
		}
		if got := len(p.locked("dev", start+week*7*86400)); got != len(p.Voyagers)-24 {
			t.Fatal("locked", got)
		}
	}
	if len(seen) != len(p.Voyagers)-8-heldVoyagers(p) {
		t.Fatal("six weeks must show every Voyager", len(seen))
	}
	if len(p.locked("main", start)) != 0 {
		t.Fatal("main must stay open until unlocks go LIVE")
	}
}

func TestMatchXPAfterReset(t *testing.T) {
	for _, tc := range []struct {
		delay time.Duration
		want  int
	}{
		{2 * time.Minute, 600},
		{48 * time.Hour, 600},
		{48*time.Hour + time.Second, 500},
		{-24 * time.Hour, 500},
	} {
		t.Run(tc.delay.String(), func(t *testing.T) {
			f := setup(t, true)
			f.time = time.Date(2027, 1, 11, 9, 1, 0, 0, time.UTC)
			f.noMissions()
			a := f.player()
			f.playAt("beta", a.Account.ID, 0, 30, nil, f.time.Add(-tc.delay))
			f.time = f.time.Add(30 * time.Minute)
			f.play("beta", a.Account.ID, 0, 30, nil)
			if got := f.progress("GET", devProgress, a.JWT, nil, 200).XP; got != tc.want {
				t.Fatalf("got %d XP, want %d", got, tc.want)
			}
		})
	}
}

func TestMatchXP(t *testing.T) {
	f := setup(t, true)
	f.noMissions()
	a := f.player()
	id := a.Account.ID
	if v := f.progress("GET", mainProgress, a.JWT, nil, 200); v.Level != 1 || v.XP != 0 || v.Need != 100 || v.Last != nil {
		t.Fatal("a new account", v)
	}
	match := f.play("main", id, 0, 30, nil)
	v := f.progress("GET", mainProgress, a.JWT, nil, 200)
	// 30 minutes, a win and the first win of the day: levels 2 and 3.
	if v.XP != 300 || v.Level != 3 || v.Keys != 2 || v.Last.Match != match || v.Last.XP != 300 || v.Last.Before != 1 || v.Last.Keys != 2 || len(v.Last.Parts) != 3 {
		t.Fatal("first match", v, v.Last)
	}
	if d := f.progress("GET", devProgress, a.JWT, nil, 200); d.XP != 0 {
		t.Fatal("DEV and main must not share progress")
	}
	f.play("main", id, 0, 30, nil)
	if v = f.progress("GET", mainProgress, a.JWT, nil, 200); v.XP != 500 {
		t.Fatal("the first win pays once a day", v.XP)
	}
	for _, skip := range []func(){
		func() { f.play("main", id, 0, 7.9, nil) },
		func() { f.play("main", id, 0, 30, func(me, _ map[string]any) { me["left"] = true }) },
		func() {
			f.play("main", id, 0, 30, func(me, _ map[string]any) { me["kills"] = 0; me["damage_to_champions"] = []float64{0, 0, 0} })
		},
	} {
		skip()
		if v = f.progress("GET", mainProgress, a.JWT, nil, 200); v.XP != 500 {
			t.Fatal("this match must not pay", v.XP)
		}
	}
	f.play("main", id, 1, 90, nil)
	if v = f.progress("GET", mainProgress, a.JWT, nil, 200); v.XP != 725 {
		t.Fatal("time pays up to 45 minutes", v.XP)
	}
	f.time = f.time.Add(24 * time.Hour)
	a = f.player()
	f.play("main", id, 0, 30, nil)
	if v = f.progress("GET", mainProgress, a.JWT, nil, 200); v.XP != 1025 {
		t.Fatal("a new day has a new first win", v.XP)
	}
	bots := func(_, other map[string]any) { other["human"] = false }
	f.play("main", id, 1, 30, bots)
	if v = f.progress("GET", mainProgress, a.JWT, nil, 200); v.XP != 1175 || v.Level != 7 {
		t.Fatal("bot matches pay in full up to level 10", v.XP, v.Level)
	}
	for range 8 {
		f.play("main", id, 1, 45, nil)
	}
	before := f.progress("GET", mainProgress, a.JWT, nil, 200)
	f.play("main", id, 1, 30, bots)
	v = f.progress("GET", mainProgress, a.JWT, nil, 200)
	if before.Level <= 10 || v.XP-before.XP != 75 {
		t.Fatal("bot matches pay half after level 10", before.Level, v.XP-before.XP)
	}
	before = v
	f.play("main", id, 1, 30, func(_, other map[string]any) { delete(other, "human") })
	if v = f.progress("GET", mainProgress, a.JWT, nil, 200); v.XP-before.XP != 150 {
		t.Fatal("a server that doesn't say who was a bot pays in full", v.XP-before.XP)
	}
	if v.Keys != 3 || v.Credits != (v.Level-1-3)*100 {
		t.Fatal("with every Voyager owned, spare Keys become Credits", v.Keys, v.Credits, v.Level)
	}
	before = v
	f.play("main", id, 1, 30, func(_, other map[string]any) { other["human"] = false; other["left"] = true })
	if v = f.progress("GET", mainProgress, a.JWT, nil, 200); v.XP-before.XP != 150 {
		t.Fatal("a departed opponent is human", v.XP-before.XP)
	}
}

func TestUnlocks(t *testing.T) {
	f := setup(t, true)
	f.noMissions()
	f.s.prog.foundersBefore = f.time.Unix() // this account is not a founder
	a := f.player()
	const unlock = "/v1/me/unlock?channel=dev"
	v := f.progress("GET", devProgress, a.JWT, nil, 200)
	if !v.Unlocks || len(v.Owned) != 8 || v.Everything || len(v.Badges) != 0 {
		t.Fatal("a new player owns the starters", v)
	}
	locked := f.s.prog.locked("dev", f.time.Unix())
	expect(t, f.request("POST", unlock, a.JWT, map[string]string{"voyager": locked[0]}), 409)
	f.play("beta", a.Account.ID, 0, 30, nil)
	expect(t, f.request("POST", unlock, a.JWT, map[string]string{"voyager": "vesper"}), 409)
	expect(t, f.request("POST", unlock, a.JWT, map[string]string{"voyager": "nobody"}), 404)
	expect(t, f.request("POST", unlock, "", map[string]string{"voyager": locked[0]}), 401)
	v = f.progress("POST", unlock, a.JWT, map[string]string{"voyager": locked[0]}, 200)
	if v.Keys != 1 || !slices.Contains(v.Owned, locked[0]) || len(v.Owned) != 9 {
		t.Fatal("one Key opens one Voyager", v)
	}
	expect(t, f.request("POST", unlock, a.JWT, map[string]string{"voyager": locked[0]}), 409)
	if v = f.progress("GET", devProgress, a.JWT, nil, 200); v.Keys != 1 {
		t.Fatal("a refused unlock must not cost a Key")
	}
	ticket := func(token, channel string) map[string]any {
		w := f.request("POST", "/v1/ticket", token, map[string]string{"aud": "127.0.0.1:7777", "channel": channel})
		expect(t, w, 200)
		var out struct{ Ticket string }
		json.Unmarshal(w.Body.Bytes(), &out)
		raw, _ := raw64.DecodeString(strings.Split(out.Ticket, ".")[1])
		claims := map[string]any{}
		json.Unmarshal(raw, &claims)
		return claims
	}
	c := ticket(a.JWT, "dev")
	if c["ch"] != "dev" || c["lvl"] != 3.0 || c["all"] != nil || fmt.Sprint(c["voy"]) != "["+locked[0]+"]" {
		t.Fatal("ticket", c)
	}
	free := f.s.prog.open("dev", f.time.Unix()).Rotation[0]
	f.progress("POST", unlock, a.JWT, map[string]string{"voyager": free}, 200)
	if voy := fmt.Sprint(ticket(a.JWT, "dev")["voy"]); !strings.Contains(voy, free) {
		t.Fatal("a Voyager that is free this week is still theirs next week", voy)
	}
	if c = ticket(a.JWT, ""); c["ch"] != nil || c["voy"] != nil {
		t.Fatal("an older game's ticket stays as it was", c)
	}
	expect(t, f.request("POST", "/v1/ticket", a.JWT, map[string]string{"aud": "127.0.0.1:7777", "channel": "x"}), 400)
	expect(t, f.request("GET", "/v1/progression?channel=x", "", nil), 400)
	w := f.request("GET", "/v1/progression?channel=dev", "", nil)
	expect(t, w, 200)
	if !strings.Contains(w.Body.String(), `"unlocks":true`) || !strings.Contains(w.Body.String(), `"`+locked[0]+`"`) {
		t.Fatal(w.Body.String())
	}
}

func TestBadgesAndTesters(t *testing.T) {
	f := setup(t, true)
	f.noMissions()
	f.s.cfg.creator = "1234"
	admin := f.login() // an administrator with the DEV Tester role
	v := f.progress("GET", mainProgress, admin.JWT, nil, 200)
	if v.Badge.ID != "creator" || !v.Everything || len(v.Badges) != 3 {
		t.Fatal("creator, tester and founder", v.Badges)
	}
	boss, _ := f.s.getAccount(f.s.db, admin.Account.ID)
	if c, e := f.s.ticketFor(boss, "main"); e != nil || c.Level != 0 || !c.Everything || !v.NoLevel {
		t.Fatal("the Creator shows no level", c, e)
	}
	f.s.prog.foundersBefore = 1
	total := len(f.s.prog.Voyagers)
	const test = "/v1/me/test-as-new?channel="
	expect(t, f.request("POST", test+"main", admin.JWT, map[string]bool{"on": true}), 403)
	v = f.progress("POST", test+"dev", admin.JWT, map[string]bool{"on": true}, 200)
	if !v.AsNew || v.Everything || len(v.Owned) != 8 {
		t.Fatal("test as a new player", v)
	}
	f.play("beta", admin.Account.ID, 0, 30, nil)
	if v = f.progress("POST", test+"dev", admin.JWT, map[string]bool{"on": false}, 200); len(v.Owned) != total || v.XP != 300 {
		t.Fatal("back to every Voyager", v)
	}
	if v = f.progress("POST", test+"dev", admin.JWT, map[string]bool{"on": true, "reset": true}, 200); v.XP != 0 || !v.AsNew {
		t.Fatal("start over", v)
	}
	b := f.player()
	expect(t, f.request("POST", test+"dev", b.JWT, map[string]bool{"on": true}), 403)
	if v = f.progress("GET", mainProgress, b.JWT, nil, 200); v.Badge.ID != "" || v.Everything {
		t.Fatal("no badge", v)
	}
	expect(t, f.request("POST", "/v1/me/badge?channel=main", b.JWT, map[string]string{"badge": "creator"}), 403)
	act := func(op string, form url.Values) int {
		form.Set("id", b.Account.ID)
		r := httptest.NewRequest("POST", "/admin/api/"+op, strings.NewReader(form.Encode()))
		r.RemoteAddr = "192.0.2.250:1"
		r.Header.Set("Origin", "https://accounts.example")
		r.Header.Set("Content-Type", "application/x-www-form-urlencoded")
		r.AddCookie(&http.Cookie{Name: "ra_session", Value: admin.JWT})
		w := httptest.NewRecorder()
		f.h.ServeHTTP(w, r)
		return w.Code
	}
	if c := act("give-badge", url.Values{"badge": {"contributor"}, "note": {"Sound"}}); c != 303 {
		t.Fatal(c)
	}
	if v = f.progress("GET", mainProgress, b.JWT, nil, 200); v.Badge != (badge{"contributor", "Sound"}) || v.Everything {
		t.Fatal("contributor", v)
	}
	for _, bad := range []url.Values{{"badge": {"creator"}}, {"badge": {"tester"}}, {"badge": {"contributor"}, "note": {"<b>"}}, {"badge": {"contributor"}, "note": {strings.Repeat("x", 21)}}} {
		if c := act("give-badge", bad); c != 400 {
			t.Fatal(bad, c)
		}
	}
	if c := act("give-badge", url.Values{"badge": {"developer"}}); c != 303 {
		t.Fatal(c)
	}
	if v = f.progress("GET", mainProgress, b.JWT, nil, 200); v.Badge.ID != "developer" || !v.Everything || len(v.Owned) != total-heldVoyagers(f.s.prog) {
		t.Fatal("developers have every Voyager", v)
	}
	if v = f.progress("POST", "/v1/me/badge?channel=main", b.JWT, map[string]string{"badge": "none"}, 200); v.Badge.ID != "" || len(v.Badges) != 2 {
		t.Fatal("wear no badge", v)
	}
	if v = f.progress("POST", "/v1/me/badge?channel=main", b.JWT, map[string]string{"badge": "contributor"}, 200); v.Badge.ID != "contributor" {
		t.Fatal("wear another badge", v)
	}
	if c := act("take-badge", url.Values{"badge": {"developer"}}); c != 303 {
		t.Fatal(c)
	}
	if v = f.progress("GET", mainProgress, b.JWT, nil, 200); v.Everything {
		t.Fatal("badge taken", v)
	}
	if rows, e := f.s.search(b.Account.ID); e != nil || len(rows) != 1 || rows[0].Badges != "contributor: Sound" {
		t.Fatal(rows, e)
	}
}

// A Voyager released after unlocks: hidden on main until its day, open to
// everyone for two weeks, then a Key; founders don't get it for free.
func TestNewVoyager(t *testing.T) {
	f := setup(t, true)
	day := f.time.UTC().Truncate(24 * time.Hour).Add(48 * time.Hour)
	raw := strings.Replace(string(progressionJSON), `"voyagers": [`, `"voyagers": [{"id":"nova","class":"mage","added":"`+day.Format(time.DateOnly)+`"},`, 1)
	raw = strings.Replace(raw, `"founders_before": ""`, `"founders_before": "`+f.time.Add(time.Hour).UTC().Format(time.RFC3339)+`"`, 1)
	raw = strings.Replace(raw, `"main": false`, `"main": true`, 1)
	p, e := loadProgression([]byte(raw))
	if e != nil {
		t.Fatal(e)
	}
	f.s.prog = p
	a := f.player()
	v := f.progress("GET", mainProgress, a.JWT, nil, 200)
	if v.Badge.ID != "founder" || len(v.Owned) != len(p.Voyagers)-1-heldVoyagers(p) {
		t.Fatal("founders keep every Voyager from before", len(v.Owned))
	}
	if v.Open.has("nova") || slices.Contains(p.locked("main", f.time.Unix()), "nova") {
		t.Fatal("not out yet")
	}
	if !p.open("main", day.Unix()).has("nova") || !p.open("main", day.Unix()+13*86400).has("nova") {
		t.Fatal("two weeks open to everyone")
	}
	late := day.Unix()
	for range 6 {
		late += 14 * 86400
		if !p.open("main", late).has("nova") {
			break
		}
	}
	if !slices.Contains(p.locked("main", late), "nova") {
		t.Fatal("then it takes a Key")
	}
}

func TestCosmeticsAndLevel(t *testing.T) {
	f := setup(t, true)
	a := f.player()
	if l, e := f.s.accountLevel(f.s.db, a.Account.ID, "main"); l != 1 || e != nil {
		t.Fatal(l, e)
	}
	f.play("main", a.Account.ID, 0, 30, nil)
	if l, e := f.s.accountLevel(f.s.db, a.Account.ID, "main"); l != 3 || e != nil {
		t.Fatal(l, e)
	}
	give := func(kind string) error {
		return f.s.transact(t.Context(), func(tx *sql.Tx) error {
			return f.s.giveCosmetic(tx, a.Account.ID, "main", kind, "captain", "ranked_season", "s1:captain-banner")
		})
	}
	for range 2 {
		if e := give("banner"); e != nil {
			t.Fatal(e)
		}
	}
	if give("voyager") == nil {
		t.Fatal("a cosmetic can't be a Voyager")
	}
	var owned, noted int
	f.s.db.QueryRow("SELECT (SELECT COUNT(*) FROM owned_items),(SELECT COUNT(*) FROM progress_ledger WHERE kind='ranked_season')").Scan(&owned, &noted)
	if owned != 1 || noted != 1 {
		t.Fatal("given once", owned, noted)
	}
}

func heldVoyagers(p *progression) (n int) {
	for _, v := range p.Voyagers {
		if v.Held {
			n++
		}
	}
	return
}

// A held Voyager is on DEV only: LIVE never offers, locks or opens it.
func TestHeldVoyager(t *testing.T) {
	f := setup(t, true)
	raw := strings.Replace(string(progressionJSON), `"main": false`, `"main": true`, 1)
	p, e := loadProgression([]byte(raw))
	if e != nil {
		t.Fatal(e)
	}
	f.s.prog = p
	a := f.player()
	owned := f.progress("GET", mainProgress, a.JWT, nil, 200).Owned
	held := 0
	for _, v := range p.Voyagers {
		if !v.Held {
			continue
		}
		held++
		seen := false
		for week := range int64(60) {
			now := f.time.Unix() + week*7*86400
			if p.open("main", now).has(v.ID) || slices.Contains(p.locked("main", now), v.ID) {
				t.Fatal(v.ID, "is on LIVE in week", week)
			}
			seen = seen || p.open("dev", now).has(v.ID)
		}
		if !seen || slices.Contains(owned, v.ID) {
			t.Fatal(v.ID, "belongs on DEV only")
		}
	}
	if held == 0 {
		t.Skip("no Voyager is held right now")
	}
	for _, bad := range []string{`"held": true, "added": "2027-04-01"`, ``} {
		text := strings.Replace(raw, `"held": true`, bad, 1)
		if bad == "" {
			text = strings.Replace(raw, `{"id": "vesper", "class": "marksman"}`, `{"id": "vesper", "class": "marksman", "held": true}`, 1)
		}
		if _, e := loadProgression([]byte(text)); e == nil {
			t.Fatal("held and out at once")
		}
	}
}

func TestMidweekRotation(t *testing.T) {
	start := time.Date(2027, 4, 8, 0, 0, 0, 0, time.UTC)
	p := progression{NewOpenDays: 14, RotationClass: 2, classes: []string{"mage"}, rotationByClass: map[string][]string{"mage": {"a", "b"}}}
	p.Voyagers = []progressionVoyager{{ID: "b", added: start.AddDate(0, 0, -14)}}
	end := start.Unix()
	if !slices.Equal(p.open("main", end-1).Rotation, p.open("main", end).Rotation) || p.open("main", end).has("b") || !p.open("main", p.weekEnds(end)).has("b") {
		t.Fatal("rotation must wait for weekly reset")
	}
}
