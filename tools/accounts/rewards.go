package main

import (
	"crypto/sha256"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"slices"
	"strings"
)

// Mastery, missions and skins. Like the rest of progression, every number is
// in progression.json, and nothing here changes how strong a Voyager is.

const rewardsSchema = `
CREATE TABLE IF NOT EXISTS mastery(account_id TEXT NOT NULL REFERENCES accounts(id),channel TEXT NOT NULL,voyager TEXT NOT NULL,xp INTEGER NOT NULL,PRIMARY KEY(account_id,channel,voyager));
CREATE TABLE IF NOT EXISTS missions(account_id TEXT NOT NULL REFERENCES accounts(id),channel TEXT NOT NULL,kind TEXT NOT NULL,period INTEGER NOT NULL,mission TEXT NOT NULL,progress INTEGER NOT NULL DEFAULT 0,seen TEXT NOT NULL DEFAULT '[]',done_at INTEGER NOT NULL DEFAULT 0,PRIMARY KEY(account_id,channel,kind,period,mission));
CREATE TABLE IF NOT EXISTS equipped(account_id TEXT NOT NULL REFERENCES accounts(id),channel TEXT NOT NULL,slot TEXT NOT NULL,item TEXT NOT NULL,PRIMARY KEY(account_id,channel,slot));
`

type masteryRules struct {
	// Ranks is the total XP with one Voyager that each rank needs.
	Ranks []int `json:"ranks"`
	// SkinRank gives that Voyager's basic skins.
	SkinRank int `json:"skin_rank"`
}

// skin is one look for one Voyager. Its art is in the game; the service only
// needs to know it exists. Tier 0 is the basic set.
type skin struct {
	ID      string `json:"id"`
	Voyager string `json:"voyager"`
	Tier    int    `json:"tier"`
}

type mission struct {
	ID     string `json:"id"`
	Text   string `json:"text"`
	Goal   int    `json:"goal"`
	Metric string `json:"metric"`
	// Different counts each "class" or "voyager" once.
	Different string `json:"different"`
	// Rotation counts only this week's free Voyagers.
	Rotation bool `json:"rotation"`
}

type missionRules struct {
	DailyNew     int       `json:"daily_new"`
	DailyWaiting int       `json:"daily_waiting"`
	DailyXP      int       `json:"daily_xp"`
	WeeklyKeys   int       `json:"weekly_keys"`
	Daily        []mission `json:"daily"`
	Weekly       []mission `json:"weekly"`
}

// weeklyCount missions make a week's set; finishing all of them gives the Key.
const weeklyCount = 3

func (p *progression) checkRewards(voyagers map[string]bool) error {
	if !slices.IsSorted(p.Mastery.Ranks) || p.Mastery.SkinRank < 1 || p.Mastery.SkinRank > len(p.Mastery.Ranks) || p.SkinCredits < 1 {
		return errors.New("invalid mastery numbers")
	}
	m := p.Missions
	if m.DailyNew < 1 || m.DailyWaiting < m.DailyNew || len(m.Daily) < m.DailyWaiting || len(m.Weekly) < weeklyCount {
		return errors.New("too few missions")
	}
	seen := map[string]bool{}
	for _, d := range slices.Concat(m.Daily, m.Weekly) {
		if d.ID == "" || seen[d.ID] || d.Goal < 1 || !slices.Contains([]string{"", "class", "voyager"}, d.Different) {
			return fmt.Errorf("invalid mission %q", d.ID)
		}
		if _, ok := (playerResult{}).metric(d.Metric, false); !ok {
			return fmt.Errorf("mission %q counts an unknown thing", d.ID)
		}
		seen[d.ID] = true
	}
	clear(seen)
	for _, k := range p.Skins {
		if seen[k.ID] || !voyagers[k.Voyager] || !strings.HasPrefix(k.ID, k.Voyager+"_") || k.Tier < 0 {
			return fmt.Errorf("invalid skin %q", k.ID)
		}
		seen[k.ID] = true
	}
	return nil
}

