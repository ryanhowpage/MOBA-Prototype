package main

import (
	"crypto/rand"
	"database/sql"
	"encoding/base32"
	"errors"
	"fmt"
	"net/http"
	"regexp"
	"strings"
	"time"
)

var chars = regexp.MustCompile("[^A-Za-z0-9 ._-]")
var alnum = regexp.MustCompile("[A-Za-z0-9]")
var spaces = regexp.MustCompile(" +")

func collapse(name string) string { return spaces.ReplaceAllString(strings.TrimSpace(name), " ") }
func validName(name string) bool {
	return len(name) >= 3 && len(name) <= 16 && !chars.MatchString(name) && alnum.MatchString(name)
}
func availableName(tx *sql.Tx, raw string) (string, error) {
	base := collapse(chars.ReplaceAllString(raw, ""))
	base = strings.TrimSpace(base[:min(16, len(base))])
	if !validName(base) {
		base = "Voyager"
	}
	for i := 1; ; i++ {
		name := base
		if i > 1 {
			tail := fmt.Sprintf(" %d", i)
			name = strings.TrimSpace(base[:min(len(base), 16-len(tail))]) + tail
		}
		var exists bool
		if e := tx.QueryRow("SELECT EXISTS(SELECT 1 FROM accounts WHERE display_name_lower=?)", strings.ToLower(name)).Scan(&exists); e != nil {
			return "", e
		}
		if !exists {
			return name, nil
		}
	}
}

type discordUser struct {
	grant                discordGrant
	role                 bool
	ID, Username, Avatar string
	Global               string `json:"global_name"`
}
type account struct {
	Dev        bool    `json:"dev"`
	Reauth     bool    `json:"reauth_for_dev"`
	ID         string  `json:"id"`
	Name       string  `json:"display_name"`
	Username   string  `json:"discord_username"`
	Avatar     *string `json:"avatar_url"`
	Created    int64   `json:"created_at"`
	ChangeAt   int64   `json:"can_change_name_at"`
	did        string
	validAfter int64
	admin      bool
	banned     sql.NullInt64
	reason     string
}
type queryOne interface{ QueryRow(string, ...any) *sql.Row }

