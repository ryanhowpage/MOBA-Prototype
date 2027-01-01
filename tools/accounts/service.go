package main

import (
	"bytes"
	"compress/gzip"
	"context"
	"crypto/cipher"
	"crypto/x509"
	"database/sql"
	_ "embed"
	"encoding/base64"
	"encoding/json"
	"encoding/pem"
	"errors"
	"golang.org/x/crypto/nacl/box"
	"io"
	"log"
	_ "modernc.org/sqlite"
	"net"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"
)

//go:embed schema.sql
var schema string
var version = "development"

type config struct {
	dir, publicURL, clientID, discordAPI, authorize string
	guildID, roleID                                 string
	// The Discord ID of the one account with the Creator badge.
	creator         string
	admins, servers map[string]bool
}
type bucket struct {
	last   time.Time
	tokens float64
}
type service struct {
	cfg            config
	db             *sql.DB
	client         *http.Client
	now            func() time.Time
	mu             sync.RWMutex
	keys           keys
	secret         string
	signupWebhook  string
	betaCode       string
	rankedLobbyKey string
	vultrAPIKey    string
	paypalApps     map[string]paypalKeys // by channel
	serverFiles    string                // where new servers download their setup, "" = GitHub
	tokenCipher    cipher.AEAD
	roleRefresh    accountLocks
	paypal         *paypal
	cup            *cup
	prog           *progression
	releasePlan    releasePlan
	social         *social
	messenger      *messenger
	drafts         *drafts
	rules          *rankedRules
	ranked         *rankedQueue
	extra          *extraServers
	limits         map[string]bucket
	sweep          time.Time
	crashes        crashSenders
	reportsMu      sync.Mutex
}

func list(s string) map[string]bool {
	out := map[string]bool{}
	for _, p := range strings.Split(s, ",") {
		if p = strings.TrimSpace(p); p != "" {
			out[p] = true
		}
	}
	return out
}
func openDB(dir string) (*sql.DB, error) {
	return sql.Open("sqlite", filepath.Join(dir, "accounts.db")+"?_pragma=busy_timeout(5000)&_pragma=foreign_keys(1)&_txlock=immediate")
}
func openService(cfg config) (*service, error) {
	if e := os.MkdirAll(cfg.dir, 0700); e != nil {
		return nil, e
	}
	k, e := loadKeys(cfg.dir)
	if e != nil {
		return nil, e
	}
	db, e := openDB(cfg.dir)
	if e != nil {
		return nil, e
	}
	db.SetMaxOpenConns(1)
	if _, e = db.Exec(schema); e != nil {
		db.Close()
		return nil, e
	}
	if _, e = db.Exec(progressionSchema + rewardsSchema + seasonSchema + crashSchema); e != nil {
		db.Close()
		return nil, e
	}
	if _, e = db.Exec(friendsSchema + reportsSchema + messagesSchema + draftsSchema + profilesSchema + purchasesSchema + releasesSchema); e != nil {
		db.Close()
		return nil, e
	}
	if e = addPurchaseColumns(db); e != nil {
		db.Close()
		return nil, e
	}
	if _, e = db.Exec(cupSchema); e != nil {
		db.Close()
		return nil, e
	}
	c, e := loadCup(cupJSON)
	if e != nil {
		db.Close()
		return nil, e
	}
	p, e := loadProgression(progressionJSON)
	if e != nil {
		db.Close()
		return nil, e
	}
	plan, e := loadReleasePlan(releasesJSON)
	if e != nil {
		db.Close()
		return nil, e
	}
	s := &service{cfg: cfg, db: db, keys: k, cup: c, prog: p, releasePlan: plan, social: newSocial(), messenger: newMessenger(), drafts: newDrafts(), paypal: newPaypal(), now: time.Now, limits: map[string]bucket{}, client: &http.Client{Timeout: 10 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}}
	if e = s.initRoles(); e != nil {
		db.Close()
		return nil, e
	}
	if e = s.openExtra(); e != nil {
		db.Close()
		return nil, e
	}
	if e = s.openRanked(); e != nil {
		db.Close()
		return nil, e
	}
	s.reloadSecrets()
	return s, nil
}
func (s *service) reloadSecrets() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.secret, s.signupWebhook, s.betaCode, s.rankedLobbyKey, s.vultrAPIKey, s.serverFiles = "", "", "", "", "", ""
	s.paypalApps = nil
	b, e := os.ReadFile(filepath.Join(s.cfg.dir, "secrets.sealed"))
	if e != nil {
		return
	}
	msg, ok := box.OpenAnonymous(nil, b, &s.keys.boxPub, &s.keys.boxPriv)
	if !ok {
		return
	}
	var v struct {
		Secret  string `json:"discord_client_secret"`
		Webhook string `json:"signup_webhook"`
		Code    string `json:"relay_beta_code"`
		Lobby   string `json:"ranked_lobby_key"`
		Vultr   string `json:"vultr_api_key"`
		Files   string `json:"server_files"`
		// One PayPal app for each channel that sells skins.
		PayPal map[string]paypalKeys `json:"paypal"`
	}
	if json.Unmarshal(msg, &v) == nil {
		s.secret = v.Secret
		s.betaCode = strings.TrimSpace(v.Code)
		s.rankedLobbyKey = strings.TrimSpace(v.Lobby)
		s.vultrAPIKey = strings.TrimSpace(v.Vultr)
		s.paypalApps = v.PayPal
		if filesAddress.MatchString(v.Files) {
			s.serverFiles = v.Files
		}
		if strings.HasPrefix(v.Webhook, "https://discord.com/api/webhooks/") {
			s.signupWebhook = v.Webhook
		}
	}
}
func (s *service) credentials() (keys, string) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.keys, s.secret
}
func respond(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}