// metric is what one finished match adds to a mission. False for an unknown
// name.
func (p playerResult) metric(name string, won bool) (int, bool) {
	switch name {
	case "match":
		return 1, true
	case "win":
		if won {
			return 1, true
		}
		return 0, true
	case "assists":
		return p.Assists, true
	case "farm":
		return p.CS + p.Monsters, true
	case "towers":
		return p.Towers, true
	case "objectives":
		return p.Objectives, true
	case "wards_placed":
		return p.WardsPlaced, true
	case "wards_destroyed":
		return p.WardsDestroyed, true
	}
	return 0, false
}

// ---------------------------------------------------------------- mastery

func (r masteryRules) rank(xp int) int {
	rank := 0
	for _, need := range r.Ranks {
		if xp >= need {
			rank++
		}
	}
	return rank
}

type masteryEarned struct {
	XP         int `json:"xp"`
	Rank       int `json:"rank"`
	RankBefore int `json:"rank_before"`
}

func (s *service) earnMastery(tx *sql.Tx, a account, channel, voyager string, xp int) (masteryEarned, error) {
	if !slices.ContainsFunc(s.prog.Voyagers, func(v progressionVoyager) bool { return v.ID == voyager }) {
		return masteryEarned{}, nil
	}
	var total int
	e := tx.QueryRow("INSERT INTO mastery(account_id,channel,voyager,xp) VALUES(?,?,?,?) ON CONFLICT(account_id,channel,voyager) DO UPDATE SET xp=xp+excluded.xp RETURNING xp", a.ID, channel, voyager, xp).Scan(&total)
	return masteryEarned{XP: total, Rank: s.prog.Mastery.rank(total), RankBefore: s.prog.Mastery.rank(total - xp)}, e
}

func masteryOf(q queryAll, a account, channel string) (map[string]int, error) {
	out := map[string]int{}
	e := rowsOf(q, func(r *sql.Rows) error {
		var id string
		var xp int
		e := r.Scan(&id, &xp)
		out[id] = xp
		return e
	}, "SELECT voyager,xp FROM mastery WHERE account_id=? AND channel=?", a.ID, channel)
	return out, e
}

// --------------------------------------------------------------- missions

type missionRow struct {
	mission
	Kind     string `json:"-"`
	Period   int64  `json:"-"`
	Progress int    `json:"progress"`
	Done     bool   `json:"done"`
	seen     []string
}

func (p *progression) mission(kind, id string) (mission, bool) {
	list := p.Missions.Daily
	if kind == "weekly" {
		list = p.Missions.Weekly
	}
	i := slices.IndexFunc(list, func(m mission) bool { return m.ID == id })
	if i < 0 {
		return mission{}, false
	}
	return list[i], true
}

// missionsOf lists the unfinished daily missions, the ones dealt today and
// this week's three. Missions that left progression.json are skipped.
func (s *service) missionsOf(q queryAll, a account, channel string) (daily, weekly []missionRow, e error) {
	now := s.now().Unix()
	daily, weekly = []missionRow{}, []missionRow{}
	e = rowsOf(q, func(r *sql.Rows) error {
		var row missionRow
		var id, seen string
		var done int64
		if e := r.Scan(&row.Kind, &row.Period, &id, &row.Progress, &seen, &done); e != nil {
			return e
		}
		def, ok := s.prog.mission(row.Kind, id)
		if !ok {
			return nil
		}
		row.mission, row.Done = def, done > 0
		_ = json.Unmarshal([]byte(seen), &row.seen)
		if row.Kind == "weekly" {
			weekly = append(weekly, row)
		} else {
			daily = append(daily, row)
		}
		return nil
	}, "SELECT kind,period,mission,progress,seen,done_at FROM missions WHERE account_id=? AND channel=? AND (kind='weekly' AND period=? OR kind='daily' AND (done_at=0 OR period=?)) ORDER BY period,mission", a.ID, channel, s.prog.week(now), s.prog.day(now))
	return daily, weekly, e
}

