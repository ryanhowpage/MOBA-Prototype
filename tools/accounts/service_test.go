package main

import (
	"bytes"
	"compress/gzip"
	"context"
	"crypto"
	"crypto/rand"
	"crypto/rsa"
	"crypto/sha256"
	"crypto/x509"
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"encoding/pem"
	"fmt"
	"golang.org/x/crypto/nacl/box"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

type fixture struct {
	t            *testing.T
	s            *service
	h            http.Handler
	time         time.Time
	ip           int
	roleCase     atomic.Value
	refreshCalls atomic.Int32
	discordID    atomic.Value
	discordName  string
}

func setup(t *testing.T, ready bool) *fixture {
	t.Helper()
	f := &fixture{t: t, time: time.Unix(1800000000, 0), discordName: "Sky Pilot"}
	f.roleCase.Store("member")
	f.discordID.Store("1234")
	credential, access := randomToken(24), randomToken(24)
	fake := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/oauth2/token":
			id, p, ok := r.BasicAuth()
			if !ok || id != "fixture" || p != credential || r.Method != "POST" {
				http.Error(w, "invalid", 400)
				return
			}
			refresh := "first"
			if r.FormValue("grant_type") == "refresh_token" {
				count := f.refreshCalls.Add(1)
				if count == 1 && r.FormValue("refresh_token") != "first" || count > 1 && r.FormValue("refresh_token") != "rotated" {
					http.Error(w, "bad refresh", 400)
					return
				}
				switch f.roleCase.Load() {
				case "invalid":
					respond(w, 400, map[string]string{"error": "invalid_grant"})
					return
				case "down":
					w.WriteHeader(503)
					return
				}
				refresh = "rotated"
			} else if r.FormValue("redirect_uri") != "https://accounts.example/auth/discord/callback" {
				http.Error(w, "invalid redirect", 400)
				return
			}
			respond(w, 200, map[string]string{"access_token": access, "refresh_token": refresh, "scope": discordScope})
		case "/users/@me/guilds/111/member":
			if r.Header.Get("Authorization") != "Bearer "+access {
				w.WriteHeader(401)
				return
			}
			roles := []string{"222"}
			switch f.roleCase.Load() {
			case "without":
				roles = []string{}
			case "absent":
				w.WriteHeader(404)
				return
			case "member-down":
				w.WriteHeader(503)
				return
			}
			respond(w, 200, map[string][]string{"roles": roles})
		case "/users/@me":
			if r.Header.Get("Authorization") != "Bearer "+access {
				w.WriteHeader(401)
				return
			}
			respond(w, 200, map[string]string{"id": f.discordID.Load().(string), "username": "pilot", "global_name": f.discordName})
		default:
			w.WriteHeader(404)
		}
	}))
	t.Cleanup(fake.Close)
	cfg := config{guildID: "111", roleID: "222", dir: t.TempDir(), publicURL: "https://accounts.example", clientID: "fixture", discordAPI: fake.URL, authorize: fake.URL + "/authorize", admins: list("1234"), servers: list("127.0.0.1")}
	var e error
	f.s, e = openService(cfg)
	if e != nil {
		t.Fatal(e)
	}
	f.s.now = func() time.Time { return f.time }
	t.Cleanup(func() { f.s.db.Close() })
	if ready {
		plain, _ := json.Marshal(map[string]string{"discord_client_secret": credential, "relay_beta_code": "fixture-code"})
		cipher, e := box.SealAnonymous(nil, plain, &f.s.keys.boxPub, rand.Reader)
		if e != nil {
			t.Fatal(e)
		}
		if e = os.WriteFile(filepath.Join(cfg.dir, "secrets.sealed"), cipher, 0600); e != nil {
			t.Fatal(e)
		}
		f.s.reloadSecrets()
	}
	f.h = f.s.routes()
	return f
}
func (f *fixture) request(method, path, token string, data any) *httptest.ResponseRecorder {
	f.t.Helper()
	var b bytes.Buffer
	if data != nil {
		if e := json.NewEncoder(&b).Encode(data); e != nil {
			f.t.Fatal(e)
		}
	}
	r := httptest.NewRequest(method, path, &b)
	f.ip++
	r.RemoteAddr = fmt.Sprintf("192.0.2.%d:1234", f.ip)
	if strings.HasPrefix(path, "/v1/matches") || path == "/v1/draft-matches" {
		r.RemoteAddr = "127.0.0.1:1234"
	}
	if token != "" {
		r.Header.Set("Authorization", "Bearer "+token)
	}
	w := httptest.NewRecorder()
	f.h.ServeHTTP(w, r)
	return w
}
func expect(t *testing.T, w *httptest.ResponseRecorder, status int) {
	t.Helper()
	if w.Code != status {
		t.Fatalf("expected HTTP %d, got %d", status, w.Code)
	}
}

