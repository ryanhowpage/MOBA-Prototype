package main

import (
	"context"
	"crypto/rand"
	"database/sql"
	"encoding/json"
	"errors"
	"log"
	mathrand "math/rand/v2"
	"net/http"
	"regexp"
	"slices"
	"strings"
	"sync"
	"time"
)

// Captain drafts (game: core/captain_drafts.gd, ui/captain_draft.gd). Two
// players draft against each other live, for one game, a Bo3 or a Bo5. The
// first two people with the code are the captains; everyone after them
// watches. The service keeps the order, the clocks and the rules, so neither
// captain can cheat and a draft survives a lost connection.
//
// Clients ask POST /v1/drafts/{code} about once a second, which is also how
// the service knows who is there. A draft in use is kept in memory; every
// change is saved, so a restart costs the captains nothing: the current turn
// just gets its full time back.
//
// Captains are 0 (who made the draft) and 1. Account ids are only in the
// table's two columns, never in the state, so deleting an account finds them.
const draftsSchema = `
CREATE TABLE IF NOT EXISTS drafts(code TEXT PRIMARY KEY,host_id TEXT NOT NULL REFERENCES accounts(id),guest_id TEXT REFERENCES accounts(id),channel TEXT NOT NULL,done INTEGER NOT NULL DEFAULT 0,state TEXT NOT NULL,updated_at INTEGER NOT NULL);
CREATE INDEX IF NOT EXISTS drafts_host ON drafts(host_id,updated_at);
CREATE INDEX IF NOT EXISTS drafts_guest ON drafts(guest_id,updated_at);
`

const (
	// No 0, 1, I or O: codes get read out loud.
	draftAlphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

	draftOpenSeconds = 24 * 3600      // an unfinished draft waits this long
	draftDoneSeconds = 30 * 24 * 3600 // a finished one can be looked back at
	draftMaxOpen     = 10
	draftMaxWatchers = 30
	draftListed      = 20

	draftAwayMs      = 10_000 // silent this long: lost connection
	draftIdleMs      = 60_000 // nobody there: out of memory
	draftPauseMs     = 120_000
	draftSelectionMs = 30_000

	// A game server tells every 20 seconds that it still has the draft.
	draftMatchSeconds = 50

	draftRoomPhase   = "room"      // waiting for two ready captains
	draftSelectPhase = "selection" // First Selection
	draftDraftPhase  = "draft"
	draftResultPhase = "result" // drafted; who won?
	draftNextPhase   = "next"   // settled; waiting for the next game
	draftDonePhase   = "done"
)

var draftCode = regexp.MustCompile(`^[A-HJ-NP-Z2-9]{6}$`)

// draftFormat holds the bans and picks per team, as in the game's tournament
// rules (data/draft_rules.gd). testdata/draft_order.json is checked against
// them from both sides (drafts_test.go, tests/captain_draft_smoke.gd).
type draftFormat struct{ bans, size int }

var draftFormats = map[string]draftFormat{"t5": {5, 5}, "t4": {3, 4}, "t3": {2, 3}}

type draftTimer struct{ ban, pick, reserve int64 }

var draftTimers = map[string]draftTimer{"tournament": {30_000, 65_000, 60_000}, "fast": {20_000, 30_000, 0}, "none": {}}

// draftTurn is one ban or pick. Team 0 drafts first.
type draftTurn struct {
	team int
	ban  bool
}

// turns is the tournament order (net/draft.gd _build_tournament_turns): about
// 60% of the bans, half the picks in snake order, the other bans with the
// teams reversed, then the other picks.
func (f draftFormat) turns() (out []draftTurn) {
	opening := (f.bans*6 + 5) / 10
	if f.bans > 0 {
		opening = max(1, opening)
	}
	for range opening {
		out = append(out, draftTurn{0, true}, draftTurn{1, true})
	}
	for round := range f.size {
		if round == (f.size+1)/2 {
			for range f.bans - opening {
				out = append(out, draftTurn{1, true}, draftTurn{0, true})
			}
		}
		out = append(out, draftTurn{round % 2, false}, draftTurn{1 - round%2, false})
	}
	return out
}

type draftGame struct {
	Blue   int      `json:"blue"`   // the captain on the Blue side
	First  int      `json:"first"`  // the captain who drafts first
	Steps  []string `json:"steps"`  // a Voyager per finished turn, "" for a skipped ban
	Winner int      `json:"winner"` // -1 until both captains agree
}

type draftClaim struct {
	By     int `json:"by"`
	Winner int `json:"winner"`
}

// draftState is what is saved. Times are milliseconds.
type draftState struct {
	Format   string      `json:"format"`
	Best     int         `json:"best"`
	Fearless bool        `json:"fearless"`
	Timer    string      `json:"timer"`
	Phase    string      `json:"phase"`
	Ready    [2]bool     `json:"ready"`
	Holder   int         `json:"holder"` // has First Selection
	Choice   string      `json:"choice"` // what the holder took
	Games    []draftGame `json:"games"`
	Left     int64       `json:"left"`
	Reserve  [2]int64    `json:"reserve"`
	Pause    [2]int64    `json:"pause"` // left for that captain's lost connections
	// Parked: both captains left, so no clock runs until both are back.
	Parked bool        `json:"parked"`
	Claim  *draftClaim `json:"claim"`
}

func (d *draftState) game() *draftGame { return &d.Games[len(d.Games)-1] }