// deal picks n of the ids in an order that depends only on the account and
// the period, so asking again never rerolls them.
func deal(list []mission, n int, seed string, skip []string) []string {
	ids := []string{}
	for _, m := range list {
		if !slices.Contains(skip, m.ID) {
			ids = append(ids, m.ID)
		}
	}
	order := func(id string) string { h := sha256.Sum256([]byte(seed + id)); return string(h[:]) }
	slices.SortFunc(ids, func(a, b string) int { return strings.Compare(order(a), order(b)) })
	return ids[:min(n, len(ids))]
}

// dealMissions gives the account today's daily missions (while fewer than
// daily_waiting are open) and this week's three.
func (s *service) dealMissions(tx *sql.Tx, a account, channel string) error {
	now := s.now().Unix()
	day, week := s.prog.day(now), s.prog.week(now)
	daily, weekly, e := s.missionsOf(tx, a, channel)
	if e != nil {
		return e
	}
	insert := func(kind string, period int64, ids []string) error {
		for _, id := range ids {
			if _, e := tx.Exec("INSERT INTO missions(account_id,channel,kind,period,mission) VALUES(?,?,?,?,?) ON CONFLICT DO NOTHING", a.ID, channel, kind, period, id); e != nil {
				return e
			}
		}
		return nil
	}
	if len(weekly) == 0 {
		if e = insert("weekly", week, deal(s.prog.Missions.Weekly, weeklyCount, fmt.Sprint(a.ID, channel, "w", week), nil)); e != nil {
			return e
		}
	}
	open, have := 0, []string{}
	for _, m := range daily {
		have = append(have, m.ID)
		if !m.Done {
			open++
		}
		if m.Period == day {
			return nil
		}
	}
	return insert("daily", day, deal(s.prog.Missions.Daily, min(s.prog.Missions.DailyNew, s.prog.Missions.DailyWaiting-open), fmt.Sprint(a.ID, channel, "d", day), have))
}

type missionsEarned struct {
	XP, Keys int
	Texts    []string
}

// advanceMissions counts one finished match toward the open missions, and
// reports the weekly Key when the last one of the week is done.
func (s *service) advanceMissions(tx *sql.Tx, a account, channel string, p playerResult, won bool) (missionsEarned, error) {
	out := missionsEarned{Texts: []string{}}
	if e := s.dealMissions(tx, a, channel); e != nil {
		return out, e
	}
	daily, weekly, e := s.missionsOf(tx, a, channel)
	if e != nil {
		return out, e
	}
	now := s.now().Unix()
	voyager := voyagerID(p.Champion)
	class := ""
	for _, v := range s.prog.Voyagers {
		if v.ID == voyager {
			class = v.Class
		}
	}
	rotation := s.prog.open(channel, now).Rotation
	left := 0
	for _, m := range slices.Concat(daily, weekly) {
		if m.Done {
			continue
		}
		add, _ := p.metric(m.Metric, won)
		if m.Rotation && !slices.Contains(rotation, voyager) {
			add = 0
		}
		if m.Different != "" && add > 0 {
			key := voyager
			if m.Different == "class" {
				key = class
			}
			add = 0
			if key != "" && !slices.Contains(m.seen, key) {
				m.seen = append(m.seen, key)
				add = 1
			}
		}
		done := int64(0)
		if m.Progress = min(m.Goal, m.Progress+max(0, add)); m.Progress == m.Goal {
			done = now
			out.Texts = append(out.Texts, m.Text)
			if m.Kind == "daily" {
				out.XP += s.prog.Missions.DailyXP
			}
		} else if m.Kind == "weekly" {
			left++
		}
		if add == 0 {
			continue
		}
		seen, e := json.Marshal(m.seen)
		if e != nil {
			return out, e
		}
		if m.seen == nil {
			seen = []byte("[]")
		}
		if _, e = tx.Exec("UPDATE missions SET progress=?,seen=?,done_at=? WHERE account_id=? AND channel=? AND kind=? AND period=? AND mission=?", m.Progress, string(seen), done, a.ID, channel, m.Kind, m.Period, m.ID); e != nil {
			return out, e
		}
	}
	if left > 0 || len(weekly) == 0 {
		return out, nil
	}
	res, e := tx.Exec("INSERT INTO progress_ledger(account_id,channel,kind,ref,at) VALUES(?,?,'weekly',?,?) ON CONFLICT DO NOTHING", a.ID, channel, fmt.Sprint(s.prog.week(now)), now)
	if e != nil {
		return out, e
	}
	n, e := res.RowsAffected()
	if n == 1 {
		out.Keys = s.prog.Missions.WeeklyKeys
	}
	return out, e
}