type sessionResult struct {
	Refresh string  `json:"refresh_token"`
	JWT     string  `json:"session_token"`
	Account account `json:"account"`
}

func (f *fixture) handoff() (string, string) {
	f.t.Helper()
	state, v := randomToken(16), randomToken(32)
	q := url.Values{"state": {state}, "challenge": {challenge(v)}, "port": {"4567"}}
	w := f.request("GET", "/auth/discord/start?"+q.Encode(), "", nil)
	expect(f.t, w, 302)
	u, e := url.Parse(w.Header().Get("Location"))
	if e != nil || u.Query().Get("scope") != discordScope || u.Query().Get("state") == state {
		f.t.Fatal("OAuth request contract")
	}
	nonce := u.Query().Get("state")
	w = f.request("GET", "/auth/discord/callback?code="+randomToken(16)+"&state="+nonce, "", nil)
	expect(f.t, w, 302)
	dest, e := url.Parse(w.Header().Get("Location"))
	if e != nil || dest.Host != "127.0.0.1:4567" || dest.Path != "/relay-auth" || dest.Query().Get("state") != state {
		f.t.Fatal("loopback contract")
	}
	return dest.Query().Get("code"), v
}
func (f *fixture) login() sessionResult {
	f.t.Helper()
	code, v := f.handoff()
	return f.take(f.request("POST", "/v1/auth/redeem", "", map[string]string{"code": code, "verifier": v}))
}
func (f *fixture) take(w *httptest.ResponseRecorder) sessionResult {
	f.t.Helper()
	expect(f.t, w, 200)
	var s sessionResult
	if json.Unmarshal(w.Body.Bytes(), &s) != nil || len(s.Refresh) != 43 || s.JWT == "" || len(s.Account.ID) != 14 {
		f.t.Fatal("invalid session response")
	}
	return s
}
func TestFlowAndPublishedKey(t *testing.T) {
	f := setup(t, true)
	code, v := f.handoff()
	post := func(v string) *httptest.ResponseRecorder {
		return f.request("POST", "/v1/auth/redeem", "", map[string]string{"code": code, "verifier": v})
	}
	expect(t, post(randomToken(32)), 401)
	s := f.take(post(v))
	expect(t, post(v), 401)
	w := f.request("GET", "/v1/keys", "", nil)
	var keys struct {
		Keys []struct{ Kid, Alg, PEM string }
	}
	if json.Unmarshal(w.Body.Bytes(), &keys) != nil || len(keys.Keys) != 1 {
		t.Fatal("public keys")
	}
	p := strings.Split(s.JWT, ".")
	if len(p) != 3 {
		t.Fatal("JWT format")
	}
	var header map[string]string
	h, _ := raw64.DecodeString(p[0])
	if json.Unmarshal(h, &header) != nil || header["kid"] != keys.Keys[0].Kid || header["alg"] != "RS256" || header["typ"] != "JWT" {
		t.Fatal("header")
	}
	b, _ := pem.Decode([]byte(keys.Keys[0].PEM))
	pk, e := x509.ParsePKIXPublicKey(b.Bytes)
	if e != nil {
		t.Fatal(e)
	}
	sum := sha256.Sum256([]byte(p[0] + "." + p[1]))
	sig, _ := base64.RawURLEncoding.DecodeString(p[2])
	if rsa.VerifyPKCS1v15(pk.(*rsa.PublicKey), crypto.SHA256, sum[:], sig) != nil {
		t.Fatal("signature")
	}
	var c claims
	payload, _ := raw64.DecodeString(p[1])
	if json.Unmarshal(payload, &c) != nil || c.Iss != "relay-accounts" || c.Sub != s.Account.ID || c.Name != "Sky Pilot" || c.Did != f.discordID.Load().(string) || c.Iat != f.time.Unix() || c.Exp-c.Iat != 86400 || c.Ver != 1 {
		t.Fatal("claims")
	}
	expect(t, f.request("GET", "/v1/me", s.JWT, nil), 200)
	if e = rotate(f.s.cfg.dir); e != nil {
		t.Fatal(e)
	}
	f.s.reloadSigning()
	expect(t, f.request("GET", "/v1/me", s.JWT, nil), 200)
	if len(f.s.keys.public) != 2 {
		t.Fatal("rotation lost public key")
	}
}
func TestNamesRefreshBan(t *testing.T) {
	f := setup(t, true)
	a := f.login()
	f.discordID.Store("5678")
	b := f.login()
	if b.Account.Name != "Sky Pilot 2" {
		t.Fatal("name collision")
	}
	name := func(s sessionResult, n string) *httptest.ResponseRecorder {
		return f.request("POST", "/v1/me/name", s.JWT, map[string]string{"display_name": n})
	}
	expect(t, name(a, "!"), 400)
	expect(t, name(a, "sky pilot 2"), 409)
	newName := f.take(name(a, "  New   Pilot  "))
	if newName.Account.Name != "New Pilot" {
		t.Fatal("canonical name")
	}
	expect(t, name(newName, "Another"), 403)
	f.time = f.time.Add(24 * time.Hour)
	rot := func(tok string) *httptest.ResponseRecorder {
		return f.request("POST", "/v1/session", "", map[string]string{"refresh_token": tok})
	}
	fresh := f.take(rot(newName.Refresh))
	fresh = f.take(name(fresh, "Another"))
	expect(t, rot(newName.Refresh), 401)
	expect(t, rot(fresh.Refresh), 401)
	f.discordID.Store("1234")
	a = f.login()
	if e := f.s.act(context.Background(), "cli", "ban", actionArgs{ID: a.Account.ID, Reason: "fixture reason", Duration: "7d"}); e != nil {
		t.Fatal(e)
	}
	query := url.Values{"port": {"4321"}, "state": {randomToken(16)}, "challenge": {challenge(randomToken(32))}}
	start := f.request("GET", "/auth/discord/start?"+query.Encode(), "", nil)
	expect(t, start, 302)
	dest, err := url.Parse(start.Header().Get("Location"))
	if err != nil {
		t.Fatal(err)
	}
	refused := f.request("GET", "/auth/discord/callback?code="+randomToken(16)+"&state="+dest.Query().Get("state"), "", nil)
	expect(t, refused, 403)
	if !strings.Contains(refused.Body.String(), "fixture reason") || refused.Header().Get("Location") != "" {
		t.Fatal("banned Discord account must not receive a handoff")
	}
	w := rot(a.Refresh)
	expect(t, w, 403)
	if !strings.Contains(w.Body.String(), "fixture reason") {
		t.Fatal("ban reason missing")
	}
	expect(t, f.request("GET", "/v1/me", a.JWT, nil), 403)
	w = f.request("GET", "/v1/revoked", "", nil)
	var rev struct {
		Banned []string
		After  map[string]int64 `json:"valid_after"`
	}
	if json.Unmarshal(w.Body.Bytes(), &rev) != nil || len(rev.Banned) != 1 || rev.Banned[0] != a.Account.ID || rev.After[a.Account.ID] < f.time.Unix() {
		t.Fatal("revocation state")
	}
	if e := f.s.act(context.Background(), "cli", "unban", actionArgs{ID: a.Account.ID}); e != nil {
		t.Fatal(e)
	}
	expect(t, f.request("GET", "/v1/me", a.JWT, nil), 401)
}
func TestReportsAndBackup(t *testing.T) {
	f := setup(t, true)
	a := f.login()
	m := map[string]any{"match_id": "090f6ea5-cf93-43a8-84dd-2249abed22f1", "instance": "beta", "finished_at": "2026-12-10T18:10:12", "map": "prime", "team_size": 5, "duration_seconds": 100, "winner": 1, "protocol": 109, "teams": []any{map[string]any{"team": 1, "players": []any{map[string]any{"name": "Kite", "account": a.Account.ID, "kills": 3}, map[string]string{"name": "Duplicate", "account": a.Account.ID}, map[string]string{"name": "Unknown", "account": "missing"}, map[string]string{"name": "Bot"}}}}}
	req := httptest.NewRequest("POST", "/v1/matches", nil)
	req.Header.Set("X-Forwarded-For", "127.0.0.1")
	w := httptest.NewRecorder()
	f.h.ServeHTTP(w, req)
	expect(t, w, 403)
	expect(t, f.request("POST", "/v1/matches", "", m), 201)
	expect(t, f.request("POST", "/v1/matches", "", m), 200)
	w = f.request("GET", "/v1/me/matches?limit=500", a.JWT, nil)
	var rows []struct {
		Won     bool
		Voyager string
		Kills   int
	}
	if json.Unmarshal(w.Body.Bytes(), &rows) != nil || len(rows) != 1 || !rows[0].Won || rows[0].Kills != 3 || rows[0].Voyager != "Kite" {
		t.Fatal("match history")
	}
	if e := f.s.backup("20261210"); e != nil {
		t.Fatal(e)
	}
	// Only the compressed copy stays, readable by the service alone.
	files, e := os.ReadDir(filepath.Join(f.s.cfg.dir, "backups"))
	if e != nil || len(files) != 1 || files[0].Name() != "accounts-20261210.db.gz" {
		t.Fatal(files, e)
	}
	if info, e := files[0].Info(); e != nil || info.Mode().Perm() != 0600 {
		t.Fatal(info, e)
	}
}

