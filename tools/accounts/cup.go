package main

// Tournament signups (The Delta Cup) served by the account service at /cup/,
// so signups need no separate server. Captains register a team (name, tri
// code, colour, 5 to 7 players with IGN and Discord username) and get a
// private edit token instead of an account. The first Cap active teams by
// signup order hold berths; the rest are the waitlist, which moves up when a
// team withdraws or is removed. Signups and roster edits close at the
// deadline (roster lock); check-in runs for CheckinMinutes before the first
// match. Admins (ACCOUNTS_ADMIN_DISCORD_IDS, signed in with Discord) see
// every team at /admin/cup, open or close signups, remove teams, mark
// check-ins and finalize the field. Every signup, edit, withdrawal, waitlist
// promotion and check-in is posted to a private Discord channel through the
// sealed signup webhook. Event dates live in cup.json (data, not code).

import (
	"bytes"
	"context"
	"crypto/rand"
	"crypto/sha256"
	"database/sql"
	_ "embed"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"math/big"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"sync"
	"time"
)

//go:embed cup.json
var cupJSON []byte

//go:embed cup_admin.html
var cupAdminHTML []byte

const cupSchema = `
CREATE TABLE IF NOT EXISTS cup_teams(seq INTEGER PRIMARY KEY AUTOINCREMENT,id TEXT UNIQUE NOT NULL,name TEXT NOT NULL,name_key TEXT NOT NULL,tricode TEXT NOT NULL,token_hash TEXT NOT NULL,status TEXT NOT NULL DEFAULT 'active',created_at INTEGER NOT NULL,updated_at INTEGER NOT NULL,checked_in_at INTEGER,final_slot INTEGER,draw INTEGER,color TEXT NOT NULL DEFAULT '',logo TEXT,logo_version INTEGER NOT NULL DEFAULT 0);
CREATE UNIQUE INDEX IF NOT EXISTS cup_teams_name ON cup_teams(name_key) WHERE status='active';
CREATE UNIQUE INDEX IF NOT EXISTS cup_teams_tricode ON cup_teams(tricode) WHERE status='active';
CREATE TABLE IF NOT EXISTS cup_players(team_id TEXT NOT NULL,slot INTEGER NOT NULL,ign TEXT NOT NULL,ign_key TEXT NOT NULL,discord TEXT NOT NULL,PRIMARY KEY(team_id,slot));
CREATE TABLE IF NOT EXISTS cup_log(id INTEGER PRIMARY KEY AUTOINCREMENT,at INTEGER NOT NULL,team_id TEXT,action TEXT NOT NULL,detail TEXT NOT NULL DEFAULT '');
CREATE TABLE IF NOT EXISTS cup_meta(key TEXT PRIMARY KEY,value TEXT NOT NULL);
`

const (
	rosterMin, rosterMax = 5, 7
	logoMin, logoMax     = 256, 2048
	logoBytes            = 1 << 20
)

var (
	teamNameChars = regexp.MustCompile(`^[A-Za-z0-9 \-_.'&]+$`)
	ignChars      = regexp.MustCompile(`^[A-Za-z0-9 \-_.]+$`)
	tricodeRE     = regexp.MustCompile(`^[A-Z0-9]{2,4}$`)
	discordRE     = regexp.MustCompile(`^[a-z0-9_.]{2,32}$`)
	colorRE       = regexp.MustCompile(`^#[0-9A-F]{6}$`)
	teamPath      = regexp.MustCompile(`^/cup/v1/teams/(T[0-9a-f]{8})(/checkin|/logo)?$`)
	reserved      = map[string]bool{"blue": true, "red": true, "green": true, "neutral": true, "admin": true}
	noticeLabels  = map[string]string{"registered": "New signup", "edited": "Roster edited", "withdrawn": "Withdrew", "removed": "Removed by an admin", "promoted": "Moved off the waitlist", "checked_in": "Checked in"}
)

type cupConfig struct {
	Name                         string   `json:"name"`
	Slug                         string   `json:"slug"`
	Cap                          int      `json:"cap"`
	Open                         bool     `json:"open"`
	OpenAt                       string   `json:"open_at"`
	Deadline                     string   `json:"deadline"`
	FirstMatch                   string   `json:"first_match"`
	CheckinMinutes               int      `json:"checkin_minutes"`
	Origins                      []string `json:"origins"`
	Blocklist                    []string `json:"blocklist"`
	openAt, deadline, firstMatch int64
}

type cup struct {
	cfg cupConfig
	mu  sync.Mutex
}

func loadCup(raw []byte) (*cup, error) {
	var c cupConfig
	if e := json.Unmarshal(raw, &c); e != nil {
		return nil, e
	}
	for _, t := range []struct {
		in  string
		out *int64
	}{{c.OpenAt, &c.openAt}, {c.Deadline, &c.deadline}, {c.FirstMatch, &c.firstMatch}} {
		if t.in == "" {
			continue
		}
		v, e := time.Parse(time.RFC3339, t.in)
		if e != nil {
			return nil, fmt.Errorf("cup.json: %w", e)
		}
		*t.out = v.Unix()
	}
	if c.Cap <= 0 {
		c.Cap = 12
	}
	return &cup{cfg: c}, nil
}

// cupError is the signup page's error shape: a player-readable message and the form field it belongs to.
type cupError struct {
	status     int
	msg, field string
}