// turn is the captain whose turn it is and whether they ban, in the draft.
func (d *draftState) turn() (captain int, ban bool) {
	g := d.game()
	t := draftFormats[d.Format].turns()[len(g.Steps)]
	return g.First ^ t.team, t.ban
}

// chooser is the captain who decides in First Selection.
func (d *draftState) chooser() int {
	if d.Choice == "" {
		return d.Holder
	}
	return 1 - d.Holder
}

func (d *draftState) options() []string {
	switch d.Choice {
	case "":
		return []string{"blue", "red", "first", "second"}
	case "blue", "red":
		return []string{"first", "second"}
	}
	return []string{"blue", "red"}
}

func (d *draftState) wins() (out [2]int) {
	for _, g := range d.Games {
		if g.Winner >= 0 {
			out[g.Winner]++
		}
	}
	return out
}

// picks lists what each captain picked in a game.
func (d *draftState) picks(g draftGame) [2][]string {
	out := [2][]string{{}, {}}
	turns := draftFormats[d.Format].turns()
	for i, id := range g.Steps {
		if !turns[i].ban {
			captain := g.First ^ turns[i].team
			out[captain] = append(out[captain], id)
		}
	}
	return out
}

// played lists the Voyagers a captain can't pick again (Fearless).
func (d *draftState) played(captain int) map[string]bool {
	out := map[string]bool{}
	if d.Fearless && len(d.Games) > 1 {
		for _, g := range d.Games[:len(d.Games)-1] {
			for _, id := range d.picks(g)[captain] {
				out[id] = true
			}
		}
	}
	return out
}

// finished drafts are kept to look back at. Nobody has to say who won a
// single game.
func (d *draftState) finished() bool {
	return d.Phase == draftDonePhase || d.Phase == draftResultPhase && d.Best == 1
}

// waitsFor is true when the draft can't go on without this captain.
func (d *draftState) waitsFor(captain int) bool {
	switch d.Phase {
	case draftSelectPhase:
		return d.chooser() == captain
	case draftDraftPhase:
		who, _ := d.turn()
		return who == captain
	case draftResultPhase:
		return d.Claim == nil || d.Claim.By != captain
	case draftDonePhase:
		return false
	}
	return !d.Ready[captain]
}

type draftWatcher struct {
	name string
	seen int64
}

type draftRoom struct {
	mu       sync.Mutex
	loaded   bool
	gone     bool // left the memory: look it up again
	code     string
	channel  string
	ids      [2]string // the second is "" until someone joins
	names    [2]string
	state    draftState
	updated  int64 // seconds
	at       int64 // the clocks are right up to here
	seen     [2]int64
	hover    [2]string // never told to anyone
	watchers map[string]draftWatcher
}

type draftInvite struct {
	code  string
	until int64
}

// draftMatch is the online lobby or match a drafted game was loaded into.
type draftMatch struct {
	By      int  `json:"by"`      // the captain who loaded it
	Bots    bool `json:"bots"`    // Watch Bots Play It
	Playing bool `json:"playing"` // past the lobby
	until   int64
}

type drafts struct {
	mu      sync.Mutex // never held while waiting for a room or the database
	rooms   map[string]*draftRoom
	invites map[string]map[string]draftInvite // to, from
	matches map[string]draftMatch             // by code
}

func newDrafts() *drafts {
	return &drafts{rooms: map[string]*draftRoom{}, invites: map[string]map[string]draftInvite{}, matches: map[string]draftMatch{}}
}

func newDraftCode() string {
	raw := make([]byte, 6)
	_, _ = rand.Read(raw)
	for i := range raw {
		raw[i] = draftAlphabet[int(raw[i])%len(draftAlphabet)]
	}
	return string(raw)
}

func noDraft() error {
	return fail(404, "no_draft", "No draft has that code. Check it, or ask for a new one.")
}

func lateDraft() error { return fail(409, "late", "That turn is already over.") }

// room finds a draft and locks it. The caller unlocks it.
func (s *service) room(code, channel string) (*draftRoom, error) {
	code = strings.ToUpper(code)
	if !draftCode.MatchString(code) {
		return nil, noDraft()
	}
	for {
		s.drafts.mu.Lock()
		r := s.drafts.rooms[code]
		if r == nil {
			r = &draftRoom{code: code, watchers: map[string]draftWatcher{}}
			s.drafts.rooms[code] = r
		}
		s.drafts.mu.Unlock()
		r.mu.Lock()
		if r.gone {
			r.mu.Unlock()
			continue
		}
		var e error
		if !r.loaded {
			if e = s.loadDraft(r); e != nil {
				s.dropRoom(r)
			}
		}
		if e == nil && r.channel != channel {
			e = fail(409, "version", "That draft was made on a different version of the game.")
		}
		if e != nil {
			r.mu.Unlock()
			return nil, e
		}
		return r, nil
	}
}

// dropRoom takes a locked room out of memory.
func (s *service) dropRoom(r *draftRoom) {
	r.gone = true
	s.drafts.mu.Lock()
	defer s.drafts.mu.Unlock()
	if s.drafts.rooms[r.code] == r {
		delete(s.drafts.rooms, r.code)
	}
}

