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
	// Rewards are what the other ranks give, once per Voyager.
	Rewards []masteryReward `json:"rewards"`
}

type masteryReward struct {
	Rank    int `json:"rank"`
	Credits int `json:"credits,omitempty"`
	// Title is a title with the Voyager's name in it: "ace" is "Rivet Ace".
	// Its id is "ace:rivet". It follows from the mastery XP, so nothing is
	// stored for it.
	Title string `json:"title,omitempty"`
}

// skin is one look for one Voyager. Its art is in the game; the service only
// needs to know it exists. Tier 0 is the basic set.
type skin struct {
	ID      string `json:"id"`
	Voyager string `json:"voyager"`
	Tier    int    `json:"tier"`
	// Season marks a skin that only that season's pass gives.
	Season string `json:"season"`
}

type mission struct {
	ID     string `json:"id"`
	Text   string `json:"text"`
	Goal   int    `json:"goal"`
	Metric string `json:"metric"`
	// Different counts each "class", "voyager" or "map" once.
	Different string `json:"different"`
	// Rotation counts only this week's free Voyagers.
	Rotation bool `json:"rotation"`
	// Map counts only matches on that map.
	Map string `json:"map"`
}

var missionMaps = []string{"", "prime", "delta", "spire"}

func (m mission) valid() bool {
	_, ok := (playerResult{}).metric(m.Metric, false)
	return ok && m.ID != "" && m.Text != "" && m.Goal > 0 && slices.Contains([]string{"", "class", "voyager", "map"}, m.Different) && slices.Contains(missionMaps, m.Map)
}

type missionRules struct {
	DailyNew     int `json:"daily_new"`
	DailyWaiting int `json:"daily_waiting"`
	DailyXP      int `json:"daily_xp"`
	// DailySwaps is how many daily missions a player can trade for another
	// one each day.
	DailySwaps int       `json:"daily_swaps"`
	WeeklyKeys int       `json:"weekly_keys"`
	Daily      []mission `json:"daily"`
	Weekly     []mission `json:"weekly"`
}

// weeklyCount missions make a week's set; finishing all of them gives the Key.
const weeklyCount = 3