func (e cupError) Error() string { return e.msg }
func refuse(status int, msg string, field ...string) error {
	f := ""
	if len(field) > 0 {
		f = field[0]
	}
	return cupError{status, msg, f}
}

type cupPlayer struct {
	IGN     string `json:"ign"`
	Discord string `json:"discord"`
}
type cupTeam struct {
	seq                       int64
	ID, Name, Tricode, Status string
	Color                     string
	tokenHash                 string
	created                   int64
	checkedIn, finalSlot      sql.NullInt64
	draw                      sql.NullInt64
	logo                      sql.NullString
	logoVersion               int64
}

const teamCols = "seq,id,name,tricode,status,color,token_hash,created_at,checked_in_at,final_slot,draw,logo,logo_version"

func scanTeam(sc interface{ Scan(...any) error }) (cupTeam, error) {
	var t cupTeam
	e := sc.Scan(&t.seq, &t.ID, &t.Name, &t.Tricode, &t.Status, &t.Color, &t.tokenHash, &t.created, &t.checkedIn, &t.finalSlot, &t.draw, &t.logo, &t.logoVersion)
	return t, e
}

func isoTime(v int64) any {
	if v == 0 {
		return nil
	}
	return time.Unix(v, 0).UTC().Format(time.RFC3339)
}
func isoNull(v sql.NullInt64) any {
	if !v.Valid {
		return nil
	}
	return isoTime(v.Int64)
}
func hashToken(t string) string {
	h := sha256.Sum256([]byte(t))
	return hex.EncodeToString(h[:])
}
func newToken(n int) string {
	b := make([]byte, n)
	_, _ = rand.Read(b)
	return base64.RawURLEncoding.EncodeToString(b)
}

// ---- state --------------------------------------------------------------

func (s *service) meta(q interface {
	QueryRow(string, ...any) *sql.Row
}, key string) (string, bool) {
	var v string
	if q.QueryRow("SELECT value FROM cup_meta WHERE key=?", key).Scan(&v) != nil {
		return "", false
	}
	return v, true
}
func (s *service) cupFinal() bool { _, ok := s.meta(s.db, "final"); return ok }
func (s *service) cupOpen() bool {
	if v, ok := s.meta(s.db, "enabled"); ok {
		return v == "1"
	}
	return s.cup.cfg.Open
}
func (s *service) checkinOpens() int64 {
	if s.cup.cfg.firstMatch == 0 {
		return 0
	}
	return s.cup.cfg.firstMatch - int64(s.cup.cfg.CheckinMinutes)*60
}
func (s *service) phase() string {
	now := s.now().Unix()
	c := s.cup.cfg
	switch {
	case s.cupFinal():
		return "final"
	case !s.cupOpen():
		return "not_open"
	case c.openAt != 0 && now < c.openAt:
		return "upcoming"
	case c.deadline == 0 || now < c.deadline:
		return "open"
	case s.checkinOpens() == 0 || now < s.checkinOpens():
		return "locked"
	case now < c.firstMatch:
		return "checkin"
	}
	return "started"
}
func (s *service) requirePhase(allowed ...string) error {
	p := s.phase()
	for _, a := range allowed {
		if p == a {
			return nil
		}
	}
	msg := map[string]string{"not_open": "Signups Are Not Open Yet", "upcoming": "Signups Are Not Open Yet", "locked": "Rosters Are Locked", "checkin": "Rosters Are Locked", "started": "The Event Has Started", "final": "The Field Is Final", "open": "Check-In Is Not Open"}[p]
	return refuse(409, msg)
}

func (s *service) activeIDs(q interface {
	Query(string, ...any) (*sql.Rows, error)
}) ([]string, error) {
	rows, e := q.Query("SELECT id FROM cup_teams WHERE status='active' ORDER BY seq")
	if e != nil {
		return nil, e
	}
	defer rows.Close()
	var out []string
	for rows.Next() {
		var id string
		if e = rows.Scan(&id); e != nil {
			return nil, e
		}
		out = append(out, id)
	}
	return out, rows.Err()
}
func (s *service) place(ids []string, id string) (any, any) {
	for i, v := range ids {
		if v == id {
			if i < s.cup.cfg.Cap {
				return "berth", i + 1
			}
			return "waitlist", i - s.cup.cfg.Cap + 1
		}
	}
	return nil, nil
}
func (s *service) roster(id string) []cupPlayer {
	out := []cupPlayer{}
	rows, e := s.db.Query("SELECT ign,discord FROM cup_players WHERE team_id=? ORDER BY slot", id)
	if e != nil {
		return out
	}
	defer rows.Close()
	for rows.Next() {
		var p cupPlayer
		if rows.Scan(&p.IGN, &p.Discord) == nil {
			out = append(out, p)
		}
	}
	return out
}
func (s *service) team(id string, activeOnly bool) (cupTeam, error) {
	t, e := scanTeam(s.db.QueryRow("SELECT "+teamCols+" FROM cup_teams WHERE id=?", id))
	if errors.Is(e, sql.ErrNoRows) || (e == nil && activeOnly && t.Status != "active") {
		return t, refuse(404, "Team Not Found")
	}
	return t, e
}
func logoPath(t cupTeam) any {
	if !t.logo.Valid || t.logo.String == "" {
		return nil
	}
	return fmt.Sprintf("/v1/teams/%s/logo?v=%d", t.ID, t.logoVersion)
}
func (s *service) describe(t cupTeam, ids []string, private bool) map[string]any {
	status, pos := s.place(ids, t.ID)
	if status == nil && t.Status != "active" {
		status = t.Status
	}
	r := s.roster(t.ID)
	names := make([]string, len(r))
	for i, p := range r {
		names[i] = p.IGN
	}
	out := map[string]any{"id": t.ID, "name": t.Name, "tricode": t.Tricode, "status": status, "position": pos, "size": len(r), "checked_in": t.checkedIn.Valid, "players": names, "color": t.Color, "logo": logoPath(t)}
	if private {
		out["players"] = r
		out["registered_at"] = isoTime(t.created)
		out["checked_in_at"] = isoNull(t.checkedIn)
	}
	return out
}
func (s *service) describeID(id string, private bool) (map[string]any, error) {
	t, e := s.team(id, false)
	if e != nil {
		return nil, e
	}
	ids, e := s.activeIDs(s.db)
	if e != nil {
		return nil, e
	}
	return s.describe(t, ids, private), nil
}
func (s *service) cupLog(tx *sql.Tx, team any, action, detail string) error {
	_, e := tx.Exec("INSERT INTO cup_log(at,team_id,action,detail) VALUES(?,?,?,?)", s.now().Unix(), team, action, detail)
	return e
}

