package main

import (
	"context"
	"database/sql"
	_ "embed"
	"encoding/json"
	"errors"
	"fmt"
	"io"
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
// A report from a match names it: the game server gives its players the id it
// will send the result under. Once that result is here, only a report between
// two people who were in the match keeps it (closeMatchReports). The result
// also carries the match's chat, kept chatDays, or handledDays after the last
// report about that match was handled.
const reportsSchema = `
CREATE TABLE IF NOT EXISTS reports(id INTEGER PRIMARY KEY,at INTEGER NOT NULL,reporter_id TEXT NOT NULL REFERENCES accounts(id),target_id TEXT NOT NULL REFERENCES accounts(id),target_name TEXT NOT NULL,channel TEXT NOT NULL,reason TEXT NOT NULL,note TEXT NOT NULL,match_id TEXT NOT NULL DEFAULT '',handled_at INTEGER NOT NULL DEFAULT 0,handled_by TEXT NOT NULL DEFAULT '',outcome TEXT NOT NULL DEFAULT '');
CREATE INDEX IF NOT EXISTS reports_target ON reports(target_id,handled_at);
CREATE INDEX IF NOT EXISTS reports_reporter ON reports(reporter_id,at);
CREATE TABLE IF NOT EXISTS match_chat(match_id TEXT PRIMARY KEY REFERENCES matches(id),at INTEGER NOT NULL,lines TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS match_replaced(match_id TEXT NOT NULL REFERENCES matches(id),account_id TEXT NOT NULL REFERENCES accounts(id),team INTEGER NOT NULL,voyager TEXT NOT NULL,PRIMARY KEY(match_id,account_id));
`

// Whether an account was in a match: at its end (match_players), or earlier,
// before someone else took their seat (match_replaced).
const wasIn = "(EXISTS(SELECT 1 FROM match_players WHERE match_id=?1 AND account_id=%[1]s) OR EXISTS(SELECT 1 FROM match_replaced WHERE match_id=?1 AND account_id=%[1]s))"

const (
	reportsPerDay = 10
	maxReportNote = 300
	chatDays      = 14
	// Handled reports keep their match's chat this long, to look back at.
	handledDays = 30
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
		// Match is the id the game server gave, "" from the friends list.
		Match string `json:"match"`
		// Messages: the last messages between the two go along (messages.go).
		// Such a report is about those, not about a match.
		Messages bool `json:"messages"`
	}
	if e = body(w, r, &in); e != nil {
		return e
	}
	in.Note = strings.TrimSpace(in.Note)
	if !slices.Contains(reportReasons, in.Reason) || utf8.RuneCountInString(in.Note) > maxReportNote || (in.Match != "" && !uuid4.MatchString(in.Match)) {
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
		match := in.Match
		var chat []message
		if in.Messages {
			chat, e = s.reportChat(tx, a.ID, in.ID)
			if e != nil {
				return e
			}
			match = ""
		} else if match == "" {
			e = tx.QueryRow(`SELECT id FROM matches
				WHERE id IN (SELECT match_id FROM match_players WHERE account_id=?1 UNION SELECT match_id FROM match_replaced WHERE account_id=?1)
				AND id IN (SELECT match_id FROM match_players WHERE account_id=?2 UNION SELECT match_id FROM match_replaced WHERE account_id=?2)
				AND finished_at>=?3 ORDER BY finished_at DESC LIMIT 1`, a.ID, in.ID, now-recentMatch).Scan(&match)
			if e != nil && !errors.Is(e, sql.ErrNoRows) {
				return e
			}
		} else if over, e := count(tx, "SELECT COUNT(*) FROM matches WHERE id=?", match); e != nil {
			return e
		} else if over > 0 {
			both, e := count(tx, "SELECT "+bothIn("?2", "?3"), match, a.ID, in.ID)
			if e != nil {
				return e
			}
			if both == 0 {
				match = ""
			}
		}
		n, e = count(tx, "SELECT COUNT(*) FROM reports WHERE reporter_id=?1 AND target_id=?2 AND (match_id<>'' AND match_id=?3 OR match_id='' AND at>?4)"+
			// An earlier report without their messages doesn't keep these out.
			" AND (NOT ?5 OR EXISTS(SELECT 1 FROM report_messages m WHERE m.report_id=reports.id))", a.ID, in.ID, match, now-sameReport, len(chat) > 0)
		if e != nil {
			return e
		}
		if n > 0 {
			return fail(409, "reported", "You already reported this player.")
		}
		res, e := tx.Exec("INSERT INTO reports(at,reporter_id,target_id,target_name,channel,reason,note,match_id) SELECT ?,?,id,display_name,?,?,?,? FROM accounts WHERE id=?", now, a.ID, channel, in.Reason, in.Note, match, in.ID)
		if e != nil || len(chat) == 0 {
			return e
		}
		report, e := res.LastInsertId()
		if e != nil {
			return e
		}
		return s.keepMessages(tx, report, in.ID, chat)
	})
	if e == nil {
		respond(w, 201, map[string]bool{"ok": true})
	}
	return e
}