func (s *service) loadDraft(r *draftRoom) error {
	var raw string
	var guest, guestName sql.NullString
	var done bool
	e := s.db.QueryRow("SELECT d.host_id,h.display_name,d.guest_id,g.display_name,d.channel,d.done,d.state,d.updated_at FROM drafts d JOIN accounts h ON h.id=d.host_id LEFT JOIN accounts g ON g.id=d.guest_id WHERE d.code=?", r.code).
		Scan(&r.ids[0], &r.names[0], &guest, &guestName, &r.channel, &done, &raw, &r.updated)
	if errors.Is(e, sql.ErrNoRows) || e == nil && !done && r.updated <= s.now().Unix()-draftOpenSeconds {
		return noDraft()
	}
	if e != nil {
		return e
	}
	if e = json.Unmarshal([]byte(raw), &r.state); e != nil {
		return e
	}
	r.ids[1], r.names[1] = guest.String, guestName.String
	r.at, r.loaded = s.now().UnixMilli(), true
	return nil
}

// saveDraft writes a locked room. One that was deleted meanwhile, with a
// captain's account, stays deleted.
func (s *service) saveDraft(r *draftRoom) error {
	raw, e := json.Marshal(r.state)
	if e != nil {
		return e
	}
	now := s.now().Unix()
	done, e := s.db.Exec("UPDATE drafts SET guest_id=?,done=?,state=?,updated_at=? WHERE code=?", sql.NullString{String: r.ids[1], Valid: r.ids[1] != ""}, r.state.finished(), string(raw), now, r.code)
	if e != nil {
		return e
	}
	n, e := done.RowsAffected()
	if e != nil {
		return e
	}
	if n == 0 {
		s.dropRoom(r)
		return noDraft()
	}
	r.updated = now
	return nil
}

// ---------------------------------------------------------------- rules

func (r *draftRoom) captain(id string) int {
	switch id {
	case r.ids[0]:
		return 0
	case r.ids[1]:
		return 1
	}
	return -1
}

func (r *draftRoom) here(captain int, now int64) bool {
	return r.seen[captain] > 0 && now-r.seen[captain] < draftAwayMs
}

// freeVoyagers lists what this turn can take. Bans aren't limited by Fearless.
func (s *service) freeVoyagers(r *draftRoom) (out []string) {
	captain, ban := r.state.turn()
	played := r.state.played(captain)
	for _, v := range s.prog.Voyagers {
		if v.released(r.channel, s.now().Unix()) && !slices.Contains(r.state.game().Steps, v.ID) && (ban || !played[v.ID]) {
			out = append(out, v.ID)
		}
	}
	return out
}

// begin opens First Selection once both captains are here and ready.
func (r *draftRoom) begin(now int64) bool {
	d := &r.state
	if d.Phase != draftRoomPhase && d.Phase != draftNextPhase || !d.Ready[0] || !d.Ready[1] || !r.here(0, now) || !r.here(1, now) {
		return false
	}
	d.Holder = mathrand.IntN(2)
	if len(d.Games) > 0 {
		d.Holder = 1 - d.game().Winner
	}
	reserve := draftTimers[d.Timer].reserve
	d.Phase, d.Choice, d.Ready, d.Parked = draftSelectPhase, "", [2]bool{}, false
	d.Left, d.Reserve, d.Pause = draftSelectionMs, [2]int64{reserve, reserve}, [2]int64{draftPauseMs, draftPauseMs}
	return true
}

// choose takes the deciding captain's First Selection choice.
func (r *draftRoom) choose(choice string) {
	d := &r.state
	if d.Choice == "" {
		d.Choice, d.Left = choice, draftSelectionMs
		return
	}
	g := draftGame{Winner: -1, Steps: []string{}}
	for captain, took := range map[int]string{d.Holder: d.Choice, 1 - d.Holder: choice} {
		switch took {
		case "blue":
			g.Blue = captain
		case "red":
			g.Blue = 1 - captain
		case "first":
			g.First = captain
		case "second":
			g.First = 1 - captain
		}
	}
	d.Games = append(d.Games, g)
	d.Phase = draftDraftPhase
	r.startTurn()
}

func (r *draftRoom) startTurn() {
	d := &r.state
	r.hover = [2]string{}
	if len(d.game().Steps) == len(draftFormats[d.Format].turns()) {
		d.Phase = draftResultPhase
		return
	}
	d.Left = draftTimers[d.Timer].pick
	if _, ban := d.turn(); ban {
		d.Left = draftTimers[d.Timer].ban
	}
}

func (r *draftRoom) take(id string) {
	g := r.state.game()
	g.Steps = append(g.Steps, id)
	r.startTurn()
}

// advance runs the clocks up to now. It is true when something happened that
// has to be saved.
func (s *service) advance(r *draftRoom) bool {
	d, now := &r.state, s.now().UnixMilli()
	gone := max(0, now-r.at)
	r.at = now
	if r.begin(now) {
		return true
	}
	if d.Phase != draftSelectPhase && d.Phase != draftDraftPhase {
		return false
	}
	here := [2]bool{r.here(0, now), r.here(1, now)}
	if !here[0] && !here[1] {
		parked := d.Parked
		d.Parked = true
		return !parked
	}
	if d.Parked {
		d.Parked = !here[0] || !here[1]
		return !d.Parked
	}
	if d.Timer == "none" {
		return false
	}
	for captain := range here {
		if !here[captain] && d.Pause[captain] > 0 {
			d.Pause[captain] = max(0, d.Pause[captain]-gone)
			return false
		}
	}
	d.Left -= gone
	if d.Left > 0 {
		return false
	}
	if d.Phase == draftSelectPhase {
		// Draft first, or take Blue.
		choice := "first"
		if !slices.Contains(d.options(), choice) {
			choice = "blue"
		}
		r.choose(choice)
		return true
	}
	captain, ban := d.turn()
	if ban {
		r.take("")
		return true
	}
	d.Reserve[captain] += d.Left
	d.Left = 0
	if d.Reserve[captain] > 0 {
		return false
	}
	d.Reserve[captain] = 0
	free := s.freeVoyagers(r)
	id := r.hover[captain]
	if !slices.Contains(free, id) {
		id = free[mathrand.IntN(len(free))]
	}
	r.take(id)
	return true
}