// logPromotions records teams that moved from the waitlist into a berth.
func (s *service) logPromotions(tx *sql.Tx, before []string) error {
	after, e := s.activeIDs(tx)
	if e != nil {
		return e
	}
	had := map[string]bool{}
	for i, id := range before {
		if i < s.cup.cfg.Cap {
			had[id] = true
		}
	}
	for i, id := range after {
		if i < s.cup.cfg.Cap && !had[id] {
			if e = s.cupLog(tx, id, "promoted", "moved off the waitlist into a berth"); e != nil {
				return e
			}
		}
	}
	return nil
}

// ---- validation ---------------------------------------------------------

type teamInput struct {
	Name    string      `json:"name"`
	Tricode string      `json:"tricode"`
	Color   string      `json:"color"`
	Players []cupPlayer `json:"players"`
}

var squash = regexp.MustCompile(`[^a-z0-9]`)

func (s *service) blocked(text, field string) error {
	sq := squash.ReplaceAllString(strings.ToLower(text), "")
	for _, w := range s.cup.cfg.Blocklist {
		if w = strings.ToLower(strings.TrimSpace(w)); w != "" && strings.Contains(sq, w) {
			return refuse(400, "That Name Isn't Allowed", field)
		}
	}
	return nil
}
func squashSpace(s string) string { return strings.Join(strings.Fields(s), " ") }

func (s *service) cleanTeam(in teamInput, exclude string) (teamInput, error) {
	out := teamInput{Name: squashSpace(in.Name), Tricode: strings.ToUpper(strings.TrimSpace(in.Tricode)), Color: strings.ToUpper(strings.TrimSpace(in.Color))}
	if n := len(out.Name); n < 3 || n > 20 {
		return out, refuse(400, "Team Names Need 3 To 20 Characters", "name")
	}
	if !teamNameChars.MatchString(out.Name) || !alnum.MatchString(out.Name) {
		return out, refuse(400, "Team Names Use Letters, Digits, Spaces And - _ . ' & Only", "name")
	}
	if reserved[strings.ToLower(out.Name)] {
		return out, refuse(400, "That Name Is Reserved By The Game", "name")
	}
	if e := s.blocked(out.Name, "name"); e != nil {
		return out, e
	}
	if !tricodeRE.MatchString(out.Tricode) {
		return out, refuse(400, "Tri Codes Are 3 (Or 2 To 4) Letters Or Digits, Like TSM, 100T Or C9", "tricode")
	}
	if e := s.blocked(out.Tricode, "tricode"); e != nil {
		return out, e
	}
	if !strings.HasPrefix(out.Color, "#") {
		out.Color = "#" + out.Color
	}
	if !colorRE.MatchString(out.Color) {
		return out, refuse(400, "Team Color Must Be A Hex Code Like #4FC3F7", "color")
	}
	if len(in.Players) < rosterMin || len(in.Players) > rosterMax {
		return out, refuse(400, fmt.Sprintf("Rosters Need %d To %d Players", rosterMin, rosterMax), "players")
	}
	igns, discords := map[string]bool{}, map[string]bool{}
	for i, p := range in.Players {
		ign := squashSpace(p.IGN)
		f := fmt.Sprintf("players.%d", i)
		if len(ign) < 3 || len(ign) > 16 || !ignChars.MatchString(ign) || !alnum.MatchString(ign) {
			return out, refuse(400, "IGNs Need 3 To 16 Letters, Digits, Spaces Or - _ .", f+".ign")
		}
		if e := s.blocked(ign, f+".ign"); e != nil {
			return out, e
		}
		d := strings.TrimLeft(strings.ToLower(strings.TrimSpace(p.Discord)), "@")
		if !discordRE.MatchString(d) || strings.Contains(d, "..") {
			return out, refuse(400, "Discord Usernames Are 2 To 32 Of a-z 0-9 _ .", f+".discord")
		}
		if igns[strings.ToLower(ign)] {
			return out, refuse(400, "That Player Is Listed Twice", f+".ign")
		}
		if discords[d] {
			return out, refuse(400, "That Discord Account Is Listed Twice", f+".discord")
		}
		igns[strings.ToLower(ign)], discords[d] = true, true
		out.Players = append(out.Players, cupPlayer{ign, d})
	}
	exists := func(q string, args ...any) bool {
		var one int
		return s.db.QueryRow(q, append(args, exclude)...).Scan(&one) == nil
	}
	if exists("SELECT 1 FROM cup_teams WHERE status='active' AND name_key=? AND id!=?", strings.ToLower(out.Name)) {
		return out, refuse(409, "Another Team Already Has That Name", "name")
	}
	if exists("SELECT 1 FROM cup_teams WHERE status='active' AND tricode=? AND id!=?", out.Tricode) {
		return out, refuse(409, "That Tri Code Is Taken", "tricode")
	}
	others := "SELECT id FROM cup_teams WHERE status='active' AND id!=?"
	for i, p := range out.Players {
		f := fmt.Sprintf("players.%d", i)
		if exists("SELECT 1 FROM cup_players WHERE ign_key=? AND team_id IN ("+others+")", strings.ToLower(p.IGN)) {
			return out, refuse(409, p.IGN+" Is Already On Another Team", f+".ign")
		}
		if exists("SELECT 1 FROM cup_players WHERE discord=? AND team_id IN ("+others+")", p.Discord) {
			return out, refuse(409, "@"+p.Discord+" Is Already On Another Team", f+".discord")
		}
	}
	return out, nil
}
func writeRoster(tx *sql.Tx, id string, players []cupPlayer) error {
	if _, e := tx.Exec("DELETE FROM cup_players WHERE team_id=?", id); e != nil {
		return e
	}
	for i, p := range players {
		if _, e := tx.Exec("INSERT INTO cup_players VALUES(?,?,?,?,?)", id, i, p.IGN, strings.ToLower(p.IGN), p.Discord); e != nil {
			return e
		}
	}
	return nil
}

