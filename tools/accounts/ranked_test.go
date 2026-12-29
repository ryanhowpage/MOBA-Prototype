package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"math"
	"net/http"
	"net/http/httptest"
	"runtime"
	"strings"
	"testing"
	"time"
)

type rankedStatusReply struct {
	Open    bool
	Closed  string
	Penalty string
	Until   int64 `json:"penalty_until"`
	You     struct {
		Placed             bool
		Matches, Wins      int
		Left               int `json:"placements_left"`
		Rank, Step, Rating int
	}
	Queue struct {
		State, Mode, Note, Address, Match string
		Searching, Count, Needed, Bots    int
		Accepted                          bool
		Since                             int64
	}
	Pair struct {
		Friend, Invite string
		Leader         bool
		Members        []string
	}
	Unranked struct {
		Open      bool
		Free      bool `json:"server_free"`
		Searching int
		Penalty   string
		Until     int64 `json:"penalty_until"`
	}
	Last *struct {
		Match, Outcome string
		Points         *int
		Left           int `json:"placements_left"`
	}
}

type rankedFixture struct {
	*fixture
	jwt     []string
	id      []string
	started []string // matches asked for
	refuse  bool
}

// rankedSetup opens DEV ranked in memory with n signed-in DEV Testers.
func rankedSetup(t *testing.T, n int) *rankedFixture {
	f := &rankedFixture{fixture: setup(t, true)}
	c := f.s.rules.Channels["dev"]
	c.Open, c.Lobby = true, "http://ranked.example:7780"
	f.s.rules.Channels["dev"] = c
	f.s.rankedLobbyKey = "fixture-key"
	f.s.ranked.start = func(_ context.Context, channel, match string) (string, error) {
		if f.refuse {
			return "", errors.New("full")
		}
		f.started = append(f.started, match)
		return "192.0.2.1:7781", nil
	}
	for i := range n {
		f.discordID.Store(fmt.Sprintf("9%03d", i))
		f.discordName = fmt.Sprintf("Pilot %c", 'A'+i)
		in := f.login()
		f.jwt, f.id = append(f.jwt, in.JWT), append(f.id, in.Account.ID)
	}
	return f
}

func (f *rankedFixture) call(i int, method, what string, data any, code int) rankedStatusReply {
	f.t.Helper()
	w := f.request(method, "/v1/ranked/"+what+"?channel=dev", f.jwt[i], data)
	if w.Code != code {
		f.t.Fatalf("player %d %s: expected HTTP %d, got %d %s", i, what, code, w.Code, w.Body)
	}
	var out rankedStatusReply
	if code == 200 && json.Unmarshal(w.Body.Bytes(), &out) != nil {
		f.t.Fatal("invalid ranked reply")
	}
	return out
}
func (f *rankedFixture) me(i int) rankedStatusReply {
	f.t.Helper()
	return f.call(i, "GET", "me", nil, 200)
}
func (f *rankedFixture) tick() {
	f.t.Helper()
	if e := f.s.rankedTick(context.Background()); e != nil {
		f.t.Fatal(e)
	}
}
func (f *rankedFixture) queueAll() {
	f.t.Helper()
	for i := range f.jwt {
		if s := f.me(i).Queue.State; s == "idle" {
			f.call(i, "POST", "queue", nil, 200)
		}
	}
	f.tick()
}

// play queues everyone, accepts and returns the live match.
func (f *rankedFixture) play() string {
	f.t.Helper()
	f.queueAll()
	for i := range f.jwt {
		f.call(i, "POST", "accept", nil, 200)
	}
	return f.ready()
}
func (f *rankedFixture) ready() string {
	f.t.Helper()
	for range 200 {
		if got := f.me(0).Queue; got.State == "ready" {
			return got.Match
		}
		time.Sleep(5 * time.Millisecond)
	}
	f.t.Fatal("the match never started")
	return ""
}

func (f *rankedFixture) server(method, path string, data any, code int) []byte {
	f.t.Helper()
	b, _ := json.Marshal(data)
	r := httptest.NewRequest(method, path, strings.NewReader(string(b)))
	r.RemoteAddr = "127.0.0.1:1234"
	w := httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	expect(f.t, w, code)
	return w.Body.Bytes()
}

