package main

import (
	"database/sql"
	_ "embed"
	"encoding/json"
	"errors"
	"fmt"
	"math"
	"slices"
	"time"
	_ "time/tzdata" // the box may not have a time zone database
)

// The numbers behind ranked: ratings, ranks, placements, seasons and hours.
// They all live in ranked.json. Ranked stays shut on a channel until its
// "open" is true and it has a match server to start matches on.

//go:embed ranked.json
var rankedJSON []byte

//go:embed ranked.sql
var rankedSchema string

type rankedReward struct{ Kind, Item string }
type rankedChannel struct {
	Open       bool
	Lobby      string
	TeamSize   int  `json:"team_size"`
	EntryLevel int  `json:"entry_level"`
	AnyHour    bool `json:"any_hour"`
	Unranked   bool // the unranked queue is open
}
type rankedRules struct {
	Channels map[string]rankedChannel
	Map      string
	Season   struct {
		Number int    `json:"number"`
		Name   string `json:"name"`
	}
	Hours struct {
		Zone     string
		Days     []string
		From, To int
	}
	NewVoyagerDays int `json:"new_voyager_wait_days"`
	Rating         struct {
		Start, Beta, Spread float64
		PerSD               float64 `json:"points_per_sd"`
		Floor               float64 `json:"uncertainty_floor"`
		Seeded              float64 `json:"seeded_uncertainty"`
		SeasonPull          float64 `json:"season_pull"`
	}
	Placements struct{ First, Later int }
	Ranks      []struct {
		ID   string  `json:"id"`
		Name string  `json:"name"`
		From float64 `json:"from"`
	}
	StepPoints float64 `json:"step_points"`
	DropMargin float64 `json:"drop_margin"`
	Queue      struct {
		Spread          float64
		SpreadPerMinute float64 `json:"spread_per_minute"`
		AcceptSeconds   int64   `json:"accept_seconds"`
		GoneSeconds     int64   `json:"gone_seconds"`
		StartSeconds    int64   `json:"start_seconds"`
		ResultMinutes   int64   `json:"result_minutes"`
		SilentSeconds   int64   `json:"silent_seconds"`
		PairRanksApart  int     `json:"pair_ranks_apart"`
	}
	Leaver struct {
		AwaySeconds   float64 `json:"away_seconds"`
		Points        float64
		TeamLossShare float64 `json:"team_loss_share"`
		BansMinutes   []int64 `json:"bans_minutes"`
		ForgetDays    int64   `json:"forget_days"`
	}
	DraftLeaver struct {
		Points      float64
		WaitMinutes int64 `json:"wait_minutes"`
	} `json:"draft_leaver"`
	MissedAccept struct {
		WaitMinutes int64 `json:"wait_minutes"`
		ForgetHours int64 `json:"forget_hours"`
	} `json:"missed_accept"`
	// The unranked queue. It has no hours, level or ranks, and fills empty
	// seats with bots once someone has waited long enough.
	Unranked struct {
		Party            int
		Spread           float64
		SpreadPerMinute  float64 `json:"spread_per_minute"`
		BotsAfterSeconds int64   `json:"bots_after_seconds"`
		MinPlayers       int     `json:"min_players"`
		MissedAccept     struct {
			WaitMinutes int64 `json:"wait_minutes"`
			ForgetHours int64 `json:"forget_hours"`
		} `json:"missed_accept"`
		Leaver struct {
			WaitsMinutes []int64 `json:"waits_minutes"`
			ForgetDays   int64   `json:"forget_days"`
		}
	}
	Extra   extraRules `json:"extra_servers"`
	Rewards struct {
		MinMatches int                       `json:"min_matches"`
		ByRank     map[string][]rankedReward `json:"by_rank"`
	}
	zone *time.Location
}

func loadRanked(raw []byte) (*rankedRules, error) {
	r := &rankedRules{}
	if e := json.Unmarshal(raw, r); e != nil {
		return nil, e
	}
	zone, e := time.LoadLocation(r.Hours.Zone)
	if e != nil {
		return nil, e
	}
	r.zone = zone
	if len(r.Ranks) < 2 || r.Season.Number < 1 || r.Rating.PerSD <= 0 || r.Rating.Floor <= 0 || r.StepPoints <= 0 || len(r.Leaver.BansMinutes) == 0 || len(r.Unranked.Leaver.WaitsMinutes) == 0 || r.Unranked.Party < 1 || r.Unranked.Party > 5 || r.Unranked.MinPlayers < 1 || r.Hours.From >= r.Hours.To || r.Hours.To > 24 {
		return nil, errors.New("invalid ranked numbers")
	}
	if e := r.Extra.check(); e != nil {
		return nil, e
	}
	for i, rank := range r.Ranks {
		if rank.ID == "" || i > 0 && rank.From <= r.Ranks[i-1].From {
			return nil, fmt.Errorf("invalid rank %q", rank.ID)
		}
		for _, reward := range r.Rewards.ByRank[rank.ID] {
			if !slices.Contains(cosmeticKinds, reward.Kind) || reward.Item == "" {
				return nil, fmt.Errorf("invalid reward for %q", rank.ID)
			}
		}
	}
	for name, c := range r.Channels {
		if !settingsChannels[name] || c.TeamSize < 1 || c.TeamSize > 5 {
			return nil, fmt.Errorf("invalid ranked channel %q", name)
		}
	}
	for _, day := range r.Hours.Days {
		known := false
		for d := time.Sunday; d <= time.Saturday; d++ {
			known = known || d.String() == day
		}
		if !known {
			return nil, fmt.Errorf("unknown day %q", day)
		}
	}
	return r, nil
}