// ---- actions ------------------------------------------------------------

func (s *service) overview() map[string]any {
	ids, _ := s.activeIDs(s.db)
	c := s.cup.cfg
	return map[string]any{"event": c.Name, "phase": s.phase(), "cap": c.Cap, "berths_taken": min(len(ids), c.Cap), "waitlist": max(0, len(ids)-c.Cap), "open_at": isoTime(c.openAt), "deadline": isoTime(c.deadline), "checkin_opens": isoTime(s.checkinOpens()), "first_match": isoTime(c.firstMatch), "roster_min": rosterMin, "roster_max": rosterMax}
}
func (s *service) teams(where string, private bool) ([]map[string]any, error) {
	rows, e := s.db.Query("SELECT " + teamCols + " FROM cup_teams " + where)
	if e != nil {
		return nil, e
	}
	var list []cupTeam
	for rows.Next() {
		t, e := scanTeam(rows)
		if e != nil {
			rows.Close()
			return nil, e
		}
		list = append(list, t)
	}
	rows.Close()
	ids, e := s.activeIDs(s.db)
	if e != nil {
		return nil, e
	}
	out := []map[string]any{}
	for _, t := range list {
		d := s.describe(t, ids, private)
		if private {
			d["final_slot"] = nullInt(t.finalSlot)
		}
		out = append(out, d)
	}
	return out, nil
}
func nullInt(v sql.NullInt64) any {
	if v.Valid {
		return v.Int64
	}
	return nil
}
func (s *service) listing() (any, error) {
	where := "WHERE status='active' ORDER BY seq"
	if s.cupFinal() {
		where = "WHERE final_slot IS NOT NULL ORDER BY final_slot"
	}
	t, e := s.teams(where, false)
	return map[string]any{"teams": t}, e
}
func (s *service) register(in teamInput) (map[string]any, error) {
	if e := s.requirePhase("open"); e != nil {
		return nil, e
	}
	in, e := s.cleanTeam(in, "")
	if e != nil {
		return nil, e
	}
	token, now := newToken(24), s.now().Unix()
	var id string
	e = s.transact(context.Background(), func(tx *sql.Tx) error {
		for {
			b := make([]byte, 4)
			_, _ = rand.Read(b)
			id = "T" + hex.EncodeToString(b)
			var one int
			if tx.QueryRow("SELECT 1 FROM cup_teams WHERE id=?", id).Scan(&one) != nil {
				break
			}
		}
		if _, e := tx.Exec("INSERT INTO cup_teams(id,name,name_key,tricode,color,token_hash,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?)", id, in.Name, strings.ToLower(in.Name), in.Tricode, in.Color, hashToken(token), now, now); e != nil {
			return e
		}
		if e := writeRoster(tx, id, in.Players); e != nil {
			return e
		}
		return s.cupLog(tx, id, "registered", in.Name)
	})
	if e != nil {
		return nil, e
	}
	d, e := s.describeID(id, true)
	if d != nil {
		d["token"] = token
	}
	return d, e
}
func (s *service) authorize(id, token string) (cupTeam, error) {
	t, e := s.team(id, true)
	if e != nil {
		return t, e
	}
	if token == "" || hashToken(token) != t.tokenHash {
		return t, refuse(403, "That Edit Link Isn't Valid")
	}
	return t, nil
}
func (s *service) updateTeam(id string, in teamInput, token string) (map[string]any, error) {
	if _, e := s.authorize(id, token); e != nil {
		return nil, e
	}
	if e := s.requirePhase("open"); e != nil {
		return nil, e
	}
	in, e := s.cleanTeam(in, id)
	if e != nil {
		return nil, e
	}
	e = s.transact(context.Background(), func(tx *sql.Tx) error {
		if _, e := tx.Exec("UPDATE cup_teams SET name=?,name_key=?,tricode=?,color=?,updated_at=? WHERE id=?", in.Name, strings.ToLower(in.Name), in.Tricode, in.Color, s.now().Unix(), id); e != nil {
			return e
		}
		if e := writeRoster(tx, id, in.Players); e != nil {
			return e
		}
		return s.cupLog(tx, id, "edited", in.Name)
	})
	if e != nil {
		return nil, e
	}
	return s.describeID(id, true)
}
func (s *service) withdraw(id, token string, admin bool) error {
	if admin {
		if _, e := s.team(id, true); e != nil {
			return e
		}
	} else if _, e := s.authorize(id, token); e != nil {
		return e
	}
	if s.cupFinal() {
		return refuse(409, "The Field Is Final")
	}
	status := "withdrawn"
	if admin {
		status = "removed"
	}
	return s.transact(context.Background(), func(tx *sql.Tx) error {
		before, e := s.activeIDs(tx)
		if e != nil {
			return e
		}
		if _, e = tx.Exec("UPDATE cup_teams SET status=?,updated_at=? WHERE id=?", status, s.now().Unix(), id); e != nil {
			return e
		}
		if e = s.cupLog(tx, id, status, ""); e != nil {
			return e
		}
		return s.logPromotions(tx, before)
	})
}
func (s *service) checkin(id, token string, admin bool, value bool) (map[string]any, error) {
	if admin {
		if _, e := s.team(id, true); e != nil {
			return nil, e
		}
		if s.cupFinal() {
			return nil, refuse(409, "The Field Is Final")
		}
	} else {
		if _, e := s.authorize(id, token); e != nil {
			return nil, e
		}
		if e := s.requirePhase("checkin"); e != nil {
			return nil, e
		}
	}
	e := s.transact(context.Background(), func(tx *sql.Tx) error {
		var e error
		if value {
			_, e = tx.Exec("UPDATE cup_teams SET checked_in_at=COALESCE(checked_in_at,?) WHERE id=?", s.now().Unix(), id)
		} else {
			_, e = tx.Exec("UPDATE cup_teams SET checked_in_at=NULL WHERE id=?", id)
		}
		if e == nil && value {
			e = s.cupLog(tx, id, "checked_in", "")
		}
		return e
	})
	if e != nil {
		return nil, e
	}
	return s.describeID(id, true)
}
func (s *service) setOpen(open bool) error {
	v, action := "0", "signups_closed"
	if open {
		v, action = "1", "signups_opened"
	}
	return s.transact(context.Background(), func(tx *sql.Tx) error {
		if _, e := tx.Exec("INSERT OR REPLACE INTO cup_meta VALUES('enabled',?)", v); e != nil {
			return e
		}
		return s.cupLog(tx, nil, action, "")
	})
}