// Plain backups from before the compression count as the day's copy and as
// part of the 14, and leftovers of a stopped backup don't block the next one.
func TestBackupKeepsNewest(t *testing.T) {
	f := setup(t, true)
	dir := filepath.Join(f.s.cfg.dir, "backups")
	if e := os.MkdirAll(dir, 0700); e != nil {
		t.Fatal(e)
	}
	put := func(name string) {
		if e := os.WriteFile(filepath.Join(dir, name), []byte("old"), 0600); e != nil {
			t.Fatal(e)
		}
	}
	for day := 1; day <= 10; day++ {
		put(fmt.Sprintf("accounts-202612%02d.db", day))
	}
	put("accounts-20261211.db.partial")
	put("accounts-20261211.db.gz.partial")
	for day := 10; day <= 16; day++ {
		if e := f.s.backup(fmt.Sprintf("202612%02d", day)); e != nil {
			t.Fatal(e)
		}
	}
	files, e := os.ReadDir(dir)
	if e != nil || len(files) != 14 {
		t.Fatal(files, e)
	}
	for i, file := range files {
		want := fmt.Sprintf("accounts-202612%02d.db", i+3)
		if i+3 > 10 {
			want += ".gz"
		}
		if file.Name() != want {
			t.Fatal(file.Name(), want)
		}
	}
}

