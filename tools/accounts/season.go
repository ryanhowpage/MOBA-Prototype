package main

import (
	"database/sql"
	"errors"
	"fmt"
	"net/http"
	"slices"
	"strings"
	"time"
)

// The season pass, its weekly chapters of missions, and what both give:
// titles, banners, ward looks, map looks and a few skins. The same
// XP that levels the account fills the pass. There is one free track, and
// nothing on it changes how strong a Voyager is.

const seasonSchema = `
CREATE TABLE IF NOT EXISTS season_xp(account_id TEXT NOT NULL REFERENCES accounts(id),channel TEXT NOT NULL,season TEXT NOT NULL,xp INTEGER NOT NULL,PRIMARY KEY(account_id,channel,season));
`

// styleKinds are the cosmetics worn by the player rather than by a Voyager.
var styleKinds = []string{"title", "banner", "ward", "map"}

type seasonReward struct {
	Tier    int    `json:"tier,omitempty"` // 0 for a chapter's reward
	Kind    string `json:"kind"`           // "credits", "skin" or one of styleKinds
	ID      string `json:"id,omitempty"`
	Credits int    `json:"credits,omitempty"`
}

// seasonChapter is a themed set of missions. One opens each week and stays
// open until the season ends.
type seasonChapter struct {
	Name     string       `json:"name"`
	Missions []mission    `json:"missions"`
	Reward   seasonReward `json:"reward"`
}

type seasonRules struct {
	ID    string `json:"id"`
	Name  string `json:"name"`
	Weeks int    `json:"weeks"`
	// Starts holds the first day (YYYY-MM-DD) per channel. A channel without
	// one has no season.
	Starts  map[string]string `json:"starts"`
	Tiers   int               `json:"tiers"`
	TierXP  int               `json:"tier_xp"`
	Rewards []seasonReward    `json:"rewards"`
	// Bonus is what the pass gives over and over after the last tier.
	Bonus struct {
		XP      int `json:"xp"`
		Credits int `json:"credits"`
	} `json:"bonus"`
	// MissionXP is what each chapter mission pays.
	MissionXP int             `json:"mission_xp"`
	Chapters  []seasonChapter `json:"chapters"`
	starts    map[string]int64
}

func (x *seasonRules) missions() []mission {
	out := []mission{}
	for _, c := range x.Chapters {
		out = append(out, c.Missions...)
	}
	return out
}

// open lists the chapters that have started.
func (x *seasonRules) open(channel string, now int64) []seasonChapter {
	if x.ends(channel, now) == 0 {
		return nil
	}
	return x.Chapters[:min(len(x.Chapters), int((now-x.starts[channel])/(7*86400))+1)]
}

func (p *progression) validReward(w seasonReward) bool {
	switch w.Kind {
	case "credits":
		return w.Credits > 0 && w.ID == ""
	case "skin":
		k, ok := p.skin(w.ID)
		return ok && w.Credits == 0 && k.Season == p.Season.ID
	}
	return w.Credits == 0 && slices.Contains(p.Styles[w.Kind], w.ID)
}

func (p *progression) checkSeason() error {
	for kind, ids := range p.Styles {
		if !slices.Contains(styleKinds, kind) || len(slices.Compact(slices.Sorted(slices.Values(ids)))) != len(ids) {
			return fmt.Errorf("invalid styles %q", kind)
		}
	}
	x := &p.Season
	if x.ID == "" || x.Weeks < 1 || x.Tiers < 1 || x.TierXP < 1 || x.Bonus.XP < 1 || x.Bonus.Credits < 0 || x.MissionXP < 0 || len(x.Chapters) > x.Weeks {
		return errors.New("invalid season numbers")
	}
	x.starts = map[string]int64{}
	for channel, day := range x.Starts {
		if day == "" {
			continue
		}
		at, e := time.Parse(time.DateOnly, day)
		if e != nil || !settingsChannels[channel] {
			return fmt.Errorf("invalid season start %q", day)
		}
		x.starts[channel] = at.Unix() + int64(p.DayStarts)*3600
	}
	last := 0
	for _, w := range x.Rewards {
		if w.Tier <= last || w.Tier > x.Tiers || !p.validReward(w) {
			return fmt.Errorf("invalid season reward at tier %d", w.Tier)
		}
		last = w.Tier
	}
	seen := map[string]bool{}
	for _, c := range x.Chapters {
		if c.Name == "" || len(c.Missions) == 0 || c.Reward.Tier != 0 || !p.validReward(c.Reward) {
			return fmt.Errorf("invalid season chapter %q", c.Name)
		}
		// Accounts store mission ids, so a season's must not come back.
		for _, m := range c.Missions {
			if seen[m.ID] || !m.valid() || !strings.HasPrefix(m.ID, x.ID+"_") {
				return fmt.Errorf("invalid season mission %q", m.ID)
			}
			seen[m.ID] = true
		}
	}
	return nil
}