// ------------------------------------------------------------- the reply

type draftSeat struct {
	Name    string  `json:"name"`
	Here    bool    `json:"here"`
	Ready   bool    `json:"ready"`
	Wins    int     `json:"wins"`
	Reserve float64 `json:"reserve"`
	Pause   float64 `json:"pause"`
}

type draftGameView struct {
	draftGame
	Picks [2][]string `json:"picks"`
}

type draftView struct {
	Code     string      `json:"code"`
	Format   string      `json:"format"`
	Best     int         `json:"best"`
	Fearless bool        `json:"fearless"`
	Timer    string      `json:"timer"`
	Phase    string      `json:"phase"`
	You      int         `json:"you"` // -1: watching
	Captains []draftSeat `json:"captains"`
	Watching []string    `json:"watching"`
	// Holder, Choice, Chooser and Options are about First Selection.
	Holder  int             `json:"holder"`
	Choice  string          `json:"choice"`
	Chooser int             `json:"chooser"`
	Options []string        `json:"options"`
	Games   []draftGameView `json:"games"`
	// Order is the last game's turns: [captain, 1 for a ban].
	Order   [][2]int    `json:"order"`
	Left    float64     `json:"left"`
	Running bool        `json:"running"` // the clock counts down
	Parked  bool        `json:"parked"`
	Claim   *draftClaim `json:"claim"`
	// Match is there while an online server has the last game loaded.
	Match *draftMatch `json:"match"`
}

func seconds(ms int64) float64 { return float64(ms) / 1000 }

func (r *draftRoom) view(captain int, now int64) draftView {
	d := &r.state
	v := draftView{Code: r.code, Format: d.Format, Best: d.Best, Fearless: d.Fearless, Timer: d.Timer, Phase: d.Phase, You: captain,
		Captains: []draftSeat{}, Watching: []string{}, Holder: d.Holder, Choice: d.Choice, Chooser: -1, Options: []string{},
		Games: []draftGameView{}, Order: [][2]int{}, Left: seconds(d.Left), Parked: d.Parked, Claim: d.Claim}
	wins := d.wins()
	v.Running = (d.Phase == draftSelectPhase || d.Phase == draftDraftPhase) && d.Timer != "none" && !d.Parked
	for i := range r.ids {
		if r.ids[i] == "" {
			continue
		}
		v.Captains = append(v.Captains, draftSeat{r.names[i], r.here(i, now), d.Ready[i], wins[i], seconds(d.Reserve[i]), seconds(d.Pause[i])})
		if !r.here(i, now) && d.Pause[i] > 0 {
			v.Running = false
		}
	}
	for _, w := range r.watchers {
		if now-w.seen < draftAwayMs {
			v.Watching = append(v.Watching, w.name)
		}
	}
	slices.Sort(v.Watching)
	if d.Phase == draftSelectPhase {
		v.Chooser, v.Options = d.chooser(), d.options()
	}
	for _, g := range d.Games {
		v.Games = append(v.Games, draftGameView{g, d.picks(g)})
	}
	if len(d.Games) > 0 {
		for _, t := range draftFormats[d.Format].turns() {
			ban := 0
			if t.ban {
				ban = 1
			}
			v.Order = append(v.Order, [2]int{d.game().First ^ t.team, ban})
		}
	}
	return v
}

func (s *service) viewDraft(r *draftRoom, captain int) draftView {
	now := s.now()
	v := r.view(captain, now.UnixMilli())
	s.drafts.mu.Lock()
	defer s.drafts.mu.Unlock()
	if m, ok := s.drafts.matches[r.code]; ok && m.until > now.Unix() && v.Phase == draftResultPhase {
		v.Match = &m
	}
	return v
}

type draftRow struct {
	Code     string `json:"code"`
	Opponent string `json:"opponent"` // "" while nobody joined
	Format   string `json:"format"`
	Best     int    `json:"best"`
	Fearless bool   `json:"fearless"`
	Phase    string `json:"phase"`
	Game     int    `json:"game"`
	Wins     [2]int `json:"wins"` // yours, theirs
	YourTurn bool   `json:"your_turn"`
	Done     bool   `json:"done"`
	At       int64  `json:"at"`
}

// ------------------------------------------------------------- endpoints

// drafter is the signed-in player. Drafts on DEV are for DEV Testers, like
// its queues.
func (s *service) drafter(r *http.Request) (account, string, error) {
	a, channel, e := s.player(s.db, r)
	if e == nil && channel == "dev" && !a.Dev {
		e = fail(403, "forbidden", "Captain drafts on DEV are for DEV Testers.")
	}
	return a, channel, e
}