// takeChat removes the chat from a match report before it is stored, so the
// only copy is the one that expires. The captain draft goes too: it lists who
// was there, spectators included, and has done its job by then.
func takeChat(raw []byte) ([]byte, []chatLine) {
	var all map[string]json.RawMessage
	if json.Unmarshal(raw, &all) != nil || all["chat"] == nil && all["captain_draft"] == nil {
		return raw, nil
	}
	var lines []chatLine
	if json.Unmarshal(all["chat"], &lines) != nil {
		lines = nil
	}
	delete(all, "chat")
	delete(all, "captain_draft")
	out, e := json.Marshal(all)
	if e != nil {
		return raw, nil
	}
	return out, lines
}

func bothIn(a, b string) string {
	return fmt.Sprintf(wasIn, a) + " AND " + fmt.Sprintf(wasIn, b)
}

// closeMatchReports keeps the chat of a match that just ended and who lost
// their seat in it, and takes the match off reports by or about anyone who
// wasn't there.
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
	for _, p := range m.Replaced {
		if _, e := tx.Exec("INSERT INTO match_replaced SELECT ?1,id,?2,?3 FROM accounts WHERE id=?4 AND NOT EXISTS(SELECT 1 FROM match_players WHERE match_id=?1 AND account_id=?4) ON CONFLICT DO NOTHING", m.ID, p.Team, p.Name, p.Account); e != nil {
			return e
		}
	}
	_, e := tx.Exec("UPDATE reports SET match_id='' WHERE match_id=?1 AND NOT ("+bothIn("reporter_id", "target_id")+")", m.ID)
	return e
}

func (s *service) dropOldChat(ctx context.Context) error {
	now := s.now().Unix()
	_, e := s.db.ExecContext(ctx, "DELETE FROM match_chat WHERE at<? AND NOT EXISTS(SELECT 1 FROM reports r WHERE r.match_id=match_chat.match_id AND (r.handled_at=0 OR r.handled_at>=?))", now-chatDays*86400, now-handledDays*86400)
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
	// Messages between the two, if the reporter sent them along.
	Messages []reportLine `json:"messages"`
}