func (f *rankedFixture) report(match string, winner int, away map[string]float64) {
	f.t.Helper()
	f.server("POST", "/v1/matches", map[string]any{"match_id": newUUID(), "instance": "beta", "map": "prime", "build": "x", "finished_at": f.time.UTC().Format(time.RFC3339), "team_size": 5, "duration_seconds": 1800, "winner": winner, "protocol": 1,
		"teams": []map[string]any{{"team": 0, "players": []any{}}, {"team": 1, "players": []any{}}}, "ranked": map[string]any{"match": match, "away": away}}, 201)
}

type rosterReply struct {
	Seats []struct {
		Account, Name    string
		Team, Seat, Pair int
		Rank             int
	}
	Held []string
}

func (f *rankedFixture) roster(match string) rosterReply {
	f.t.Helper()
	var r rosterReply
	if json.Unmarshal(f.server("GET", "/v1/ranked/matches/"+match, nil, 200), &r) != nil {
		f.t.Fatal("roster")
	}
	return r
}
func (f *rankedFixture) player(id string) rankedPlayer {
	f.t.Helper()
	p, e := f.s.rankedPlayer(f.s.db, id, "dev", f.s.rules.Season.Number)
	if e != nil {
		f.t.Fatal(e)
	}
	return p
}

func TestRankedShipsClosed(t *testing.T) {
	f := setup(t, true)
	in := f.login()
	for _, channel := range []string{"dev", "main"} {
		w := f.request("GET", "/v1/ranked/me?channel="+channel, in.JWT, nil)
		expect(t, w, 200)
		var got rankedStatusReply
		if json.Unmarshal(w.Body.Bytes(), &got) != nil || got.Open || got.Closed != "off" {
			t.Fatalf("%s must ship closed: %s", channel, w.Body)
		}
		expect(t, f.request("POST", "/v1/ranked/queue?channel="+channel, in.JWT, nil), 403)
	}
}

func TestStatusDuringHandoff(t *testing.T) {
	f := rankedSetup(t, 1)
	a, err := f.s.getAccount(f.s.db, f.id[0])
	if err != nil {
		t.Fatal(err)
	}
	q := f.s.ranked
	q.mu.Lock()
	// Stop the reader exactly at the queue lock, as if finishStart held it.
	result := make(chan string, 1)
	go func() {
		reply, err := f.s.rankedReply(a, "dev")
		if err != nil {
			result <- err.Error()
			return
		}
		result <- reply["queue"].(map[string]any)["state"].(string)
	}()
	stack := make([]byte, 1<<20)
	for until := time.Now().Add(3 * time.Second); ; runtime.Gosched() {
		dump := string(stack[:runtime.Stack(stack, true)])
		blocked := false
		for _, g := range strings.Split(dump, "\n\n") {
			if strings.Contains(g, "(*service).rankedReply(") && strings.Contains(g, "sync.Mutex.Lock") {
				blocked = true
				break
			}
		}
		if blocked {
			break
		}
		if time.Now().After(until) {
			q.mu.Unlock()
			t.Fatal("status did not reach the handoff lock")
		}
	}
	_, err = f.s.db.Exec("INSERT INTO ranked_matches(id,channel,season,state,created_at) VALUES('handoff','dev',1,'live',1)")
	if err == nil {
		_, err = f.s.db.Exec("INSERT INTO ranked_seats(match_id,account_id,team,seat) VALUES('handoff',?,0,0)", a.ID)
	}
	q.mu.Unlock()
	if err != nil {
		t.Fatal(err)
	}
	if state := <-result; state != "ready" {
		t.Fatal("handoff returned", state)
	}
}

