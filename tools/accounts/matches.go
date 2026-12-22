package main

import (
	"database/sql"
	"encoding/json"
	"io"
	"net/http"
	"regexp"
	"strconv"
	"time"
)

var uuid4 = regexp.MustCompile("(?i)^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$")

type playerResult struct {
	Account, Name          string
	Kills, Deaths, Assists int
	Champion               string // resource path of the Voyager
	Human                  *bool  // a person was still playing it at the end
	Left                   bool   // the person had left by the end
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
}

func (s *service) match(w http.ResponseWriter, r *http.Request) error {
	if !s.cfg.servers[remote(r)] {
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
	created := false
	e = s.transact(r.Context(), func(tx *sql.Tx) error {
		res, e := tx.Exec("INSERT INTO matches VALUES(?,?,?,?,?,?,?,?,?,?) ON CONFLICT(id) DO NOTHING", m.ID, m.Instance, at.Unix(), m.Map, m.Size, m.Duration, m.Winner, m.Protocol, m.Build, string(raw))
		if e != nil {
			return e
		}
		n, e := res.RowsAffected()
		if e != nil || n == 0 {
			return e
		}
		created = true
		for _, t := range m.Teams {
			for _, p := range t.Players {
				if p.Account == "" {
					continue
				}
				_, e = tx.Exec("INSERT INTO match_players SELECT ?,id,?,?,?,?,?,? FROM accounts WHERE id=? ON CONFLICT(match_id,account_id) DO NOTHING", m.ID, t.Team, p.Name, t.Team == m.Winner, p.Kills, p.Deaths, p.Assists, p.Account)
				if e == nil {
					e = s.awardMatch(tx, m, t.Team, p)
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
		status := 200
		if created {
			status = 201
		}
		respond(w, status, map[string]string{"match_id": m.ID})
	}
	return e
}
func (s *service) history(w http.ResponseWriter, r *http.Request) error {
	a, e := s.identity(s.db, bearer(r))
	if e != nil {
		return e
	}
	limit := 20
	if raw := r.URL.Query().Get("limit"); raw != "" {
		v, e := strconv.Atoi(raw)
		if e != nil || v < 1 {
			return bad()
		}
		limit = min(50, v)
	}
	rows, e := s.db.Query("SELECT m.id,finished_at,map,team_size,duration_seconds,won,voyager,kills,deaths,assists FROM matches m JOIN match_players p ON p.match_id=m.id WHERE p.account_id=? ORDER BY finished_at DESC,m.id DESC LIMIT ?", a.ID, limit)
	if e != nil {
		return e
	}
	defer rows.Close()
	out := []map[string]any{}
	for rows.Next() {
		var id, world, v string
		var finished int64
		var size, k, d, a int
		var duration float64
		var won bool
		if e = rows.Scan(&id, &finished, &world, &size, &duration, &won, &v, &k, &d, &a); e != nil {
			return e
		}
		out = append(out, map[string]any{"match_id": id, "finished_at": finished, "map": world, "team_size": size, "duration_seconds": duration, "won": won, "voyager": v, "kills": k, "deaths": d, "assists": a})
	}
	if e = rows.Err(); e == nil {
		respond(w, 200, out)
	}
	return e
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
