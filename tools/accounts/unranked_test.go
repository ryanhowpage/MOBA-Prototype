package main

import (
	"encoding/json"
	"fmt"
	"testing"
	"testing/synctest"
	"time"
)

// unrankedSetup opens the DEV unranked queue in memory. Ranked stays closed.
func unrankedSetup(t *testing.T, n int) *rankedFixture {
	f := rankedSetup(t, n)
	c := f.s.rules.Channels["dev"]
	c.Open, c.Unranked = false, true
	f.s.rules.Channels["dev"] = c
	return f
}

type serverReply struct {
	Open, Wanted, Held bool
	Match              string
}

func (f *rankedFixture) ask(idle bool) (r serverReply) {
	f.t.Helper()
	if json.Unmarshal(f.server("POST", "/v1/ranked/servers", map[string]any{"address": "192.0.2.9:7778", "instance": "beta", "idle": idle}, 200), &r) != nil {
		f.t.Fatal("server reply")
	}
	return
}
func (f *rankedFixture) queueUnranked(players ...int) {
	f.t.Helper()
	for _, i := range players {
		f.call(i, "POST", "queue", map[string]string{"mode": "unranked"}, 200)
	}
}

func TestQueueProtocol(t *testing.T) {
	f := unrankedSetup(t, 2)
	server := func(version int) {
		f.server("POST", "/v1/ranked/servers", map[string]any{"address": "192.0.2.9:7778", "instance": "beta", "idle": true, "protocol": version}, 200)
	}
	server(146)
	f.queueUnranked(0) // Before 147 a missing field still works.
	server(147)
	f.tick()
	if q := f.me(0).Queue; q.State != "idle" || q.Note != "update" {
		t.Fatalf("legacy client at rollout: %+v", q)
	}
	f.call(0, "POST", "queue", map[string]any{"mode": "unranked"}, 409)
	f.call(0, "POST", "queue", map[string]any{"mode": "unranked", "protocol": 146}, 409)
	f.party(0, 1)
	current := map[string]any{"mode": "unranked", "protocol": 147}
	f.call(0, "POST", "queue", current, 409)
	expect(t, f.request("GET", "/v1/ranked/me?channel=dev&protocol=146", f.jwt[1], nil), 200)
	f.call(0, "POST", "queue", current, 409)
	expect(t, f.request("GET", "/v1/ranked/me?channel=dev&protocol=147", f.jwt[1], nil), 200)
	f.call(0, "POST", "queue", current, 200)
	f.s.rules.Unranked.BotsAfterSeconds = 0
	f.tick()
	f.call(0, "POST", "accept", nil, 200)
	server(148)
	f.call(1, "POST", "accept", nil, 409) // Before the next tick.
	f.tick()
	for i := range f.jwt {
		r := f.me(i)
		if r.Queue.State != "idle" || r.Queue.Note != "update" || r.Unranked.Until != 0 {
			t.Fatalf("offer across update: %+v", r)
		}
	}
}

// wait lets time pass while everyone's game and the server stay in touch.
func (f *rankedFixture) wait(d time.Duration, idle bool) {
	f.t.Helper()
	for end := f.time.Add(d); f.time.Before(end); {
		f.time = f.time.Add(10 * time.Second)
		for i := range f.jwt {
			f.me(i)
		}
		f.ask(idle)
		f.tick()
	}
}

func (f *rankedFixture) party(leader int, friends ...int) {
	f.t.Helper()
	for i := range f.jwt {
		f.me(i)
	}
	for _, i := range friends {
		f.call(leader, "POST", "pair", map[string]string{"action": "invite", "name": fmt.Sprintf("Pilot %c", 'A'+i)}, 200)
		f.call(i, "POST", "pair", map[string]string{"action": "accept"}, 200)
	}
}