// finalize fixes the field: checked-in teams in signup order fill the berths,
// so a berth whose team didn't check in goes to the next checked-in waitlist team.
func (s *service) finalize() (any, error) {
	if s.cupFinal() {
		return nil, refuse(409, "The Field Is Already Final")
	}
	if p := s.phase(); p == "not_open" || p == "upcoming" || p == "open" {
		return nil, refuse(409, "Signups Are Still Open")
	}
	e := s.transact(context.Background(), func(tx *sql.Tx) error {
		rows, e := tx.Query("SELECT id FROM cup_teams WHERE status='active' AND checked_in_at IS NOT NULL ORDER BY seq LIMIT ?", s.cup.cfg.Cap)
		if e != nil {
			return e
		}
		var field []string
		for rows.Next() {
			var id string
			if e = rows.Scan(&id); e != nil {
				rows.Close()
				return e
			}
			field = append(field, id)
		}
		rows.Close()
		if e = rows.Err(); e != nil {
			return e
		}
		if len(field) == 0 {
			return refuse(409, "No Teams Have Checked In")
		}
		draw := make([]int, len(field))
		for i := range draw {
			draw[i] = i + 1
		}
		for i := len(draw) - 1; i > 0; i-- { // the Stage 1 draw is random (Ryan, 7 Dec)
			j, _ := rand.Int(rand.Reader, big.NewInt(int64(i+1)))
			draw[i], draw[j.Int64()] = draw[j.Int64()], draw[i]
		}
		for i, id := range field {
			if _, e = tx.Exec("UPDATE cup_teams SET final_slot=?,draw=? WHERE id=?", i+1, draw[i], id); e != nil {
				return e
			}
		}
		if _, e = tx.Exec("INSERT INTO cup_meta VALUES('final',?)", fmt.Sprint(s.now().Unix())); e != nil {
			return e
		}
		return s.cupLog(tx, nil, "finalized", fmt.Sprintf("%d teams", len(field)))
	})
	if e != nil {
		return nil, e
	}
	return s.export()
}

