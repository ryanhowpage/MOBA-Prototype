package main

import (
	"database/sql"
	"errors"
	"fmt"
	"net/http"
	"slices"
	"time"
)

// The season pass and what it gives: titles, banners and ward looks. The same
// XP that levels the account fills the pass. There is one free track, and
// nothing on it changes how strong a Voyager is.

const seasonSchema = `
CREATE TABLE IF NOT EXISTS season_xp(account_id TEXT NOT NULL REFERENCES accounts(id),channel TEXT NOT NULL,season TEXT NOT NULL,xp INTEGER NOT NULL,PRIMARY KEY(account_id,channel,season));
`

// styleKinds are the cosmetics worn by the player rather than by a Voyager.
var styleKinds = []string{"title", "banner", "ward"}

type seasonReward struct {
	Tier    int    `json:"tier"`
	Kind    string `json:"kind"` // "credits" or one of styleKinds
	ID      string `json:"id,omitempty"`
	Credits int    `json:"credits,omitempty"`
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
	starts  map[string]int64
}

func (p *progression) checkSeason() error {
	for kind, ids := range p.Styles {
		if !slices.Contains(styleKinds, kind) || len(slices.Compact(slices.Sorted(slices.Values(ids)))) != len(ids) {
			return fmt.Errorf("invalid styles %q", kind)
		}
	}
	x := &p.Season
	if x.ID == "" || x.Weeks < 1 || x.Tiers < 1 || x.TierXP < 1 {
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
		if w.Tier <= last || w.Tier > x.Tiers || (w.Kind == "credits") != (w.Credits > 0) || w.Kind != "credits" && !slices.Contains(p.Styles[w.Kind], w.ID) {
			return fmt.Errorf("invalid season reward at tier %d", w.Tier)
		}
		last = w.Tier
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

type seasonEarned struct {
	Tier       int            `json:"tier"`
	TierBefore int            `json:"tier_before"`
	Rewards    []seasonReward `json:"rewards"`
}

// earnSeason adds XP to the pass and hands over what the new tiers give.
// The caller pays the Credits. Nil while no season runs.
func (s *service) earnSeason(tx *sql.Tx, a account, channel string, xp int) (*seasonEarned, error) {
	x, now := &s.prog.Season, s.now().Unix()
	if x.ends(channel, now) == 0 {
		return nil, nil
	}
	var total int
	e := tx.QueryRow("INSERT INTO season_xp(account_id,channel,season,xp) VALUES(?,?,?,?) ON CONFLICT(account_id,channel,season) DO UPDATE SET xp=xp+excluded.xp RETURNING xp", a.ID, channel, x.ID, xp).Scan(&total)
	if e != nil {
		return nil, e
	}
	out := &seasonEarned{Tier: x.tier(total), TierBefore: x.tier(total - xp), Rewards: []seasonReward{}}
	for _, w := range x.Rewards {
		if w.Tier <= out.TierBefore || w.Tier > out.Tier {
			continue
		}
		out.Rewards = append(out.Rewards, w)
		if w.Kind == "credits" {
			continue
		}
		if _, e = tx.Exec("INSERT INTO owned_items(account_id,channel,kind,item,at) VALUES(?,?,?,?,?) ON CONFLICT DO NOTHING", a.ID, channel, w.Kind, w.ID, now); e != nil {
			return nil, e
		}
	}
	return out, nil
}

type styleReply struct {
	All   []string `json:"all"`
	Owned []string `json:"owned"`
	Worn  string   `json:"worn"`
}

// stylesOf lists every title, banner and ward look, the ones the account has
// and the ones it wears.
func (s *service) stylesOf(q queryAll, a account, st progressState, channel string) (map[string]*styleReply, error) {
	out := map[string]*styleReply{}
	every := st.everyCosmetic(channel) || channel == "dev" && st.everything(channel)
	for _, kind := range styleKinds {
		out[kind] = &styleReply{All: append([]string{}, s.prog.Styles[kind]...), Owned: []string{}}
		if every {
			out[kind].Owned = out[kind].All
		}
	}
	e := rowsOf(q, func(r *sql.Rows) error {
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

// wearStyle puts on a title, banner or ward look the account has, or "" for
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
func (s *service) seasonReply(q queryAll, a account, channel string) (any, error) {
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
	return map[string]any{"id": x.ID, "name": x.Name, "ends": ends, "tiers": x.Tiers, "tier_xp": x.TierXP, "xp": xp, "tier": x.tier(xp), "rewards": x.Rewards}, nil
}