// begin accepts for these players and lets the server take the match.
func (f *rankedFixture) begin(players ...int) (string, rosterReply) {
	f.t.Helper()
	for _, i := range players {
		f.call(i, "POST", "accept", nil, 200)
	}
	for range 200 {
		if got := f.ask(true); got.Match != "" {
			r := f.roster(got.Match)
			for range 200 {
				if q := f.me(players[0]).Queue; q.State == "ready" {
					if q.Match != got.Match || q.Mode != "unranked" || q.Address != "192.0.2.9:7778" {
						f.t.Fatalf("ready %+v", q)
					}
					return got.Match, r
				}
				time.Sleep(5 * time.Millisecond)
			}
		}
		time.Sleep(5 * time.Millisecond)
	}
	f.t.Fatal("the server never got its match")
	return "", rosterReply{}
}

// Unranked is open on both channels, ranked on neither.
func TestUnrankedChannels(t *testing.T) {
	f := &rankedFixture{fixture: setup(t, true)}
	for _, channel := range []string{"dev", "main"} {
		if c := f.s.rules.Channels[channel]; !c.Unranked || c.Open {
			t.Fatalf("%s ships with %+v", channel, c)
		}
	}
	in := f.login()
	var got rankedStatusReply
	w := f.request("GET", "/v1/ranked/me?channel=main", in.JWT, nil)
	expect(t, w, 200)
	if json.Unmarshal(w.Body.Bytes(), &got) != nil || got.Open || !got.Unranked.Open {
		t.Fatalf("main must ship with only unranked open: %s", w.Body)
	}
	expect(t, f.request("POST", "/v1/ranked/queue?channel=main", in.JWT, map[string]string{"mode": "unranked"}), 200)
	expect(t, f.request("POST", "/v1/ranked/leave?channel=main", in.JWT, nil), 200)
	expect(t, f.request("POST", "/v1/ranked/queue?channel=main", in.JWT, map[string]string{"mode": "ranked"}), 403)
	var r serverReply
	b := f.server("POST", "/v1/ranked/servers", map[string]any{"address": "192.0.2.9:7777", "instance": "main", "idle": true}, 200)
	if json.Unmarshal(b, &r) != nil || !r.Open || r.Wanted || r.Match != "" {
		t.Fatalf("main servers must be open with nobody waiting: %s", b)
	}
}

func TestUnrankedClosed(t *testing.T) {
	f := rankedSetup(t, 1)
	c := f.s.rules.Channels["dev"]
	c.Unranked = false
	f.s.rules.Channels["dev"] = c
	if f.me(0).Unranked.Open || f.ask(true).Open {
		t.Fatal("unranked must be closed")
	}
	f.call(0, "POST", "queue", map[string]string{"mode": "unranked"}, 403)
	f.call(0, "POST", "queue", map[string]string{"mode": "other"}, 400)
}

func TestUnrankedMatchWithBots(t *testing.T) {
	f := unrankedSetup(t, 3)
	f.call(0, "POST", "queue", nil, 403) // ranked is its own switch
	f.queueUnranked(0, 1, 2)
	f.wait(170*time.Second, true)
	if got := f.me(0); got.Queue.State != "queued" || got.Queue.Mode != "unranked" || got.Unranked.Searching != 3 || !got.Unranked.Free {
		t.Fatalf("too early for bots: %+v", got)
	}
	f.wait(20*time.Second, true)
	if got := f.me(0).Queue; got.State != "found" || got.Needed != 3 || got.Bots != 7 {
		t.Fatalf("offer %+v", got)
	}
	match, r := f.begin(0, 1, 2)
	teams := [2]int{}
	for _, s := range r.Seats {
		if s.Seat != teams[s.Team] || s.Rank != -1 {
			t.Fatalf("seat %+v", s)
		}
		teams[s.Team]++
	}
	if max(teams[0], teams[1]) != 2 || teams[0]+teams[1] != 3 || len(r.Held) != 0 {
		t.Fatal("teams", teams, r.Held)
	}
	f.call(0, "POST", "queue", map[string]string{"mode": "unranked"}, 409)
	f.report(match, 0, map[string]float64{f.id[1]: 400})
	if got := f.me(0); got.Queue.State != "idle" || got.Last != nil || got.Unranked.Penalty != "" {
		t.Fatalf("after the match: %+v", got)
	}
	got := f.me(1)
	if got.Unranked.Penalty != "quit" || got.Unranked.Until != f.time.Unix()+300 || got.You.Matches != 0 {
		t.Fatalf("leaver: %+v", got)
	}
	f.call(1, "POST", "queue", map[string]string{"mode": "unranked"}, 403)
	if f.player(f.id[1]).Rating != 1500 {
		t.Fatal("a match with bots moves no rating")
	}
	if f.ask(true).Match != "" {
		t.Fatal("the server is free again")
	}
}

