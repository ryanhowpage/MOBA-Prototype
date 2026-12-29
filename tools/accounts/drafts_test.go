package main

import (
	"context"
	"encoding/json"
	"os"
	"slices"
	"strconv"
	"strings"
	"testing"
	"time"
)

func (f *fixture) draftCall(p sessionResult, path string, data any, code int) draftView {
	f.t.Helper()
	w := f.request("POST", "/v1/drafts"+path+"?channel=dev", p.JWT, data)
	if w.Code != code {
		f.t.Fatalf("%s: expected HTTP %d, got %d %s", path, code, w.Code, w.Body)
	}
	var out draftView
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		f.t.Fatal(e)
	}
	return out
}

func (f *fixture) myDrafts(p sessionResult) []draftRow {
	f.t.Helper()
	w := f.request("GET", "/v1/drafts?channel=dev", p.JWT, nil)
	expect(f.t, w, 200)
	var out struct{ Drafts []draftRow }
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		f.t.Fatal(e)
	}
	return out.Drafts
}

// tester signs in someone with the DEV Tester role.
func (f *fixture) tester(id, name string) sessionResult {
	f.discordID.Store(id)
	f.discordName = name
	f.roleCase.Store("member")
	return f.login()
}

type duel struct {
	f    *fixture
	code string
	who  [2]sessionResult
	gone [2]bool // not asking
	// hover is what each captain keeps telling the service.
	hover [2]string
}

func (f *fixture) duel(settings fields) *duel {
	f.t.Helper()
	d := &duel{f: f, who: [2]sessionResult{f.tester("1", "Ada"), f.tester("2", "Bea")}}
	d.code = f.draftCall(d.who[0], "", settings, 200).Code
	if v := f.draftCall(d.who[1], "/"+strings.ToLower(d.code)+"/join", fields{}, 200); v.You != 1 || len(v.Captains) != 2 {
		f.t.Fatal("the second person is the other captain", v)
	}
	return d
}

func (d *duel) do(captain int, action string, data fields, code int) draftView {
	d.f.t.Helper()
	return d.f.draftCall(d.who[captain], "/"+d.code+"/"+action, data, code)
}

func (d *duel) look(captain int) draftView {
	d.f.t.Helper()
	return d.f.draftCall(d.who[captain], "/"+d.code, fields{"hover": d.hover[captain]}, 200)
}

// wait lets seconds go by with everyone who is there asking.
func (d *duel) wait(n int) {
	d.f.t.Helper()
	for range n {
		d.f.time = d.f.time.Add(time.Second)
		for i := range d.who {
			if !d.gone[i] {
				d.look(i)
			}
		}
		if e := d.f.s.draftsTick(); e != nil {
			d.f.t.Fatal(e)
		}
	}
}

// start readies both captains and settles First Selection: the holder takes
// Blue, the other one drafts first. It returns who has First Selection.
func (d *duel) start() int {
	d.f.t.Helper()
	d.do(0, "ready", fields{"ready": true}, 200)
	v := d.do(1, "ready", fields{"ready": true}, 200)
	if v.Phase != draftSelectPhase || v.Chooser != v.Holder {
		d.f.t.Fatal("First Selection starts when both are ready", v)
	}
	holder := v.Holder
	d.do(1-holder, "choose", fields{"choice": "blue"}, 409)
	v = d.do(holder, "choose", fields{"choice": "blue"}, 200)
	if v.Chooser != 1-holder || !slices.Equal(v.Options, []string{"first", "second"}) {
		d.f.t.Fatal("the other captain gets the rest", v)
	}
	d.do(1-holder, "choose", fields{"choice": "red"}, 409)
	v = d.do(1-holder, "choose", fields{"choice": "first"}, 200)
	if g := v.Games[len(v.Games)-1]; v.Phase != draftDraftPhase || g.Blue != holder || g.First != 1-holder {
		d.f.t.Fatal("sides and order", v)
	}
	return holder
}

