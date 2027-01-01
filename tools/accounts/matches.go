package main

import (
	"database/sql"
	"encoding/json"
	"io"
	"net/http"
	"regexp"
	"slices"
	"strconv"
	"time"
)

var uuid4 = regexp.MustCompile("(?i)^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$")

type playerResult struct {
	Account, Name          string
	Kills, Deaths, Assists int
	Champion               string  // resource path of the Voyager
	Skin                   *string // the skin's id, "" for the default look
	Human                  *bool   // a person was still playing it at the end
	Left                   bool    // the person had left by the end
	CS, Monsters           int
	Towers, Objectives     int
	WardsPlaced            int `json:"wards_placed"`
	WardsDestroyed         int `json:"wards_destroyed"`
	Healing, Shielding     float64
	Damage                 []float64 `json:"damage_to_champions"`
}

// idle is true for someone who sat in the match without doing anything.
func (p playerResult) idle() bool {
	total := p.Healing + p.Shielding + float64(p.Kills+p.Assists+p.CS+p.Monsters)
	for _, d := range p.Damage {
		total += d
	}
	return total == 0
}

type report struct {
	ID                   string `json:"match_id"`
	Instance, Map, Build string
	Finished             string  `json:"finished_at"`
	Size                 int     `json:"team_size"`
	Duration             float64 `json:"duration_seconds"`
	Winner, Protocol     int
	Ranked               rankedReport
	Teams                []struct {
		Team    int
		Players []playerResult
	}
	// People who left and whose seat went to someone else.
	Replaced []struct {
		Account, Name string
		Team          int
	}
	// CaptainDraft is set when the match played a captain draft's game.
	CaptainDraft *draftResult `json:"captain_draft"`
}

func (s *service) match(w http.ResponseWriter, r *http.Request) error {
	if !s.matchServer(remote(r)) {
		return fail(403, "forbidden", "A registered game server is required.")
	}
	raw, e := io.ReadAll(http.MaxBytesReader(w, r.Body, 512<<10))
	if e != nil {
		return fail(413, "too_large", "The match report is too large.")
	}
	var m report
	if json.Unmarshal(raw, &m) != nil || !uuid4.MatchString(m.ID) || m.Instance == "" || len(m.Teams) == 0 {
		return bad()
	}
	raw, chat := takeChat(raw)
	at, e := time.Parse(time.RFC3339, m.Finished)
	if e != nil {
		at, e = time.Parse("2006-01-02T15:04:05", m.Finished)
	}
	if e != nil {
		return bad()
	}
	// Keep the reported time for history, but bound how far a retry
	// can reach back for rewards.
	received := s.now()
	rewardAt := at
	if at.After(received) || at.Before(received.Add(-48*time.Hour)) {
		rewardAt = received
	}
	created := false
	e = s.transact(r.Context(), func(tx *sql.Tx) error {
		raw, chat, e := forgetMissing(tx, m, raw, chat)
		if e != nil {
			return e
		}
		res, e := tx.Exec("INSERT INTO matches VALUES(?,?,?,?,?,?,?,?,?,?) ON CONFLICT(id) DO NOTHING", m.ID, m.Instance, at.Unix(), m.Map, m.Size, m.Duration, m.Winner, m.Protocol, m.Build, string(raw))
		if e != nil {
			return e
		}
		n, e := res.RowsAffected()
		if e != nil || n == 0 {
			return e
		}
		created = true
		// A bot can still occupy a rejoining player's previous seat.
		active := map[string]bool{}
		for _, t := range m.Teams {
			for _, p := range t.Players {
				if !p.Left {
					active[p.Account] = true
				}
			}
		}
		for _, t := range m.Teams {
			for _, p := range t.Players {
				if p.Account == "" || p.Left && active[p.Account] {
					continue
				}
				_, e = tx.Exec("INSERT INTO match_players SELECT ?,id,?,?,?,?,?,? FROM accounts WHERE id=? ON CONFLICT(match_id,account_id) DO NOTHING", m.ID, t.Team, p.Name, t.Team == m.Winner, p.Kills, p.Deaths, p.Assists, p.Account)
				if e == nil {
					e = s.woreSkin(tx, instanceChannel(m.Instance), p)
				}
				if e == nil {
					e = s.awardMatch(tx, m, t.Team, p, rewardAt.Unix())
				}
				if e != nil {
					return e
				}
			}
		}
		if e = s.closeMatchReports(tx, m, at.Unix(), chat); e != nil {
			return e
		}
		return s.rateMatch(tx, m)
	})
	if e == nil {
		// After an error here the server sends the report again.
		e = s.settleDraft(m)
	}
	if e == nil {
		status := 200
		if created {
			status = 201
		}
		respond(w, status, map[string]string{"match_id": m.ID})
	}
	return e
}