// The copy runs beside an open write and holds only what was saved before it.
func TestBackupBesideWrite(t *testing.T) {
	f := setup(t, true)
	if _, e := f.s.db.Exec("INSERT INTO pending_auth(nonce,expires_at) VALUES('saved',1)"); e != nil {
		t.Fatal(e)
	}
	tx, e := f.s.db.Begin()
	if e != nil {
		t.Fatal(e)
	}
	defer tx.Rollback()
	if _, e = tx.Exec("INSERT INTO pending_auth(nonce,expires_at) VALUES('unsaved',1)"); e != nil {
		t.Fatal(e)
	}
	done := make(chan error, 1)
	go func() { done <- f.s.backup("20261210") }()
	select {
	case e = <-done:
		if e != nil {
			t.Fatal(e)
		}
	case <-time.After(20 * time.Second):
		t.Fatal("the backup waited for the open write")
	}
	if e = tx.Commit(); e != nil {
		t.Fatal(e)
	}
	packed, e := os.Open(filepath.Join(f.s.cfg.dir, "backups", "accounts-20261210.db.gz"))
	if e != nil {
		t.Fatal(e)
	}
	defer packed.Close()
	z, e := gzip.NewReader(packed)
	if e != nil {
		t.Fatal(e)
	}
	plain, e := io.ReadAll(z)
	if e != nil {
		t.Fatal(e)
	}
	restored := filepath.Join(t.TempDir(), "accounts.db")
	if e = os.WriteFile(restored, plain, 0600); e != nil {
		t.Fatal(e)
	}
	db, e := sql.Open("sqlite", restored)
	if e != nil {
		t.Fatal(e)
	}
	defer db.Close()
	var state, nonces string
	if e = db.QueryRow("PRAGMA integrity_check").Scan(&state); e != nil || state != "ok" {
		t.Fatal(state, e)
	}
	if e = db.QueryRow("SELECT GROUP_CONCAT(nonce) FROM pending_auth").Scan(&nonces); e != nil || nonces != "saved" {
		t.Fatal(nonces, e)
	}
}
func TestMatchHistoryChannel(t *testing.T) {
	f := setup(t, true)
	a := f.player()
	main := f.play("main", a.Account.ID, 0, 30, nil)
	dev := f.play("beta", a.Account.ID, 1, 30, nil)
	const path = "/v1/me/matches"
	for query, want := range map[string][]string{
		"":                        {dev, main},
		"?channel=dev":            {dev},
		"?channel=main&limit=1":   {main},
		"?channel=main&details=1": {main},
	} {
		w := f.request("GET", path+query, a.JWT, nil)
		expect(t, w, 200)
		var rows []map[string]any
		if json.Unmarshal(w.Body.Bytes(), &rows) != nil || len(rows) != len(want) {
			t.Fatal(query, w.Body.String())
		}
		for i, id := range want {
			if rows[i]["match_id"] != id {
				t.Fatal(query, rows)
			}
		}
	}
	expect(t, f.request("GET", path+"?channel=nope", a.JWT, nil), 400)
	expect(t, f.request("GET", path+"/"+dev+"?channel=main", a.JWT, nil), 404)
	expect(t, f.request("GET", path+"/"+dev+"?channel=dev", a.JWT, nil), 200)
	expect(t, f.request("GET", path+"/"+dev, a.JWT, nil), 200)
}