func TestRankedMatch(t *testing.T) {
	f := rankedSetup(t, 10)
	match := f.play()
	r := f.roster(match)
	if len(r.Seats) != 10 {
		t.Fatalf("%d seats", len(r.Seats))
	}
	teams := map[int]map[int]bool{0: {}, 1: {}}
	winners := map[string]bool{}
	for _, s := range r.Seats {
		teams[s.Team][s.Seat] = true
		if s.Rank != -1 {
			t.Fatal("placements must hide the rank")
		}
		winners[s.Account] = s.Team == 0
	}
	if len(teams[0]) != 5 || len(teams[1]) != 5 {
		t.Fatal("teams", teams)
	}
	f.call(0, "POST", "queue", nil, 409) // one match at a time
	f.report(match, 0, nil)
	for i, id := range f.id {
		p, got := f.player(id), f.me(i)
		if d := p.Rating - 1500; winners[id] != (d > 0) || math.Abs(math.Abs(d)-57) > 6 {
			t.Fatalf("first match moved %.1f", d)
		}
		if got.Queue.State != "idle" || got.You.Left != 9 || got.You.Placed || got.You.Rating != 0 || got.Last == nil || got.Last.Match != match || got.Last.Points != nil {
			t.Fatalf("after the match: %+v", got)
		}
	}
	before := f.player(f.id[0])
	f.report(match, 1, nil) // a repeat under a new report id
	if f.player(f.id[0]) != before {
		t.Fatal("a match counted twice")
	}
	f.server("GET", "/v1/ranked/matches/"+match, nil, 404)
	expect(t, f.request("GET", "/v1/ranked/matches/"+match, f.jwt[0], nil), 403)
	expect(t, f.request("POST", "/v1/ranked/matches/"+match+"/cancel", f.jwt[0], map[string]any{}), 403)
}

func TestRankedLeaver(t *testing.T) {
	f := rankedSetup(t, 10)
	f.call(0, "GET", "me", nil, 200)
	f.call(1, "GET", "me", nil, 200)
	f.call(0, "POST", "pair", map[string]string{"action": "invite", "name": "pilot b"}, 200)
	if got := f.me(1); got.Pair.Invite != "Pilot A" {
		t.Fatalf("invite %+v", got.Pair)
	}
	f.call(1, "POST", "pair", map[string]string{"action": "accept"}, 200)
	f.call(1, "POST", "queue", nil, 409) // only the leader starts
	match := f.play()
	var leaver, partner, mate, foe string
	team := -1
	for _, s := range f.roster(match).Seats {
		if s.Account == f.id[0] {
			team = s.Team
		}
	}
	for _, s := range f.roster(match).Seats {
		switch {
		case s.Account == f.id[0]:
			leaver = s.Account
		case s.Account == f.id[1]:
			partner = s.Account
			if s.Team != team || s.Pair == 0 {
				t.Fatal("the pair was split")
			}
		case s.Team == team:
			mate = s.Account
		default:
			foe = s.Account
		}
	}
	f.report(match, 1-team, map[string]float64{leaver: 301, mate: 299})
	full := f.player(foe).Rating - 1500
	for id, want := range map[string]float64{leaver: -full - 20, partner: -full, mate: -full / 2, foe: full} {
		if got := f.player(id).Rating - 1500; math.Abs(got-want) > .01 {
			t.Fatalf("moved %.2f, want %.2f", got, want)
		}
	}
	got := f.me(0)
	if got.Penalty != "left" || got.Until != f.time.Unix()+1800 || got.Last.Outcome != "left" {
		t.Fatalf("leaver %+v", got)
	}
	f.call(0, "POST", "queue", nil, 403) // the pair can't queue either
	f.time = f.time.Add(31 * time.Minute)
	for i := range f.jwt {
		f.me(i)
	}
	// Second time: two hours, and a leaver on the winning team still loses.
	was := f.player(leaver)
	match = f.play()
	for _, s := range f.roster(match).Seats {
		if s.Account == leaver {
			team = s.Team
		}
	}
	f.report(match, team, map[string]float64{leaver: 900})
	if p := f.player(leaver); p.Rating > was.Rating-60 || p.Wins != 0 || f.me(0).Until != f.time.Unix()+7200 {
		t.Fatalf("second leave %+v", p)
	}
}