// hours reports whether the queue is open at a moment, and when that next
// changes (0 when it never does).
func (r *rankedRules) hours(c rankedChannel, now time.Time) (open bool, change int64) {
	if c.AnyHour {
		return true, 0
	}
	local := now.In(r.zone)
	for i := range 8 {
		day := time.Date(local.Year(), local.Month(), local.Day()+i, 0, 0, 0, 0, r.zone)
		if !slices.Contains(r.Hours.Days, day.Weekday().String()) {
			continue
		}
		from := time.Date(day.Year(), day.Month(), day.Day(), r.Hours.From, 0, 0, 0, r.zone)
		to := time.Date(day.Year(), day.Month(), day.Day(), r.Hours.To, 0, 0, 0, r.zone)
		if local.Before(from) {
			return false, from.Unix()
		}
		if local.Before(to) {
			return true, to.Unix()
		}
	}
	return false, 0
}

// rankAt is the rank a rating belongs to, before the drop margin.
func (r *rankedRules) rankAt(rating float64) int {
	rank := 0
	for i := range r.Ranks {
		if rating >= r.Ranks[i].From {
			rank = i
		}
	}
	return rank
}

// rankAfter keeps a player in their rank until they are drop_margin below it.
func (r *rankedRules) rankAfter(rank int, rating float64) int {
	to := r.rankAt(rating)
	if rank < 0 || to >= rank || rating < r.Ranks[rank].From-r.DropMargin {
		return to
	}
	return rank
}

// step is III, II or I (3 to 1) inside a rank; 0 in the last rank, which has
// a leaderboard place instead.
func (r *rankedRules) step(rank int, rating float64) int {
	if rank < 0 || rank >= len(r.Ranks)-1 {
		return 0
	}
	below := (r.Ranks[rank+1].From - rating) / r.StepPoints
	return max(1, min(3, int(math.Ceil(below))))
}

type rankedPlayer struct {
	Rating, Uncertainty                   float64
	Rank, Peak, Matches, Wins, Placements int
}

func (p rankedPlayer) placed() bool { return p.Matches >= p.Placements }

// normalSeason holds a hidden rating from full normal matches. It only gives
// a player's first ranked matches a better starting point.
const normalSeason = 0

const rankedColumns = "rating,uncertainty,rank,peak,matches,wins,placements"

func readRanked(q queryOne, id, channel string, season int) (rankedPlayer, error) {
	var p rankedPlayer
	e := q.QueryRow("SELECT "+rankedColumns+" FROM ranked_players WHERE account_id=? AND channel=? AND season=?", id, channel, season).Scan(&p.Rating, &p.Uncertainty, &p.Rank, &p.Peak, &p.Matches, &p.Wins, &p.Placements)
	return p, e
}

// rankedPlayer returns the player's standing this season. Someone without a
// match yet starts from last season, else from their normal matches, else in
// the middle. Nothing is stored until their first result.
func (s *service) rankedPlayer(q queryOne, id, channel string, season int) (rankedPlayer, error) {
	r := s.rules
	p, e := readRanked(q, id, channel, season)
	if !errors.Is(e, sql.ErrNoRows) {
		return p, e
	}
	fresh := rankedPlayer{Rating: r.Rating.Start, Uncertainty: 1, Rank: -1, Peak: -1, Placements: r.Placements.First}
	if season == normalSeason {
		return fresh, nil
	}
	var last sql.NullInt64
	if e = q.QueryRow("SELECT MAX(season) FROM ranked_players WHERE account_id=? AND channel=? AND season<?", id, channel, season).Scan(&last); e != nil || !last.Valid {
		return fresh, e
	}
	old, e := readRanked(q, id, channel, int(last.Int64))
	if e != nil {
		return fresh, e
	}
	fresh.Rating, fresh.Uncertainty = old.Rating, max(old.Uncertainty, r.Rating.Seeded)
	if last.Int64 != normalSeason {
		fresh.Rating += (r.Rating.Start - old.Rating) * r.Rating.SeasonPull
		if old.placed() {
			fresh.Placements = r.Placements.Later
		}
	}
	return fresh, nil
}

func writeRanked(tx *sql.Tx, id, channel string, season int, p rankedPlayer) error {
	_, e := tx.Exec("INSERT INTO ranked_players(account_id,channel,season,"+rankedColumns+") VALUES(?,?,?,?,?,?,?,?,?,?) ON CONFLICT(account_id,channel,season) DO UPDATE SET rating=excluded.rating,uncertainty=excluded.uncertainty,rank=excluded.rank,peak=excluded.peak,rewarded=CASE WHEN excluded.peak>ranked_players.peak THEN 0 ELSE ranked_players.rewarded END,matches=excluded.matches,wins=excluded.wins", id, channel, season, p.Rating, p.Uncertainty, p.Rank, p.Peak, p.Matches, p.Wins, p.Placements)
	return e
}

