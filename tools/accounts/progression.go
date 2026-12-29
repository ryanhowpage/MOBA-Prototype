package main

import (
	"database/sql"
	_ "embed"
	"encoding/json"
	"errors"
	"fmt"
	"hash/fnv"
	"net/http"
	"regexp"
	"slices"
	"strings"
	"time"
)

// Account levels, Voyager Keys, unlocked Voyagers and badges. Only this
// service writes them: matches earn XP when a registered game server reports
// them (see match), and a player spends Keys through unlockVoyager. DEV and
// main keep separate progress; badges belong to the account.
//
// Every number and the Voyager list live in progression.json. A Voyager the
// list doesn't know is open to everyone, so a game build that is newer than
// this service never locks its players out.

//go:embed progression.json
var progressionJSON []byte

const progressionSchema = `
CREATE TABLE IF NOT EXISTS progress(account_id TEXT NOT NULL REFERENCES accounts(id),channel TEXT NOT NULL,xp INTEGER NOT NULL DEFAULT 0,keys INTEGER NOT NULL DEFAULT 0,credits INTEGER NOT NULL DEFAULT 0,as_new INTEGER NOT NULL DEFAULT 0,PRIMARY KEY(account_id,channel));
CREATE TABLE IF NOT EXISTS progress_ledger(id INTEGER PRIMARY KEY,account_id TEXT NOT NULL REFERENCES accounts(id),channel TEXT NOT NULL,kind TEXT NOT NULL,ref TEXT NOT NULL,at INTEGER NOT NULL,xp INTEGER NOT NULL DEFAULT 0,keys INTEGER NOT NULL DEFAULT 0,credits INTEGER NOT NULL DEFAULT 0,detail TEXT NOT NULL DEFAULT '{}',UNIQUE(account_id,channel,kind,ref));
CREATE TABLE IF NOT EXISTS owned_items(account_id TEXT NOT NULL REFERENCES accounts(id),channel TEXT NOT NULL,kind TEXT NOT NULL,item TEXT NOT NULL,at INTEGER NOT NULL,PRIMARY KEY(account_id,channel,kind,item));
CREATE TABLE IF NOT EXISTS account_badges(account_id TEXT NOT NULL REFERENCES accounts(id),badge TEXT NOT NULL,note TEXT NOT NULL DEFAULT '',at INTEGER NOT NULL,PRIMARY KEY(account_id,badge));
CREATE TABLE IF NOT EXISTS all_cosmetics(account_id TEXT PRIMARY KEY REFERENCES accounts(id),at INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS badge_choice(account_id TEXT PRIMARY KEY REFERENCES accounts(id),badge TEXT NOT NULL);
`

type progressionVoyager struct {
	ID    string `json:"id"`
	Class string `json:"class"`
	// Added is the day (YYYY-MM-DD) the Voyager reaches LIVE. Empty for the
	// Voyagers that were there before unlocks.
	Added string `json:"added"`
	added time.Time
	// Held keeps a Voyager that is on DEV off LIVE until someone gives it an
	// added day instead.
	Held bool `json:"held"`
}

type progression struct {
	Enforce map[string]bool `json:"enforce"`
	// OpenProfiles says on which channels others can open a profile. LIVE waits
	// for the patch that gives its players the setting to close theirs.
	OpenProfiles   map[string]bool `json:"open_profiles"`
	FoundersBefore string          `json:"founders_before"`
	DayStarts      int             `json:"day_starts_utc_hour"`
	LevelCost      struct {
		First, Step, Max int
	} `json:"level_cost"`
	XP struct {
		PerMinute  float64 `json:"per_minute"`
		MaxMinutes float64 `json:"max_minutes"`
		MinMinutes float64 `json:"min_minutes"`
		Win        int     `json:"win"`
		FirstWin   int     `json:"first_win"`
		BotsLevel  int     `json:"bots_only_full_until_level"`
		BotsAfter  float64 `json:"bots_only_after"`
	} `json:"xp"`
	KeysPerLevel    int                  `json:"keys_per_level"`
	KeysKept        int                  `json:"keys_kept_with_everything"`
	CreditsPerKey   int                  `json:"credits_per_spare_key"`
	NewOpenDays     int                  `json:"new_open_days"`
	Mastery         masteryRules         `json:"mastery"`
	SkinCredits     int                  `json:"skin_credits"`
	Skins           []skin               `json:"skins"`
	Store           storeRules           `json:"store"`
	Missions        missionRules         `json:"missions"`
	Styles          map[string][]string  `json:"styles"`
	Season          seasonRules          `json:"season"`
	RotationClass   int                  `json:"rotation_per_class"`
	Starters        []string             `json:"starters"`
	Voyagers        []progressionVoyager `json:"voyagers"`
	foundersBefore  int64                // Unix seconds, 0 while everyone still counts
	rotationByClass map[string][]string
	classes         []string
}