func TestRankedAccept(t *testing.T) {
	f := rankedSetup(t, 10)
	f.queueAll()
	if got := f.me(0).Queue; got.State != "found" || got.Needed != 10 {
		t.Fatalf("offer %+v", got)
	}
	since := f.me(0).Queue.Since
	for i := range 8 {
		f.call(i, "POST", "accept", nil, 200)
	}
	if got := f.call(8, "POST", "leave", nil, 200).Queue; got.Note != "missed" { // declines
		t.Fatalf("decliner %+v", got)
	}
	if got := f.me(0).Queue; got.State != "queued" || got.Since != since || got.Note != "kept" {
		t.Fatalf("others keep their place: %+v", got)
	}
	if got := f.me(8); got.Penalty != "accept" || got.Until != f.time.Unix()+300 || got.Queue.State != "idle" {
		t.Fatalf("decliner %+v", got)
	}
	if got := f.me(9); got.Penalty != "" || got.Queue.State != "queued" {
		t.Fatalf("someone still deciding %+v", got)
	}
	f.time = f.time.Add(5 * time.Minute)
	for i := range f.jwt {
		f.me(i)
	}
	f.queueAll()
	for i := range 8 {
		f.call(i, "POST", "accept", nil, 200)
	}
	f.time = f.time.Add(20 * time.Second)
	f.call(9, "POST", "accept", nil, 409)
	for i := range f.jwt {
		f.me(i)
	}
	f.tick()
	if got := f.me(8); got.Until != f.time.Unix()+600 {
		t.Fatalf("the second miss waits twice as long: %+v", got)
	}
	if got := f.me(9); got.Until != f.time.Unix()+300 {
		t.Fatalf("a first miss: %+v", got)
	}
	if got := f.me(3).Queue; got.State != "queued" || got.Searching != 8 {
		t.Fatalf("queue %+v", got)
	}
	// Closing the game leaves the queue.
	f.time = f.time.Add(15 * time.Second)
	for i := range 7 {
		f.me(i)
	}
	f.time = f.time.Add(6 * time.Second)
	f.tick()
	if got := f.me(0).Queue.Searching; got != 7 {
		t.Fatalf("%d searching", got)
	}
	if got := f.me(7).Queue; got.State != "idle" || got.Note != "gone" {
		t.Fatalf("gone %+v", got)
	}
}

func TestRankedNoServer(t *testing.T) {
	f := rankedSetup(t, 10)
	f.refuse = true
	f.queueAll()
	for i := range f.jwt {
		f.call(i, "POST", "accept", nil, 200)
	}
	for range 200 {
		if f.me(0).Queue.State == "queued" {
			break
		}
		time.Sleep(5 * time.Millisecond)
	}
	f.tick()
	if got := f.me(1).Queue; got.State != "queued" || got.Note != "no_server" {
		t.Fatalf("back in the queue: %+v", got)
	}
	f.refuse = false
	f.time = f.time.Add(15 * time.Second)
	for i := range f.jwt {
		f.me(i)
	}
	f.time = f.time.Add(15 * time.Second)
	f.queueAll()
	if f.me(0).Queue.State != "found" {
		t.Fatal("tries again after the pause")
	}
}

func TestRankedCancel(t *testing.T) {
	f := rankedSetup(t, 10)
	match := f.play()
	for range 2 {
		f.server("POST", "/v1/ranked/matches/"+match+"/cancel", map[string]any{"reason": "draft", "accounts": []string{f.id[3], "a_stranger"}}, 200)
	}
	f.report(match, 0, nil)
	if p := f.player(f.id[3]); p.Rating != 1485 || p.Matches != 0 {
		t.Fatalf("draft leaver %+v", p)
	}
	if got := f.me(3); got.Penalty != "draft" || got.Until != f.time.Unix()+900 || got.Last.Outcome != "left_draft" {
		t.Fatalf("draft leaver %+v", got)
	}
	if p, got := f.player(f.id[4]), f.me(4); p.Rating != 1500 || got.Queue.State != "idle" || got.Last != nil {
		t.Fatalf("everyone else %+v", p)
	}
}