// ------------------------------------------------------------------ skins

// everyCosmetic is true for the Creator: every cosmetic of any kind and
// tier, without a list to keep up to date. Any new kind must ask this too.
func (st progressState) everyCosmetic(channel string) bool {
	return !(channel == "dev" && st.AsNew) && st.hasBadge("creator")
}

// skinsOf lists the skins the account can wear: bought or given ones, and
// the basic skins of every Voyager it has mastered far enough.
func (s *service) skinsOf(q queryAll, a account, st progressState, channel string) ([]string, error) {
	given := map[string]bool{}
	e := rowsOf(q, func(r *sql.Rows) error {
		var id string
		e := r.Scan(&id)
		given[id] = true
		return e
	}, "SELECT item FROM owned_items WHERE account_id=? AND channel=? AND kind='skin'", a.ID, channel)
	if e != nil {
		return nil, e
	}
	mastery, e := masteryOf(q, a, channel)
	if e != nil {
		return nil, e
	}
	out := []string{}
	for _, k := range s.prog.Skins {
		// Testers wear every skin on DEV, to test them. The Creator has every
		// cosmetic everywhere, later ones included.
		if given[k.ID] || st.everyCosmetic(channel) || channel == "dev" && st.everything(channel) || k.Tier == 0 && s.prog.Mastery.rank(mastery[k.Voyager]) >= s.prog.Mastery.SkinRank {
			out = append(out, k.ID)
		}
	}
	return out, nil
}

// wornSkins maps a Voyager to the skin the player chose, for those not in
// their default look.
func (s *service) wornSkins(q queryAll, a account, st progressState, channel string) (map[string]string, error) {
	owned, e := s.skinsOf(q, a, st, channel)
	if e != nil {
		return nil, e
	}
	out := map[string]string{}
	e = rowsOf(q, func(r *sql.Rows) error {
		var slot, id string
		if e := r.Scan(&slot, &id); e != nil {
			return e
		}
		if voyager, ok := strings.CutPrefix(slot, "skin:"); ok && slices.Contains(owned, id) {
			out[voyager] = id
		}
		return nil
	}, "SELECT slot,item FROM equipped WHERE account_id=? AND channel=?", a.ID, channel)
	return out, e
}

func (p *progression) skinIDs() []string {
	out := []string{}
	for _, k := range p.Skins {
		out = append(out, k.ID)
	}
	return out
}

func (p *progression) skin(id string) (skin, bool) {
	i := slices.IndexFunc(p.Skins, func(k skin) bool { return k.ID == id })
	if i < 0 {
		return skin{}, false
	}
	return p.Skins[i], true
}