func loadProgression(raw []byte) (*progression, error) {
	p := &progression{rotationByClass: map[string][]string{}}
	if e := json.Unmarshal(raw, p); e != nil {
		return nil, e
	}
	if p.FoundersBefore != "" {
		at, e := time.Parse(time.RFC3339, p.FoundersBefore)
		if e != nil {
			return nil, e
		}
		p.foundersBefore = at.Unix()
	}
	if p.LevelCost.First < 1 || p.LevelCost.Max < p.LevelCost.First || p.LevelCost.Step < 0 || p.KeysPerLevel < 0 || p.RotationClass < 0 {
		return nil, errors.New("invalid progression numbers")
	}
	seen := map[string]bool{}
	for i := range p.Voyagers {
		v := &p.Voyagers[i]
		if v.ID == "" || v.Class == "" || seen[v.ID] {
			return nil, fmt.Errorf("invalid progression Voyager %q", v.ID)
		}
		seen[v.ID] = true
		if v.Held && (v.Added != "" || slices.Contains(p.Starters, v.ID)) {
			return nil, fmt.Errorf("%q can't be held and also out", v.ID)
		}
		if v.Added != "" {
			at, e := time.Parse(time.DateOnly, v.Added)
			if e != nil {
				return nil, e
			}
			v.added = at
		}
	}
	for _, id := range p.Starters {
		if !seen[id] {
			return nil, fmt.Errorf("unknown starter %q", id)
		}
	}
	for _, v := range p.Voyagers {
		if slices.Contains(p.Starters, v.ID) {
			continue
		}
		if p.rotationByClass[v.Class] == nil {
			p.classes = append(p.classes, v.Class)
		}
		p.rotationByClass[v.Class] = append(p.rotationByClass[v.Class], v.ID)
	}
	slices.Sort(p.classes)
	if e := errors.Join(p.checkRewards(seen), p.checkSeason(), p.Store.check()); e != nil {
		return nil, e
	}
	// A fixed shuffle, so neighbors in the alphabet don't rotate together.
	mix := func(id string) uint32 { h := fnv.New32a(); h.Write([]byte("rotation:" + id)); return h.Sum32() }
	for _, ids := range p.rotationByClass {
		slices.SortFunc(ids, func(a, b string) int {
			if x, y := mix(a), mix(b); x != y {
				if x < y {
					return -1
				}
				return 1
			}
			return strings.Compare(a, b)
		})
	}
	return p, nil
}

func (p *progression) cost(level int) int {
	return min(p.LevelCost.Max, p.LevelCost.First+(level-1)*p.LevelCost.Step)
}

// level returns the account level for a total, the XP into it and what the
// next one costs. Levels start at 1 and have no top.
func (p *progression) level(xp int) (level, into, need int) {
	level = 1
	for need = p.cost(level); xp >= need; need = p.cost(level) {
		if need == p.LevelCost.Max {
			return level + xp/need, xp % need, need
		}
		xp -= need
		level++
	}
	return level, xp, need
}

func (p *progression) day(now int64) int64 { return (now - int64(p.DayStarts)*3600) / 86400 }

// week counts from Monday 1970-01-05; the rotation changes on Mondays.
func (p *progression) week(now int64) int64 { return (p.day(now) - 4) / 7 }
func (p *progression) weekEnds(now int64) int64 {
	return ((p.week(now)+1)*7+4)*86400 + int64(p.DayStarts)*3600
}

// released is false for a Voyager that LIVE doesn't have yet.
func (v progressionVoyager) released(channel string, now int64) bool {
	return channel == "dev" || !v.Held && (v.added.IsZero() || v.added.Unix() <= now)
}

type openVoyagers struct {
	Starters     []string `json:"starters"`
	Rotation     []string `json:"rotation"`
	RotationEnds int64    `json:"rotation_ends"`
	New          []string `json:"new"`
}

func (o openVoyagers) has(id string) bool {
	return slices.Contains(o.Starters, id) || slices.Contains(o.Rotation, id) || slices.Contains(o.New, id)
}