func TestRankedExpires(t *testing.T) {
	f := rankedSetup(t, 10)
	match := f.play()
	for range 5 {
		f.time = f.time.Add(2 * time.Minute)
		f.roster(match)
		f.tick()
	}
	if f.me(0).Queue.State != "ready" {
		t.Fatal("a match whose server keeps asking is still running")
	}
	f.time = f.time.Add(4 * time.Minute)
	f.tick()
	if f.me(0).Queue.State != "idle" {
		t.Fatal("a crashed server must not hold its players")
	}
	f.report(match, 0, nil) // the server was only slow to reach us
	if f.player(f.id[0]).Matches != 1 {
		t.Fatal("a late report still counts")
	}
}

func TestRankedPlacementsAndTop(t *testing.T) {
	f := rankedSetup(t, 10)
	f.s.rules.Queue.Spread = 5000 // the same ten people, however far apart they drift
	wins := 0
	for range 10 {
		match := f.play()
		team := 0
		for _, s := range f.roster(match).Seats {
			if s.Account == f.id[0] {
				team = s.Team
			}
		}
		f.report(match, team, nil)
		wins++
		f.time = f.time.Add(time.Minute)
		f.me(0)
	}
	p, got := f.player(f.id[0]), f.me(0)
	if !got.You.Placed || got.You.Rating != int(math.Round(p.Rating)) || got.You.Rank != p.Rank || got.You.Wins != wins || got.You.Rank < 2 {
		t.Fatalf("placed %+v %+v", got.You, p)
	}
	if _, e := f.s.db.Exec("UPDATE ranked_players SET rank=4,rating=2100 WHERE account_id=?", f.id[0]); e != nil {
		t.Fatal(e)
	}
	w := f.request("GET", "/v1/ranked/top?channel=dev", "", nil)
	expect(t, w, 200)
	if !strings.Contains(w.Body.String(), `"name":"Pilot A","rating":2100`) || strings.Contains(w.Body.String(), "Pilot B") {
		t.Fatal(w.Body)
	}
}

func TestRankedSeasons(t *testing.T) {
	f := rankedSetup(t, 1)
	id := f.id[0]
	put := func(season int, p rankedPlayer) {
		if e := f.s.transact(context.Background(), func(tx *sql.Tx) error { return writeRanked(tx, id, "dev", season, p) }); e != nil {
			t.Fatal(e)
		}
	}
	put(normalSeason, rankedPlayer{Rating: 1700, Uncertainty: .4, Rank: -1, Peak: -1, Matches: 20})
	if p := f.player(id); p.Rating != 1700 || p.Uncertainty != .5 || p.Placements != 10 || p.placed() {
		t.Fatalf("seeded %+v", p)
	}
	put(1, rankedPlayer{Rating: 1900, Uncertainty: .3, Rank: 3, Peak: 3, Matches: 20, Wins: 12, Placements: 10})
	f.s.rules.Season.Number = 2
	if p := f.player(id); p.Rating != 1800 || p.Placements != 5 || p.Rank != -1 {
		t.Fatalf("next season %+v", p)
	}
	for range 2 {
		if e := f.s.transact(context.Background(), f.s.payRankedSeasons); e != nil {
			t.Fatal(e)
		}
	}
	var n int
	if e := f.s.db.QueryRow("SELECT COUNT(*) FROM owned_items WHERE account_id=? AND item LIKE 's1_ranked_%'", id).Scan(&n); e != nil || n != 4 {
		t.Fatalf("%d rewards for Stellar, %v", n, e)
	}
}

func TestLateSeasonWin(t *testing.T) {
	f := rankedSetup(t, 10)
	match := f.play()
	f.s.rules.Season.Number = 2
	if e := f.s.transact(context.Background(), func(tx *sql.Tx) error {
		for _, id := range f.id {
			if e := writeRanked(tx, id, "dev", 1, rankedPlayer{Rating: 1949, Uncertainty: .3, Rank: 3, Peak: 3, Matches: 20, Placements: 10}); e != nil {
				return e
			}
		}
		return f.s.payRankedSeasons(tx)
	}); e != nil {
		t.Fatal(e)
	}
	f.report(match, 0, nil)
	var n int
	if e := f.s.db.QueryRow("SELECT COUNT(*) FROM owned_items WHERE item='s1_ranked_galactic'").Scan(&n); e != nil || n != 5 {
		t.Fatalf("%d Galactic rewards after late win, %v", n, e)
	}
}