func TestMatchHistoryRejoined(t *testing.T) {
	for _, winner := range []int{1, 0} {
		f := setup(t, true)
		f.noMissions()
		a := f.player()
		id := f.play("beta", a.Account.ID, winner, 30, func(me, other map[string]any) {
			left, active := me, other
			if winner == 0 {
				left, active = other, me
			}
			left["account"], left["left"], left["human"] = a.Account.ID, true, false
			active["account"], active["name"], active["kills"], active["level"] = a.Account.ID, "Kite", 7, 15
		})
		for _, query := range []string{"", "?details=1"} {
			w := f.request("GET", "/v1/me/matches"+query, a.JWT, nil)
			var rows []map[string]any
			if json.Unmarshal(w.Body.Bytes(), &rows) != nil || len(rows) != 1 || rows[0]["won"] != true || rows[0]["voyager"] != "Kite" || rows[0]["kills"] != 7.0 || query != "" && rows[0]["level"] != 15.0 {
				t.Fatal(w.Body.String())
			}
		}
		w := f.request("GET", "/v1/me/matches/"+id, a.JWT, nil)
		var got struct {
			Teams []struct{ Players []map[string]any }
		}
		if json.Unmarshal(w.Body.Bytes(), &got) != nil || len(got.Teams) != 2 || got.Teams[winner].Players[0]["you"] != true || got.Teams[1-winner].Players[0]["you"] != false {
			t.Fatal(w.Body.String())
		}
		if v := f.progress("GET", devProgress, a.JWT, nil, 200); v.XP != 300 {
			t.Fatal("winning seat", v.XP)
		}
	}
}