// open lists the Voyagers everyone can play right now.
func (p *progression) open(channel string, now int64) openVoyagers {
	out := openVoyagers{Starters: p.Starters, Rotation: []string{}, New: []string{}, RotationEnds: p.weekEnds(now)}
	weekStart := out.RotationEnds - 7*86400
	hidden := map[string]bool{}
	for _, v := range p.Voyagers {
		if !v.released(channel, now) {
			hidden[v.ID] = true
		} else if !v.added.IsZero() {
			end := v.added.Unix() + int64(p.NewOpenDays)*86400
			if now < end {
				out.New = append(out.New, v.ID)
			}
			// The introductory period ends immediately, but the pool is weekly.
			hidden[v.ID] = weekStart < end
		}
	}
	week := int(p.week(now))
	for _, class := range p.classes {
		ids := []string{}
		for _, id := range p.rotationByClass[class] {
			if !hidden[id] {
				ids = append(ids, id)
			}
		}
		for i := range min(p.RotationClass, len(ids)) {
			out.Rotation = append(out.Rotation, ids[(week*p.RotationClass+i)%len(ids)])
		}
	}
	return out
}

// locked lists the Voyagers that need a Key right now. Empty while unlocks
// are off for the channel.
func (p *progression) locked(channel string, now int64) []string {
	out := []string{}
	if !p.Enforce[channel] {
		return out
	}
	open := p.open(channel, now)
	for _, v := range p.Voyagers {
		if v.released(channel, now) && !open.has(v.ID) {
			out = append(out, v.ID)
		}
	}
	return out
}

func (p *progression) founder(a account) bool {
	return p.foundersBefore == 0 || a.Created < p.foundersBefore
}

// founderOwns is true for the Voyagers that existed when unlocks went LIVE.
func (p *progression) founderOwns(v progressionVoyager) bool {
	return p.foundersBefore == 0 || v.added.IsZero() || v.added.Unix() < p.foundersBefore
}

type badge struct {
	ID   string `json:"id"`
	Note string `json:"note"`
}

// Badges an admin gives by hand. The others follow from the account.
var grantedBadges = []string{"developer", "contributor"}
var badgeNote = regexp.MustCompile(`^[A-Za-z0-9 &-]{0,20}$`)

type queryAll interface {
	queryOne
	Query(string, ...any) (*sql.Rows, error)
}

type progressState struct {
	XP, Keys, Credits int
	AsNew             bool
	AllCosmetics      bool // given on the admin page
	Owned             []string
	Badges            []badge
	Choice            string
}

func rowsOf(q queryAll, scan func(*sql.Rows) error, query string, args ...any) error {
	rows, e := q.Query(query, args...)
	if e != nil {
		return e
	}
	defer rows.Close()
	for rows.Next() {
		if e = scan(rows); e != nil {
			return e
		}
	}
	return rows.Err()
}

func (s *service) progress(q queryAll, a account, channel string) (progressState, error) {
	st := progressState{Owned: []string{}, Badges: []badge{}}
	e := q.QueryRow("SELECT xp,keys,credits,as_new FROM progress WHERE account_id=? AND channel=?", a.ID, channel).Scan(&st.XP, &st.Keys, &st.Credits, &st.AsNew)
	if e != nil && !errors.Is(e, sql.ErrNoRows) {
		return st, e
	}
	e = rowsOf(q, func(r *sql.Rows) error {
		var id string
		e := r.Scan(&id)
		st.Owned = append(st.Owned, id)
		return e
	}, "SELECT item FROM owned_items WHERE account_id=? AND channel=? AND kind='voyager' ORDER BY item", a.ID, channel)
	if e != nil {
		return st, e
	}
	granted := map[string]string{}
	e = rowsOf(q, func(r *sql.Rows) error {
		var id, note string
		e := r.Scan(&id, &note)
		granted[id] = note
		return e
	}, "SELECT badge,note FROM account_badges WHERE account_id=?", a.ID)
	if e != nil {
		return st, e
	}
	s.fillBadges(&st, a, granted)
	if e = q.QueryRow("SELECT EXISTS(SELECT 1 FROM all_cosmetics WHERE account_id=?)", a.ID).Scan(&st.AllCosmetics); e != nil {
		return st, e
	}
	e = q.QueryRow("SELECT badge FROM badge_choice WHERE account_id=?", a.ID).Scan(&st.Choice)
	if errors.Is(e, sql.ErrNoRows) {
		e = nil
	}
	return st, e
}