// getAccount also decides DEV access: the Discord role gives it, and the Creator
// has it without the role. The admin page can override both.
func (s *service) getAccount(q queryOne, id string) (account, error) {
	var a account
	var avatar string
	var changed int64
	e := q.QueryRow("SELECT id,discord_id,discord_username,avatar,display_name,created_at,name_changed_at,tokens_valid_after,is_admin,banned_until,ban_reason,(dev_override='always' OR (dev_override='auto' AND (dev_role OR (?<>'' AND discord_id=?)))),discord_refresh IS NULL FROM accounts WHERE id=?", s.cfg.creator, s.cfg.creator, id).Scan(&a.ID, &a.did, &a.Username, &avatar, &a.Name, &a.Created, &changed, &a.validAfter, &a.admin, &a.banned, &a.reason, &a.Dev, &a.Reauth)
	if e != nil {
		return a, e
	}
	a.ChangeAt = a.Created
	if changed > 0 {
		a.ChangeAt = changed + 86400
	}
	if avatar != "" {
		u := "https://cdn.discordapp.com/avatars/" + a.did + "/" + avatar + ".png?size=128"
		a.Avatar = &u
	}
	return a, nil
}
func (a account) check(now int64) error {
	if a.banned.Valid && (a.banned.Int64 == -1 || a.banned.Int64 > now) {
		end := "permanently"
		if a.banned.Int64 != -1 {
			end = "until " + time.Unix(a.banned.Int64, 0).UTC().Format(time.RFC3339)
		}
		return fail(403, "banned", "This account is banned "+end+". "+a.reason)
	}
	return nil
}
func (s *service) upsert(tx *sql.Tx, u discordUser) (account, error) {
	now := s.now().Unix()
	var id string
	e := tx.QueryRow("SELECT id FROM accounts WHERE discord_id=?", u.ID).Scan(&id)
	if errors.Is(e, sql.ErrNoRows) {
		var b [8]byte
		rand.Read(b[:])
		id = "a_" + strings.ToLower(base32.StdEncoding.EncodeToString(b[:])[:12])
		base := u.Global
		if base == "" {
			base = u.Username
		}
		name, err := availableName(tx, base)
		if err != nil {
			return account{}, err
		}
		_, e = tx.Exec("INSERT INTO accounts(id,discord_id,display_name,display_name_lower,created_at,last_login_at) VALUES(?,?,?,?,?,?)", id, u.ID, name, strings.ToLower(name), now, now)
	}
	if e != nil {
		return account{}, e
	}
	_, e = tx.Exec("UPDATE accounts SET discord_username=?,discord_global_name=?,avatar=?,last_login_at=?,is_admin=? WHERE id=?", u.Username, u.Global, u.Avatar, now, s.cfg.admins[u.ID], id)
	if e != nil {
		return account{}, e
	}
	if e = s.saveRole(tx, id, u.grant, u.role, now); e != nil {
		return account{}, e
	}
	a, e := s.getAccount(tx, id)
	if e == nil {
		e = a.check(now)
	}
	return a, e
}
func (s *service) jwt(a account) (string, error) {
	k, _ := s.credentials()
	now := s.now().Unix()
	iat := max(now, a.validAfter)
	return k.sign(claims{a.Dev, "relay-accounts", a.ID, a.Name, a.did, iat, iat + 86400, 1})
}
func (s *service) session(tx *sql.Tx, a account) (map[string]any, error) {
	token := randomToken(32)
	now := s.now().Unix()
	jwt, e := s.jwt(a)
	if e != nil {
		return nil, e
	}
	_, e = tx.Exec("INSERT INTO refresh_tokens(hash,account_id,created_at,expires_at,client) VALUES(?,?,?,?,?)", digest(token), a.ID, now, now+90*86400, "launcher")
	return map[string]any{"refresh_token": token, "session_token": jwt, "expires_in": 86400, "reauth_for_dev": a.Reauth, "account": a}, e
}
func (s *service) identity(q queryOne, token string) (account, error) {
	k, _ := s.credentials()
	now := s.now().Unix()
	c, ok := k.verify(token, now)
	if !ok {
		return account{}, denied()
	}
	a, e := s.getAccount(q, c.Sub)
	if errors.Is(e, sql.ErrNoRows) {
		return a, denied()
	}
	if e != nil {
		return a, e
	}
	if e = a.check(now); e != nil {
		return a, e
	}
	if c.Iat < a.validAfter {
		return a, denied()
	}
	return a, nil
}
func bearer(r *http.Request) string {
	s, ok := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
	if !ok {
		return ""
	}
	return s
}
func (s *service) me(w http.ResponseWriter, r *http.Request) error {
	a, e := s.identity(s.db, bearer(r))
	if e != nil {
		return e
	}
	respond(w, 200, a)
	return nil
}
func renameAccount(tx *sql.Tx, id, raw string, now int64) error {
	name := collapse(raw)
	if !validName(name) {
		return fail(400, "invalid_name", "Choose a name with 3 to 16 allowed characters and at least one letter or digit.")
	}
	var taken bool
	if e := tx.QueryRow("SELECT EXISTS(SELECT 1 FROM accounts WHERE display_name_lower=? AND id<>?)", strings.ToLower(name), id).Scan(&taken); e != nil {
		return e
	}
	if taken {
		return fail(409, "name_taken", "That name is already in use.")
	}
	_, e := tx.Exec("UPDATE accounts SET display_name=?,display_name_lower=?,name_changed_at=? WHERE id=?", name, strings.ToLower(name), now, id)
	return e
}
func (s *service) rename(w http.ResponseWriter, r *http.Request) error {
	var input struct {
		Name string `json:"display_name"`
	}
	if e := body(w, r, &input); e != nil {
		return e
	}
	var out map[string]any
	e := s.transact(r.Context(), func(tx *sql.Tx) error {
		a, e := s.identity(tx, bearer(r))
		if e != nil {
			return e
		}
		now := s.now().Unix()
		if now < a.ChangeAt {
			return problem{403, "too_soon", "You can change your name once a day.", map[string]any{"can_change_name_at": a.ChangeAt}}
		}
		if e = renameAccount(tx, a.ID, input.Name, now); e != nil {
			return e
		}
		a, e = s.getAccount(tx, a.ID)
		if e != nil {
			return e
		}
		out, e = s.session(tx, a)
		return e
	})
	if e == nil {
		respond(w, 200, out)
	}
	return e
}