// export is teams.json for the bracket service: the final field once fixed, else the current berths.
func (s *service) export() (any, error) {
	q := fmt.Sprintf("SELECT %s FROM cup_teams WHERE status='active' ORDER BY seq LIMIT %d", teamCols, s.cup.cfg.Cap)
	final := s.cupFinal()
	if final {
		q = "SELECT " + teamCols + " FROM cup_teams WHERE final_slot IS NOT NULL ORDER BY draw"
	}
	rows, e := s.db.Query(q)
	if e != nil {
		return nil, e
	}
	var list []cupTeam
	for rows.Next() {
		t, e := scanTeam(rows)
		if e != nil {
			rows.Close()
			return nil, e
		}
		list = append(list, t)
	}
	rows.Close()
	teams := []map[string]any{}
	for i, t := range list {
		r := s.roster(t.ID)
		var captain any
		if len(r) > 0 {
			captain = r[0].IGN
		}
		cut := min(len(r), rosterMin)
		teams = append(teams, map[string]any{"id": t.ID, "name": t.Name, "tricode": t.Tricode, "color": t.Color, "logo": logoPath(t), "signup_order": i + 1, "stage1_draw": nullInt(t.draw), "captain": captain, "players": r[:cut], "subs": r[cut:], "checked_in": t.checkedIn.Valid})
	}
	return map[string]any{"event": s.cup.cfg.Slug, "name": s.cup.cfg.Name, "final": final, "generated_at": isoTime(s.now().Unix()), "teams": teams}, nil
}

// ---- logos --------------------------------------------------------------

func imageSize(b []byte) (string, int, int, bool) {
	if len(b) >= 24 && bytes.Equal(b[:8], []byte("\x89PNG\r\n\x1a\n")) && string(b[12:16]) == "IHDR" {
		return "png", int(be32(b[16:20])), int(be32(b[20:24])), true
	}
	if len(b) >= 2 && b[0] == 0xFF && b[1] == 0xD8 {
		i := 2
		for i+9 < len(b) {
			if b[i] != 0xFF {
				return "", 0, 0, false
			}
			m := b[i+1]
			if m == 0xD8 || m == 0x01 || (m >= 0xD0 && m <= 0xD7) {
				i += 2
				continue
			}
			l := int(b[i+2])<<8 | int(b[i+3])
			if m >= 0xC0 && m <= 0xCF && m != 0xC4 && m != 0xC8 && m != 0xCC {
				return "jpg", int(b[i+7])<<8 | int(b[i+8]), int(b[i+5])<<8 | int(b[i+6]), true
			}
			i += 2 + l
		}
	}
	return "", 0, 0, false
}
func be32(b []byte) uint32 {
	return uint32(b[0])<<24 | uint32(b[1])<<16 | uint32(b[2])<<8 | uint32(b[3])
}

func (s *service) logoDir() string { return filepath.Join(s.cfg.dir, "cup-logos") }
func (s *service) setLogo(id, token string, data []byte) (map[string]any, error) {
	if _, e := s.authorize(id, token); e != nil {
		return nil, e
	}
	if e := s.requirePhase("open"); e != nil {
		return nil, e
	}
	kind, w, h, ok := imageSize(data)
	if !ok {
		return nil, refuse(400, "Logos Must Be PNG Or JPG", "logo")
	}
	if w != h {
		return nil, refuse(400, fmt.Sprintf("Logos Must Be Square (This One Is %dx%d)", w, h), "logo")
	}
	if w < logoMin || w > logoMax {
		return nil, refuse(400, fmt.Sprintf("Logos Must Be %dx%d To %dx%d", logoMin, logoMin, logoMax, logoMax), "logo")
	}
	dir := s.logoDir()
	if e := os.MkdirAll(dir, 0700); e != nil {
		return nil, e
	}
	tmp := filepath.Join(dir, id+".tmp")
	if e := os.WriteFile(tmp, data, 0600); e != nil {
		return nil, e
	}
	if e := os.Rename(tmp, filepath.Join(dir, id+"."+kind)); e != nil {
		return nil, e
	}
	for _, other := range []string{"png", "jpg"} {
		if other != kind {
			os.Remove(filepath.Join(dir, id+"."+other))
		}
	}
	e := s.transact(context.Background(), func(tx *sql.Tx) error {
		if _, e := tx.Exec("UPDATE cup_teams SET logo=?,logo_version=logo_version+1,updated_at=? WHERE id=?", kind, s.now().Unix(), id); e != nil {
			return e
		}
		return s.cupLog(tx, id, "logo", fmt.Sprintf("%dx%d %s", w, h, kind))
	})
	if e != nil {
		return nil, e
	}
	return s.describeID(id, true)
}
func (s *service) readLogo(w http.ResponseWriter, id string) ([]byte, error) {
	t, e := s.team(id, false)
	if e != nil || !t.logo.Valid || t.logo.String == "" {
		return nil, refuse(404, "No Logo")
	}
	b, e := os.ReadFile(filepath.Join(s.logoDir(), id+"."+t.logo.String))
	if e != nil {
		return nil, refuse(404, "No Logo")
	}
	ct := "image/png"
	if t.logo.String == "jpg" {
		ct = "image/jpeg"
	}
	w.Header().Set("Content-Type", ct)
	w.Header().Set("Cache-Control", "public, max-age=300")
	w.Header().Set("Cross-Origin-Resource-Policy", "cross-origin")
	return b, nil
}

// ---- HTTP: the public signup API (relaymoba.com/tournament) --------------