// myDrafts lists the player's own drafts: open ones first, then the newest.
func (s *service) myDrafts(w http.ResponseWriter, r *http.Request) error {
	a, channel, e := s.drafter(r)
	if e != nil {
		return e
	}
	out := []draftRow{}
	e = rowsOf(s.db, func(rows *sql.Rows) error {
		var d draftRow
		var raw string
		var me int
		if e := rows.Scan(&d.Code, &d.Opponent, &me, &d.Done, &raw, &d.At); e != nil {
			return e
		}
		var st draftState
		if e := json.Unmarshal([]byte(raw), &st); e != nil {
			return e
		}
		wins := st.wins()
		d.Format, d.Best, d.Fearless, d.Phase, d.Game = st.Format, st.Best, st.Fearless, st.Phase, len(st.Games)
		if st.Phase == draftRoomPhase || st.Phase == draftSelectPhase || st.Phase == draftNextPhase {
			d.Game++
		}
		d.Wins, d.YourTurn = [2]int{wins[me], wins[1-me]}, !d.Done && st.waitsFor(me)
		out = append(out, d)
		return nil
	}, `SELECT d.code,COALESCE(o.display_name,''),d.host_id<>?1,d.done,d.state,d.updated_at FROM drafts d
LEFT JOIN accounts o ON o.id=CASE WHEN d.host_id=?1 THEN d.guest_id ELSE d.host_id END
WHERE (d.host_id=?1 OR d.guest_id=?1) AND d.channel=?2 AND d.updated_at>?3-CASE WHEN d.done THEN ?4 ELSE ?5 END ORDER BY d.done,d.updated_at DESC LIMIT ?6`,
		a.ID, channel, s.now().Unix(), draftDoneSeconds, draftOpenSeconds, draftListed)
	if e != nil {
		return e
	}
	respond(w, 200, map[string]any{"drafts": out})
	return nil
}

func (s *service) createDraft(w http.ResponseWriter, r *http.Request) error {
	a, channel, e := s.drafter(r)
	if e != nil {
		return e
	}
	var in struct {
		Format   string `json:"format"`
		Best     int    `json:"best"`
		Fearless bool   `json:"fearless"`
		Timer    string `json:"timer"`
	}
	if e = body(w, r, &in); e != nil {
		return e
	}
	_, format := draftFormats[in.Format]
	_, timer := draftTimers[in.Timer]
	if !format || !timer || !slices.Contains([]int{1, 3, 5}, in.Best) {
		return bad()
	}
	raw, e := json.Marshal(draftState{Format: in.Format, Best: in.Best, Fearless: in.Fearless && in.Best > 1, Timer: in.Timer, Phase: draftRoomPhase, Games: []draftGame{}})
	if e != nil {
		return e
	}
	now := s.now().Unix()
	code := ""
	e = s.transact(r.Context(), func(tx *sql.Tx) error {
		n, e := count(tx, "SELECT COUNT(*) FROM drafts WHERE host_id=? AND done=0 AND updated_at>?", a.ID, now-draftOpenSeconds)
		if e != nil {
			return e
		}
		if n >= draftMaxOpen {
			return fail(409, "too_many", "You have ten open drafts. Finish one, or leave one that nobody joined.")
		}
		for {
			code = newDraftCode()
			done, e := tx.Exec("INSERT INTO drafts(code,host_id,channel,state,updated_at) VALUES(?,?,?,?,?) ON CONFLICT DO NOTHING", code, a.ID, channel, string(raw), now)
			if e != nil {
				return e
			}
			if n, e := done.RowsAffected(); e != nil || n == 1 {
				return e
			}
		}
	})
	if e != nil {
		return e
	}
	return s.answerDraft(w, a, channel, code, "")
}

// syncDraft is the regular look: the caller is here, hovers this, and gets
// the draft back. Someone who isn't a captain watches.
func (s *service) syncDraft(w http.ResponseWriter, r *http.Request) error {
	a, channel, e := s.drafter(r)
	if e != nil {
		return e
	}
	var in struct {
		Hover string `json:"hover"`
	}
	if e = body(w, r, &in); e != nil {
		return e
	}
	if len(in.Hover) > 40 {
		return bad()
	}
	return s.answerDraft(w, a, channel, r.PathValue("code"), in.Hover)
}

func (s *service) answerDraft(w http.ResponseWriter, a account, channel, code, hover string) error {
	room, e := s.room(code, channel)
	if e != nil {
		return e
	}
	defer room.mu.Unlock()
	captain, e := s.arrive(room, a)
	if e != nil {
		return e
	}
	// A turn that just ran out still gets what was hovered in it.
	if s.advance(room) {
		if e = s.saveDraft(room); e != nil {
			return e
		}
	}
	if captain >= 0 {
		room.hover[captain] = hover
	}
	respond(w, 200, s.viewDraft(room, captain))
	return nil
}

// arrive notes that someone is here, as a captain or a watcher.
func (s *service) arrive(r *draftRoom, a account) (int, error) {
	now := s.now().UnixMilli()
	captain := r.captain(a.ID)
	if captain >= 0 {
		r.seen[captain], r.names[captain] = now, a.Name
		return captain, nil
	}
	if _, ok := r.watchers[a.ID]; !ok {
		if e := s.welcome(r, a); e != nil {
			return -1, e
		}
		if len(r.watchers) >= draftMaxWatchers {
			return -1, fail(409, "full", "Too many people are watching this draft.")
		}
	}
	r.watchers[a.ID] = draftWatcher{a.Name, now}
	return -1, nil
}

