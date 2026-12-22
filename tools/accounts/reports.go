package main

import (
	"context"
	"database/sql"
	_ "embed"
	"encoding/json"
	"errors"
	"net/http"
	"slices"
	"strings"
	"unicode/utf8"
)

// Report A Player (game: core/reports.gd, ui/report_window.gd). Players send
// POST /v1/reports; an administrator reads them at /admin/reports and decides.
// Nothing here ever penalizes anyone by itself, and the reported player isn't
// told.
//
// A report from a running match has no match yet. It is tied to one when the
// game server sends that match's result, if both players were in it. The
// server's result also carries the match's chat, kept chatDays unless someone
// in that match was reported.
const reportsSchema = `
CREATE TABLE IF NOT EXISTS reports(id INTEGER PRIMARY KEY,at INTEGER NOT NULL,reporter_id TEXT NOT NULL REFERENCES accounts(id),target_id TEXT NOT NULL REFERENCES accounts(id),target_name TEXT NOT NULL,channel TEXT NOT NULL,reason TEXT NOT NULL,note TEXT NOT NULL,match_id TEXT NOT NULL DEFAULT '',handled_at INTEGER NOT NULL DEFAULT 0,handled_by TEXT NOT NULL DEFAULT '',outcome TEXT NOT NULL DEFAULT '');
CREATE INDEX IF NOT EXISTS reports_target ON reports(target_id,handled_at);
CREATE INDEX IF NOT EXISTS reports_reporter ON reports(reporter_id,at);
CREATE TABLE IF NOT EXISTS match_chat(match_id TEXT PRIMARY KEY REFERENCES matches(id),at INTEGER NOT NULL,lines TEXT NOT NULL);
`

const (
	reportsPerDay = 10
	maxReportNote = 300
	chatDays      = 14
	// The results screen is up for less than this after a match.
	justFinished = 300
	// Without a match to tell by, a second report this soon is the same one.
	sameReport = 1800
	// How long the friends list's recent players can be tied to a match.
	recentMatch = 7 * 86400
)

var reportReasons = []string{"chat", "away", "griefing", "cheating", "name", "other"}

type chatLine struct {
	At      float64 `json:"t"`
	All     bool    `json:"all"`
	Account string  `json:"account"`
	Text    string  `json:"text"`
}

func (s *service) reportPlayer(w http.ResponseWriter, r *http.Request) error {
	a, channel, e := s.player(s.db, r)
	if e != nil {
		return e
	}
	var in struct {
		socialInput
		Reason string `json:"reason"`
		Note   string `json:"note"`
		// When is "match" while it is being played, "after" on its results
		// screen and "" from the friends list.
		When string `json:"when"`
	}
	if e = body(w, r, &in); e != nil {
		return e
	}
	in.Note = strings.TrimSpace(in.Note)
	if !slices.Contains(reportReasons, in.Reason) || utf8.RuneCountInString(in.Note) > maxReportNote || !slices.Contains([]string{"match", "after", ""}, in.When) {
		return bad()
	}
	if e = s.findPerson(&in.socialInput); e != nil {
		var p problem
		if errors.As(e, &p) {
			return fail(404, "unknown_player", "That player isn't signed in, so they can't be reported.")
		}
		return e
	}
	if in.ID == a.ID {
		return fail(400, "self", "That's you.")
	}
	now := s.now().Unix()
	e = s.transact(r.Context(), func(tx *sql.Tx) error {
		n, e := count(tx, "SELECT COUNT(*) FROM reports WHERE reporter_id=? AND at>?", a.ID, now-86400)
		if e != nil {
			return e
		}
		if n >= reportsPerDay {
			return fail(429, "too_many", "You've sent a lot of reports today. Try again tomorrow.")
		}
		match := ""
		if in.When != "match" {
			since := now - recentMatch
			if in.When == "after" {
				since = now - justFinished
			}
			e = tx.QueryRow("SELECT m.id FROM matches m JOIN match_players a ON a.match_id=m.id JOIN match_players b ON b.match_id=m.id WHERE a.account_id=? AND b.account_id=? AND m.finished_at>=? ORDER BY m.finished_at DESC LIMIT 1", a.ID, in.ID, since).Scan(&match)
			if e != nil && !errors.Is(e, sql.ErrNoRows) {
				return e
			}
		}
		n, e = count(tx, "SELECT COUNT(*) FROM reports WHERE reporter_id=?1 AND target_id=?2 AND (match_id<>'' AND match_id=?3 OR match_id='' AND at>?4)", a.ID, in.ID, match, now-sameReport)
		if e != nil {
			return e
		}
		if n > 0 {
			return fail(409, "reported", "You already reported this player.")
		}
		_, e = tx.Exec("INSERT INTO reports(at,reporter_id,target_id,target_name,channel,reason,note,match_id) SELECT ?,?,id,display_name,?,?,?,? FROM accounts WHERE id=?", now, a.ID, channel, in.Reason, in.Note, match, in.ID)
		return e
	})
	if e == nil {
		respond(w, 201, map[string]bool{"ok": true})
	}
	return e
}