func (s *service) cupCORS(w http.ResponseWriter, r *http.Request) {
	o := r.Header.Get("Origin")
	for _, a := range s.cup.cfg.Origins {
		if o != "" && o == a {
			w.Header().Set("Access-Control-Allow-Origin", o)
			w.Header().Set("Vary", "Origin")
		}
	}
}
func cupBody(w http.ResponseWriter, r *http.Request) (teamInput, error) {
	var in teamInput
	if !strings.HasPrefix(r.Header.Get("Content-Type"), "application/json") {
		return in, refuse(415, "JSON Required")
	}
	d := json.NewDecoder(http.MaxBytesReader(w, r.Body, 8192))
	if d.Decode(&in) != nil {
		return in, refuse(400, "Invalid JSON Request")
	}
	return in, nil
}

func (s *service) cupHandler(w http.ResponseWriter, r *http.Request) {
	s.cupCORS(w, r)
	if r.Method == http.MethodOptions {
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type, Authorization")
		w.Header().Set("Access-Control-Max-Age", "600")
		w.WriteHeader(204)
		return
	}
	if r.Method != http.MethodGet && !s.allow("cup:"+remote(r), true) {
		respond(w, 429, map[string]string{"error": "Too Many Requests, Try Again Soon"})
		return
	}
	result, e := s.cupRoute(w, r)
	if e != nil {
		var ce cupError
		if !errors.As(e, &ce) {
			ce = cupError{500, "The Signup Service Hit An Error, Try Again", ""}
			if strings.Contains(e.Error(), "UNIQUE") {
				ce = cupError{409, "That Name Or Tri Code Was Just Taken", ""}
			} else {
				log.Print("cup request failed internally")
			}
		}
		v := map[string]any{"error": ce.msg}
		if ce.field != "" {
			v["field"] = ce.field
		}
		respond(w, ce.status, v)
		return
	}
	if logo, ok := result.([]byte); ok {
		_, _ = w.Write(logo)
	} else if result != nil {
		respond(w, 200, result)
	}
}
func (s *service) cupRoute(w http.ResponseWriter, r *http.Request) (any, error) {
	path, m := r.URL.Path, r.Method
	match := teamPath.FindStringSubmatch(path)
	var id, sub string
	if match != nil {
		id, sub = match[1], match[2]
	}
	// Bound network reads before serializing access to signup data.
	var in teamInput
	var data []byte
	var e error
	teamBody := m == "POST" && path == "/cup/v1/teams" || m == "PUT" && id != "" && sub == ""
	logoBody := m == "PUT" && sub == "/logo"
	if teamBody { // a logo may need the server's full read time on a slow line
		_ = http.NewResponseController(w).SetReadDeadline(time.Now().Add(5 * time.Second))
	}
	if teamBody {
		in, e = cupBody(w, r)
		if e != nil {
			return nil, e
		}
	} else if logoBody {
		ct := r.Header.Get("Content-Type")
		if ct != "image/png" && ct != "image/jpeg" {
			return nil, refuse(415, "Logos Must Be PNG Or JPG", "logo")
		}
		if r.ContentLength <= 0 || r.ContentLength > logoBytes {
			return nil, refuse(413, "Logos Must Be 1 MB Or Smaller", "logo")
		}
		data, e = io.ReadAll(http.MaxBytesReader(w, r.Body, logoBytes))
		if e != nil {
			return nil, refuse(413, "Logos Must Be 1 MB Or Smaller", "logo")
		}
	}
	s.cup.mu.Lock()
	defer s.cup.mu.Unlock()
	switch {
	case m == "GET" && path == "/cup/v1/health":
		return map[string]bool{"ok": true}, nil
	case m == "GET" && path == "/cup/v1/event":
		return s.overview(), nil
	case m == "GET" && path == "/cup/v1/teams":
		return s.listing()
	case m == "POST" && path == "/cup/v1/teams":
		return s.register(in)
	case match == nil:
		return nil, refuse(404, "Unknown Endpoint")
	case sub == "/checkin" && m == "POST":
		return s.checkin(id, bearer(r), false, true)
	case sub == "/logo" && m == "GET":
		return s.readLogo(w, id)
	case logoBody:
		return s.setLogo(id, bearer(r), data)
	case sub != "":
		return nil, refuse(405, "Method Not Allowed")
	case m == "GET":
		if _, e := s.authorize(id, bearer(r)); e != nil {
			return nil, e
		}
		return s.describeID(id, true)
	case m == "PUT":
		return s.updateTeam(id, in, bearer(r))
	case m == "DELETE":
		if e := s.withdraw(id, bearer(r), false); e != nil {
			return nil, e
		}
		return map[string]bool{"ok": true}, nil
	}
	return nil, refuse(405, "Method Not Allowed")
}

// ---- HTTP: the admin signup list (/admin/cup, Discord sign-in) -------------