// draft locks in whatever is free until the game is drafted.
func (d *duel) draft() draftView {
	d.f.t.Helper()
	v := d.look(0)
	for v.Phase == draftDraftPhase {
		room := d.f.s.drafts.rooms[d.code]
		step := len(v.Games[len(v.Games)-1].Steps)
		v = d.do(v.Order[step][0], "lock", fields{"game": len(v.Games), "step": step, "id": d.f.s.freeVoyagers(room)[0]}, 200)
	}
	return v
}

func TestDraftOrder(t *testing.T) {
	raw, e := os.ReadFile("testdata/draft_order.json")
	if e != nil {
		t.Fatal(e)
	}
	var want map[string]string
	if e = json.Unmarshal(raw, &want); e != nil || len(want) != len(draftFormats) {
		t.Fatal("a line per format", e)
	}
	for id, format := range draftFormats {
		words := []string{}
		for _, turn := range format.turns() {
			word := strconv.Itoa(turn.team)
			if turn.ban {
				word += "b"
			}
			words = append(words, word)
		}
		if got := strings.Join(words, " "); got != want[id] {
			t.Fatalf("%s: %s, want %s", id, got, want[id])
		}
	}
}

func TestDraftSeries(t *testing.T) {
	f := setup(t, true)
	d := f.duel(fields{"format": "t3", "best": 3, "fearless": true, "timer": "none"})
	watcher := f.tester("3", "Cyd")
	if v := f.draftCall(watcher, "/"+d.code+"/join", fields{}, 200); v.You != -1 || !slices.Equal(v.Watching, []string{"Cyd"}) {
		t.Fatal("the third person watches", v)
	}
	f.draftCall(watcher, "/"+d.code+"/ready", fields{"ready": true}, 403)

	holder := d.start()
	first := 1 - holder
	lock := func(captain, step int, id string, code int) draftView {
		t.Helper()
		return d.do(captain, "lock", fields{"game": 1, "step": step, "id": id}, code)
	}
	lock(holder, 0, "ion", 409) // not their turn
	lock(first, 1, "ion", 409)  // not that turn
	lock(first, 0, "nobody", 409)
	lock(first, 0, "ion", 200)
	lock(first, 0, "coil", 409) // sent twice
	lock(holder, 1, "ion", 409) // banned

	// What a captain hovers stays between them and the service.
	d.hover[holder] = "coil"
	d.look(holder)
	for _, p := range []sessionResult{d.who[first], watcher} {
		w := f.request("POST", "/v1/drafts/"+d.code+"?channel=dev", p.JWT, fields{})
		if strings.Contains(w.Body.String(), "coil") {
			t.Fatal("a hover was told", w.Body)
		}
	}
	v := d.draft()
	if v.Phase != draftResultPhase || len(v.Games[0].Picks[0]) != 3 || len(v.Games[0].Picks[1]) != 3 {
		t.Fatal("game 1 is drafted", v)
	}

	d.do(0, "result", fields{"game": 1, "winner": 0}, 200)
	if v = d.do(1, "result", fields{"game": 1, "winner": 1}, 200); v.Phase != draftResultPhase || *v.Claim != (draftClaim{1, 1}) {
		t.Fatal("they disagree", v)
	}
	if v = d.do(0, "result", fields{"game": 1, "winner": 1}, 200); v.Phase != draftNextPhase || v.Captains[1].Wins != 1 {
		t.Fatal("now they agree", v)
	}
	if rows := f.myDrafts(d.who[0]); len(rows) != 1 || rows[0].Opponent != "Bea" || rows[0].Wins != [2]int{0, 1} || rows[0].Game != 2 || !rows[0].YourTurn {
		t.Fatal("Your Drafts", rows)
	}
	if len(f.myDrafts(watcher)) != 0 {
		t.Fatal("watching isn't your draft")
	}

	if d.start() != 0 {
		t.Fatal("the loser gets First Selection")
	}
	// Bea drafts first. Bans aren't limited, picks are, and only for the
	// captain who played that Voyager.
	mine, theirs := v.Games[0].Picks[1][0], v.Games[0].Picks[0][0]
	d.do(1, "lock", fields{"game": 2, "step": 0, "id": v.Games[0].Picks[1][1]}, 200)
	d.do(0, "lock", fields{"game": 2, "step": 1, "id": "ion"}, 200)
	d.do(1, "lock", fields{"game": 2, "step": 2, "id": mine}, 409)
	d.do(1, "lock", fields{"game": 2, "step": 2, "id": theirs}, 200)
	d.do(0, "lock", fields{"game": 2, "step": 3, "id": mine}, 200)
	d.draft()
	d.do(0, "result", fields{"game": 2, "winner": 1}, 200)
	if v = d.do(1, "result", fields{"game": 2, "winner": 1}, 200); v.Phase != draftDonePhase {
		t.Fatal("two wins take a Bo3", v)
	}
	d.do(0, "ready", fields{"ready": true}, 200)
	if v = d.do(1, "ready", fields{"ready": true}, 200); v.Phase != draftDonePhase || len(v.Games) != 2 {
		t.Fatal("it is over", v)
	}

	// A finished draft can be looked back at, for a month.
	f.time = f.time.Add(20 * 24 * time.Hour)
	d.who[0] = f.tester("1", "Ada")
	if e := f.s.draftsTick(); e != nil || len(f.s.drafts.rooms) != 0 {
		t.Fatal("nobody is looking", e)
	}
	if e := f.s.tidyDrafts(context.Background()); e != nil {
		t.Fatal(e)
	}
	if rows := f.myDrafts(d.who[0]); len(rows) != 1 || !rows[0].Done || rows[0].YourTurn {
		t.Fatal(rows)
	}
	if v = d.look(0); len(v.Games) != 2 || v.Captains[1].Name != "Bea" || v.Captains[1].Here {
		t.Fatal(v)
	}
}