func TestRankedEntry(t *testing.T) {
	f := rankedSetup(t, 1)
	c := f.s.rules.Channels["dev"]
	c.EntryLevel = 15
	f.s.rules.Channels["dev"] = c
	w := f.request("POST", "/v1/ranked/queue?channel=dev", f.jwt[0], nil)
	expect(t, w, 403)
	if !strings.Contains(w.Body.String(), "account level 15. You are level 1.") {
		t.Fatal(w.Body)
	}
}

func TestRankedRules(t *testing.T) {
	r, e := loadRanked(rankedJSON)
	if e != nil {
		t.Fatal(e)
	}
	for _, c := range []struct {
		rank   int
		rating float64
		want   int
		step   int
	}{{-1, 1049, 0, 1}, {-1, 1050, 1, 3}, {2, 1321, 2, 3}, {2, 1319, 1, 1}, {1, 1249, 1, 2}, {0, 200, 0, 3}, {3, 1950, 4, 0}, {4, 1925, 4, 0}, {4, 1919, 3, 1}} {
		if got := r.rankAfter(c.rank, c.rating); got != c.want || r.step(got, c.rating) != c.step {
			t.Errorf("%.0f from %d: rank %d step %d", c.rating, c.rank, got, r.step(got, c.rating))
		}
	}
	main := r.Channels["main"]
	for at, want := range map[string]string{
		"2027-01-22T18:59:00-05:00": "false 2027-01-23T00:00:00Z", // a Friday
		"2027-01-22T19:00:00-05:00": "true 2027-01-23T04:00:00Z",
		"2027-01-24T23:00:00-05:00": "false 2027-01-30T00:00:00Z",
		"2027-07-03T00:00:00-04:00": "false 2027-07-03T23:00:00Z", // summer time
	} {
		now, e := time.Parse(time.RFC3339, at)
		if e != nil {
			t.Fatal(e)
		}
		open, change := r.hours(main, now)
		if got := fmt.Sprint(open, " ", time.Unix(change, 0).UTC().Format(time.RFC3339)); got != want {
			t.Errorf("%s: %s, want %s", at, got, want)
		}
	}
	// A settled player's even match is worth about 20 points.
	var teams [2][]*rankedPlayer
	for i := range 10 {
		teams[i%2] = append(teams[i%2], &rankedPlayer{Rating: 1500, Uncertainty: r.Rating.Floor})
	}
	r.rate(teams, 0)
	if up, down := teams[0][0].Rating-1500, 1500-teams[1][0].Rating; math.Abs(up-19) > 2 || math.Abs(up-down) > 1e-9 {
		t.Errorf("settled swing %.1f %.1f", up, down)
	}
}

func TestRankedTeams(t *testing.T) {
	entry := func(n int, rating float64) *rankedEntry {
		return &rankedEntry{accounts: make([]string, n), rating: rating}
	}
	teams, ok := splitTeams([]*rankedEntry{entry(2, 1900), entry(2, 1900), entry(1, 1500), entry(1, 1500), entry(1, 1500), entry(1, 1500), entry(1, 1500), entry(1, 1500)}, 5, true)
	if !ok || (teams[0][0].rating == 1900) != (teams[1][0].rating == 1900) {
		t.Fatal("two strong pairs belong on opposite teams")
	}
	// Five pairs can't make two teams of five; the two solo players get in.
	f := setup(t, false)
	for i := range 5 {
		e := entry(2, 1500)
		e.accounts, e.channel, e.mode = []string{fmt.Sprint("p", i), fmt.Sprint("q", i)}, "dev", modeRanked
		for _, id := range e.accounts {
			f.s.ranked.waiting[rankedKey("dev", id)] = e
		}
	}
	if f.s.offerMatch("dev", modeRanked, 5, 0) {
		t.Fatal("five pairs made a match")
	}
	for i := range 2 {
		id := fmt.Sprint("s", i)
		f.s.ranked.waiting[rankedKey("dev", id)] = &rankedEntry{channel: "dev", mode: modeRanked, accounts: []string{id}, rating: 1700}
	}
	if !f.s.offerMatch("dev", modeRanked, 5, 0) {
		t.Fatal("four pairs and two solo players fit")
	}
	// Too far apart until the wait stretches the limit: 300 + 150 a minute.
	f = setup(t, false)
	for i := range 10 {
		id := fmt.Sprint("s", i)
		f.s.ranked.waiting[rankedKey("dev", id)] = &rankedEntry{channel: "dev", mode: modeRanked, accounts: []string{id}, rating: 1500 + float64(i)*50}
	}
	if f.s.offerMatch("dev", modeRanked, 5, 59) || !f.s.offerMatch("dev", modeRanked, 5, 60) {
		t.Fatal("rating spread")
	}
}