func TestUnrankedNeedsFreeServer(t *testing.T) {
	f := unrankedSetup(t, 2)
	f.queueUnranked(0, 1)
	f.wait(200*time.Second, false) // people sit in its lobby
	if got := f.me(0); got.Queue.State != "queued" || got.Unranked.Free {
		t.Fatalf("no server is free: %+v", got)
	}
	if !f.ask(false).Wanted {
		t.Fatal("the lobby must hear that players wait")
	}
	f.ask(true)
	f.tick()
	if f.me(0).Queue.State != "found" {
		t.Fatal("a free server starts the match")
	}
	// The server dies before it takes the match: everyone keeps their place.
	f.time = f.time.Add(13 * time.Second)
	f.call(0, "POST", "accept", nil, 200)
	note := f.call(1, "POST", "accept", nil, 200).Queue.Note
	for range 200 {
		if f.me(0).Queue.State == "queued" {
			break
		}
		time.Sleep(5 * time.Millisecond)
	}
	if got := f.me(1).Queue; got.State != "queued" || got.Note+note != "no_server" {
		t.Fatalf("back in the queue: %+v", got)
	}
}

func TestCancelCrossesOffer(t *testing.T) {
	f := unrankedSetup(t, 3)
	f.ask(true)
	f.queueUnranked(0, 1, 2)
	since := f.me(0).Queue.Since
	f.wait(time.Duration(f.s.rules.Unranked.BotsAfterSeconds)*time.Second, true)
	f.call(0, "POST", "accept", nil, 200)
	got := f.call(1, "POST", "leave", map[string]string{"reason": "cancel"}, 200)
	if got.Queue.State != "idle" || got.Unranked.Penalty != "" || got.Queue.Note == "kept" {
		t.Fatalf("cancel should leave without a wait: %+v", got)
	}
	if q := f.me(0).Queue; q.State != "queued" || q.Since != since {
		t.Fatalf("accepted player lost their place: %+v", q)
	}
	f.tick()
	got = f.call(2, "POST", "leave", map[string]string{"reason": "decline"}, 200)
	if got.Unranked.Penalty != "skip" {
		t.Fatal("explicit decline must still count")
	}
}

func TestUnrankedMissedAccept(t *testing.T) {
	f := unrankedSetup(t, 3)
	f.ask(true)
	f.queueUnranked(0, 1, 2)
	f.wait(190*time.Second, true)
	f.call(1, "POST", "leave", nil, 200)
	if got := f.me(1); got.Unranked.Penalty != "skip" || got.Unranked.Until != f.time.Unix()+60 {
		t.Fatalf("a missed match waits a minute: %+v", got.Unranked)
	}
	f.tick()
	if got := f.me(0).Queue; got.State != "found" || got.Needed != 2 {
		t.Fatalf("the other two go on: %+v", got)
	}
}