// rate moves both teams' ratings after a match. Only the result counts. A new
// player's rating moves a lot, a settled one's a little.
func (r *rankedRules) rate(teams [2][]*rankedPlayer, winner int) {
	n := r.Rating
	var uncertainty, gap float64
	for t, team := range teams {
		for _, p := range team {
			uncertainty += p.Uncertainty
			gap += p.Rating * float64(1-2*t)
		}
	}
	c := 1 / math.Sqrt(1+n.Spread*n.Beta*n.Beta*uncertainty)
	first := 1 / (1 + math.Exp(-c*n.Beta*gap/n.PerSD))
	for t, team := range teams {
		expected, won := first, 0.0
		if t == 1 {
			expected = 1 - first
		}
		if t == winner {
			won = 1
		}
		for _, p := range team {
			p.Rating += p.Uncertainty * n.Beta * c * (won - expected) * n.PerSD
			p.Uncertainty = max(n.Floor, 1/(1/p.Uncertainty+first*(1-first)*n.Beta*n.Beta*c*c))
		}
	}
}

// settle updates the rank after a rating change. It stays hidden until the
// placements are played.
func (r *rankedRules) settle(p *rankedPlayer) {
	p.Rating = max(0, p.Rating)
	if p.placed() {
		p.Rank = r.rankAfter(p.Rank, p.Rating)
		p.Peak = max(p.Peak, p.Rank)
	}
}

// rateNormal keeps the hidden normal rating: full matches on the ranked map
// where all ten seats had an account.
func (s *service) rateNormal(tx *sql.Tx, m report) error {
	if m.Map != s.rules.Map || m.Size != 5 || len(m.Teams) != 2 || m.Winner < 0 || m.Winner > 1 {
		return nil
	}
	channel := instanceChannel(m.Instance)
	var teams [2][]*rankedPlayer
	ids := map[string]*rankedPlayer{}
	for _, t := range m.Teams {
		if t.Team < 0 || t.Team > 1 || len(t.Players) != m.Size {
			return nil
		}
		for _, p := range t.Players {
			if _, e := s.getAccount(tx, p.Account); errors.Is(e, sql.ErrNoRows) {
				return nil
			} else if e != nil {
				return e
			}
			player, e := s.rankedPlayer(tx, p.Account, channel, normalSeason)
			if e != nil {
				return e
			}
			player.Matches++
			if t.Team == m.Winner {
				player.Wins++
			}
			teams[t.Team] = append(teams[t.Team], &player)
			ids[p.Account] = &player
		}
	}
	if len(ids) != 2*m.Size || len(teams[0]) != m.Size {
		return nil
	}
	s.rules.rate(teams, m.Winner)
	for id, p := range ids {
		if e := writeRanked(tx, id, channel, normalSeason, *p); e != nil {
			return e
		}
	}
	return nil
}

// payRankedSeasons gives the rewards of finished seasons, once each. Every
// rank a player passed on the way up counts.
func (s *service) payRankedSeasons(tx *sql.Tx) error {
	type row struct {
		id, channel  string
		season, peak int
	}
	due := []row{}
	e := rowsOf(tx, func(r *sql.Rows) error {
		var d row
		e := r.Scan(&d.id, &d.channel, &d.season, &d.peak)
		due = append(due, d)
		return e
	}, "SELECT account_id,channel,season,peak FROM ranked_players WHERE season>? AND season<? AND rewarded=0 AND peak>=0 AND matches>=?", normalSeason, s.rules.Season.Number, s.rules.Rewards.MinMatches)
	if e != nil {
		return e
	}
	for _, d := range due {
		for i := 0; i <= min(d.peak, len(s.rules.Ranks)-1); i++ {
			rank := s.rules.Ranks[i].ID
			for _, reward := range s.rules.Rewards.ByRank[rank] {
				item := fmt.Sprintf("s%d_%s", d.season, reward.Item)
				if e = s.giveCosmetic(tx, d.id, d.channel, reward.Kind, item, "ranked_season", fmt.Sprintf("s%d:%s:%s", d.season, rank, reward.Kind)); e != nil {
					return e
				}
			}
		}
		if _, e = tx.Exec("UPDATE ranked_players SET rewarded=1 WHERE account_id=? AND channel=? AND season=?", d.id, d.channel, d.season); e != nil {
			return e
		}
	}
	return nil
}

// heldVoyagers are too new for ranked on LIVE. DEV is where they get tested.
func (s *service) heldVoyagers(channel string, now int64) []string {
	out := []string{}
	if channel == "dev" {
		return out
	}
	for _, v := range s.prog.Voyagers {
		if !v.added.IsZero() && now < v.added.Unix()+int64(s.rules.NewVoyagerDays)*86400 {
			out = append(out, v.ID)
		}
	}
	return out
}