func TestDraftClocks(t *testing.T) {
	f := setup(t, true)
	d := f.duel(fields{"format": "t3", "best": 1, "fearless": true, "timer": "tournament"})
	d.do(0, "ready", fields{"ready": true}, 200)
	v := d.do(1, "ready", fields{"ready": true}, 200)
	if v.Left != 30 || !v.Running || v.Fearless {
		t.Fatal(v)
	}
	holder := v.Holder
	// Nobody chooses: the holder drafts first and the other one gets Blue.
	d.wait(30)
	if v = d.look(0); v.Choice != "first" || v.Chooser != 1-holder {
		t.Fatal(v)
	}
	d.wait(30)
	if v = d.look(0); v.Phase != draftDraftPhase || v.Games[0].First != holder || v.Games[0].Blue != 1-holder || v.Left != 30 {
		t.Fatal(v)
	}
	// Two missed bans are skipped.
	d.hover[holder] = "ion"
	d.wait(60)
	if v = d.look(0); !slices.Equal(v.Games[0].Steps, []string{"", ""}) || v.Left != 65 {
		t.Fatal(v)
	}
	// A pick runs into the extra time, then locks the hovered Voyager.
	d.wait(75)
	if v = d.look(1); v.Left != 0 || v.Captains[holder].Reserve != 50 || len(v.Games[0].Steps) != 2 {
		t.Fatal(v)
	}
	d.wait(50)
	if v = d.look(1); v.Games[0].Picks[holder][0] != "ion" || v.Left != 65 {
		t.Fatal(v)
	}
	// With nothing usable hovered it is a random one.
	d.hover[1-holder] = "ion"
	d.wait(125)
	if v = d.look(1); len(v.Games[0].Picks[1-holder]) != 1 || v.Games[0].Picks[1-holder][0] == "ion" || v.Games[0].Picks[1-holder][0] == "" {
		t.Fatal(v)
	}
	// The extra time is spent: the next pick gets 65 seconds.
	d.wait(65)
	if v = d.look(1); len(v.Games[0].Picks[1-holder]) != 2 {
		t.Fatal(v)
	}
}

