package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"html/template"
	"net/http"
	"os"
	"path/filepath"
	"strings"
)

type adminRow struct {
	ID, Name, Discord, Override string
	Badges                      string
	Creator, Cosmetics          bool
	Until                       int64
	Reason                      string
}

func (s *service) search(q string) ([]adminRow, error) {
	q = "%" + q + "%"
	rows, e := s.db.Query("SELECT id,display_name,discord_username,COALESCE(banned_until,0),ban_reason,dev_override,(SELECT COALESCE(GROUP_CONCAT(badge||CASE note WHEN '' THEN '' ELSE ': '||note END,', '),'') FROM account_badges WHERE account_id=accounts.id),(?<>'' AND discord_id=?),EXISTS(SELECT 1 FROM all_cosmetics WHERE account_id=accounts.id) FROM accounts WHERE display_name LIKE ? OR discord_username LIKE ? OR id LIKE ? ORDER BY display_name_lower LIMIT 100", s.cfg.creator, s.cfg.creator, q, q, q)
	if e != nil {
		return nil, e
	}
	defer rows.Close()
	out := []adminRow{}
	for rows.Next() {
		var a adminRow
		if e = rows.Scan(&a.ID, &a.Name, &a.Discord, &a.Until, &a.Reason, &a.Override, &a.Badges, &a.Creator, &a.Cosmetics); e != nil {
			return nil, e
		}
		out = append(out, a)
	}
	return out, rows.Err()
}
func (s *service) adminIdentity(r *http.Request) (account, error) {
	c, e := r.Cookie("ra_session")
	if e != nil {
		return account{}, denied()
	}
	a, e := s.identity(s.db, c.Value)
	if e == nil && !s.cfg.admins[a.did] {
		e = fail(403, "forbidden", "Administrator access required.")
	}
	return a, e
}

// adminOnPage is true for an admin. Anyone signed out goes to Discord's sign-in.
func (s *service) adminOnPage(w http.ResponseWriter, r *http.Request) (bool, error) {
	_, e := s.adminIdentity(r)
	var p problem
	if errors.As(e, &p) && p.status == http.StatusUnauthorized {
		http.SetCookie(w, &http.Cookie{Name: "ra_session", Path: "/admin", MaxAge: -1, HttpOnly: true, Secure: true, SameSite: http.SameSiteLaxMode})
		http.Redirect(w, r, "/auth/discord/start?mode=web", http.StatusFound)
		return false, nil
	}
	return e == nil, e
}

var page = template.Must(template.New("admin").Parse(`<!doctype html><html lang="en"><title>Relay Accounts</title><main><h1>Relay Accounts</h1><p><a href="/admin/reports">Player Reports ({{.Waiting}} waiting)</a> · <a href="/admin/cup">Tournament Signups</a> · <a href="/admin/crashes">Crash Reports</a> · <a href="/admin/servers">Extra Match Servers</a> · <a href="/admin/releases">Skin Releases</a></p><form action="/admin"><label>Account ID, display name or Discord username <input name="q" value="{{.Query}}"></label> <button>Search</button></form>{{range .Rows}}<section><h2>{{.Name}}</h2><p>{{.ID}} · {{.Discord}}{{if .Until}} · Ban ends (Unix seconds, -1 permanent): {{.Until}} · {{.Reason}}{{end}}</p><form method="post"><button type="submit" hidden disabled></button><input type="hidden" name="id" value="{{.ID}}"><label>Reason <input name="reason"></label><label>Duration <select name="duration"><option>1d</option><option>7d</option><option>30d</option><option>permanent</option></select></label><button formaction="/admin/api/ban">Ban</button> <button formaction="/admin/api/unban">Unban</button><label>New name <input name="name"></label><button formaction="/admin/api/rename">Force Rename</button> <button formaction="/admin/api/signout">Sign Out Everywhere</button><label>DEV Access <select name="override"><option value="auto" {{if eq .Override "auto"}}selected{{end}}>Auto From Role</option><option value="always" {{if eq .Override "always"}}selected{{end}}>Always</option><option value="never" {{if eq .Override "never"}}selected{{end}}>Never</option></select></label> <button formaction="/admin/api/dev-access">Save DEV Access</button><p>Badges: {{if .Badges}}{{.Badges}}{{else}}None{{end}}</p><label>Badge <select name="badge"><option value="developer">Developer</option><option value="contributor">Contributor</option></select></label><label>Contributor work, such as Sound <input name="note" maxlength="20"></label><button formaction="/admin/api/give-badge">Give Badge</button> <button formaction="/admin/api/take-badge">Take Badge</button><p>All Cosmetics: {{if .Creator}}Always (Creator){{else if .Cosmetics}}On <button formaction="/admin/api/take-cosmetics">Turn Off All Cosmetics</button>{{else}}Off <button formaction="/admin/api/give-cosmetics">Turn On All Cosmetics</button>{{end}}</p><p><label>To delete this account for good, type its display name <input name="confirm" autocomplete="off"></label> <button formaction="/admin/api/delete">Delete Account</button></p></form></section>{{end}}</main></html>`))