// Match instanceChannel. Older clients omit the channel and see both.
const historyChannel = " AND (?='' OR CASE m.instance WHEN 'beta' THEN 'dev' ELSE 'main' END=?)"

func (s *service) history(w http.ResponseWriter, r *http.Request) error {
	a, e := s.identity(s.db, bearer(r))
	if e != nil {
		return e
	}
	channel := r.URL.Query().Get("channel")
	if channel != "" && !settingsChannels[channel] {
		return bad()
	}
	limit := 20
	if raw := r.URL.Query().Get("limit"); raw != "" {
		v, e := strconv.Atoi(raw)
		if e != nil || v < 1 {
			return bad()
		}
		limit = min(50, v)
	}
	// The game's Match History asks for details; the launcher's short list doesn't.
	details := r.URL.Query().Get("details") == "1"
	out, e := s.matchRows(a.ID, channel, limit, details)
	if e == nil {
		respond(w, 200, out)
	}
	return e
}

// matchRows lists an account's newest matches on a channel ("" for all).
func (s *service) matchRows(account, channel string, limit int, details bool) ([]map[string]any, error) {
	rows, e := s.db.Query("SELECT m.id,finished_at,map,team_size,duration_seconds,won,voyager,kills,deaths,assists,protocol,CASE WHEN ? THEN result_json ELSE '' END FROM matches m JOIN match_players p ON p.match_id=m.id WHERE p.account_id=?"+historyChannel+" ORDER BY finished_at DESC,m.id DESC LIMIT ?", details, account, channel, channel, limit)
	if e != nil {
		return nil, e
	}
	defer rows.Close()
	out := []map[string]any{}
	for rows.Next() {
		var id, world, v, raw string
		var finished int64
		var size, k, d, assists, protocol int
		var duration float64
		var won bool
		if e = rows.Scan(&id, &finished, &world, &size, &duration, &won, &v, &k, &d, &assists, &protocol, &raw); e != nil {
			return nil, e
		}
		row := map[string]any{"match_id": id, "finished_at": finished, "map": world, "team_size": size, "duration_seconds": duration, "won": won, "voyager": v, "kills": k, "deaths": d, "assists": assists}
		if details {
			row["protocol"] = protocol
			addOwnRow(row, raw, account)
		}
		out = append(out, row)
	}
	return out, rows.Err()
}

// savedMatch is the part of a stored report that Match History shows. Every
// field of a player's row is kept as it was sent, and shownStats picks from it.
type savedMatch struct {
	Winner    int
	Placement []int
	Replay    string
	Decided   string `json:"decided_by"`
	Teams     []struct {
		Team    int
		Players []map[string]any
	}
}

// shownStats are the keys of a player's row that others in the match may see.
// Account IDs and account cards stay here.
var shownStats = []string{"id", "team", "name", "champion", "class", "level", "kills", "deaths", "assists", "cs", "monsters", "gold_earned", "items",
	"damage_to_champions", "damage_total", "damage_to_structures", "damage_taken", "damage_mitigated", "healing", "healing_allies", "shielding", "shielding_allies",
	"cc_seconds", "towers", "objectives", "wards_placed", "wards_destroyed", "first_blood", "largest_spree", "largest_multi_kill", "time_dead", "score", "parts", "mvp", "ace"}

// place is the team's finishing place in a three-team match, or 0.
func (m savedMatch) place(team int) int {
	return slices.Index(m.Placement, team) + 1
}

// ownSeat prefers the seat the player finished in, falling back to the
// first one they left if they never returned.
func (m savedMatch) ownSeat(account string) (int, int) {
	team, seat := -1, -1
	for i, t := range m.Teams {
		for j, p := range t.Players {
			if p["account"] != account {
				continue
			}
			if p["left"] != true {
				return i, j
			}
			if team < 0 {
				team, seat = i, j
			}
		}
	}
	return team, seat
}