func (s *service) fillBadges(st *progressState, a account, granted map[string]string) {
	// One of one: no admin action can give it.
	if s.cfg.creator != "" && a.did == s.cfg.creator {
		st.Badges = append(st.Badges, badge{ID: "creator"})
	}
	for _, id := range grantedBadges {
		if note, ok := granted[id]; ok {
			st.Badges = append(st.Badges, badge{id, note})
		}
	}
	if a.Dev {
		st.Badges = append(st.Badges, badge{ID: "tester"})
	}
	if s.prog.founder(a) {
		st.Badges = append(st.Badges, badge{ID: "founder"})
	}
}

func (st progressState) hasBadge(id string) bool {
	return slices.ContainsFunc(st.Badges, func(b badge) bool { return b.ID == id })
}

// worn is the badge others see: the chosen one, else the first the account
// has. Choosing "none" hides it.
func (st progressState) worn() badge {
	if st.Choice == "none" {
		return badge{}
	}
	for _, b := range st.Badges {
		if b.ID == st.Choice {
			return b
		}
	}
	if len(st.Badges) > 0 {
		return st.Badges[0]
	}
	return badge{}
}

// everything is true for developers and DEV Testers: they have every Voyager,
// each new one included. "Test as a new player" switches it off on DEV.
func (st progressState) everything(channel string) bool {
	return !(channel == "dev" && st.AsNew) && (st.hasBadge("creator") || st.hasBadge("developer") || st.hasBadge("tester"))
}

// noLevel is true for the Creator: no level shows anywhere, to them or to
// others. "Test as a new player" shows it on DEV.
func (st progressState) noLevel(channel string) bool {
	return !(channel == "dev" && st.AsNew) && st.hasBadge("creator")
}

// voyagers returns every Voyager the account owns for good.
func (s *service) voyagers(a account, st progressState, channel string) []string {
	asNew := channel == "dev" && st.AsNew
	out := []string{}
	for _, v := range s.prog.Voyagers {
		if !v.released(channel, s.now().Unix()) {
			continue
		}
		if st.everything(channel) || slices.Contains(s.prog.Starters, v.ID) || slices.Contains(st.Owned, v.ID) || !asNew && s.prog.founder(a) && s.prog.founderOwns(v) {
			out = append(out, v.ID)
		}
	}
	return out
}

func (s *service) ownsAll(a account, st progressState, channel string) bool {
	total := 0
	for _, v := range s.prog.Voyagers {
		if v.released(channel, s.now().Unix()) {
			total++
		}
	}
	return len(s.voyagers(a, st, channel)) == total
}

func (s *service) progressReply(q queryAll, a account, channel string) (map[string]any, error) {
	st, e := s.progress(q, a, channel)
	if e != nil {
		return nil, e
	}
	rewards, e := s.rewards(q, a, st, channel)
	if e != nil {
		return nil, e
	}
	level, into, need := s.prog.level(st.XP)
	out := map[string]any{
		"channel": channel, "xp": st.XP, "level": level, "into": into, "need": need, "keys": st.Keys, "credits": st.Credits,
		"unlocks": s.prog.Enforce[channel], "open": s.prog.open(channel, s.now().Unix()), "locked": s.prog.locked(channel, s.now().Unix()),
		"owned": s.voyagers(a, st, channel), "everything": st.everything(channel), "no_level": st.noLevel(channel),
		"badges": st.Badges, "badge": st.worn(), "as_new": channel == "dev" && st.AsNew, "last": nil,
	}
	for key, value := range rewards {
		out[key] = value
	}
	var detail string
	e = q.QueryRow("SELECT detail FROM progress_ledger WHERE account_id=? AND channel=? AND kind='match' ORDER BY id DESC LIMIT 1", a.ID, channel).Scan(&detail)
	if errors.Is(e, sql.ErrNoRows) {
		return out, nil
	}
	out["last"] = json.RawMessage(detail)
	return out, e
}

// earn adds XP and pays what the new levels give, plus any other Keys and Credits. It returns the change for
// the ledger row that caused it.
type earned struct {
	XP          int `json:"xp"`
	Before      int `json:"xp_before"`
	LevelBefore int `json:"level_before"`
	Level       int `json:"level"`
	Keys        int `json:"keys"`
	Credits     int `json:"credits"`
	// Season is left out while no season runs.
	Season *seasonEarned `json:"season,omitempty"`
}