func TestDraftLostConnection(t *testing.T) {
	f := setup(t, true)
	d := f.duel(fields{"format": "t5", "best": 5, "fearless": true, "timer": "fast"})
	first := 1 - d.start()
	d.wait(5)
	// Silent for ten seconds: paused, for two minutes a game.
	d.gone[first] = true
	d.wait(10)
	v := d.look(1 - first)
	left := v.Left
	if v.Captains[first].Here || v.Running || left > 7 || left < 5 {
		t.Fatal(v)
	}
	d.wait(60)
	if v = d.look(1 - first); v.Left != left || v.Captains[first].Pause > 61 || v.Captains[first].Pause < 58 {
		t.Fatal(v)
	}
	d.gone[first] = false
	d.wait(1)
	if v = d.look(1 - first); !v.Captains[first].Here || !v.Running {
		t.Fatal(v)
	}
	// The pause is used up: the clock runs without them.
	d.gone[first] = true
	d.wait(90)
	if v = d.look(1 - first); v.Captains[first].Pause != 0 || !v.Running || len(v.Games[0].Steps) == 0 {
		t.Fatal(v)
	}
	// Both leave: nothing runs until both are back, a day later at most.
	d.gone = [2]bool{true, true}
	d.do(1-first, "leave", fields{}, 200)
	steps := len(v.Games[0].Steps)
	d.wait(100)
	if len(f.s.drafts.rooms) != 0 {
		t.Fatal("still in memory")
	}
	f.time = f.time.Add(20 * time.Hour)
	d.who = [2]sessionResult{f.tester("1", "Ada"), f.tester("2", "Bea")}
	d.gone[first] = false
	d.wait(200)
	if v = d.look(first); !v.Parked || v.Running || len(v.Games[0].Steps) != steps {
		t.Fatal(v)
	}
	d.gone[1-first] = false
	d.wait(2)
	if v = d.look(first); v.Parked || !v.Running {
		t.Fatal(v)
	}

	// The service restarts: nothing is lost.
	again, e := openService(f.s.cfg)
	if e != nil {
		t.Fatal(e)
	}
	defer again.db.Close()
	f.s.db.Close()
	again.now = f.s.now
	f.s, f.h = again, again.routes()
	d.wait(1)
	if v = d.look(first); len(v.Games[0].Steps) != steps || !v.Running {
		t.Fatal(v)
	}
}

func TestDraftDoors(t *testing.T) {
	f := setup(t, true)
	a, b, c := f.tester("1", "Ada"), f.tester("2", "Bea"), f.tester("3", "Cyd")
	f.draftCall(a, "", fields{"format": "delta", "best": 1, "timer": "none"}, 400)
	f.draftCall(a, "", fields{"format": "t5", "best": 2, "timer": "none"}, 400)
	f.draftCall(a, "", fields{"format": "t5", "best": 1, "timer": "slow"}, 400)
	f.draftCall(a, "/ABC", fields{}, 404)
	f.draftCall(a, "/ABCDEF", fields{}, 404)
	f.draftCall(f.as("9", "Guest"), "", fields{"format": "t5", "best": 1, "timer": "none"}, 403)
	expect(t, f.request("POST", "/v1/drafts?channel=dev", "", fields{}), 401)
	if len(f.s.drafts.rooms) != 0 {
		t.Fatal("wrong codes stay in memory")
	}

	single := fields{"format": "t5", "best": 1, "timer": "none"}
	code := f.draftCall(a, "", single, 200).Code
	w := f.request("POST", "/v1/drafts/"+code+"?channel=main", b.JWT, fields{})
	expect(t, w, 409)

	// Only looking doesn't take the seat, and leaving gives it back.
	if v := f.draftCall(b, "/"+code, fields{}, 200); v.You != -1 {
		t.Fatal(v)
	}
	if v := f.draftCall(b, "/"+code+"/join", fields{}, 200); v.You != 1 || len(v.Watching) != 0 {
		t.Fatal(v)
	}
	f.draftCall(b, "/"+code+"/leave", fields{}, 200)
	if v := f.draftCall(c, "/"+code+"/join", fields{}, 200); v.You != 1 || v.Captains[1].Name != "Cyd" {
		t.Fatal(v)
	}
	f.draftCall(c, "/"+code+"/leave", fields{}, 200)

	// A player blocked by a captain can't find the draft.
	f.act(a, "block", id(b), 200)
	f.draftCall(b, "/"+code+"/join", fields{}, 404)
	f.draftCall(b, "/"+code, fields{}, 404)

	// Leaving a draft nobody joined ends it.
	f.draftCall(a, "/"+code+"/leave", fields{}, 200)
	f.draftCall(a, "/"+code, fields{}, 404)
	for range draftMaxOpen {
		code = f.draftCall(a, "", single, 200).Code
	}
	f.draftCall(a, "", single, 409)
	f.time = f.time.Add(25 * time.Hour)
	a = f.tester("1", "Ada")
	if len(f.myDrafts(a)) != 0 {
		t.Fatal("open drafts last a day")
	}
	_ = f.s.draftsTick()
	f.draftCall(a, "/"+code, fields{}, 404)
	if e := f.s.tidyDrafts(context.Background()); e != nil {
		t.Fatal(e)
	}
	if n, e := count(f.s.db, "SELECT COUNT(*) FROM drafts"); e != nil || n != 0 {
		t.Fatal(n, e)
	}
	f.draftCall(a, "", single, 200)
}