// addOwnRow adds what the list shows from the player's own row.
func addOwnRow(row map[string]any, raw, account string) {
	var m savedMatch
	if json.Unmarshal([]byte(raw), &m) != nil {
		return
	}
	row["replay"] = m.Replay
	i, j := m.ownSeat(account)
	if i < 0 {
		return
	}
	t := m.Teams[i]
	p := t.Players[j]
	// Older matches may have indexed the seat the player left.
	row["won"], row["place"] = t.Team == m.Winner, m.place(t.Team)
	if name, ok := p["name"]; ok {
		row["voyager"] = name
	}
	for _, key := range []string{"kills", "deaths", "assists", "champion", "level", "cs", "monsters", "items", "mvp", "ace"} {
		if v, ok := p[key]; ok {
			row[key] = v
		}
	}
}

// matchDetails answers with one match's full scoreboard, for its players only.
func (s *service) matchDetails(w http.ResponseWriter, r *http.Request) error {
	a, e := s.identity(s.db, bearer(r))
	if e != nil {
		return e
	}
	channel := r.URL.Query().Get("channel")
	if channel != "" && !settingsChannels[channel] {
		return bad()
	}
	var raw string
	e = s.db.QueryRow("SELECT result_json FROM matches m JOIN match_players p ON p.match_id=m.id WHERE m.id=? AND p.account_id=?"+historyChannel, r.PathValue("id"), a.ID, channel, channel).Scan(&raw)
	if e == sql.ErrNoRows {
		return fail(404, "not_found", "That match isn't in your history.")
	}
	if e != nil {
		return e
	}
	var m savedMatch
	if e = json.Unmarshal([]byte(raw), &m); e != nil {
		return e
	}
	names, e := s.matchNames(r.PathValue("id"))
	if e != nil {
		return e
	}
	mine, seat := m.ownSeat(a.ID)
	teams := []map[string]any{}
	for i, t := range m.Teams {
		players := []map[string]any{}
		for j, p := range t.Players {
			account, _ := p["account"].(string)
			person, _ := p["human"].(bool)
			shown := map[string]any{"player": names[account], "you": i == mine && j == seat, "bot": account == "" && !person}
			if gone, _ := p["deleted"].(bool); gone {
				shown["player"], shown["bot"] = "Deleted Player", false
			}
			for _, key := range shownStats {
				if v, ok := p[key]; ok {
					shown[key] = v
				}
			}
			players = append(players, shown)
		}
		teams = append(teams, map[string]any{"team": t.Team, "place": m.place(t.Team), "players": players})
	}
	respond(w, 200, map[string]any{"match_id": r.PathValue("id"), "winner": m.Winner, "decided_by": m.Decided, "teams": teams})
	return nil
}

// matchNames is the current name of each signed-in player of a match.
func (s *service) matchNames(id string) (map[string]string, error) {
	rows, e := s.db.Query("SELECT a.id,a.display_name FROM match_players p JOIN accounts a ON a.id=p.account_id WHERE p.match_id=?", id)
	if e != nil {
		return nil, e
	}
	defer rows.Close()
	names := map[string]string{}
	for rows.Next() {
		var account, name string
		if e = rows.Scan(&account, &name); e != nil {
			return nil, e
		}
		names[account] = name
	}
	return names, rows.Err()
}
func (s *service) revocations(w http.ResponseWriter, r *http.Request) error {
	now := s.now().Unix()
	rows, e := s.db.Query("SELECT id,COALESCE(banned_until,0),tokens_valid_after FROM accounts WHERE tokens_valid_after>0 OR banned_until=-1 OR banned_until>?", now)
	if e != nil {
		return e
	}
	defer rows.Close()
	banned := []string{}
	after := map[string]int64{}
	for rows.Next() {
		var id string
		var until, cut int64
		if e = rows.Scan(&id, &until, &cut); e != nil {
			return e
		}
		if until == -1 || until > now {
			banned = append(banned, id)
		}
		if cut > 0 {
			after[id] = cut
		}
	}
	if e = rows.Err(); e == nil {
		respond(w, 200, map[string]any{"generated_at": now, "banned": banned, "valid_after": after})
	}
	return e
}