func (s *service) earn(tx *sql.Tx, a account, channel string, xp, keys, credits int, rewardAt int64) (earned, error) {
	st, e := s.progress(tx, a, channel)
	if e != nil {
		return earned{}, e
	}
	out := earned{XP: xp, Before: st.XP, Credits: credits}
	out.LevelBefore, _, _ = s.prog.level(st.XP)
	out.Level, _, _ = s.prog.level(st.XP + xp)
	out.Keys = (out.Level-out.LevelBefore)*s.prog.KeysPerLevel + keys
	// Someone who has every Voyager keeps a few Keys for new ones. The rest
	// turn into Credits.
	if out.Keys > 0 && s.ownsAll(a, st, channel) {
		if spare := min(out.Keys, st.Keys+out.Keys-s.prog.KeysKept); spare > 0 {
			out.Keys -= spare
			out.Credits += spare * s.prog.CreditsPerKey
		}
	}
	if out.Season, e = s.earnSeason(tx, a, channel, xp, rewardAt); e != nil {
		return earned{}, e
	}
	if out.Season != nil {
		out.Credits += out.Season.Bonus
		for _, w := range out.Season.Rewards {
			out.Credits += w.Credits
		}
	}
	_, e = tx.Exec("INSERT INTO progress(account_id,channel,xp,keys,credits) VALUES(?,?,?,?,?) ON CONFLICT(account_id,channel) DO UPDATE SET xp=xp+excluded.xp,keys=keys+excluded.keys,credits=credits+excluded.credits", a.ID, channel, xp, out.Keys, out.Credits)
	return out, e
}

func instanceChannel(instance string) string {
	if instance == "beta" {
		return "dev"
	}
	return "main"
}

type xpPart struct {
	What string `json:"what"`
	XP   int    `json:"xp"`
}

// awardMatch pays one player's XP for a reported match, inside the
// transaction that stores the match, so a repeated report never pays twice.
func (s *service) awardMatch(tx *sql.Tx, m report, team int, p playerResult, rewardAt int64) error {
	x := s.prog.XP
	minutes := m.Duration / 60
	if p.Left || p.idle() || minutes < x.MinMinutes {
		return nil
	}
	a, e := s.getAccount(tx, p.Account)
	if errors.Is(e, sql.ErrNoRows) {
		return nil
	}
	if e != nil {
		return e
	}
	now := s.now().Unix()
	channel := instanceChannel(m.Instance)
	// Someone who rejoined in another seat is in the report twice. They are
	// paid once.
	var paid int
	e = tx.QueryRow("SELECT COUNT(*) FROM progress_ledger WHERE account_id=? AND channel=? AND kind='match' AND ref=?", a.ID, channel, m.ID).Scan(&paid)
	if e != nil || paid > 0 {
		return e
	}
	parts := []xpPart{{"time", int(min(minutes, x.MaxMinutes) * x.PerMinute)}}
	won := team == m.Winner
	firstWin := false
	if won {
		parts = append(parts, xpPart{"win", x.Win})
		res, e := tx.Exec("INSERT INTO progress_ledger(account_id,channel,kind,ref,at) VALUES(?,?,'first_win',?,?) ON CONFLICT DO NOTHING", a.ID, channel, fmt.Sprint(s.prog.day(rewardAt)), now)
		if e != nil {
			return e
		}
		if n, e := res.RowsAffected(); e != nil {
			return e
		} else if n == 1 {
			firstWin = true
			parts = append(parts, xpPart{"first_win", x.FirstWin})
		}
	}
	total := 0
	for _, part := range parts {
		total += part.XP
	}
	botsOnly := true
	for _, t := range m.Teams {
		for _, other := range t.Players {
			// A server from before accounts had levels doesn't say who was a
			// bot, so its matches pay in full.
			if t.Team != team && (other.Human == nil || *other.Human || other.Left) {
				botsOnly = false
			}
		}
	}
	for _, departed := range m.Replaced {
		if departed.Team != team {
			botsOnly = false
			break
		}
	}
	if botsOnly {
		var xp int
		e = tx.QueryRow("SELECT xp FROM progress WHERE account_id=? AND channel=?", a.ID, channel).Scan(&xp)
		if e != nil && !errors.Is(e, sql.ErrNoRows) {
			return e
		}
		if level, _, _ := s.prog.level(xp); level > x.BotsLevel {
			half := int(float64(total) * x.BotsAfter)
			parts = append(parts, xpPart{"bots_only", half - total})
			total = half
		}
	}
	// Mastery counts the match itself. Missions pay on top.
	mastery, e := s.earnMastery(tx, a, channel, voyagerID(p.Champion), total)
	if e != nil {
		return e
	}
	done, e := s.advanceMissions(tx, a, channel, m.Map, p, won, rewardAt)
	if e != nil {
		return e
	}
	if done.XP > 0 {
		parts = append(parts, xpPart{"missions", done.XP})
		total += done.XP
	}
	got, e := s.earn(tx, a, channel, total, done.Keys, done.Credits+mastery.Credits, rewardAt)
	if e != nil {
		return e
	}
	detail, e := json.Marshal(struct {
		Match    string   `json:"match_id"`
		At       int64    `json:"at"`
		Voyager  string   `json:"voyager"`
		Won      bool     `json:"won"`
		FirstWin bool     `json:"first_win"`
		Parts    []xpPart `json:"parts"`
		// Missions finished by this match. WeeklyKeys of earned.Keys came from
		// finishing the week's set.
		Missions   []string        `json:"missions"`
		WeeklyKeys int             `json:"weekly_keys"`
		Chapters   []chapterEarned `json:"chapters"`
		Mastery    masteryEarned   `json:"mastery"`
		earned
	}{m.ID, now, voyagerID(p.Champion), won, firstWin, parts, done.Texts, done.Keys, done.Chapters, mastery, got})
	if e != nil {
		return e
	}
	_, e = tx.Exec("INSERT INTO progress_ledger(account_id,channel,kind,ref,at,xp,keys,credits,detail) VALUES(?,?,'match',?,?,?,?,?,?)", a.ID, channel, m.ID, now, got.XP, got.Keys, got.Credits, string(detail))
	return e
}