var zippers = sync.Pool{New: func() any { return gzip.NewWriter(io.Discard) }}

// respondZipped answers like respond(w, 200, v), compressed for callers that
// take gzip once it is long enough to matter.
func respondZipped(w http.ResponseWriter, r *http.Request, v any) {
	var b bytes.Buffer
	_ = json.NewEncoder(&b).Encode(v)
	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("Vary", "Accept-Encoding")
	if b.Len() < 1024 || !strings.Contains(r.Header.Get("Accept-Encoding"), "gzip") {
		_, _ = w.Write(b.Bytes())
		return
	}
	w.Header().Set("Content-Encoding", "gzip")
	z := zippers.Get().(*gzip.Writer)
	defer zippers.Put(z)
	z.Reset(w)
	_, _ = z.Write(b.Bytes())
	_ = z.Close()
}

type problem struct {
	status    int
	code, msg string
	extra     map[string]any
}

func (p problem) Error() string               { return p.code }
func fail(status int, code, msg string) error { return problem{status, code, msg, nil} }
func bad() error                              { return fail(400, "invalid", "The request is invalid.") }
func denied() error                           { return fail(401, "unauthorized", "Sign in again to continue.") }
func revoked() error                          { return fail(401, "revoked", "Please sign in again.") }

type endpoint func(http.ResponseWriter, *http.Request) error

func handle(fn endpoint) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if e := fn(w, r); e != nil {
			var p problem
			if !errors.As(e, &p) {
				p = problem{500, "internal", "The service is temporarily unavailable.", nil}
				log.Print("account request failed internally")
			}
			v := map[string]any{"error": p.code, "message": p.msg}
			for k, a := range p.extra {
				v[k] = a
			}
			respond(w, p.status, v)
		}
	}
}
func body(w http.ResponseWriter, r *http.Request, v any) error {
	d := json.NewDecoder(http.MaxBytesReader(w, r.Body, 8192))
	if d.Decode(v) != nil || d.Decode(&struct{}{}) != io.EOF {
		return bad()
	}
	return nil
}
func remote(r *http.Request) string {
	host, _, e := net.SplitHostPort(r.RemoteAddr)
	if e != nil {
		return ""
	}
	return host
}
func (s *service) allow(ip string, auth bool) bool {
	if auth {
		return s.allowAt("auth:"+ip, 10)
	}
	return s.allowAt(ip, 30)
}

