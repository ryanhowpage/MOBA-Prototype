package main

import (
	"database/sql"
	_ "embed"
	"encoding/json"
	"errors"
	"html/template"
	"io"
	"net/http"
	"net/netip"
	"regexp"
	"slices"
	"strings"
	"sync"
	"time"
)

// Crash reports from the launcher (launcher/crash.go), sent only after the
// player agrees. Anyone can post here without signing in, so a report is
// untrusted text, and nothing that says who sent it is stored: no account and
// no IP address.

const crashSchema = `
CREATE TABLE IF NOT EXISTS crashes(id INTEGER PRIMARY KEY,received_at INTEGER NOT NULL,cause TEXT NOT NULL,place TEXT NOT NULL,report TEXT NOT NULL);
CREATE INDEX IF NOT EXISTS crashes_received ON crashes(received_at);
CREATE TABLE IF NOT EXISTS crash_submissions(
	submission_id TEXT PRIMARY KEY,
	crash_id INTEGER NOT NULL REFERENCES crashes(id) ON DELETE CASCADE
);
`

const (
	crashBytes = 64 << 10
	crashDays  = 90
	crashRows  = 1000 // the oldest go first, so a flood can't fill the disk
	crashDaily = 20   // reports one address may send in a day
	groupsMax  = 50   // crashes on the page, the most reported first
	crashShown = 3    // newest reports listed under each crash
)

// crashReport has the fields of the launcher's crashReport.
type crashReport struct {
	SubmissionID string `json:"submission_id,omitempty"`

	Channel  string `json:"channel"`
	Build    string `json:"build"`
	Launcher string `json:"launcher"`
	Windows  string `json:"windows"`
	Graphics string `json:"graphics"`
	Memory   string `json:"memory"`
	Exit     string `json:"exit"`
	Log      string `json:"log"`
	Note     string `json:"note"`
}

var submissionIDPattern = regexp.MustCompile(`^[A-Za-z0-9_-]{22}$`)

func (c *crashReport) valid() bool {
	if c.SubmissionID != "" && !submissionIDPattern.MatchString(c.SubmissionID) {
		return false
	}
	if c.Channel != "main" && c.Channel != "beta" && c.Channel != "vtest" {
		return false
	}
	for _, s := range []string{c.Build, c.Launcher, c.Windows, c.Graphics, c.Memory, c.Exit} {
		if len(s) > 400 {
			return false
		}
	}
	return len(c.Log) <= 32<<10 && len(c.Note) <= 4<<10
}

var scriptFrame = regexp.MustCompile(`(?m)^\s*\[0\] (\S+ \(res://[^)\n]+\))`)

// signature is what reports of the same crash share: how the game ended, and
// the script line that was running when the engine crashed, when it says.
func (c *crashReport) signature() (cause, place string) {
	cause = c.Exit
	if _, crash, ok := strings.Cut(c.Log, ": Program crashed"); ok {
		if cause == "unknown" { // the launcher was closed when it happened
			cause = "crashed"
		}
		if m := scriptFrame.FindStringSubmatch(crash); m != nil {
			place = m[1]
		}
	}
	return cause, place
}

// crashSenders counts today's reports by address, in memory only.
type crashSenders struct {
	mu    sync.Mutex
	day   string
	count map[string]int
}

func (s *service) allowCrash(ip string) bool {
	if a, e := netip.ParseAddr(ip); e == nil && a.Is6() && !a.Is4In6() {
		// One home has a whole /64 of these.
		p, _ := a.Prefix(64)
		ip = p.String()
	}
	c := &s.crashes
	c.mu.Lock()
	defer c.mu.Unlock()
	if day := s.now().UTC().Format(time.DateOnly); day != c.day {
		c.day, c.count = day, map[string]int{}
	}
	c.count[ip]++
	return c.count[ip] <= crashDaily
}