// takeChat removes the chat from a match report before it is stored, so the
// only copy is the one that expires.
func takeChat(raw []byte) ([]byte, []chatLine) {
	var all map[string]json.RawMessage
	if json.Unmarshal(raw, &all) != nil || all["chat"] == nil {
		return raw, nil
	}
	var lines []chatLine
	if json.Unmarshal(all["chat"], &lines) != nil {
		lines = nil
	}
	delete(all, "chat")
	out, e := json.Marshal(all)
	if e != nil {
		return raw, nil
	}
	return out, lines
}

// closeMatchReports keeps the chat of a match that just ended and ties the
// reports sent during it to it.
func (s *service) closeMatchReports(tx *sql.Tx, m report, finished int64, chat []chatLine) error {
	if len(chat) > 0 {
		lines, e := json.Marshal(chat)
		if e != nil {
			return e
		}
		if _, e = tx.Exec("INSERT INTO match_chat VALUES(?,?,?) ON CONFLICT DO NOTHING", m.ID, finished, string(lines)); e != nil {
			return e
		}
	}
	// Pauses don't count as match time, so there is some slack at the start.
	_, e := tx.Exec(`UPDATE reports SET match_id=?1 WHERE match_id='' AND at>=?2 AND at<=?3
AND EXISTS(SELECT 1 FROM match_players WHERE match_id=?1 AND account_id=reporter_id) AND EXISTS(SELECT 1 FROM match_players WHERE match_id=?1 AND account_id=target_id)`,
		m.ID, finished-int64(m.Duration)-600, finished+justFinished)
	return e
}

func (s *service) dropOldChat(ctx context.Context) error {
	_, e := s.db.ExecContext(ctx, "DELETE FROM match_chat WHERE at<? AND NOT EXISTS(SELECT 1 FROM reports r WHERE r.match_id=match_chat.match_id)", s.now().Unix()-chatDays*86400)
	return e
}

// --------------------------------------------------------- admin page

//go:embed reports_admin.html
var reportsAdminHTML []byte

type reportRow struct {
	ID       int64  `json:"id"`
	At       int64  `json:"at"`
	Reporter string `json:"reporter"`
	Reason   string `json:"reason"`
	Note     string `json:"note"`
	Channel  string `json:"channel"`
	Match    string `json:"match"`
	// Ally: the reporter was on the same team. Only means something with a match.
	Ally    bool   `json:"ally"`
	Outcome string `json:"outcome"`
	Handled int64  `json:"handled_at"`
}

type reportMatch struct {
	ID       string     `json:"id"`
	Finished int64      `json:"finished_at"`
	Map      string     `json:"map"`
	Size     int        `json:"team_size"`
	Duration float64    `json:"duration_seconds"`
	Voyager  string     `json:"voyager"`
	Team     int        `json:"team"`
	Won      bool       `json:"won"`
	Kills    int        `json:"kills"`
	Deaths   int        `json:"deaths"`
	Assists  int        `json:"assists"`
	Left     bool       `json:"left"`
	Idle     bool       `json:"idle"`
	Chat     []chatLine `json:"chat"`
}