// voyagerID turns "res://data/vesper.tres" into "vesper".
func voyagerID(path string) string {
	return strings.TrimSuffix(path[strings.LastIndex(path, "/")+1:], ".tres")
}

func (s *service) player(q queryOne, r *http.Request) (account, string, error) {
	a, e := s.identity(q, bearer(r))
	if e != nil {
		return a, "", e
	}
	channel := r.URL.Query().Get("channel")
	if !settingsChannels[channel] {
		return a, "", bad()
	}
	return a, channel, nil
}

func (s *service) myProgress(w http.ResponseWriter, r *http.Request) error {
	a, channel, e := s.player(s.db, r)
	if e != nil {
		return e
	}
	// Opening the screen is what deals the day's missions.
	var out map[string]any
	e = s.transact(r.Context(), func(tx *sql.Tx) error {
		if e := s.dealMissions(tx, a, channel, s.now().Unix()); e != nil {
			return e
		}
		out, e = s.progressReply(tx, a, channel)
		return e
	})
	if e == nil {
		respond(w, 200, out)
	}
	return e
}

// change runs one player action and answers with the new progress.
func (s *service) change(w http.ResponseWriter, r *http.Request, fn func(*sql.Tx, account, string) error) error {
	var out map[string]any
	e := s.transact(r.Context(), func(tx *sql.Tx) error {
		a, channel, e := s.player(tx, r)
		if e != nil {
			return e
		}
		if e = fn(tx, a, channel); e != nil {
			return e
		}
		out, e = s.progressReply(tx, a, channel)
		return e
	})
	if e == nil {
		respond(w, 200, out)
	}
	return e
}

func (s *service) unlockVoyager(w http.ResponseWriter, r *http.Request) error {
	var input struct{ Voyager string }
	if e := body(w, r, &input); e != nil {
		return e
	}
	return s.change(w, r, func(tx *sql.Tx, a account, channel string) error {
		now := s.now().Unix()
		known := slices.ContainsFunc(s.prog.Voyagers, func(v progressionVoyager) bool {
			return v.ID == input.Voyager && v.released(channel, now)
		})
		if !known {
			return fail(404, "unknown_voyager", "That Voyager can't be unlocked yet.")
		}
		st, e := s.progress(tx, a, channel)
		if e != nil {
			return e
		}
		if slices.Contains(s.voyagers(a, st, channel), input.Voyager) {
			return fail(409, "owned", "You already own this Voyager.")
		}
		if st.Keys < 1 {
			return fail(409, "no_keys", "You need a Voyager Key. Every account level gives one.")
		}
		if _, e = tx.Exec("UPDATE progress SET keys=keys-1 WHERE account_id=? AND channel=?", a.ID, channel); e != nil {
			return e
		}
		if _, e = tx.Exec("INSERT INTO owned_items(account_id,channel,kind,item,at) VALUES(?,?,'voyager',?,?)", a.ID, channel, input.Voyager, now); e != nil {
			return e
		}
		_, e = tx.Exec("INSERT INTO progress_ledger(account_id,channel,kind,ref,at,keys) VALUES(?,?,'unlock',?,?,-1)", a.ID, channel, input.Voyager, now)
		return e
	})
}