// wearSkin puts a skin the account has on its Voyager, or "" for the default
// look.
func (s *service) wearSkin(w http.ResponseWriter, r *http.Request) error {
	var input struct{ Voyager, Skin string }
	if e := body(w, r, &input); e != nil {
		return e
	}
	return s.change(w, r, func(tx *sql.Tx, a account, channel string) error {
		if input.Skin == "" {
			_, e := tx.Exec("DELETE FROM equipped WHERE account_id=? AND channel=? AND slot=?", a.ID, channel, "skin:"+input.Voyager)
			return e
		}
		k, ok := s.prog.skin(input.Skin)
		if !ok || k.Voyager != input.Voyager {
			return fail(404, "unknown_skin", "That skin isn't in the game yet.")
		}
		st, e := s.progress(tx, a, channel)
		if e != nil {
			return e
		}
		owned, e := s.skinsOf(tx, a, st, channel)
		if e != nil {
			return e
		}
		if !slices.Contains(owned, k.ID) {
			return fail(403, "no_skin", "You don't have that skin yet.")
		}
		_, e = tx.Exec("INSERT INTO equipped(account_id,channel,slot,item) VALUES(?,?,?,?) ON CONFLICT(account_id,channel,slot) DO UPDATE SET item=excluded.item", a.ID, channel, "skin:"+k.Voyager, k.ID)
		return e
	})
}

// buySkin spends Credits, which are only ever earned by playing, on a basic
// skin.
func (s *service) buySkin(w http.ResponseWriter, r *http.Request) error {
	var input struct{ Skin string }
	if e := body(w, r, &input); e != nil {
		return e
	}
	return s.change(w, r, func(tx *sql.Tx, a account, channel string) error {
		k, ok := s.prog.skin(input.Skin)
		if !ok || k.Tier != 0 {
			return fail(404, "unknown_skin", "That skin can't be opened with Credits.")
		}
		st, e := s.progress(tx, a, channel)
		if e != nil {
			return e
		}
		owned, e := s.skinsOf(tx, a, st, channel)
		if e != nil {
			return e
		}
		if slices.Contains(owned, k.ID) {
			return fail(409, "owned", "You already have this skin.")
		}
		if st.Credits < s.prog.SkinCredits {
			return fail(409, "no_credits", fmt.Sprintf("This skin takes %d Credits.", s.prog.SkinCredits))
		}
		now := s.now().Unix()
		if _, e = tx.Exec("UPDATE progress SET credits=credits-? WHERE account_id=? AND channel=?", s.prog.SkinCredits, a.ID, channel); e != nil {
			return e
		}
		if _, e = tx.Exec("INSERT INTO owned_items(account_id,channel,kind,item,at) VALUES(?,?,'skin',?,?)", a.ID, channel, k.ID, now); e != nil {
			return e
		}
		_, e = tx.Exec("INSERT INTO progress_ledger(account_id,channel,kind,ref,at,credits) VALUES(?,?,'buy_skin',?,?,?)", a.ID, channel, k.ID, now, -s.prog.SkinCredits)
		return e
	})
}

// rewards is the part of the progress reply that this file owns.
func (s *service) rewards(q queryAll, a account, st progressState, channel string) (map[string]any, error) {
	mastery, e := masteryOf(q, a, channel)
	if e != nil {
		return nil, e
	}
	daily, weekly, e := s.missionsOf(q, a, channel)
	if e != nil {
		return nil, e
	}
	owned, e := s.skinsOf(q, a, st, channel)
	if e != nil {
		return nil, e
	}
	worn, e := s.wornSkins(q, a, st, channel)
	if e != nil {
		return nil, e
	}
	styles, e := s.stylesOf(q, a, st, channel)
	if e != nil {
		return nil, e
	}
	season, e := s.seasonReply(q, a, channel)
	if e != nil {
		return nil, e
	}
	now := s.now().Unix()
	return map[string]any{
		"styles": styles, "season": season,
		"mastery": map[string]any{"xp": mastery, "ranks": s.prog.Mastery.Ranks, "skin_rank": s.prog.Mastery.SkinRank},
		"missions": map[string]any{"daily": daily, "weekly": weekly, "daily_xp": s.prog.Missions.DailyXP, "weekly_keys": s.prog.Missions.WeeklyKeys,
			"day_ends": (s.prog.day(now)+1)*86400 + int64(s.prog.DayStarts)*3600, "week_ends": s.prog.weekEnds(now)},
		"skins": map[string]any{"all": s.prog.skinIDs(), "owned": owned, "worn": worn, "credits": s.prog.SkinCredits},
	}, nil
}