func TestDraftInvite(t *testing.T) {
	f := setup(t, true)
	a, b, c := f.tester("1", "Ada"), f.tester("2", "Bea"), f.tester("3", "Cyd")
	invites := func(p sessionResult) []string {
		t.Helper()
		w := f.request("POST", "/v1/social?channel=dev", p.JWT, inMenu)
		expect(t, w, 200)
		var out struct{ Drafts []socialDraft }
		if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
			t.Fatal(e)
		}
		codes := []string{}
		for _, i := range out.Drafts {
			codes = append(codes, i.Name+" "+i.Code)
		}
		return codes
	}
	code := f.draftCall(a, "", fields{"format": "t5", "best": 1, "timer": "none"}, 200).Code
	ask := func(p, to sessionResult, status int) {
		t.Helper()
		f.draftCall(p, "/"+code+"/invite", id(to), status)
	}
	ask(a, b, 403)
	f.act(a, "request", id(b), 200)
	f.act(b, "accept", id(a), 200)
	ask(a, b, 409) // offline
	invites(b)
	ask(c, b, 403)
	ask(a, b, 200)
	if got := invites(b); !slices.Equal(got, []string{"Ada " + code}) {
		t.Fatal(got)
	}
	f.draftCall(b, "/"+code+"/dismiss", fields{}, 200)
	if len(invites(b)) != 0 {
		t.Fatal("dismissed")
	}
	ask(a, b, 200)
	f.draftCall(b, "/"+code+"/join", fields{}, 200)
	if len(invites(b)) != 0 {
		t.Fatal("answered")
	}
	ask(a, b, 409) // already here
	f.time = f.time.Add(inviteSeconds * time.Second)
	if e := f.s.tidyDrafts(context.Background()); e != nil || len(f.s.drafts.invites) != 0 {
		t.Fatal("old invites", e)
	}

	// Deleting an account takes its drafts along, also from memory.
	a2, e := f.s.getAccount(f.s.db, b.Account.ID)
	if e != nil {
		t.Fatal(e)
	}
	tx, e := f.s.db.Begin()
	if e != nil {
		t.Fatal(e)
	}
	if e = f.s.deleteAccount(tx, a2); e != nil {
		t.Fatal(e)
	}
	if e = tx.Commit(); e != nil {
		t.Fatal(e)
	}
	f.draftCall(a, "/"+code+"/ready", fields{"ready": true}, 404)
	f.s.forgetDrafts(b.Account.ID)
	f.nowhere(b.Account.ID)
	if len(f.s.drafts.rooms) != 0 {
		t.Fatal("still in memory")
	}
}