func (p *progression) checkRewards(voyagers map[string]bool) error {
	if !slices.IsSorted(p.Mastery.Ranks) || p.Mastery.SkinRank < 1 || p.Mastery.SkinRank > len(p.Mastery.Ranks) || p.SkinCredits < 1 {
		return errors.New("invalid mastery numbers")
	}
	for _, w := range p.Mastery.Rewards {
		if w.Rank < 1 || w.Rank > len(p.Mastery.Ranks) || w.Credits < 0 || strings.Contains(w.Title, ":") {
			return errors.New("invalid mastery reward")
		}
	}
	m := p.Missions
	if m.DailyNew < 1 || m.DailyWaiting < m.DailyNew || len(m.Daily) < m.DailyWaiting || len(m.Weekly) < weeklyCount {
		return errors.New("too few missions")
	}
	seen := map[string]bool{}
	for _, d := range slices.Concat(m.Daily, m.Weekly) {
		if seen[d.ID] || !d.valid() {
			return fmt.Errorf("invalid mission %q", d.ID)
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
	case "takedowns":
		return p.Kills + p.Assists, true
	case "damage":
		total := 0.0
		for _, d := range p.Damage {
			total += d
		}
		return int(total), true
	case "protect":
		return int(p.Healing + p.Shielding), true
	case "monsters":
		return p.Monsters, true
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
	// Credits the new ranks gave.
	Credits int `json:"credits,omitempty"`
}

func (s *service) earnMastery(tx *sql.Tx, a account, channel, voyager string, xp int) (masteryEarned, error) {
	if !slices.ContainsFunc(s.prog.Voyagers, func(v progressionVoyager) bool { return v.ID == voyager }) {
		return masteryEarned{}, nil
	}
	var total int
	e := tx.QueryRow("INSERT INTO mastery(account_id,channel,voyager,xp) VALUES(?,?,?,?) ON CONFLICT(account_id,channel,voyager) DO UPDATE SET xp=xp+excluded.xp RETURNING xp", a.ID, channel, voyager, xp).Scan(&total)
	out := masteryEarned{XP: total, Rank: s.prog.Mastery.rank(total), RankBefore: s.prog.Mastery.rank(total - xp)}
	for _, w := range s.prog.Mastery.Rewards {
		if w.Rank > out.RankBefore && w.Rank <= out.Rank {
			out.Credits += w.Credits
		}
	}
	return out, e
}

// titles lists what a rank with that Voyager gives to wear under the name.
func (r masteryRules) titles(voyager string, rank int) []string {
	out := []string{}
	for _, w := range r.Rewards {
		if w.Title != "" && rank >= w.Rank {
			out = append(out, w.Title+":"+voyager)
		}
	}
	return out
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
	switch kind {
	case "weekly":
		list = p.Missions.Weekly
	case "season":
		list = p.Season.missions()
	}
	i := slices.IndexFunc(list, func(m mission) bool { return m.ID == id })
	if i < 0 {
		return mission{}, false
	}
	return list[i], true
}

// missionsOf lists the unfinished daily missions, the ones dealt today, this
// week's three and the running season's. Missions that left progression.json
// are skipped.
func (s *service) missionsOf(q queryAll, a account, channel string, now int64) (daily, weekly, season []missionRow, e error) {
	daily, weekly, season = []missionRow{}, []missionRow{}, []missionRow{}
	chapters := int64(len(s.prog.Season.open(channel, now)))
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
		switch row.Kind {
		case "weekly":
			weekly = append(weekly, row)
		case "season":
			if row.Period <= chapters {
				season = append(season, row)
			}
		default:
			daily = append(daily, row)
		}
		return nil
	}, "SELECT kind,period,mission,progress,seen,done_at FROM missions WHERE account_id=? AND channel=? AND (kind='season' OR kind='weekly' AND period=? OR kind='daily' AND period<=? AND (done_at=0 OR period=?)) ORDER BY period,mission", a.ID, channel, s.prog.week(now), s.prog.day(now), s.prog.day(now))
	return daily, weekly, season, e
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
// daily_waiting are open), this week's three and the season's open chapters.
func (s *service) dealMissions(tx *sql.Tx, a account, channel string, now int64) error {
	day, week := s.prog.day(now), s.prog.week(now)
	daily, weekly, _, e := s.missionsOf(tx, a, channel, now)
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
	// Dealt again every time, so a mission added or replaced later arrives too.
	for i, c := range s.prog.Season.open(channel, now) {
		ids := []string{}
		for _, m := range c.Missions {
			ids = append(ids, m.ID)
		}
		if e = insert("season", int64(i+1), ids); e != nil {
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
	return insert("daily", day, deal(s.prog.Missions.Daily, max(0, min(s.prog.Missions.DailyNew, s.prog.Missions.DailyWaiting-open)), fmt.Sprint(a.ID, channel, "d", day), have))
}

// swapsLeft is how many daily missions the player can still trade today.
func (s *service) swapsLeft(q queryAll, a account, channel string) (int, error) {
	var used int
	e := q.QueryRow("SELECT COUNT(*) FROM progress_ledger WHERE account_id=? AND channel=? AND kind='swap' AND ref LIKE ?", a.ID, channel, fmt.Sprintf("%d:%%", s.prog.day(s.now().Unix()))).Scan(&used)
	return max(0, s.prog.Missions.DailySwaps-used), e
}

// swapMission trades an unfinished daily mission for another one.
func (s *service) swapMission(w http.ResponseWriter, r *http.Request) error {
	var input struct{ Mission string }
	if e := body(w, r, &input); e != nil {
		return e
	}
	return s.change(w, r, func(tx *sql.Tx, a account, channel string) error {
		if e := s.dealMissions(tx, a, channel, s.now().Unix()); e != nil {
			return e
		}
		left, e := s.swapsLeft(tx, a, channel)
		if e != nil {
			return e
		}
		if left < 1 {
			return fail(409, "no_swaps", "You already swapped a mission today.")
		}
		daily, _, _, e := s.missionsOf(tx, a, channel, s.now().Unix())
		if e != nil {
			return e
		}
		have := []string{}
		for _, m := range daily {
			have = append(have, m.ID)
		}
		i := slices.IndexFunc(daily, func(m missionRow) bool { return m.ID == input.Mission && !m.Done })
		if i < 0 {
			return fail(404, "unknown_mission", "You don't have that mission.")
		}
		now := s.now().Unix()
		day := s.prog.day(now)
		period := daily[i].Period
		// Completed missions from an older deal are hidden but still occupy their IDs.
		if period != day {
			if e = rowsOf(tx, func(r *sql.Rows) error {
				var id string
				if err := r.Scan(&id); err != nil {
					return err
				}
				have = append(have, id)
				return nil
			}, "SELECT mission FROM missions WHERE account_id=? AND channel=? AND kind='daily' AND period=? AND done_at<>0", a.ID, channel, period); e != nil {
				return e
			}
		}
		next := deal(s.prog.Missions.Daily, 1, fmt.Sprint(a.ID, channel, "swap", day, ":", left), have)
		if len(next) == 0 {
			return fail(409, "no_mission", "You have every daily mission already.")
		}
		if _, e = tx.Exec("DELETE FROM missions WHERE account_id=? AND channel=? AND kind='daily' AND period=? AND mission=?", a.ID, channel, daily[i].Period, input.Mission); e != nil {
			return e
		}
		if _, e = tx.Exec("INSERT INTO missions(account_id,channel,kind,period,mission) VALUES(?,?,'daily',?,?)", a.ID, channel, period, next[0]); e != nil {
			return e
		}
		_, e = tx.Exec("INSERT INTO progress_ledger(account_id,channel,kind,ref,at) VALUES(?,?,'swap',?,?)", a.ID, channel, fmt.Sprintf("%d:%s", day, input.Mission), now)
		return e
	})
}

type missionsEarned struct {
	XP, Keys, Credits int
	Texts             []string
	Chapters          []chapterEarned
}

// advanceMissions counts one finished match toward the open missions. It
// reports the weekly Key when the last one of the week is done, and hands
// over what a finished season chapter gives.
func (s *service) advanceMissions(tx *sql.Tx, a account, channel, world string, p playerResult, won bool, rewardAt int64) (missionsEarned, error) {
	out := missionsEarned{Texts: []string{}}
	if e := s.dealMissions(tx, a, channel, rewardAt); e != nil {
		return out, e
	}
	daily, weekly, season, e := s.missionsOf(tx, a, channel, rewardAt)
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
	rotation := s.prog.open(channel, rewardAt).Rotation
	left := 0
	chapters := map[int64]int{} // missions still open in each chapter
	for _, m := range slices.Concat(daily, weekly, season) {
		if m.Kind == "season" {
			chapters[m.Period] += 0
		}
		if m.Done {
			continue
		}
		add, _ := p.metric(m.Metric, won)
		if m.Rotation && !slices.Contains(rotation, voyager) || m.Map != "" && m.Map != world {
			add = 0
		}
		if m.Different != "" && add > 0 {
			key := map[string]string{"voyager": voyager, "class": class, "map": world}[m.Different]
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
			switch m.Kind {
			case "daily":
				out.XP += s.prog.Missions.DailyXP
			case "season":
				out.XP += s.prog.Season.MissionXP
			}
		} else if m.Kind == "weekly" {
			left++
		} else if m.Kind == "season" {
			chapters[m.Period]++
		}
		// A goal that was lowered can finish a mission without a new step.
		if add == 0 && done == 0 {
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
	if out.Chapters, e = s.finishChapters(tx, a, channel, chapters); e != nil {
		return out, e
	}
	for _, c := range out.Chapters {
		out.Credits += c.Reward.Credits
	}
	if left > 0 || len(weekly) == 0 {
		return out, nil
	}
	res, e := tx.Exec("INSERT INTO progress_ledger(account_id,channel,kind,ref,at) VALUES(?,?,'weekly',?,?) ON CONFLICT DO NOTHING", a.ID, channel, fmt.Sprint(s.prog.week(rewardAt)), now)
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

// everyCosmetic is true for the Creator and for accounts with All Cosmetics
// turned on (admin page): every cosmetic of any kind and tier, without a list
// to keep up to date. Any new kind must ask this too.
func (st progressState) everyCosmetic(channel string) bool {
	return !(channel == "dev" && st.AsNew) && (st.AllCosmetics || st.hasBadge("creator"))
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
		// Testers wear every skin on DEV, to test them. The Creator and
		// All Cosmetics accounts have every one everywhere, later ones included.
		if given[k.ID] || st.everyCosmetic(channel) || channel == "dev" && st.everything(channel) || k.Tier == 0 && k.Season == "" && s.prog.Mastery.rank(mastery[k.Voyager]) >= s.prog.Mastery.SkinRank {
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

// seasonSkins are the ones Credits and mastery never open.
func (p *progression) seasonSkins() []string {
	out := []string{}
	for _, k := range p.Skins {
		if k.Season != "" {
			out = append(out, k.ID)
		}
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

// buySkin spends Credits, which come from playing or from returned skins, on
// a basic skin.
func (s *service) buySkin(w http.ResponseWriter, r *http.Request) error {
	var input struct{ Skin string }
	if e := body(w, r, &input); e != nil {
		return e
	}
	return s.change(w, r, func(tx *sql.Tx, a account, channel string) error {
		k, ok := s.prog.skin(input.Skin)
		if !ok || k.Tier != 0 || k.Season != "" {
			return fail(404, "unknown_skin", "That skin can't be opened with Credits.")
		}
		if out, e := s.released(tx, k, channel); e != nil {
			return e
		} else if !out {
			return fail(404, "unknown_skin", "That skin isn't for sale yet.")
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
	daily, weekly, inSeason, e := s.missionsOf(q, a, channel, s.now().Unix())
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
	season, e := s.seasonReply(q, a, channel, inSeason)
	if e != nil {
		return nil, e
	}
	swaps, e := s.swapsLeft(q, a, channel)
	if e != nil {
		return nil, e
	}
	returns, e := s.returnsOf(q, a, channel)
	if e != nil {
		return nil, e
	}
	shown, later, e := s.shownSkins(q, channel, owned)
	if e != nil {
		return nil, e
	}
	now := s.now().Unix()
	return map[string]any{
		"styles": styles, "season": season, "store": s.storeReply(channel),
		"mastery": map[string]any{"xp": mastery, "ranks": s.prog.Mastery.Ranks, "skin_rank": s.prog.Mastery.SkinRank, "rewards": s.prog.Mastery.Rewards},
		"missions": map[string]any{"daily": daily, "weekly": weekly, "daily_xp": s.prog.Missions.DailyXP, "weekly_keys": s.prog.Missions.WeeklyKeys, "swaps": swaps,
			"day_ends": (s.prog.day(now)+1)*86400 + int64(s.prog.DayStarts)*3600, "week_ends": s.prog.weekEnds(now)},
		"skins": map[string]any{"all": shown, "later": later, "season_only": s.prog.seasonSkins(), "owned": owned, "worn": worn, "credits": s.prog.SkinCredits, "returns": returns},
	}, nil
}