// welcome turns away anyone who blocked, or was blocked by, a captain.
func (s *service) welcome(r *draftRoom, a account) error {
	for _, id := range r.ids {
		if id == "" {
			continue
		}
		if no, e := blocked(s.db, a.ID, id); e != nil {
			return e
		} else if no {
			return noDraft()
		}
	}
	return nil
}

// joinDraft gives the second captain's seat to the first person who asks.
func (s *service) joinDraft(r *draftRoom, a account) error {
	s.dropDraftInvite(a.ID, r.code)
	if r.captain(a.ID) >= 0 || r.ids[1] != "" {
		return nil
	}
	if e := s.welcome(r, a); e != nil {
		return e
	}
	r.ids[1] = a.ID
	if e := s.saveDraft(r); e != nil {
		r.ids[1] = ""
		return e
	}
	delete(r.watchers, a.ID)
	return nil
}

type draftMove struct {
	Ready  bool   `json:"ready"`
	Choice string `json:"choice"`
	Game   int    `json:"game"`
	Step   int    `json:"step"`
	ID     string `json:"id"`
	Winner int    `json:"winner"`
}

func (s *service) draftAction(w http.ResponseWriter, r *http.Request) error {
	a, channel, e := s.drafter(r)
	if e != nil {
		return e
	}
	var in draftMove
	if e = body(w, r, &in); e != nil {
		return e
	}
	action := r.PathValue("action")
	if action == "dismiss" {
		s.dropDraftInvite(a.ID, strings.ToUpper(r.PathValue("code")))
		respond(w, 200, map[string]bool{"ok": true})
		return nil
	}
	room, e := s.room(r.PathValue("code"), channel)
	if e != nil {
		return e
	}
	defer room.mu.Unlock()
	if action == "leave" {
		if e = s.leaveDraft(room, a); e == nil {
			respond(w, 200, map[string]bool{"ok": true})
		}
		return e
	}
	if action == "join" {
		if e = s.joinDraft(room, a); e != nil {
			return e
		}
	}
	captain, e := s.arrive(room, a)
	if e != nil {
		return e
	}
	changed := s.advance(room)
	var refused error
	switch {
	case action == "join":
	case captain < 0:
		refused = fail(403, "watching", "Only the two captains can do that.")
	case action == "invite":
		refused = s.inviteToDraft(room, a, in.ID)
	default:
		if refused = s.move(room, captain, action, in); refused == nil {
			changed = true
		}
	}
	if changed {
		if e = s.saveDraft(room); e != nil {
			// Memory is ahead of the disk: read the draft again next time.
			s.dropRoom(room)
			return e
		}
	}
	if refused != nil {
		return refused
	}
	respond(w, 200, s.viewDraft(room, captain))
	return nil
}

// move is a captain's own change to the draft.
func (s *service) move(r *draftRoom, captain int, action string, in draftMove) error {
	d := &r.state
	switch action {
	case "ready":
		// Once the game started there is nothing left to be ready for.
		if d.Phase == draftRoomPhase || d.Phase == draftNextPhase {
			d.Ready[captain] = in.Ready
			r.begin(s.now().UnixMilli())
		}
	case "choose":
		if d.Phase != draftSelectPhase || d.chooser() != captain || !slices.Contains(d.options(), in.Choice) {
			return lateDraft()
		}
		r.choose(in.Choice)
	case "lock":
		if d.Phase != draftDraftPhase || in.Game != len(d.Games) || in.Step != len(d.game().Steps) {
			return lateDraft()
		}
		if who, _ := d.turn(); who != captain {
			return lateDraft()
		}
		if !slices.Contains(s.freeVoyagers(r), in.ID) {
			return fail(409, "taken", "That Voyager can't be taken now.")
		}
		r.take(in.ID)
	case "result":
		// One captain says who won, the other says the same. -1 takes it back.
		if d.Phase != draftResultPhase || in.Game != len(d.Games) || in.Winner < -1 || in.Winner > 1 {
			return lateDraft()
		}
		if in.Winner < 0 {
			d.Claim = nil
		} else if d.Claim != nil && d.Claim.By != captain && d.Claim.Winner == in.Winner {
			d.game().Winner, d.Claim, d.Phase = in.Winner, nil, draftNextPhase
			if d.wins()[in.Winner] > d.Best/2 {
				d.Phase = draftDonePhase
			}
		} else {
			d.Claim = &draftClaim{captain, in.Winner}
		}
	default:
		return bad()
	}
	return nil
}

// leaveDraft: a captain can come back with the code. Before the first game
// the second seat opens again, and a draft nobody joined goes away.
func (s *service) leaveDraft(r *draftRoom, a account) error {
	captain := r.captain(a.ID)
	if captain < 0 {
		delete(r.watchers, a.ID)
		return nil
	}
	r.seen[captain] = 0
	d := &r.state
	if d.Phase == draftRoomPhase && r.ids[1] == "" {
		if _, e := s.db.Exec("DELETE FROM drafts WHERE code=?", r.code); e != nil {
			return e
		}
		s.dropRoom(r)
		return nil
	}
	if d.finished() {
		return nil
	}
	d.Ready[captain] = false
	if d.Phase == draftRoomPhase && captain == 1 {
		r.ids[1], r.names[1], d.Ready = "", "", [2]bool{}
	}
	s.advance(r)
	return s.saveDraft(r)
}