// load is a game server asking for (or keeping) the last drafted game.
func (d *duel) load(captain, code int, more fields) draftLineup {
	d.f.t.Helper()
	ask := fields{"code": d.code, "account": d.who[captain].Account.ID, "instance": "beta"}
	for k, v := range more {
		ask[k] = v
	}
	w := d.f.request("POST", "/v1/draft-matches", "", ask)
	if w.Code != code {
		d.f.t.Fatalf("expected HTTP %d, got %d %s", code, w.Code, w.Body)
	}
	var out draftLineup
	if e := json.Unmarshal(w.Body.Bytes(), &out); e != nil {
		d.f.t.Fatal(e)
	}
	return out
}

// played reports a match of this draft's game that Blue or Red won.
func (d *duel) played(side, game int, present ...int) string {
	d.f.t.Helper()
	there := []string{}
	for _, i := range present {
		there = append(there, d.who[i].Account.ID)
	}
	id := newUUID()
	m := fields{"match_id": id, "instance": "beta", "map": "prime", "finished_at": d.f.time.UTC().Format(time.RFC3339), "team_size": 3, "duration_seconds": 1500,
		"winner": side, "protocol": 1, "teams": []any{fields{"team": 0, "players": []any{}}},
		"captain_draft": fields{"code": d.code, "game": game, "by": d.who[present[0]].Account.ID, "present": there}}
	expect(d.f.t, d.f.request("POST", "/v1/matches", "", m), 201)
	expect(d.f.t, d.f.request("POST", "/v1/matches", "", m), 200)
	return id
}

func TestDraftMatch(t *testing.T) {
	f := setup(t, true)
	d := f.duel(fields{"format": "t3", "best": 5, "fearless": true, "timer": "none"})
	d.load(0, 409, nil)
	d.start()
	d.load(0, 409, nil)
	v := d.draft()
	g := v.Games[0]

	l := d.load(1, 200, nil)
	if l.Size != 3 || l.Best != 5 || l.Game != 1 || l.Captains[0].Account != d.who[g.Blue].Account.ID || l.Captains[1].Name != v.Captains[1-g.Blue].Name {
		t.Fatal("the lineup is Blue first", l)
	}
	steps := []string{}
	for side := range 2 {
		if !slices.Equal(l.Picks[side], g.Picks[g.Blue^side]) || len(l.Bans[side]) != 2 {
			t.Fatal("picks and bans per side", l)
		}
		steps = append(append(steps, l.Picks[side]...), l.Bans[side]...)
		for _, id := range l.Bans[side] {
			at := slices.Index(g.Steps, id)
			if v.Order[at] != [2]int{g.Blue ^ side, 1} {
				t.Fatal("a ban on the wrong side", l, g)
			}
		}
	}
	slices.Sort(steps)
	if want := slices.Sorted(slices.Values(g.Steps)); !slices.Equal(steps, want) {
		t.Fatal("the whole draft is there", steps, want)
	}

	// Both captains see that a server has it, until it goes quiet or lets go.
	if m := d.look(0).Match; m == nil || m.By != 1 || m.Bots || m.Playing {
		t.Fatal("the other captain sees it", m)
	}
	d.load(1, 200, fields{"bots": true, "playing": true, "game": 1})
	if m := d.look(0).Match; m == nil || !m.Bots || !m.Playing {
		t.Fatal("the match started", m)
	}
	d.wait(draftMatchSeconds)
	if m := d.look(0).Match; m != nil {
		t.Fatal("a silent server lost it", m)
	}
	d.load(1, 200, nil)
	d.load(1, 200, fields{"over": true})
	if m := d.look(0).Match; m != nil {
		t.Fatal("the draft was removed", m)
	}
	d.load(0, 409, fields{"game": 2})

	// Nobody else can load it, and only game servers can ask.
	ask := fields{"code": d.code, "account": f.tester("3", "Cyd").Account.ID, "instance": "beta"}
	expect(t, f.request("POST", "/v1/draft-matches", "", ask), 403)
	ask["account"] = ""
	expect(t, f.request("POST", "/v1/draft-matches", "", ask), 403)
	ask["account"], ask["instance"] = d.who[0].Account.ID, "main"
	expect(t, f.request("POST", "/v1/draft-matches", "", ask), 409)
	ask["code"], ask["instance"] = "ZZZZZZ", "beta"
	expect(t, f.request("POST", "/v1/draft-matches", "", ask), 404)
	expect(t, f.request("POST", "/v1/draft-matches/", "", ask), 404)

	// Both captains were there: it counts at once, however often it is sent.
	d.load(0, 200, nil)
	id := d.played(1, 1, 0, 1)
	v = d.look(0)
	if v.Phase != draftNextPhase || v.Games[0].Winner != 1-g.Blue || v.Match != nil || v.Captains[1-g.Blue].Wins != 1 {
		t.Fatal("Red won", v)
	}
	var stored string
	if e := f.s.db.QueryRow("SELECT result_json FROM matches WHERE id=?", id).Scan(&stored); e != nil || strings.Contains(stored, "captain_draft") || !strings.Contains(stored, `"team_size":3`) {
		t.Fatal("who watched isn't kept", stored, e)
	}

	// Only one was there: the other captain has to agree.
	d.start()
	v = d.draft()
	d.played(0, 1, 0, 1) // the last game's match, reported late
	d.played(0, 2, 0)
	g = v.Games[1]
	if v = d.look(1); v.Phase != draftResultPhase || v.Claim == nil || v.Claim.By != 0 || v.Claim.Winner != g.Blue {
		t.Fatal("a claim", v)
	}
	d.do(1, "result", fields{"game": 2, "winner": g.Blue}, 200)

	// The captains settle it by hand while the match runs.
	d.start()
	d.draft()
	d.load(0, 200, nil)
	d.do(0, "result", fields{"game": 3, "winner": 0}, 200)
	v = d.do(1, "result", fields{"game": 3, "winner": 0}, 200)
	if v.Phase == draftResultPhase || v.Match != nil {
		t.Fatal("settled by hand", v)
	}
	d.load(0, 409, fields{"game": 3})
	d.played(1, 3, 0, 1)
	if v = d.look(0); v.Games[2].Winner != 0 {
		t.Fatal("the late match changes nothing", v)
	}
	if e := f.s.tidyDrafts(context.Background()); e != nil {
		t.Fatal(e)
	}
}

