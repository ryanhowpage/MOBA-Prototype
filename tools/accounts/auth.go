package main

import (
	"crypto/sha256"
	"crypto/subtle"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"html"
	"io"
	"net/http"
	"net/url"
	"regexp"
	"strconv"
	"strings"
)

var urlToken = regexp.MustCompile("^[A-Za-z0-9_-]{16,128}$")
var digits = regexp.MustCompile("^[0-9]{1,22}$")

func challenge(verifier string) string {
	sum := sha256.Sum256([]byte(verifier))
	return raw64.EncodeToString(sum[:])
}
func (s *service) start(w http.ResponseWriter, r *http.Request) error {
	q := r.URL.Query()
	mode := q.Get("mode")
	state := q.Get("state")
	proof := q.Get("challenge")
	port := 0
	nonce := randomToken(24)
	if mode == "web" {
		state = randomToken(24)
		http.SetCookie(w, &http.Cookie{Name: "ra_login", Value: state, Path: "/auth/discord/callback", MaxAge: 600, HttpOnly: true, Secure: true, SameSite: http.SameSiteLaxMode})
	} else {
		p, e := strconv.Atoi(q.Get("port"))
		if mode != "" || e != nil || p < 1024 || p > 65535 || !urlToken.MatchString(state) || !urlToken.MatchString(proof) {
			return bad()
		}
		port = p
	}
	_, e := s.db.Exec("INSERT INTO pending_auth(nonce,state,port,challenge,mode,expires_at) VALUES(?,?,?,?,?,?)", nonce, state, port, proof, mode, s.now().Unix()+600)
	if e != nil {
		return e
	}
	target := url.Values{"response_type": {"code"}, "client_id": {s.cfg.clientID}, "scope": {"identify"}, "redirect_uri": {s.redirectURI()}, "state": {nonce}}
	http.Redirect(w, r, s.cfg.authorize+"?"+target.Encode(), 302)
	return nil
}
func signInFailure(w http.ResponseWriter, status int, message string) error {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.WriteHeader(status)
	fmt.Fprintf(w, "<!doctype html><title>Discord Sign-In</title><p>Sign-in failed: %s. Close this tab and try again.</p>", html.EscapeString(message))
	return nil
}
func (s *service) discord(r *http.Request, code string) (discordUser, error) {
	var u discordUser
	_, secret := s.credentials()
	v := url.Values{"grant_type": {"authorization_code"}, "code": {code}, "redirect_uri": {s.redirectURI()}}
	req, e := http.NewRequestWithContext(r.Context(), "POST", s.cfg.discordAPI+"/oauth2/token", strings.NewReader(v.Encode()))
	if e != nil {
		return u, e
	}
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	req.SetBasicAuth(s.cfg.clientID, secret)
	res, e := s.client.Do(req)
	if e != nil {
		return u, e
	}
	defer res.Body.Close()
	var data struct {
		Access string `json:"access_token"`
	}
	if res.StatusCode != 200 || json.NewDecoder(io.LimitReader(res.Body, 65536)).Decode(&data) != nil || data.Access == "" {
		return u, errors.New("Discord exchange failed")
	}
	req, e = http.NewRequestWithContext(r.Context(), "GET", s.cfg.discordAPI+"/users/@me", nil)
	if e != nil {
		return u, e
	}
	req.Header.Set("Authorization", "Bearer "+data.Access)
	res, e = s.client.Do(req)
	if e != nil {
		return u, e
	}
	defer res.Body.Close()
	if res.StatusCode != 200 || json.NewDecoder(io.LimitReader(res.Body, 65536)).Decode(&u) != nil || !digits.MatchString(u.ID) {
		return u, errors.New("Discord profile unavailable")
	}
	return u, nil
}
func (s *service) callback(w http.ResponseWriter, r *http.Request) error {
	q := r.URL.Query()
	var state, port, proof, mode string
	now := s.now().Unix()
	e := s.db.QueryRow("DELETE FROM pending_auth WHERE nonce=? AND expires_at>? RETURNING state,port,challenge,mode", q.Get("state"), now).Scan(&state, &port, &proof, &mode)
	if e != nil {
		return signInFailure(w, 400, "the request expired")
	}
	if mode == "web" {
		c, e := r.Cookie("ra_login")
		if e != nil || subtle.ConstantTimeCompare([]byte(c.Value), []byte(state)) != 1 {
			return signInFailure(w, 400, "the browser session changed")
		}
		http.SetCookie(w, &http.Cookie{Name: "ra_login", Path: "/auth/discord/callback", MaxAge: -1, HttpOnly: true, Secure: true, SameSite: http.SameSiteLaxMode})
	}
	if q.Get("error") == "access_denied" && mode != "web" {
		http.Redirect(w, r, loopback(port, state, "error", "denied"), 302)
		return nil
	}
	if q.Get("code") == "" {
		return signInFailure(w, 400, "authorization was canceled")
	}
	u, e := s.discord(r, q.Get("code"))
	if e != nil {
		return signInFailure(w, 502, "Discord did not complete sign-in")
	}
	var token string
	var webDenied bool
	e = s.transact(r.Context(), func(tx *sql.Tx) error {
		a, e := s.upsert(tx, u)
		if e != nil {
			return e
		}
		if mode == "web" {
			if !a.admin {
				webDenied = true
				return nil
			}
			token, e = s.jwt(a)
			return e
		}
		token = randomToken(32)
		_, e = tx.Exec("INSERT INTO handoffs(code_hash,account_id,challenge,expires_at) VALUES(?,?,?,?)", digest(token), a.ID, proof, now+120)
		return e
	})
	if e != nil {
		var p problem
		if errors.As(e, &p) {
			return signInFailure(w, p.status, p.msg)
		}
		return signInFailure(w, 500, "the account could not be loaded")
	}
	if webDenied {
		return signInFailure(w, 403, "Administrator access required")
	}
	if mode == "web" {
		http.SetCookie(w, &http.Cookie{Name: "ra_session", Value: token, Path: "/admin", MaxAge: 86400, HttpOnly: true, Secure: true, SameSite: http.SameSiteLaxMode})
		http.Redirect(w, r, "/admin", 302)
	} else {
		http.Redirect(w, r, loopback(port, state, "code", token), 302)
	}
	return nil
}
func (s *service) redeem(w http.ResponseWriter, r *http.Request) error {
	var input struct{ Code, Verifier string }
	if e := body(w, r, &input); e != nil {
		return e
	}
	var out map[string]any
	e := s.transact(r.Context(), func(tx *sql.Tx) error {
		var id string
		e := tx.QueryRow("UPDATE handoffs SET used=1 WHERE code_hash=? AND challenge=? AND used=0 AND expires_at>? RETURNING account_id", digest(input.Code), challenge(input.Verifier), s.now().Unix()).Scan(&id)
		if errors.Is(e, sql.ErrNoRows) {
			return denied()
		}
		if e != nil {
			return e
		}
		a, e := getAccount(tx, id)
		if e != nil {
			return e
		}
		if e = a.check(s.now().Unix()); e != nil {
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

type refreshInput struct {
	Token string `json:"refresh_token"`
}

func (s *service) refresh(w http.ResponseWriter, r *http.Request) error {
	var in refreshInput
	if e := body(w, r, &in); e != nil {
		return e
	}
	var out map[string]any
	var reused bool
	e := s.transact(r.Context(), func(tx *sql.Tx) error {
		var id string
		var dead sql.NullInt64
		var expiry int64
		hash := digest(in.Token)
		now := s.now().Unix()
		e := tx.QueryRow("SELECT account_id,expires_at,revoked_at FROM refresh_tokens WHERE hash=?", hash).Scan(&id, &expiry, &dead)
		if errors.Is(e, sql.ErrNoRows) {
			return revoked()
		}
		if e != nil {
			return e
		}
		a, e := getAccount(tx, id)
		if e != nil {
			return e
		}
		if e = a.check(now); e != nil {
			return e
		}
		if dead.Valid {
			reused = true
			_, e = tx.Exec("UPDATE refresh_tokens SET revoked_at=? WHERE account_id=? AND revoked_at IS NULL", now, id)
			return e
		}
		if expiry <= now {
			return revoked()
		}
		if _, e = tx.Exec("UPDATE refresh_tokens SET revoked_at=? WHERE hash=?", now, hash); e != nil {
			return e
		}
		out, e = s.session(tx, a)
		return e
	})
	if e != nil {
		return e
	}
	if reused {
		return revoked()
	}
	respond(w, 200, out)
	return nil
}
func (s *service) logout(w http.ResponseWriter, r *http.Request) error {
	var in refreshInput
	if e := body(w, r, &in); e != nil {
		return e
	}
	_, e := s.db.Exec("UPDATE refresh_tokens SET revoked_at=? WHERE hash=? AND revoked_at IS NULL", s.now().Unix(), digest(in.Token))
	if e == nil {
		w.WriteHeader(204)
	}
	return e
}