// ----------------------------------------------------- playing the draft

type draftCaptain struct {
	Account string `json:"account"`
	Name    string `json:"name"`
}

// draftLineup is a drafted game as a game server needs it. Captains, wins,
// picks and bans are listed Blue first.
type draftLineup struct {
	Code     string          `json:"code"`
	Size     int             `json:"size"`
	Best     int             `json:"best"`
	Game     int             `json:"game"`
	Captains [2]draftCaptain `json:"captains"`
	Wins     [2]int          `json:"wins"`
	Picks    [2][]string     `json:"picks"`
	Bans     [2][]string     `json:"bans"`
}

func (r *draftRoom) lineup() draftLineup {
	d := &r.state
	g := *d.game()
	out := draftLineup{Code: r.code, Size: draftFormats[d.Format].size, Best: d.Best, Game: len(d.Games), Bans: [2][]string{{}, {}}}
	picks, wins := d.picks(g), d.wins()
	for side := range 2 {
		captain := g.Blue ^ side
		out.Captains[side] = draftCaptain{r.ids[captain], r.names[captain]}
		out.Wins[side], out.Picks[side] = wins[captain], picks[captain]
	}
	for i, turn := range draftFormats[d.Format].turns() {
		if turn.ban {
			side := g.Blue ^ g.First ^ turn.team
			out.Bans[side] = append(out.Bans[side], g.Steps[i])
		}
	}
	return out
}

// loadedDraft is a game server's call: a captain in its lobby loaded their
// drafted game, or (every 20 seconds) it still has that game, or let go of it.
// The answer is the lineup. Any error means the server should drop the draft,
// except that it may have been a hiccup when the status is 500 or above.
func (s *service) loadedDraft(w http.ResponseWriter, r *http.Request) error {
	if !s.matchServer(remote(r)) {
		return fail(403, "forbidden", "A registered game server is required.")
	}
	var in struct {
		Code     string `json:"code"`
		Account  string `json:"account"`
		Instance string `json:"instance"`
		Game     int    `json:"game"` // 0 when it was only just loaded
		Bots     bool   `json:"bots"`
		Playing  bool   `json:"playing"`
		Over     bool   `json:"over"`
	}
	if e := body(w, r, &in); e != nil {
		return e
	}
	room, e := s.room(in.Code, instanceChannel(in.Instance))
	if e != nil {
		return e
	}
	defer room.mu.Unlock()
	captain := room.captain(in.Account)
	if captain < 0 || in.Account == "" {
		return fail(403, "watching", "Only the two captains can load their draft.")
	}
	if in.Over {
		s.dropDraftMatch(room.code)
		respond(w, 200, map[string]bool{"ok": true})
		return nil
	}
	if room.state.Phase != draftResultPhase || in.Game != 0 && in.Game != len(room.state.Games) {
		return fail(409, "late", "That draft has no game waiting to be played.")
	}
	s.drafts.mu.Lock()
	s.drafts.matches[room.code] = draftMatch{captain, in.Bots, in.Playing, s.now().Unix() + draftMatchSeconds}
	s.drafts.mu.Unlock()
	respond(w, 200, room.lineup())
	return nil
}

func (s *service) dropDraftMatch(code string) {
	s.drafts.mu.Lock()
	defer s.drafts.mu.Unlock()
	delete(s.drafts.matches, code)
}

// draftResult is what a match report says about the draft it played.
type draftResult struct {
	Code    string
	Game    int
	By      string   // the captain's account that loaded it
	Present []string // accounts that were there when the match started
}

// settleDraft writes a finished match's winner into its series. With both
// captains there it counts at once, otherwise the other one has to agree. A
// repeated report, or one for a game the captains settled themselves, changes
// nothing.
func (s *service) settleDraft(m report) error {
	c := m.CaptainDraft
	if c == nil || m.Winner < 0 || m.Winner > 1 {
		return nil
	}
	room, e := s.room(c.Code, instanceChannel(m.Instance))
	var gone problem
	if errors.As(e, &gone) {
		return nil
	}
	if e != nil {
		return e
	}
	defer room.mu.Unlock()
	s.dropDraftMatch(room.code)
	by := room.captain(c.By)
	if by < 0 || c.By == "" || room.state.Phase != draftResultPhase || c.Game != len(room.state.Games) {
		return nil
	}
	// Whoever was there says it. The captain who loaded it may have left before
	// the match, and then the result still needs their word.
	claim := draftMove{Game: c.Game, Winner: room.state.game().Blue ^ m.Winner}
	there := []int{}
	for captain, id := range room.ids {
		if slices.Contains(c.Present, id) {
			there = append(there, captain)
		}
	}
	if len(there) == 0 {
		there = append(there, by)
	}
	for _, captain := range there {
		if room.state.Phase != draftResultPhase {
			break
		}
		if e = s.move(room, captain, "result", claim); e != nil {
			return e
		}
	}
	if e = s.saveDraft(room); e != nil {
		s.dropRoom(room)
		if errors.As(e, &gone) {
			return nil
		}
	}
	return e
}

// --------------------------------------------------------------- invites

