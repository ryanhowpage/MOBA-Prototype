package main

import (
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"database/sql"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"time"
)

const discordScope = "identify guilds.members.read"

func (s *service) initRoles() error {
	return s.transact(context.Background(), func(tx *sql.Tx) error {
		var version int
		if err := tx.QueryRow("PRAGMA user_version").Scan(&version); err != nil {
			return err
		}
		if version == 0 {
			for _, col := range []string{"discord_refresh BLOB", "discord_scope TEXT NOT NULL DEFAULT 'identify'", "dev_role INTEGER NOT NULL DEFAULT 0", "dev_checked_at INTEGER NOT NULL DEFAULT 0", "dev_override TEXT NOT NULL DEFAULT 'auto' CHECK(dev_override IN ('auto','always','never'))"} {
				if _, err := tx.Exec("ALTER TABLE accounts ADD COLUMN " + col); err != nil {
					return err
				}
			}
			if _, err := tx.Exec("PRAGMA user_version=1"); err != nil {
				return err
			}
		}
		path := filepath.Join(s.cfg.dir, "discord-token.key")
		key, err := os.ReadFile(path)
		if os.IsNotExist(err) {
			var stored bool
			if err = tx.QueryRow("SELECT EXISTS(SELECT 1 FROM accounts WHERE discord_refresh IS NOT NULL)").Scan(&stored); err != nil {
				return err
			}
			if stored {
				return errors.New("restore the missing Discord token key")
			}
			key = make([]byte, 32)
			rand.Read(key)
			err = atomicFile(path, key)
		}
		if err != nil {
			return err
		}
		if len(key) != 32 {
			return errors.New("invalid Discord token key")
		}
		block, err := aes.NewCipher(key)
		if err != nil {
			return err
		}
		s.tokenCipher, err = cipher.NewGCMWithRandomNonce(block)
		return err
	})
}

type discordGrant struct {
	Access  string `json:"access_token"`
	Refresh string `json:"refresh_token"`
	Scope   string `json:"scope"`
}

var invalidGrant = errors.New("Discord grant revoked")

func hasRoleScope(scope string) bool {
	return slices.Contains(strings.Fields(scope), "guilds.members.read")
}

func (s *service) exchange(ctx context.Context, form url.Values) (discordGrant, error) {
	var g discordGrant
	req, err := http.NewRequestWithContext(ctx, "POST", s.cfg.discordAPI+"/oauth2/token", strings.NewReader(form.Encode()))
	if err != nil {
		return g, err
	}
	_, secret := s.credentials()
	req.SetBasicAuth(s.cfg.clientID, secret)
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	res, err := s.client.Do(req)
	if err != nil {
		return g, err
	}
	defer res.Body.Close()
	decoder := json.NewDecoder(io.LimitReader(res.Body, 65536))
	if res.StatusCode != 200 {
		var problem struct{ Error string }
		if res.StatusCode == 400 && decoder.Decode(&problem) == nil && problem.Error == "invalid_grant" {
			return g, invalidGrant
		}
		return g, errors.New("Discord token exchange unavailable")
	}
	if err = decoder.Decode(&g); err != nil || g.Access == "" {
		return g, errors.New("invalid Discord token response")
	}
	return g, nil
}

func (s *service) member(ctx context.Context, access string) (bool, error) {
	if s.cfg.guildID == "" || s.cfg.roleID == "" {
		return false, nil
	}
	req, err := http.NewRequestWithContext(ctx, "GET", s.cfg.discordAPI+"/users/@me/guilds/"+url.PathEscape(s.cfg.guildID)+"/member", nil)
	if err != nil {
		return false, err
	}
	req.Header.Set("Authorization", "Bearer "+access)
	res, err := s.client.Do(req)
	if err != nil {
		return false, err
	}
	defer res.Body.Close()
	if res.StatusCode == 404 {
		return false, nil
	}
	var member struct{ Roles []string }
	if res.StatusCode != 200 || json.NewDecoder(io.LimitReader(res.Body, 65536)).Decode(&member) != nil || member.Roles == nil {
		return false, errors.New("Discord membership unavailable")
	}
	return slices.Contains(member.Roles, s.cfg.roleID), nil
}