func (s *service) adminPage(w http.ResponseWriter, r *http.Request) error {
	if ok, e := s.adminOnPage(w, r); !ok {
		return e
	}
	q := r.URL.Query().Get("q")
	rows, e := s.search(q)
	if e != nil {
		return e
	}
	waiting, e := count(s.db, "SELECT COUNT(DISTINCT target_id) FROM reports WHERE handled_at=0")
	if e != nil {
		return e
	}
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	return page.Execute(w, map[string]any{"Query": q, "Rows": rows, "Waiting": waiting})
}

type actionArgs struct{ ID, Reason, Duration, Name, Override, Badge, Note, Confirm string }

func (s *service) audit(actor, op, id string) error {
	f, e := os.OpenFile(filepath.Join(s.cfg.dir, "admin.log"), os.O_CREATE|os.O_WRONLY|os.O_APPEND, 0600)
	if e != nil {
		return e
	}
	defer f.Close()
	return json.NewEncoder(f).Encode(map[string]any{"at": s.now().UTC(), "actor": actor, "action": op, "account": id})
}
func (s *service) act(ctx context.Context, actor, op string, in actionArgs) error {
	return s.transact(ctx, func(tx *sql.Tx) error {
		a, e := s.getAccount(tx, in.ID)
		if errors.Is(e, sql.ErrNoRows) {
			return fail(404, "not_found", "Account not found.")
		}
		if e != nil {
			return e
		}
		now := s.now().Unix()
		switch op {
		case "ban":
			days, ok := map[string]int64{"1d": 1, "7d": 7, "30d": 30, "permanent": -1}[in.Duration]
			in.Reason = strings.TrimSpace(in.Reason)
			if !ok || in.Reason == "" || len(in.Reason) > 512 {
				return bad()
			}
			end := int64(-1)
			if days > 0 {
				end = now + days*86400
			}
			_, e = tx.Exec("UPDATE accounts SET banned_until=?,ban_reason=? WHERE id=?", end, in.Reason, a.ID)
		case "dev-access":
			if in.Override != "auto" && in.Override != "always" && in.Override != "never" {
				return bad()
			}
			_, e = tx.Exec("UPDATE accounts SET dev_override=? WHERE id=?", in.Override, a.ID)
		case "give-badge", "take-badge":
			e = setBadge(tx, a.ID, in.Badge, in.Note, op == "give-badge", now)
		case "give-cosmetics", "take-cosmetics":
			e = setAllCosmetics(tx, a.ID, op == "give-cosmetics", now)
		case "unban":
			_, e = tx.Exec("UPDATE accounts SET banned_until=NULL,ban_reason='' WHERE id=?", a.ID)
		case "rename":
			e = renameAccount(tx, a.ID, in.Name, now)
		case "signout":
		case "delete":
			if strings.TrimSpace(in.Confirm) != a.Name {
				return fail(400, "confirm", "Type the player's display name to delete the account. Nothing was deleted.")
			}
			e = s.deleteAccount(tx, a)
		default:
			return bad()
		}
		if e != nil {
			return e
		}
		if op == "ban" || op == "signout" || op == "rename" {
			if _, e = tx.Exec("UPDATE accounts SET tokens_valid_after=MAX(tokens_valid_after+1,?) WHERE id=?", now+1, a.ID); e != nil {
				return e
			}
		}
		if op == "ban" || op == "signout" {
			if _, e = tx.Exec("DELETE FROM handoffs WHERE account_id=?", a.ID); e != nil {
				return e
			}
			if _, e = tx.Exec("UPDATE refresh_tokens SET revoked_at=? WHERE account_id=? AND revoked_at IS NULL", now, a.ID); e != nil {
				return e
			}
		}
		return s.audit(actor, op, in.ID)
	})
}
func (s *service) adminAction(w http.ResponseWriter, r *http.Request) error {
	if r.Header.Get("Origin") != strings.TrimRight(s.cfg.publicURL, "/") {
		return fail(403, "forbidden", "Open the account administration page to continue.")
	}
	a, e := s.adminIdentity(r)
	if e != nil {
		return e
	}
	r.Body = http.MaxBytesReader(w, r.Body, 8192)
	if r.ParseForm() != nil {
		return bad()
	}
	in := actionArgs{r.PostForm.Get("id"), r.PostForm.Get("reason"), r.PostForm.Get("duration"), r.PostForm.Get("name"), r.PostForm.Get("override"), r.PostForm.Get("badge"), r.PostForm.Get("note"), r.PostForm.Get("confirm")}
	if r.PathValue("action") == "delete" && (s.ranked.has(in.ID) || s.social.playing(in.ID, s.now().Unix())) {
		return errPlaying
	}
	if e = s.act(r.Context(), a.ID, r.PathValue("action"), in); e != nil {
		return e
	}
	if r.PathValue("action") == "delete" {
		s.social.forget(in.ID)
		s.forgetDrafts(in.ID)
	}
	http.Redirect(w, r, "/admin", 303)
	return nil
}
func (s *service) cli(args []string) error {
	if len(args) == 0 {
		return errors.New("expected ban, unban, rename, signout, give-badge, take-badge, give-cosmetics, take-cosmetics, list or rotate-key")
	}
	op := args[0]
	if op == "rotate-key" && len(args) == 1 {
		if e := rotate(s.cfg.dir); e != nil {
			return e
		}
		return s.audit("cli", op, "")
	}
	if op == "list" {
		rows, e := s.search(strings.Join(args[1:], " "))
		if e != nil {
			return e
		}
		if e = s.audit("cli", op, ""); e != nil {
			return e
		}
		return json.NewEncoder(os.Stdout).Encode(rows)
	}
	if len(args) < 2 {
		return fmt.Errorf("account id required")
	}
	in := actionArgs{ID: args[1]}
	switch op {
	case "ban":
		if len(args) < 4 {
			return errors.New("usage: admin ban ID 1d|7d|30d|permanent REASON")
		}
		in.Duration = args[2]
		in.Reason = strings.Join(args[3:], " ")
	case "rename":
		in.Name = strings.Join(args[2:], " ")
	case "delete":
		return errors.New("delete accounts on the admin page: only the running service knows who is in a queue")
	case "give-badge", "take-badge":
		if len(args) < 3 {
			return errors.New("usage: admin give-badge|take-badge ID developer|contributor [WORK]")
		}
		in.Badge = args[2]
		in.Note = strings.Join(args[3:], " ")
	}
	return s.act(context.Background(), "cli", op, in)
}