// inviteToDraft asks a friend who is online. The invite reaches them with
// their friends list.
func (s *service) inviteToDraft(r *draftRoom, a account, friend string) error {
	if r.captain(friend) >= 0 {
		return fail(409, "here", "They are already here.")
	}
	ok, e := areFriends(s.db, a.ID, friend)
	if e != nil {
		return e
	}
	if !ok {
		return fail(403, "not_friends", "You can only invite friends.")
	}
	now := s.now().Unix()
	s.social.mu.Lock()
	them := s.social.presence[friend]
	s.social.mu.Unlock()
	if !them.online(now) || them.hidden {
		return fail(409, "offline", "They aren't online right now.")
	}
	if them.channel != r.channel {
		return fail(409, "version", "They are on a different version of the game.")
	}
	s.drafts.mu.Lock()
	defer s.drafts.mu.Unlock()
	if s.drafts.invites[friend] == nil {
		s.drafts.invites[friend] = map[string]draftInvite{}
	}
	s.drafts.invites[friend][a.ID] = draftInvite{r.code, now + inviteSeconds}
	return nil
}

func (s *service) dropDraftInvite(to, code string) {
	s.drafts.mu.Lock()
	defer s.drafts.mu.Unlock()
	for from, i := range s.drafts.invites[to] {
		if i.code == code {
			delete(s.drafts.invites[to], from)
		}
	}
	if len(s.drafts.invites[to]) == 0 {
		delete(s.drafts.invites, to)
	}
}

type socialDraft struct {
	socialPerson
	Code string `json:"code"`
}

// draftInvites are the invites from these friends that still stand.
func (s *service) draftInvites(to string, friends []socialPerson) []socialDraft {
	out := []socialDraft{}
	now := s.now().Unix()
	s.drafts.mu.Lock()
	defer s.drafts.mu.Unlock()
	for _, person := range friends {
		if i, ok := s.drafts.invites[to][person.ID]; ok && i.until > now {
			out = append(out, socialDraft{person, i.code})
		}
	}
	return out
}

// ------------------------------------------------------------ housekeeping

func (s *service) openRooms() []*draftRoom {
	s.drafts.mu.Lock()
	defer s.drafts.mu.Unlock()
	out := make([]*draftRoom, 0, len(s.drafts.rooms))
	for _, r := range s.drafts.rooms {
		out = append(out, r)
	}
	return out
}

// forgetDrafts drops a deleted account's drafts and invites from memory.
func (s *service) forgetDrafts(id string) {
	for _, r := range s.openRooms() {
		r.mu.Lock()
		if r.captain(id) >= 0 {
			s.dropRoom(r)
		}
		delete(r.watchers, id)
		r.mu.Unlock()
	}
	s.drafts.mu.Lock()
	defer s.drafts.mu.Unlock()
	delete(s.drafts.invites, id)
	for _, from := range s.drafts.invites {
		delete(from, id)
	}
}

// draftsTick runs every clock, also when nobody asks, and lets drafts nobody
// is looking at out of memory.
func (s *service) draftsTick() (failed error) {
	now := s.now().UnixMilli()
	for _, r := range s.openRooms() {
		r.mu.Lock()
		if r.gone || !r.loaded {
			r.mu.Unlock()
			continue
		}
		last := max(r.seen[0], r.seen[1])
		for id, w := range r.watchers {
			last = max(last, w.seen)
			if now-w.seen >= draftAwayMs {
				delete(r.watchers, id)
			}
		}
		// The saved draft is up to date, but for the clocks of a turn both
		// captains walked out on.
		idle := now-last >= draftIdleMs
		if s.advance(r) || idle && r.state.Parked {
			if e := s.saveDraft(r); e != nil && !r.gone {
				failed, idle = e, true
			}
		}
		if idle {
			s.dropRoom(r)
		}
		r.mu.Unlock()
	}
	return failed
}

func (s *service) runDrafts(ctx context.Context) {
	tick := time.NewTicker(time.Second)
	defer tick.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-tick.C:
			if s.draftsTick() != nil && ctx.Err() == nil {
				log.Print("captain draft tick failed")
			}
		}
	}
}

// tidyDrafts forgets old drafts and invites.
func (s *service) tidyDrafts(ctx context.Context) error {
	now := s.now().Unix()
	s.drafts.mu.Lock()
	for to, list := range s.drafts.invites {
		for from, i := range list {
			if i.until <= now {
				delete(list, from)
			}
		}
		if len(list) == 0 {
			delete(s.drafts.invites, to)
		}
	}
	for code, m := range s.drafts.matches {
		if m.until <= now {
			delete(s.drafts.matches, code)
		}
	}
	s.drafts.mu.Unlock()
	_, e := s.db.ExecContext(ctx, "DELETE FROM drafts WHERE updated_at<=?-CASE WHEN done THEN ? ELSE ? END", now, draftDoneSeconds, draftOpenSeconds)
	return e
}

func (s *service) draftsRoutes(mux *http.ServeMux) {
	mux.HandleFunc("GET /v1/drafts", handle(s.myDrafts))
	mux.HandleFunc("POST /v1/drafts", handle(s.createDraft))
	mux.HandleFunc("POST /v1/drafts/{code}", handle(s.syncDraft))
	mux.HandleFunc("POST /v1/drafts/{code}/{action}", handle(s.draftAction))
	mux.HandleFunc("POST /v1/draft-matches", handle(s.loadedDraft))
}