func TestMatchHistoryDetails(t *testing.T) {
	f := setup(t, true)
	a := f.login()
	id := "090f6ea5-cf93-43a8-84dd-2249abed22f2"
	me := map[string]any{"name": "Kite", "champion": "res://data/kite.tres", "account": a.Account.ID, "human": true, "kills": 3, "level": 14, "cs": 90, "monsters": 8, "items": []string{"ion_lance", ""}, "ace": true, "card": []any{"founder", "", 9}, "damage_to_champions": []float64{10, 20, 0}}
	bot := map[string]any{"name": "Glass", "human": false, "mvp": true}
	guest := map[string]any{"name": "Rime", "human": true}
	m := map[string]any{"match_id": id, "instance": "beta", "finished_at": "2026-12-10T18:10:12", "map": "delta", "team_size": 3, "duration_seconds": 100, "winner": 1, "protocol": 143, "placement": []int{1, 0, 2}, "replay": "replay_x.rrep",
		"teams": []any{map[string]any{"team": 0, "players": []any{me}}, map[string]any{"team": 1, "players": []any{bot, guest}}}}
	expect(t, f.request("POST", "/v1/matches", "", m), 201)
	var rows []map[string]any
	w := f.request("GET", "/v1/me/matches", a.JWT, nil)
	if json.Unmarshal(w.Body.Bytes(), &rows) != nil || len(rows) != 1 || rows[0]["items"] != nil {
		t.Fatal("the short list changed: " + w.Body.String())
	}
	w = f.request("GET", "/v1/me/matches?details=1", a.JWT, nil)
	rows = nil
	if json.Unmarshal(w.Body.Bytes(), &rows) != nil || rows[0]["replay"] != "replay_x.rrep" || rows[0]["place"] != 2.0 || rows[0]["level"] != 14.0 || rows[0]["protocol"] != 143.0 || rows[0]["ace"] != true || rows[0]["champion"] != "res://data/kite.tres" || len(rows[0]["items"].([]any)) != 2 {
		t.Fatal("detailed list: " + w.Body.String())
	}
	w = f.request("GET", "/v1/me/matches/"+id, a.JWT, nil)
	expect(t, w, 200)
	var got struct {
		Winner int
		Teams  []struct {
			Team, Place int
			Players     []map[string]any
		}
	}
	if json.Unmarshal(w.Body.Bytes(), &got) != nil || got.Winner != 1 || len(got.Teams) != 2 || got.Teams[0].Place != 2 || got.Teams[1].Place != 1 {
		t.Fatal("match details: " + w.Body.String())
	}
	mine, others := got.Teams[0].Players[0], got.Teams[1].Players
	if mine["you"] != true || mine["bot"] != false || mine["player"] == "" || mine["kills"] != 3.0 || others[0]["bot"] != true || others[0]["mvp"] != true || others[1]["bot"] != false || others[1]["you"] != false {
		t.Fatal("players: " + w.Body.String())
	}
	if strings.Contains(w.Body.String(), a.Account.ID) || mine["card"] != nil {
		t.Fatal("an account ID or card leaked")
	}
	expect(t, f.request("GET", "/v1/me/matches/"+id, "", nil), 401)
	expect(t, f.request("GET", "/v1/me/matches/090f6ea5-cf93-43a8-84dd-2249abed22f3", a.JWT, nil), 404)
	// A match somebody else played looks the same as one that doesn't exist.
	if _, e := f.s.db.Exec("DELETE FROM match_players WHERE match_id=?", id); e != nil {
		t.Fatal(e)
	}
	expect(t, f.request("GET", "/v1/me/matches/"+id, a.JWT, nil), 404)
}
func TestSetupAndLimits(t *testing.T) {
	f := setup(t, false)
	for _, path := range []string{"/auth/discord/start", "/auth/discord/callback", "/v1/auth/redeem"} {
		expect(t, f.request("GET", path, "", nil), 503)
	}
	for _, path := range []string{"/healthz", "/v1/keys", "/v1/box-key"} {
		expect(t, f.request("GET", path, "", nil), 200)
	}
	for i := 0; i < 11; i++ {
		req := httptest.NewRequest("GET", "/auth/discord/start", nil)
		w := httptest.NewRecorder()
		f.h.ServeHTTP(w, req)
		if i == 10 {
			expect(t, w, 429)
		}
	}
}