// ends is 0 while no season runs on the channel.
func (x *seasonRules) ends(channel string, now int64) int64 {
	start, ok := x.starts[channel]
	end := start + int64(x.Weeks)*7*86400
	if !ok || now < start || now >= end {
		return 0
	}
	return end
}

func (x *seasonRules) tier(xp int) int { return min(x.Tiers, xp/x.TierXP) }

// bonuses is how many times the bonus after the last tier has been earned.
func (x *seasonRules) bonuses(xp int) int { return max(0, xp-x.Tiers*x.TierXP) / x.Bonus.XP }

type seasonEarned struct {
	Tier       int            `json:"tier"`
	TierBefore int            `json:"tier_before"`
	Rewards    []seasonReward `json:"rewards"`
	// Bonus is the Credits earned past the last tier.
	Bonus int `json:"bonus,omitempty"`
}

// earnSeason adds XP to the pass and hands over what the new tiers give.
// The caller pays the Credits. Nil while no season runs.
func (s *service) earnSeason(tx *sql.Tx, a account, channel string, xp int, now int64) (*seasonEarned, error) {
	x := &s.prog.Season
	if x.ends(channel, now) == 0 {
		return nil, nil
	}
	var total int
	e := tx.QueryRow("INSERT INTO season_xp(account_id,channel,season,xp) VALUES(?,?,?,?) ON CONFLICT(account_id,channel,season) DO UPDATE SET xp=xp+excluded.xp RETURNING xp", a.ID, channel, x.ID, xp).Scan(&total)
	if e != nil {
		return nil, e
	}
	out := &seasonEarned{Tier: x.tier(total), TierBefore: x.tier(total - xp), Rewards: []seasonReward{}}
	out.Bonus = (x.bonuses(total) - x.bonuses(total-xp)) * x.Bonus.Credits
	for _, w := range x.Rewards {
		if w.Tier <= out.TierBefore || w.Tier > out.Tier {
			continue
		}
		out.Rewards = append(out.Rewards, w)
		if e = s.handOver(tx, a, channel, w); e != nil {
			return nil, e
		}
	}
	return out, nil
}

// handOver gives a reward that isn't Credits.
func (s *service) handOver(tx *sql.Tx, a account, channel string, w seasonReward) error {
	if w.Kind == "credits" {
		return nil
	}
	_, e := tx.Exec("INSERT INTO owned_items(account_id,channel,kind,item,at) VALUES(?,?,?,?,?) ON CONFLICT DO NOTHING", a.ID, channel, w.Kind, w.ID, s.now().Unix())
	return e
}

type chapterEarned struct {
	Name   string       `json:"name"`
	Reward seasonReward `json:"reward"`
}

// finishChapters hands over the reward of every chapter with no mission left,
// once. left is how many are still open in each. The caller pays the Credits.
func (s *service) finishChapters(tx *sql.Tx, a account, channel string, left map[int64]int) ([]chapterEarned, error) {
	x, out := &s.prog.Season, []chapterEarned{}
	for i, c := range x.Chapters {
		if n, ok := left[int64(i+1)]; !ok || n > 0 {
			continue
		}
		res, e := tx.Exec("INSERT INTO progress_ledger(account_id,channel,kind,ref,at) VALUES(?,?,'chapter',?,?) ON CONFLICT DO NOTHING", a.ID, channel, fmt.Sprintf("%s:%d", x.ID, i+1), s.now().Unix())
		if e != nil {
			return nil, e
		}
		if n, e := res.RowsAffected(); e != nil {
			return nil, e
		} else if n == 0 {
			continue
		}
		if e = s.handOver(tx, a, channel, c.Reward); e != nil {
			return nil, e
		}
		out = append(out, chapterEarned{c.Name, c.Reward})
	}
	return out, nil
}

// styleSkinTier is the lowest skin tier that brings a style of each kind
// (visuals/cosmetics.gd, WITH_SKIN). No map look comes with a skin.
var styleSkinTier = map[string]int{"title": 3, "banner": 3, "ward": 4}

type styleReply struct {
	All   []string `json:"all"`
	Owned []string `json:"owned"`
	Worn  string   `json:"worn"`
}