// The server stays kept while the players accept, even if someone walked into
// its lobby.
func TestUnrankedServerHeld(t *testing.T) {
	f := unrankedSetup(t, 2)
	if f.ask(true).Held {
		t.Fatal("held without a match")
	}
	f.queueUnranked(0, 1)
	f.wait(190*time.Second, true)
	if f.me(0).Queue.State != "found" || !f.ask(false).Held {
		t.Fatal("the server must be held for the offer")
	}
	f.call(0, "POST", "accept", nil, 200)
	f.call(1, "POST", "accept", nil, 200)
	got := ""
	for i := 0; i < 400 && got == ""; i++ {
		got = f.ask(false).Match
		time.Sleep(5 * time.Millisecond)
	}
	if got == "" {
		t.Fatal("a full lobby kept the match away from its server")
	}

	if len(f.roster(got).Seats) != 2 || f.ready() != got {
		t.Fatal("missing seats or wrong match")
	}

	f = unrankedSetup(t, 2)
	f.queueUnranked(0, 1)
	f.wait(190*time.Second, true)
	if !f.ask(false).Held {
		t.Fatal("no hold to release")
	}
	f.call(0, "POST", "leave", nil, 200)
	if f.ask(true).Held {
		t.Fatal("a broken offer lets the server go")
	}
}

// When everyone leaves, those who were gone for long wait.
func TestMatchEmptied(t *testing.T) {
	f := unrankedSetup(t, 2)
	f.queueUnranked(0, 1)
	f.wait(190*time.Second, true)
	match, _ := f.begin(0, 1)
	f.server("POST", "/v1/ranked/matches/"+match+"/cancel", map[string]any{"reason": "empty", "accounts": []string{}, "away": map[string]float64{f.id[0]: 420, f.id[1]: 60, "a_stranger": 900}}, 200)
	if a, b := f.me(0).Unranked, f.me(1).Unranked; a.Penalty != "quit" || b.Penalty != "" {
		t.Fatalf("waits %q %q", a.Penalty, b.Penalty)
	}

	f = rankedSetup(t, 10)
	match = f.play()
	before := f.me(0).You.Rating
	f.server("POST", "/v1/ranked/matches/"+match+"/cancel", map[string]any{"reason": "empty", "away": map[string]float64{f.id[0]: 420, f.id[1]: 60}}, 200)
	if a, b := f.me(0), f.me(1); a.Penalty != "left" || b.Penalty != "" || a.Last.Outcome != "left" {
		t.Fatalf("ranked: %v, %+v then %+v", before, a, b)
	}
}

func TestInviteFromDepartedLeader(t *testing.T) {
	f := unrankedSetup(t, 2)
	f.me(1)
	f.call(0, "POST", "pair", map[string]string{"action": "invite", "name": "Pilot B"}, 200)
	if f.me(1).Pair.Invite == "" {
		t.Fatal("missing live invite")
	}
	f.time = f.time.Add(30 * time.Second)
	f.tick()
	if f.me(1).Pair.Invite != "" {
		t.Fatal("offline leader still advertised")
	}
	f.call(1, "POST", "pair", map[string]string{"action": "accept"}, 409)
	if len(f.me(1).Pair.Members) != 0 {
		t.Fatal("party created with an offline leader")
	}
}

func TestPartyBlocked(t *testing.T) {
	f := unrankedSetup(t, 2)
	f.me(1)
	if _, e := f.s.db.Exec("INSERT INTO friend_blocks VALUES(?,?,?)", f.id[1], f.id[0], f.time.Unix()); e != nil {
		t.Fatal(e)
	}
	// The same answer as for a player who isn't there.
	f.call(0, "POST", "pair", map[string]string{"action": "invite", "name": "Pilot B"}, 404)
	if got := f.me(1).Pair; got.Invite != "" {
		t.Fatalf("a blocked player's invite arrived: %+v", got)
	}
}