type reportMatch struct {
	ID       string  `json:"id"`
	Finished int64   `json:"finished_at"`
	Map      string  `json:"map"`
	Size     int     `json:"team_size"`
	Duration float64 `json:"duration_seconds"`
	Voyager  string  `json:"voyager"`
	Team     int     `json:"team"`
	Won      bool    `json:"won"`
	Kills    int     `json:"kills"`
	Deaths   int     `json:"deaths"`
	Assists  int     `json:"assists"`
	Left     bool    `json:"left"`
	Idle     bool    `json:"idle"`
	// Replaced: they left and someone else played on in their seat, so there
	// are no numbers for them.
	Replaced bool       `json:"replaced"`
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
	e := s.db.QueryRow("SELECT m.finished_at,m.map,m.team_size,m.duration_seconds,m.result_json,p.voyager,p.team,p.won,p.kills,p.deaths,p.assists,0 FROM matches m JOIN match_players p ON p.match_id=m.id WHERE m.id=?1 AND p.account_id=?2 UNION ALL SELECT m.finished_at,m.map,m.team_size,m.duration_seconds,m.result_json,p.voyager,p.team,p.team=m.winner,0,0,0,1 FROM matches m JOIN match_replaced p ON p.match_id=m.id WHERE m.id=?1 AND p.account_id=?2", match, target).
		Scan(&m.Finished, &m.Map, &m.Size, &m.Duration, &raw, &m.Voyager, &m.Team, &m.Won, &m.Kills, &m.Deaths, &m.Assists, &m.Replaced)
	if e != nil {
		return nil, e
	}
	var full report
	if json.Unmarshal([]byte(raw), &full) == nil {
		// Match savedMatch.ownSeat: prefer the finishing seat, otherwise
		// keep the first abandoned seat. Use typed rows for idle().
		found := false
	seats:
		for _, t := range full.Teams {
			for _, p := range t.Players {
				if p.Account != target || (found && p.Left) {
					continue
				}
				m.Left, m.Idle = p.Left, p.idle()
				if !p.Left {
					break seats
				}
				found = true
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
	}, `SELECT r.id,r.at,a.display_name,r.reason,r.note,r.channel,CASE WHEN EXISTS(SELECT 1 FROM matches WHERE id=r.match_id) THEN r.match_id ELSE '' END,
COALESCE((SELECT x.team=y.team FROM (SELECT match_id,account_id,team FROM match_players UNION ALL SELECT match_id,account_id,team FROM match_replaced) x JOIN (SELECT match_id,account_id,team FROM match_players UNION ALL SELECT match_id,account_id,team FROM match_replaced) y ON y.match_id=x.match_id WHERE x.match_id=r.match_id AND x.account_id=r.reporter_id AND y.account_id=r.target_id),0),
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
		for i, r := range c.Reports {
			if c.Reports[i].Messages, e = s.reportedMessages(r.ID); e != nil {
				return nil, e
			}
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
	if ok, e := s.adminOnPage(w, r); !ok {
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
	// Two people on the page at once: whoever is second acted on an old list.
	s.reportsMu.Lock()
	defer s.reportsMu.Unlock()
	open := 0
	for _, id := range in.Reports {
		n, e := count(s.db, "SELECT COUNT(*) FROM reports WHERE id=? AND target_id=? AND handled_at=0", id, in.ID)
		if e != nil {
			return e
		}
		open += n
	}
	if open == 0 {
		return fail(409, "handled", "Someone already handled these reports, so nothing was done. The list is up to date now.")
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
	mux.HandleFunc("POST /v1/matches/chat", handle(s.resultsChat))
	mux.HandleFunc("POST /v1/reports", handle(s.reportPlayer))
	mux.HandleFunc("GET /admin/reports", handle(s.reportsPage))
	mux.HandleFunc("GET /admin/reports/api/list", handle(s.reportsList))
	mux.HandleFunc("POST /admin/reports/api/{action}", handle(s.handleReports))
}

// resultsChat appends the one results-screen batch without running match
// scoring again. Keep the original expiry time, even for an empty first batch.
func (s *service) resultsChat(w http.ResponseWriter, r *http.Request) error {
	if !s.matchServer(remote(r)) {
		return fail(403, "forbidden", "A registered game server is required.")
	}
	raw, err := io.ReadAll(http.MaxBytesReader(w, r.Body, 512<<10))
	if err != nil {
		return fail(413, "too_large", "The chat is too large.")
	}
	var m report
	_, lines := takeChat(raw)
	if json.Unmarshal(raw, &m) != nil || !uuid4.MatchString(m.ID) || m.Instance == "" || len(lines) == 0 || len(lines) > 600 {
		return bad()
	}
	err = s.transact(r.Context(), func(tx *sql.Tx) error {
		var at int64
		var old string
		e := tx.QueryRow("SELECT finished_at,COALESCE(lines,'[]') FROM matches LEFT JOIN match_chat ON match_id=id WHERE id=? AND instance=? AND finished_at>=?", m.ID, m.Instance, s.now().Unix()-chatDays*86400).Scan(&at, &old)
		if e == sql.ErrNoRows {
			return fail(404, "unknown_match", "Match not found.")
		}
		if e != nil {
			return e
		}
		_, kept, e := forgetMissing(tx, report{}, []byte("{}"), lines)
		if e != nil {
			return e
		}
		var before []chatLine
		if e = json.Unmarshal([]byte(old), &before); e != nil {
			return e
		}
		if len(before)+len(kept) > 1200 {
			return bad()
		}
		data, e := json.Marshal(append(before, kept...))
		if e != nil {
			return e
		}
		_, e = tx.Exec("INSERT INTO match_chat VALUES(?,?,?) ON CONFLICT(match_id) DO UPDATE SET lines=excluded.lines", m.ID, at, string(data))
		return e
	})
	if err == nil {
		respond(w, 200, map[string]bool{"ok": true})
	}
	return err
}