func (s *service) encryptGrant(id string, g discordGrant) []byte {
	if !hasRoleScope(g.Scope) || g.Refresh == "" {
		return nil
	}
	return s.tokenCipher.Seal(nil, nil, []byte(g.Refresh), []byte(id))
}

func (s *service) saveRole(tx *sql.Tx, id string, g discordGrant, role bool, now int64) error {
	if g.Scope == "" {
		g.Scope = "identify"
	}
	token := s.encryptGrant(id, g)
	_, err := tx.Exec("UPDATE accounts SET discord_refresh=?,discord_scope=?,dev_role=?,dev_checked_at=? WHERE id=?", token, g.Scope, role && token != nil, now, id)
	return err
}

// Serialize Discord rotation per account, without holding SQLite open across HTTP calls.
// Compare the stored token before publishing results in case a fresh login superseded it.
func (s *service) refreshDev(ctx context.Context, hash string) error {
	var id string
	now := s.now().Unix()
	err := s.db.QueryRowContext(ctx, "SELECT t.account_id FROM refresh_tokens t JOIN accounts a ON a.id=t.account_id WHERE t.hash=? AND t.revoked_at IS NULL AND t.expires_at>? AND (a.banned_until IS NULL OR (a.banned_until>=0 AND a.banned_until<=?)) AND a.discord_refresh IS NOT NULL", hash, now, now).Scan(&id)
	if errors.Is(err, sql.ErrNoRows) {
		return nil
	}
	if err != nil {
		return err
	}
	var shard uint32
	for _, c := range []byte(id) {
		shard = shard*31 + uint32(c)
	}
	lock := &s.roleRefresh[shard%64]
	lock.Lock()
	defer lock.Unlock()
	var token []byte
	var scope string
	var checked int64
	var role bool
	if err = s.db.QueryRowContext(ctx, "SELECT discord_refresh,discord_scope,dev_checked_at,dev_role FROM accounts WHERE id=?", id).Scan(&token, &scope, &checked, &role); err != nil {
		return err
	}
	if token == nil {
		return nil
	}
	if hasRoleScope(scope) && now-checked <= 6*3600 {
		return nil
	}

	// Discord rotates the grant even if the launcher disconnects. Allow
	// both ten-second requests and a database write to finish.
	ctx, cancel := context.WithTimeout(context.WithoutCancel(ctx), 30*time.Second)
	defer cancel()
	persist := func(replacement []byte, role bool) error {
		_, err := s.db.ExecContext(ctx, "UPDATE accounts SET discord_refresh=?,discord_scope=?,dev_role=?,dev_checked_at=? WHERE id=? AND discord_refresh=?", replacement, scope, role, checked, id, token)
		return err
	}
	if !hasRoleScope(scope) {
		return persist(nil, false)
	}
	plain, err := s.tokenCipher.Open(nil, nil, token, []byte(id))
	if err != nil {
		// An unreadable stored grant can't be refreshed: drop it so the
		// player is asked to sign in again instead of failing the session.
		return persist(nil, false)
	}
	grant, err := s.exchange(ctx, url.Values{"grant_type": {"refresh_token"}, "refresh_token": {string(plain)}})
	if errors.Is(err, invalidGrant) {
		return persist(nil, false)
	}
	cached := role && now-checked <= 48*3600
	if err != nil {
		return persist(token, cached)
	}
	if grant.Scope != "" {
		scope = grant.Scope
	}
	if !hasRoleScope(scope) {
		return persist(nil, false)
	}
	replacement := token
	if grant.Refresh != "" {
		grant.Scope = scope
		replacement = s.encryptGrant(id, grant)
	}
	updated, err := s.member(ctx, grant.Access)
	if err != nil {
		return persist(replacement, cached)
	}
	checked = now
	return persist(replacement, updated)
}

func (s *service) devChannel(w http.ResponseWriter, r *http.Request) error {
	a, err := s.identity(s.db, bearer(r))
	if err != nil {
		return err
	}
	if !a.Dev {
		return fail(403, "not_dev_tester", "DEV tester access required.")
	}
	s.mu.RLock()
	code := s.betaCode
	s.mu.RUnlock()
	if code == "" {
		return fail(503, "setup", "DEV channel is being configured.")
	}
	respond(w, 200, map[string]string{"code": code})
	return nil
}