func TestParty(t *testing.T) {
	f := unrankedSetup(t, 6)
	f.party(0, 1, 2)
	if got := f.me(2).Pair; got.Leader || len(got.Members) != 3 || got.Members[0] != "Pilot A" || got.Friend != "Pilot A" {
		t.Fatalf("party %+v", got)
	}
	f.call(1, "POST", "pair", map[string]string{"action": "invite", "name": "Pilot D"}, 409) // only the leader
	f.call(1, "POST", "queue", map[string]string{"mode": "unranked"}, 409)
	c := f.s.rules.Channels["dev"]
	c.Open = true
	f.s.rules.Channels["dev"] = c
	f.call(0, "POST", "queue", nil, 409) // three is too many for ranked
	f.queueUnranked(0, 3, 4, 5)
	f.wait(190*time.Second, true)
	if got := f.me(1).Queue; got.State != "found" || got.Needed != 6 {
		t.Fatalf("offer %+v", got)
	}
	_, r := f.begin(0, 1, 2, 3, 4, 5)
	team := map[string]int{}
	size := [2]int{}
	for _, s := range r.Seats {
		team[s.Account] = s.Team
		size[s.Team]++
	}
	if team[f.id[0]] != team[f.id[1]] || team[f.id[0]] != team[f.id[2]] || size != [2]int{3, 3} {
		t.Fatal("a party stays together and the sides are even", size)
	}
	f.call(0, "POST", "pair", map[string]string{"action": "leave"}, 200)
	if got := f.me(1).Pair; !got.Leader || len(got.Members) != 2 {
		t.Fatalf("the next one leads: %+v", got)
	}
	f.call(2, "POST", "pair", map[string]string{"action": "leave"}, 200)
	if got := f.me(1).Pair; len(got.Members) != 0 || !got.Leader {
		t.Fatalf("one player is no party: %+v", got)
	}
}

func TestFullMatchFromParties(t *testing.T) {
	entry := func(n int, rating float64) *rankedEntry {
		return &rankedEntry{accounts: make([]string, n), rating: rating}
	}
	if fullMatch([]*rankedEntry{entry(3, 1500), entry(3, 1500), entry(3, 1500), entry(1, 1500)}, 5, 400) != nil {
		t.Fatal("three parties of three can't fill two teams")
	}
	got := fullMatch([]*rankedEntry{entry(3, 1500), entry(3, 1500), entry(3, 1500), entry(2, 1500), entry(2, 1500)}, 5, 400)
	if teams, ok := splitTeams(got, 5, true); !ok || len(got) != 4 || len(teams[0]) != 2 {
		t.Fatal("3+2 against 3+2")
	}
	// The closest ratings win over the biggest parties.
	near := []*rankedEntry{entry(1, 1500), entry(5, 1510)}
	for range 4 {
		near = append(near, entry(1, 1510))
	}
	if got = fullMatch(append(near, entry(4, 1800)), 5, 400); len(got) != 6 {
		t.Fatal("picked", len(got))
	}
	// The nearest ten span 910 points. The oldest can take both 1960s.
	g := unrankedSetup(t, 0)
	for i, rating := range []float64{1500, 1500, 1500, 1500, 1500, 1500, 1500, 1500, 1050, 1960, 1960} {
		id, since := fmt.Sprint(i), int64(20)
		if i == 0 {
			since = 0
		}
		g.s.ranked.waiting[rankedKey("dev", id)] = &rankedEntry{channel: "dev", mode: modeUnranked, accounts: []string{id}, rating: rating, since: since}
	}
	teams, ok := g.s.pickMatch("dev", modeUnranked, 5, 20)
	if !ok || len(teams[0])+len(teams[1]) != 10 {
		t.Fatal("missed a full match within the oldest player's spread")
	}
	for _, team := range teams {
		for _, p := range team {
			if p.rating == 1050 {
				t.Fatal("included the outlier")
			}
		}
	}
	// A big queue must not slow the service down.
	f := unrankedSetup(t, 0)
	for i := range 500 {
		e := &rankedEntry{channel: "dev", mode: modeUnranked, rating: 1000 + float64(i*7%1000), since: 0}
		for j := range 1 + i%5 {
			e.accounts = append(e.accounts, fmt.Sprint(i, "-", j))
		}
		for _, id := range e.accounts {
			f.s.ranked.waiting[rankedKey("dev", id)] = e
		}
	}
	began := time.Now()
	if !f.s.offerMatch("dev", modeUnranked, 5, 60) || time.Since(began) > time.Second {
		t.Fatal("slow or no match", time.Since(began))
	}
}