func (s *service) wearBadge(w http.ResponseWriter, r *http.Request) error {
	var input struct{ Badge string }
	if e := body(w, r, &input); e != nil {
		return e
	}
	return s.change(w, r, func(tx *sql.Tx, a account, channel string) error {
		st, e := s.progress(tx, a, channel)
		if e != nil {
			return e
		}
		if input.Badge != "none" && !st.hasBadge(input.Badge) {
			return fail(403, "no_badge", "You don't have that badge.")
		}
		_, e = tx.Exec("INSERT INTO badge_choice(account_id,badge) VALUES(?,?) ON CONFLICT(account_id) DO UPDATE SET badge=excluded.badge", a.ID, input.Badge)
		return e
	})
}

// testAsNew lets a DEV Tester see DEV the way a new player would, and start
// that progress over. It never touches LIVE progress.
func (s *service) testAsNew(w http.ResponseWriter, r *http.Request) error {
	var input struct{ On, Reset bool }
	if e := body(w, r, &input); e != nil {
		return e
	}
	return s.change(w, r, func(tx *sql.Tx, a account, channel string) error {
		if channel != "dev" || !a.Dev {
			return fail(403, "forbidden", "Only DEV Testers can do this, and only on DEV.")
		}
		if input.Reset {
			for _, table := range []string{"progress", "progress_ledger", "owned_items", "mastery", "missions", "equipped", "season_xp"} {
				if _, e := tx.Exec("DELETE FROM "+table+" WHERE account_id=? AND channel='dev'", a.ID); e != nil {
					return e
				}
			}
		}
		_, e := tx.Exec("INSERT INTO progress(account_id,channel,as_new) VALUES(?,'dev',?) ON CONFLICT(account_id,channel) DO UPDATE SET as_new=excluded.as_new", a.ID, input.On)
		return e
	})
}

// publicProgression tells game servers which Voyagers need a Key right now.
func (s *service) publicProgression(w http.ResponseWriter, r *http.Request) error {
	channel := r.URL.Query().Get("channel")
	if !settingsChannels[channel] {
		return bad()
	}
	now := s.now().Unix()
	respond(w, 200, map[string]any{"channel": channel, "unlocks": s.prog.Enforce[channel], "open": s.prog.open(channel, now), "locked": s.prog.locked(channel, now)})
	return nil
}

// ticketProgress is what a game server learns about the player from the join
// ticket. Owned leaves out only the starters: a Voyager that is free this week
// can stop being free while the ticket is in use.
type ticketProgress struct {
	Channel string `json:"ch,omitempty"`
	// Level 0 means no level is shown.
	Level      int      `json:"lvl"`
	Everything bool     `json:"all,omitempty"`
	Owned      []string `json:"voy,omitempty"`
	Badge      string   `json:"badge,omitempty"`
	BadgeNote  string   `json:"badge_note,omitempty"`
	// The skin the player wears on each Voyager that isn't in its default look.
	Skins  map[string]string `json:"skins,omitempty"`
	Title  string            `json:"title,omitempty"`
	Banner string            `json:"banner,omitempty"`
	Ward   string            `json:"ward,omitempty"`
	// Mastery ranks by Voyager, left out when no level is shown.
	Mastery map[string]int `json:"mastery,omitempty"`
}

func (s *service) ticketFor(a account, channel string) (ticketProgress, error) {
	if channel == "" {
		return ticketProgress{}, nil
	}
	if !settingsChannels[channel] {
		return ticketProgress{}, bad()
	}
	st, e := s.progress(s.db, a, channel)
	if e != nil {
		return ticketProgress{}, e
	}
	out := ticketProgress{Channel: channel, Everything: st.everything(channel)}
	if !st.noLevel(channel) {
		out.Level, _, _ = s.prog.level(st.XP)
		mastery, e := masteryOf(s.db, a, channel)
		if e != nil {
			return ticketProgress{}, e
		}
		out.Mastery = map[string]int{}
		for id, xp := range mastery {
			if rank := s.prog.Mastery.rank(xp); rank > 0 {
				out.Mastery[id] = rank
			}
		}
	}
	worn := st.worn()
	out.Badge, out.BadgeNote = worn.ID, worn.Note
	if out.Skins, e = s.wornSkins(s.db, a, st, channel); e != nil {
		return ticketProgress{}, e
	}
	styles, e := s.stylesOf(s.db, a, st, channel)
	if e != nil {
		return ticketProgress{}, e
	}
	out.Title, out.Banner, out.Ward = styles["title"].Worn, styles["banner"].Worn, styles["ward"].Worn
	if !out.Everything {
		for _, id := range s.voyagers(a, st, channel) {
			if !slices.Contains(s.prog.Starters, id) {
				out.Owned = append(out.Owned, id)
			}
		}
	}
	return out, nil
}