type reportCase struct {
	ID       string         `json:"id"`
	Name     string         `json:"name"`
	Reported string         `json:"reported_name"`
	Discord  string         `json:"discord"`
	Until    int64          `json:"banned_until"`
	Earlier  []string       `json:"earlier"`
	Reports  []reportRow    `json:"reports"`
	Matches  []*reportMatch `json:"matches"`
}

func (s *service) matchFor(match, target string) (*reportMatch, error) {
	m := reportMatch{ID: match, Chat: []chatLine{}}
	var raw string
	e := s.db.QueryRow("SELECT m.finished_at,m.map,m.team_size,m.duration_seconds,m.result_json,p.voyager,p.team,p.won,p.kills,p.deaths,p.assists FROM matches m JOIN match_players p ON p.match_id=m.id WHERE m.id=? AND p.account_id=?", match, target).
		Scan(&m.Finished, &m.Map, &m.Size, &m.Duration, &raw, &m.Voyager, &m.Team, &m.Won, &m.Kills, &m.Deaths, &m.Assists)
	if e != nil {
		return nil, e
	}
	var full report
	if json.Unmarshal([]byte(raw), &full) == nil {
		for _, t := range full.Teams {
			for _, p := range t.Players {
				if p.Account == target {
					m.Left, m.Idle = p.Left, p.idle()
				}
			}
		}
	}
	var lines string
	e = s.db.QueryRow("SELECT lines FROM match_chat WHERE match_id=?", match).Scan(&lines)
	if errors.Is(e, sql.ErrNoRows) {
		return &m, nil
	}
	if e != nil {
		return nil, e
	}
	var all []chatLine
	if e = json.Unmarshal([]byte(lines), &all); e != nil {
		return nil, e
	}
	for _, l := range all {
		if l.Account == target {
			m.Chat = append(m.Chat, l)
		}
	}
	return &m, nil
}

// reportCases groups reports by the player they are about, newest first.
func (s *service) reportCases(handled bool) ([]*reportCase, error) {
	cases, order := map[string]*reportCase{}, []*reportCase{}
	e := rowsOf(s.db, func(r *sql.Rows) error {
		var row reportRow
		c := &reportCase{Earlier: []string{}, Matches: []*reportMatch{}}
		if e := r.Scan(&row.ID, &row.At, &row.Reporter, &row.Reason, &row.Note, &row.Channel, &row.Match, &row.Ally, &row.Outcome, &row.Handled, &c.ID, &c.Name, &c.Reported, &c.Discord, &c.Until); e != nil {
			return e
		}
		if old := cases[c.ID]; old != nil {
			c = old
		} else {
			cases[c.ID] = c
			order = append(order, c)
		}
		c.Reports = append(c.Reports, row)
		return nil
	}, `SELECT r.id,r.at,a.display_name,r.reason,r.note,r.channel,r.match_id,
COALESCE((SELECT x.team=y.team FROM match_players x JOIN match_players y ON y.match_id=x.match_id WHERE x.match_id=r.match_id AND x.account_id=r.reporter_id AND y.account_id=r.target_id),0),
r.outcome,r.handled_at,t.id,t.display_name,r.target_name,COALESCE(t.discord_username,''),COALESCE(t.banned_until,0)
FROM reports r JOIN accounts a ON a.id=r.reporter_id JOIN accounts t ON t.id=r.target_id WHERE (r.handled_at>0)=? ORDER BY r.at DESC,r.id DESC LIMIT 300`, handled)
	if e != nil {
		return nil, e
	}
	for _, c := range order {
		e = rowsOf(s.db, func(r *sql.Rows) error {
			var outcome string
			e := r.Scan(&outcome)
			c.Earlier = append(c.Earlier, outcome)
			return e
		}, "SELECT outcome FROM reports WHERE target_id=? AND handled_at>0 AND outcome<>'Dismissed' GROUP BY handled_at,outcome ORDER BY handled_at DESC LIMIT 5", c.ID)
		if e != nil {
			return nil, e
		}
		seen := map[string]bool{"": true}
		for _, r := range c.Reports {
			if seen[r.Match] {
				continue
			}
			seen[r.Match] = true
			m, e := s.matchFor(r.Match, c.ID)
			if e != nil {
				return nil, e
			}
			c.Matches = append(c.Matches, m)
		}
	}
	return order, nil
}