func TestDraftMatchLaterAndAlone(t *testing.T) {
	f := setup(t, true)
	d := f.duel(fields{"format": "t5", "best": 1, "fearless": false, "timer": "none"})
	d.start()
	g := d.draft().Games[0]
	d.load(0, 200, nil)
	// Everyone plays, so nobody looks at the draft and it leaves the memory.
	d.gone = [2]bool{true, true}
	d.wait(draftIdleMs/1000 + 1)
	if len(f.s.drafts.rooms) != 0 {
		t.Fatal("still in memory")
	}
	d.load(0, 200, fields{"playing": true, "game": 1})
	d.played(0, 1, 1, 0)
	if v := d.look(0); v.Phase != draftDonePhase || v.Games[0].Winner != g.Blue {
		t.Fatal("a single game ends the draft", v)
	}
	// A deleted draft doesn't hold up the report.
	d.code = "ZZZZZZ"
	d.played(0, 1, 0, 1)
}

// The captain who loaded the draft left before the match: the one who played
// can't settle it alone.
func TestDraftMatchLoaderGone(t *testing.T) {
	f := setup(t, true)
	d := f.duel(fields{"format": "t3", "best": 5, "fearless": true, "timer": "none"})
	d.start()
	g := d.draft().Games[0]
	d.load(0, 200, nil)
	m := fields{"match_id": newUUID(), "instance": "beta", "map": "prime", "finished_at": f.time.UTC().Format(time.RFC3339), "team_size": 3, "duration_seconds": 1500,
		"winner": 0, "protocol": 1, "teams": []any{fields{"team": 0, "players": []any{}}},
		"captain_draft": fields{"code": d.code, "game": 1, "by": d.who[0].Account.ID, "present": []string{d.who[1].Account.ID}}}
	expect(t, f.request("POST", "/v1/matches", "", m), 201)
	if v := d.look(0); v.Phase != draftResultPhase || v.Claim == nil || v.Claim.By != 1 || v.Claim.Winner != g.Blue {
		t.Fatal("the other captain has to agree", v)
	}
}