// setBadge is the admin action: gives or takes a Developer or Contributor
// badge. The note names a contributor's work, such as "Sound".
func setBadge(tx *sql.Tx, id, name, note string, give bool, now int64) error {
	note = collapse(note)
	if !slices.Contains(grantedBadges, name) || !badgeNote.MatchString(note) {
		return bad()
	}
	if !give {
		_, e := tx.Exec("DELETE FROM account_badges WHERE account_id=? AND badge=?", id, name)
		return e
	}
	_, e := tx.Exec("INSERT INTO account_badges(account_id,badge,note,at) VALUES(?,?,?,?) ON CONFLICT(account_id,badge) DO UPDATE SET note=excluded.note", id, name, note, now)
	return e
}

// setAllCosmetics is the admin action: opens every cosmetic to an account on
// both channels, or takes that back. What the account earned stays either way.
func setAllCosmetics(tx *sql.Tx, id string, give bool, now int64) error {
	if !give {
		_, e := tx.Exec("DELETE FROM all_cosmetics WHERE account_id=?", id)
		return e
	}
	_, e := tx.Exec("INSERT INTO all_cosmetics(account_id,at) VALUES(?,?) ON CONFLICT DO NOTHING", id, now)
	return e
}

func (s *service) progressionRoutes(mux *http.ServeMux) {
	for route, fn := range map[string]endpoint{"GET /v1/progression": s.publicProgression, "GET /v1/me/progress": s.myProgress, "POST /v1/me/unlock": s.unlockVoyager, "POST /v1/me/badge": s.wearBadge, "POST /v1/me/test-as-new": s.testAsNew, "POST /v1/me/skin": s.wearSkin, "POST /v1/me/buy-skin": s.buySkin, "POST /v1/me/return-skin": s.returnSkin, "POST /v1/me/style": s.wearStyle, "POST /v1/me/swap-mission": s.swapMission} {
		mux.HandleFunc(route, handle(fn))
	}
}

// accountLevel is the account's level on a channel, 1 for a new account.
func (s *service) accountLevel(q queryOne, id, channel string) (int, error) {
	var xp int
	e := q.QueryRow("SELECT xp FROM progress WHERE account_id=? AND channel=?", id, channel).Scan(&xp)
	if e != nil && !errors.Is(e, sql.ErrNoRows) {
		return 0, e
	}
	level, _, _ := s.prog.level(xp)
	return level, nil
}

// Cosmetics an account can own (owned_items.kind).
var cosmeticKinds = []string{"skin", "ward", "map", "recall", "banner", "title"}

// giveCosmetic adds a cosmetic to an account and notes why in the ledger.
// source and ref name the reason once, such as "ranked_season" and
// "s1:captain-banner": giving it again under the same pair changes nothing.
func (s *service) giveCosmetic(tx *sql.Tx, id, channel, kind, item, source, ref string) error {
	if !slices.Contains(cosmeticKinds, kind) || item == "" || source == "" || ref == "" || !settingsChannels[channel] {
		return fmt.Errorf("invalid cosmetic %q %q", kind, item)
	}
	now := s.now().Unix()
	detail, e := json.Marshal(map[string]string{"kind": kind, "item": item})
	if e != nil {
		return e
	}
	if _, e = tx.Exec("INSERT INTO progress_ledger(account_id,channel,kind,ref,at,detail) VALUES(?,?,?,?,?,?) ON CONFLICT DO NOTHING", id, channel, source, ref, now, string(detail)); e != nil {
		return e
	}
	_, e = tx.Exec("INSERT INTO owned_items(account_id,channel,kind,item,at) VALUES(?,?,?,?,?) ON CONFLICT DO NOTHING", id, channel, kind, item, now)
	return e
}