// stylesOf lists every title, banner, ward look and map look, the ones the
// account has and the ones it wears. Voyager titles ("ace:rivet") are listed
// only under what it has. A skin of a high enough tier brings some along, named
// after it: they are listed after the others, and come and go with the skin.
func (s *service) stylesOf(q queryAll, a account, st progressState, channel string) (map[string]*styleReply, error) {
	out := map[string]*styleReply{}
	every := st.everyCosmetic(channel) || channel == "dev" && st.everything(channel)
	skins, e := s.skinsOf(q, a, st, channel)
	if e != nil {
		return nil, e
	}
	shown, _, e := s.shownSkins(q, channel, skins)
	if e != nil {
		return nil, e
	}
	for _, kind := range styleKinds {
		out[kind] = &styleReply{All: append([]string{}, s.prog.Styles[kind]...), Owned: []string{}}
		for _, k := range s.prog.Skins {
			if from := styleSkinTier[kind]; from > 0 && k.Tier >= from && slices.Contains(shown, k.ID) {
				out[kind].All = append(out[kind].All, k.ID)
				if !every && slices.Contains(skins, k.ID) {
					out[kind].Owned = append(out[kind].Owned, k.ID)
				}
			}
		}
		if every {
			out[kind].Owned = slices.Clone(out[kind].All)
		}
	}
	mastery, e := masteryOf(q, a, channel)
	if e != nil {
		return nil, e
	}
	now := s.now().Unix()
	for _, v := range s.prog.Voyagers {
		rank := s.prog.Mastery.rank(mastery[v.ID])
		if every {
			rank = len(s.prog.Mastery.Ranks)
		}
		if v.released(channel, now) {
			out["title"].Owned = append(out["title"].Owned, s.prog.Mastery.titles(v.ID, rank)...)
		}
	}
	e = rowsOf(q, func(r *sql.Rows) error {
		var kind, id string
		if e := r.Scan(&kind, &id); e != nil {
			return e
		}
		if x := out[kind]; x != nil && slices.Contains(x.All, id) && !slices.Contains(x.Owned, id) {
			x.Owned = append(x.Owned, id)
		}
		return nil
	}, "SELECT kind,item FROM owned_items WHERE account_id=? AND channel=? ORDER BY at,item", a.ID, channel)
	if e != nil {
		return nil, e
	}
	e = rowsOf(q, func(r *sql.Rows) error {
		var slot, id string
		if e := r.Scan(&slot, &id); e != nil {
			return e
		}
		if x := out[slot]; x != nil && slices.Contains(x.Owned, id) {
			x.Worn = id
		}
		return nil
	}, "SELECT slot,item FROM equipped WHERE account_id=? AND channel=?", a.ID, channel)
	return out, e
}

// wearStyle puts on a title, banner, ward look or map look the account has, or "" for
// none.
func (s *service) wearStyle(w http.ResponseWriter, r *http.Request) error {
	var input struct{ Kind, ID string }
	if e := body(w, r, &input); e != nil {
		return e
	}
	return s.change(w, r, func(tx *sql.Tx, a account, channel string) error {
		if !slices.Contains(styleKinds, input.Kind) {
			return bad()
		}
		if input.ID == "" {
			_, e := tx.Exec("DELETE FROM equipped WHERE account_id=? AND channel=? AND slot=?", a.ID, channel, input.Kind)
			return e
		}
		st, e := s.progress(tx, a, channel)
		if e != nil {
			return e
		}
		styles, e := s.stylesOf(tx, a, st, channel)
		if e != nil {
			return e
		}
		if !slices.Contains(styles[input.Kind].Owned, input.ID) {
			return fail(403, "no_style", "You don't have that yet.")
		}
		_, e = tx.Exec("INSERT INTO equipped(account_id,channel,slot,item) VALUES(?,?,?,?) ON CONFLICT(account_id,channel,slot) DO UPDATE SET item=excluded.item", a.ID, channel, input.Kind, input.ID)
		return e
	})
}

// seasonReply is null while no season runs on the channel.
func (s *service) seasonReply(q queryAll, a account, channel string, rows []missionRow) (any, error) {
	x := &s.prog.Season
	ends := x.ends(channel, s.now().Unix())
	if ends == 0 {
		return nil, nil
	}
	var xp int
	e := q.QueryRow("SELECT xp FROM season_xp WHERE account_id=? AND channel=? AND season=?", a.ID, channel, x.ID).Scan(&xp)
	if e != nil && !errors.Is(e, sql.ErrNoRows) {
		return nil, e
	}
	type chapterReply struct {
		Name     string       `json:"name"`
		Opens    int64        `json:"opens"`
		Missions []missionRow `json:"missions"`
		Reward   seasonReward `json:"reward"`
		Done     bool         `json:"done"`
	}
	chapters := []chapterReply{}
	for i, c := range x.Chapters {
		out := chapterReply{Name: c.Name, Opens: x.starts[channel] + int64(i)*7*86400, Missions: []missionRow{}, Reward: c.Reward, Done: true}
		for _, m := range c.Missions {
			row := missionRow{mission: m}
			if j := slices.IndexFunc(rows, func(r missionRow) bool { return r.ID == m.ID }); j >= 0 {
				row = rows[j]
			}
			out.Missions = append(out.Missions, row)
			out.Done = out.Done && row.Done
		}
		chapters = append(chapters, out)
	}
	return map[string]any{"chapters": chapters, "mission_xp": x.MissionXP, "bonus": map[string]int{"xp": x.Bonus.XP, "credits": x.Bonus.Credits, "earned": x.bonuses(xp)},
		"id": x.ID, "name": x.Name, "ends": ends, "tiers": x.Tiers, "tier_xp": x.TierXP, "xp": xp, "tier": x.tier(xp), "rewards": x.Rewards}, nil
}