func (s *service) reportCrash(w http.ResponseWriter, r *http.Request) error {
	if !s.allowAt("crash:"+remote(r), 5) || !s.allowCrash(remote(r)) {
		return fail(http.StatusTooManyRequests, "rate_limit", "Too many reports were sent from here. Please try again later.")
	}
	var c crashReport
	d := json.NewDecoder(http.MaxBytesReader(w, r.Body, crashBytes))
	if d.Decode(&c) != nil || d.Decode(&struct{}{}) != io.EOF || !c.valid() {
		return bad()
	}
	text, e := json.Marshal(c)
	if e != nil {
		return e
	}
	cause, place := c.signature()
	e = s.transact(r.Context(), func(tx *sql.Tx) error {
		// Transactions take the SQLite write lock up front. A retry after a
		// lost response succeeds without adding another report.
		if c.SubmissionID != "" {
			var id int64
			err := tx.QueryRow("SELECT crash_id FROM crash_submissions WHERE submission_id=?", c.SubmissionID).Scan(&id)
			if err != sql.ErrNoRows {
				return err
			}
		}
		res, e := tx.Exec("INSERT INTO crashes(received_at,cause,place,report) VALUES(?,?,?,?)", s.now().Unix(), cause, place, text)
		if e != nil {
			return e
		}
		if c.SubmissionID != "" {
			id, err := res.LastInsertId()
			if err != nil {
				return err
			}
			if _, err := tx.Exec("INSERT INTO crash_submissions(submission_id,crash_id) VALUES(?,?)", c.SubmissionID, id); err != nil {
				return err
			}
		}
		_, e = tx.Exec("DELETE FROM crashes WHERE id<=(SELECT MAX(id) FROM crashes)-?", crashRows)
		return e
	})
	if e == nil {
		respond(w, http.StatusCreated, map[string]bool{"ok": true})
	}
	return e
}

// ---- the private page (/admin/crashes) -------------------------------------

type crashGroup struct {
	Cause, Place  string
	Count         int
	Builds, Cards []string
	Last          string
	Reports       []crashEntry
}
type crashEntry struct {
	When string
	crashReport
}

// Channel names as players see them.
var crashChannels = map[string]string{"main": "Main", "beta": "DEV", "vtest": "Voyager Test"}

// eastern is the time zone of the person who reads the page.
var eastern = func() *time.Location {
	if zone, e := time.LoadLocation("America/New_York"); e == nil {
		return zone
	}
	return time.UTC
}()

// crashGroups is every stored crash, the most reported first, and how many
// there are when only the first groupsMax are returned.
func (s *service) crashGroups() ([]*crashGroup, int, error) {
	rows, e := s.db.Query("SELECT received_at,cause,place,report FROM crashes ORDER BY id DESC")
	if e != nil {
		return nil, 0, e
	}
	defer rows.Close()
	groups, found := []*crashGroup{}, map[[2]string]*crashGroup{}
	for rows.Next() {
		var at int64
		var cause, place, text string
		if e = rows.Scan(&at, &cause, &place, &text); e != nil {
			return nil, 0, e
		}
		var c crashReport
		if json.Unmarshal([]byte(text), &c) != nil {
			continue
		}
		when := time.Unix(at, 0).In(eastern).Format("Jan 2, 3:04 PM MST")
		g := found[[2]string{cause, place}]
		if g == nil {
			g = &crashGroup{Cause: cause, Place: place, Last: when}
			found[[2]string{cause, place}] = g
			groups = append(groups, g)
		}
		g.Count++
		g.Builds = addShort(g.Builds, crashChannels[c.Channel]+" "+c.Build)
		g.Cards = addShort(g.Cards, c.Graphics)
		if len(g.Reports) < crashShown {
			g.Reports = append(g.Reports, crashEntry{when, c})
		}
	}
	slices.SortStableFunc(groups, func(a, b *crashGroup) int { return b.Count - a.Count })
	return groups[:min(len(groups), groupsMax)], len(groups), rows.Err()
}

// addShort lists up to four different values.
func addShort(list []string, s string) []string {
	if slices.Contains(list, s) || len(list) > 4 {
		return list
	}
	if len(list) == 4 {
		s = "and more"
	}
	return append(list, s)
}

//go:embed crashes.html
var crashHTML string
var crashPage = template.Must(template.New("crashes").Parse(crashHTML))

func (s *service) adminCrashes(w http.ResponseWriter, r *http.Request) error {
	if _, e := s.adminIdentity(r); e != nil {
		var p problem
		if errors.As(e, &p) && p.status == http.StatusUnauthorized {
			http.Redirect(w, r, "/auth/discord/start?mode=web", http.StatusFound)
			return nil
		}
		return e
	}
	groups, total, e := s.crashGroups()
	if e != nil {
		return e
	}
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.Header().Set("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'")
	return crashPage.Execute(w, map[string]any{"Groups": groups, "Total": total, "Days": crashDays, "Shown": crashShown})
}