// allowAt spends one of the calls a caller may make per minute.
func (s *service) allowAt(ip string, cap float64) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	now := s.now()
	if now.Sub(s.sweep) > time.Minute {
		for k, v := range s.limits {
			if now.Sub(v.last) > 5*time.Minute {
				delete(s.limits, k)
			}
		}
		s.sweep = now
	}
	b, ok := s.limits[ip]
	if !ok {
		b.tokens = cap
	} else {
		b.tokens = min(cap, b.tokens+now.Sub(b.last).Minutes()*cap)
	}
	b.last = now
	ok = b.tokens >= 1
	if ok {
		b.tokens--
	}
	s.limits[ip] = b
	return ok
}
func (s *service) routes() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, r *http.Request) {
		_, secret := s.credentials()
		mode := "ready"
		if secret == "" || s.cfg.clientID == "" {
			mode = "setup"
		}
		respond(w, 200, map[string]any{"ok": true, "mode": mode, "version": version})
	})
	mux.HandleFunc("GET /v1/keys", func(w http.ResponseWriter, r *http.Request) {
		k, _ := s.credentials()
		rows := []map[string]string{}
		for id, key := range k.public {
			der, _ := x509.MarshalPKIXPublicKey(key)
			rows = append(rows, map[string]string{"kid": id, "alg": "RS256", "pem": string(pem.EncodeToMemory(&pem.Block{Type: "PUBLIC KEY", Bytes: der}))})
		}
		respond(w, 200, map[string]any{"keys": rows})
	})
	mux.HandleFunc("GET /v1/box-key", func(w http.ResponseWriter, r *http.Request) {
		k, _ := s.credentials()
		respond(w, 200, map[string]string{"box_pub": base64.StdEncoding.EncodeToString(k.boxPub[:])})
	})
	for route, fn := range map[string]endpoint{"GET /auth/discord/start": s.start, "GET /auth/discord/callback": s.callback, "POST /v1/auth/redeem": s.redeem, "POST /v1/session": s.refresh, "POST /v1/ticket": s.ticket, "POST /v1/logout": s.logout, "GET /v1/dev-channel": s.devChannel, "GET /v1/me": s.me, "POST /v1/me/name": s.rename, "GET /v1/me/matches": s.history, "GET /v1/me/matches/{id}": s.matchDetails, "GET /v1/me/settings": s.settings, "PUT /v1/me/settings": s.saveSettings, "GET /v1/revoked": s.revocations, "POST /v1/matches": s.match, "POST /v1/crashes": s.reportCrash, "GET /admin/crashes": s.adminCrashes, "GET /admin": s.adminPage, "POST /admin/api/{action}": s.adminAction, "GET /admin/cup": s.cupAdminPage, "GET /admin/cup/api/teams": s.cupAdminTeams, "GET /admin/cup/api/export": s.cupAdminExport, "POST /admin/cup/api/{action}": s.cupAdminAction} {
		mux.HandleFunc(route, handle(fn))
	}
	s.progressionRoutes(mux)
	s.socialRoutes(mux)
	s.profileRoutes(mux)
	s.reportsRoutes(mux)
	s.messagesRoutes(mux)
	s.rankedRoutes(mux)
	s.draftsRoutes(mux)
	s.purchaseRoutes(mux)
	s.releasesRoutes(mux)
	mux.HandleFunc("/cup/", s.cupHandler)
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		policy := "no-referrer"
		if r.URL.Path == "/admin" || strings.HasPrefix(r.URL.Path, "/admin/") {
			policy = "same-origin"
		}
		w.Header().Set("Referrer-Policy", policy)
		w.Header().Set("X-Content-Type-Options", "nosniff")
		w.Header().Set("X-Frame-Options", "DENY")
		auth := strings.HasPrefix(r.URL.Path, "/auth/") || strings.HasPrefix(r.URL.Path, "/v1/auth/")
		allowed := false
		if r.URL.Path == "/v1/social" {
			// Every open game asks every few seconds, often several in one home.
			allowed = s.allowAt("social:"+remote(r), 150)
		} else if r.URL.Path == "/v1/messages" || strings.HasPrefix(r.URL.Path, "/v1/messages/") {
			// Every open game asks every few seconds, more often with a chat open.
			allowed = s.allowAt("messages:"+remote(r), 240)
		} else if strings.HasPrefix(r.URL.Path, "/v1/ranked/") {
			// Clients in the queue ask every few seconds, often two in one home.
			allowed = s.allowAt("ranked:"+remote(r), 150)
		} else if strings.HasPrefix(r.URL.Path, "/v1/drafts") {
			// Everyone in a draft asks once a second, and both captains may
			// sit in one home.
			allowed = s.allowAt("drafts:"+remote(r), 300)
		} else if r.URL.Path == "/v1/me/purchase" || strings.HasPrefix(r.URL.Path, "/v1/paypal/") {
			// A game asks every few seconds while its player pays, and PayPal
			// sends all its events from a few addresses.
			allowed = s.allowAt("purchase:"+remote(r), 120)
		} else if strings.HasPrefix(r.URL.Path, "/v1/me/matches") {
			// Clicking through Match History asks once per match.
			allowed = s.allowAt("matches:"+remote(r), 90)
		} else {
			allowed = s.allow(remote(r), auth)
		}
		if !allowed {
			respond(w, 429, map[string]string{"error": "rate_limit", "message": "Please wait before trying again."})
			return
		}
		if auth {
			_, secret := s.credentials()
			if secret == "" || s.cfg.clientID == "" {
				respond(w, 503, map[string]string{"error": "setup", "message": "Discord sign-in is being configured."})
				return
			}
		}
		mux.ServeHTTP(w, r)
	})
}
func (s *service) transact(ctx context.Context, fn func(*sql.Tx) error) error {
	tx, e := s.db.BeginTx(ctx, nil)
	if e != nil {
		return e
	}
	defer tx.Rollback()
	if e = fn(tx); e != nil {
		return e
	}
	return tx.Commit()
}
func (s *service) redirectURI() string {
	return strings.TrimRight(s.cfg.publicURL, "/") + "/auth/discord/callback"
}
func loopback(port, state, key, value string) string {
	q := url.Values{"state": {state}, key: {value}}
	return "http://127.0.0.1:" + port + "/relay-auth?" + q.Encode()
}