func (s *service) reportsPage(w http.ResponseWriter, r *http.Request) error {
	if _, e := r.Cookie("ra_session"); e != nil {
		http.Redirect(w, r, "/auth/discord/start?mode=web", http.StatusFound)
		return nil
	}
	if _, e := s.adminIdentity(r); e != nil {
		var p problem
		if errors.As(e, &p) && p.status == http.StatusUnauthorized {
			http.Redirect(w, r, "/auth/discord/start?mode=web", http.StatusFound)
			return nil
		}
		return e
	}
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.Header().Set("Content-Security-Policy", "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self'; form-action 'none'")
	_, e := w.Write(reportsAdminHTML)
	return e
}

func (s *service) reportsList(w http.ResponseWriter, r *http.Request) error {
	if _, e := s.adminIdentity(r); e != nil {
		return e
	}
	cases, e := s.reportCases(r.URL.Query().Get("handled") == "1")
	if e == nil {
		respond(w, 200, cases)
	}
	return e
}

// handleReports closes the reports the administrator was looking at, and first
// does what they chose. Reports that came in meanwhile stay open.
func (s *service) handleReports(w http.ResponseWriter, r *http.Request) error {
	if r.Header.Get("Origin") != strings.TrimRight(s.cfg.publicURL, "/") {
		return fail(403, "forbidden", "Open the reports page to continue.")
	}
	admin, e := s.adminIdentity(r)
	if e != nil {
		return e
	}
	var in struct {
		ID, Reason, Duration, Name string
		Reports                    []int64
	}
	if e = body(w, r, &in); e != nil {
		return e
	}
	if in.ID == "" || len(in.Reports) == 0 {
		return bad()
	}
	outcome := ""
	action := r.PathValue("action")
	switch action {
	case "dismiss":
		outcome = "Dismissed"
		e = s.audit(admin.ID, "dismiss-reports", in.ID)
	case "ban":
		outcome = map[string]string{"1d": "Banned 1 Day", "7d": "Banned 7 Days", "30d": "Banned 30 Days", "permanent": "Banned For Good"}[in.Duration]
		e = s.act(r.Context(), admin.ID, "ban", actionArgs{ID: in.ID, Reason: in.Reason, Duration: in.Duration})
	case "rename":
		outcome = "Renamed"
		e = s.act(r.Context(), admin.ID, "rename", actionArgs{ID: in.ID, Name: in.Name})
	default:
		return bad()
	}
	if e != nil {
		return e
	}
	now := s.now().Unix()
	e = s.transact(r.Context(), func(tx *sql.Tx) error {
		for _, id := range in.Reports {
			if _, e := tx.Exec("UPDATE reports SET handled_at=?,handled_by=?,outcome=? WHERE id=? AND target_id=? AND handled_at=0", now, admin.ID, outcome, id, in.ID); e != nil {
				return e
			}
		}
		return nil
	})
	if e == nil {
		respond(w, 200, map[string]bool{"ok": true})
	}
	return e
}

func (s *service) reportsRoutes(mux *http.ServeMux) {
	mux.HandleFunc("POST /v1/reports", handle(s.reportPlayer))
	mux.HandleFunc("GET /admin/reports", handle(s.reportsPage))
	mux.HandleFunc("GET /admin/reports/api/list", handle(s.reportsList))
	mux.HandleFunc("POST /admin/reports/api/{action}", handle(s.handleReports))
}