// A match from the queue moves levels, mastery, missions and the season like
// any other online match, and pays nothing to someone who left.
func TestQueueMatchEarns(t *testing.T) {
	f := unrankedSetup(t, 2)
	f.queueUnranked(0, 1)
	f.wait(190*time.Second, true)
	match, _ := f.begin(0, 1)
	player := func(i int, left bool) map[string]any {
		return map[string]any{"account": f.id[i], "name": "Vesper", "champion": "res://data/vesper.tres", "human": true, "left": left, "kills": 9, "damage_to_champions": []float64{10, 0, 5}}
	}
	f.server("POST", "/v1/matches", map[string]any{"match_id": newUUID(), "instance": "beta", "map": "prime", "build": "x", "finished_at": f.time.UTC().Format(time.RFC3339), "team_size": 5, "duration_seconds": 1800, "winner": 0, "protocol": 1,
		"teams":  []map[string]any{{"team": 0, "players": []any{player(0, false)}}, {"team": 1, "players": []any{player(1, true)}}},
		"ranked": map[string]any{"match": match, "away": map[string]float64{f.id[1]: 400}}}, 201)
	count := func(query string, i int) (n int) {
		t.Helper()
		if e := f.s.db.QueryRow(query, f.id[i]).Scan(&n); e != nil {
			t.Fatal(e)
		}
		return n
	}
	for i, played := range []bool{true, false} {
		for what, query := range map[string]string{
			"xp":       "SELECT COALESCE(SUM(xp),0) FROM progress WHERE account_id=? AND channel='dev'",
			"mastery":  "SELECT COALESCE(SUM(xp),0) FROM mastery WHERE account_id=? AND channel='dev' AND voyager='vesper'",
			"season":   "SELECT COALESCE(SUM(xp),0) FROM season_xp WHERE account_id=? AND channel='dev'",
			"missions": "SELECT COALESCE(SUM(progress),0) FROM missions WHERE account_id=? AND channel='dev'",
		} {
			if got := count(query, i); (got > 0) != played {
				t.Errorf("player %d: %s %d", i, what, got)
			}
		}
	}
}

func TestCancelAfterOfferShown(t *testing.T) {
	f := unrankedSetup(t, 2)
	f.ask(true)
	f.queueUnranked(0, 1)
	f.wait(190*time.Second, true)
	if f.me(0).Queue.State != "found" {
		t.Fatal("missing offer")
	}
	got := f.call(0, "POST", "leave", map[string]string{"reason": "cancel"}, 200)
	if got.Unranked.Penalty != "skip" {
		t.Fatal(got)
	}
}
func TestUnrankedRosterAfterTimeout(t *testing.T) {
	f := unrankedSetup(t, 2)
	// The timeout has cleared the assignment but finishStart has not yet cancelled the row.
	if _, e := f.s.db.Exec("INSERT INTO ranked_matches(id,channel,season,state,created_at) VALUES('late','dev',?,'starting',1)", normalSeason); e != nil {
		t.Fatal(e)
	}
	f.server("GET", "/v1/ranked/matches/late", nil, 404)
}

func TestUnrankedHandoffDeadline(t *testing.T) {
	synctest.Test(t, func(t *testing.T) {
		server := &queueServer{channel: "dev", address: "local", seen: time.Now().Unix(), idle: true}
		s := &service{now: time.Now, ranked: &rankedQueue{servers: map[string]*queueServer{"local": server}}}
		offer := &rankedOffer{channel: "dev", mode: modeUnranked}
		if _, e := s.startUnrankedMatch(offer, "missed"); e == nil || server.match != "" || server.handoff != nil {
			t.Fatal("timeout retained an assignment")
		}
		server.idle, server.seen = true, time.Now().Unix()
		go func() {
			time.Sleep(15*time.Second - time.Nanosecond)
			if e := s.takeUnranked("taken"); e != nil {
				t.Error(e)
			}
		}()
		if address, e := s.startUnrankedMatch(offer, "taken"); e != nil || address != "local" {
			t.Fatal(address, e)
		}
	})
}