func TestRankedLobbyCall(t *testing.T) {
	f := setup(t, true)
	status, seen := 200, ""
	lobby := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var body map[string]any
		_ = json.NewDecoder(r.Body).Decode(&body)
		seen = fmt.Sprint(r.URL.Path, " ", r.Header.Get("Authorization"), " ", body["map"], " ", body["team_size"], " ", body["ranked_match"])
		respond(w, status, map[string]any{"port": 7782, "name": "Match 2"})
	}))
	defer lobby.Close()
	c := f.s.rules.Channels["dev"]
	c.Lobby = lobby.URL
	f.s.rules.Channels["dev"], f.s.rankedLobbyKey = c, "k"
	address, e := f.s.startRankedMatch(context.Background(), "dev", "m1")
	if e != nil || address != "127.0.0.1:7782" || seen != "/v1/matches Bearer k prime 5 m1" {
		t.Fatal(address, e, seen)
	}
	status = 429
	if _, e = f.s.startRankedMatch(context.Background(), "dev", "m1"); e == nil {
		t.Fatal("a full box is not a match")
	}
}

func TestNormalMatchesSeedRanked(t *testing.T) {
	f := rankedSetup(t, 10)
	teams := []map[string]any{}
	for team := range 2 {
		players := []map[string]any{}
		for i := range 5 {
			players = append(players, map[string]any{"account": f.id[team*5+i], "name": "Vesper", "human": true, "kills": 1})
		}
		teams = append(teams, map[string]any{"team": team, "players": players})
	}
	send := func() {
		f.server("POST", "/v1/matches", map[string]any{"match_id": newUUID(), "instance": "beta", "map": "prime", "build": "x", "finished_at": f.time.UTC().Format(time.RFC3339), "team_size": 5, "duration_seconds": 1800, "winner": 0, "protocol": 1, "teams": teams}, 201)
	}
	send()
	if a, b := f.player(f.id[0]), f.player(f.id[9]); a.Rating < 1540 || b.Rating > 1460 || a.Matches != 0 {
		t.Fatalf("seed %+v %+v", a, b)
	}
	was := f.player(f.id[0]).Rating
	teams[1]["players"].([]map[string]any)[0]["account"] = "" // a bot or a guest
	send()
	if f.player(f.id[0]).Rating != was {
		t.Fatal("only full account matches count")
	}
}

func TestExpiredMatchMissingPlayer(t *testing.T) {
	f := rankedSetup(t, 10)
	match := f.play()
	f.time = f.time.Add(4 * time.Minute)
	f.tick()
	a, e := f.s.getAccount(f.s.db, f.id[1])
	if e != nil {
		t.Fatal(e)
	}
	if e = f.s.transact(context.Background(), func(tx *sql.Tx) error { return f.s.deleteAccount(tx, a) }); e != nil {
		t.Fatal(e)
	}
	f.report(match, 0, nil)
	if n, e := count(f.s.db, "SELECT COUNT(*) FROM ranked_results WHERE match_id=?", match); e != nil || n != 0 {
		t.Fatal(n, e)
	}
}
func TestQueueClockRollback(t *testing.T) {
	f := setup(t, false)
	for _, id := range []string{"a", "b"} {
		f.s.ranked.waiting[rankedKey("dev", id)] = &rankedEntry{accounts: []string{id}, channel: "dev", mode: modeRanked, since: 600, rating: 1500}
	}
	if !f.s.offerMatch("dev", modeRanked, 1, 0) {
		t.Fatal("equal ratings should still match")
	}
}