func (s *service) cupAdminPage(w http.ResponseWriter, r *http.Request) error {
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
	w.Header().Set("Content-Security-Policy", "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; connect-src 'self'; img-src 'self'; form-action 'self'")
	_, e := w.Write(cupAdminHTML)
	return e
}
func (s *service) cupAdminTeams(w http.ResponseWriter, r *http.Request) error {
	if _, e := s.adminIdentity(r); e != nil {
		return e
	}
	s.cup.mu.Lock()
	defer s.cup.mu.Unlock()
	teams, e := s.teams("ORDER BY seq", true)
	if e != nil {
		return e
	}
	respond(w, 200, map[string]any{"overview": s.overview(), "teams": teams})
	return nil
}
func (s *service) cupAdminExport(w http.ResponseWriter, r *http.Request) error {
	if _, e := s.adminIdentity(r); e != nil {
		return e
	}
	s.cup.mu.Lock()
	defer s.cup.mu.Unlock()
	v, e := s.export()
	if e == nil {
		respond(w, 200, v)
	}
	return e
}
func (s *service) cupAdminAction(w http.ResponseWriter, r *http.Request) error {
	if r.Header.Get("Origin") != strings.TrimRight(s.cfg.publicURL, "/") {
		return fail(403, "forbidden", "Open the signup administration page to continue.")
	}
	a, e := s.adminIdentity(r)
	if e != nil {
		return e
	}
	r.Body = http.MaxBytesReader(w, r.Body, 8192)
	if r.ParseForm() != nil {
		return bad()
	}
	id, op := r.PostForm.Get("id"), r.PathValue("action")
	s.cup.mu.Lock()
	var result any
	switch op {
	case "open", "close":
		e = s.setOpen(op == "open")
	case "remove":
		e = s.withdraw(id, "", true)
	case "checkin", "uncheckin":
		_, e = s.checkin(id, "", true, op == "checkin")
	case "finalize":
		result, e = s.finalize()
	default:
		e = bad()
	}
	s.cup.mu.Unlock()
	if e != nil {
		var ce cupError
		if errors.As(e, &ce) {
			return fail(ce.status, "refused", ce.msg)
		}
		return e
	}
	if e = s.audit(a.ID, "cup_"+op, id); e != nil {
		return e
	}
	if result == nil {
		result = map[string]bool{"ok": true}
	}
	respond(w, 200, result)
	return nil
}

// ---- private notifications ----------------------------------------------

// cupNotices sends new log lines to the sealed signup webhook. The last sent
// log id is kept in cup_meta, so a restart or a Discord outage delays
// messages but never drops one. With no webhook configured it does nothing.
func (s *service) cupNotices(post func(webhook, text string) error) {
	webhook := s.webhook()
	if webhook == "" {
		return
	}
	type notice struct {
		id   int64
		text string
	}
	var pending []notice
	s.cup.mu.Lock()
	last, ok := s.meta(s.db, "notified")
	if !ok { // first run: start from now, don't replay history
		_, _ = s.db.Exec("INSERT OR REPLACE INTO cup_meta VALUES('notified',(SELECT COALESCE(MAX(id),0) FROM cup_log))")
		s.cup.mu.Unlock()
		return
	}
	rows, e := s.db.Query("SELECT id,COALESCE(team_id,''),action FROM cup_log WHERE id>? ORDER BY id LIMIT 20", last)
	if e == nil {
		type line struct {
			id           int64
			team, action string
		}
		var lines []line
		for rows.Next() {
			var l line
			if rows.Scan(&l.id, &l.team, &l.action) == nil {
				lines = append(lines, l)
			}
		}
		rows.Close()
		for _, l := range lines {
			n := notice{id: l.id}
			if label, ok := noticeLabels[l.action]; ok && l.team != "" {
				if t, e := s.team(l.team, false); e == nil {
					n.text = s.noticeText(label, t)
				}
			}
			pending = append(pending, n)
		}
	}
	s.cup.mu.Unlock()
	for _, n := range pending { // posted outside the lock so a slow Discord never holds up signups
		if n.text != "" && post(webhook, n.text) != nil {
			log.Print("signup notice failed; retrying on the next pass")
			return
		}
		_, _ = s.db.Exec("INSERT OR REPLACE INTO cup_meta VALUES('notified',?)", fmt.Sprint(n.id))
	}
}
func (s *service) noticeText(label string, t cupTeam) string {
	ids, _ := s.activeIDs(s.db)
	status, pos := s.place(ids, t.ID)
	where := "no longer entered"
	switch status {
	case "berth":
		where = fmt.Sprintf("berth %d of %d", pos, s.cup.cfg.Cap)
	case "waitlist":
		where = fmt.Sprintf("waitlist #%d", pos)
	}
	r := s.roster(t.ID)
	players := make([]string, len(r))
	for i, p := range r {
		players[i] = fmt.Sprintf("%s (%s)", p.IGN, p.Discord)
	}
	captain := "?"
	if len(r) > 0 {
		captain = r[0].Discord
	}
	c := s.cup.cfg
	return fmt.Sprintf("**%s: %s [%s]** (%s)\nCaptain: %s · %d players: %s\n%s: %d/%d berths filled, %d on the waitlist",
		label, t.Name, t.Tricode, where, captain, len(r), strings.Join(players, ", "), c.Name, min(len(ids), c.Cap), c.Cap, max(len(ids)-c.Cap, 0))
}
func (s *service) postWebhook(webhook, text string) error {
	if len(text) > 1900 {
		text = text[:1900]
	}
	b, _ := json.Marshal(map[string]any{"content": text, "allowed_mentions": map[string]any{"parse": []string{}}})
	req, e := http.NewRequest("POST", webhook, bytes.NewReader(b))
	if e != nil {
		return e
	}
	req.Header.Set("Content-Type", "application/json")
	res, e := s.client.Do(req)
	if e != nil {
		return e
	}
	res.Body.Close()
	if res.StatusCode >= 300 {
		return fmt.Errorf("webhook status %d", res.StatusCode)
	}
	return nil
}
func (s *service) webhook() string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.signupWebhook
}
