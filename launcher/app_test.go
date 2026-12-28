package main

import (
	"context"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"path/filepath"
	"reflect"
	"runtime"
	"strconv"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"relaylauncher/updater"
)

func testGame(t *testing.T) (string, []string) {
	t.Helper()
	exe := "#!/bin/sh\nexit 0\n"
	var args []string
	if runtime.GOOS == "windows" {
		bin, err := os.ReadFile(os.Args[0])
		if err != nil {
			t.Fatal(err)
		}
		exe = string(bin)
		args = []string{"-test.run=^$"}
	}
	return exe, args
}

// Pressing the button on an out-of-date install only updates; the game
// starts on the next press (Play).
func TestUpdateDoesNotLaunch(t *testing.T) {
	exe, args := testGame(t)
	sum := sha256.Sum256([]byte(exe))
	sha := hex.EncodeToString(sum[:])
	m := updater.Manifest{Format: 1, Channel: "beta", Version: "b1", Exe: "Game.exe", Args: args,
		Files: []updater.File{{Path: "Game.exe", Size: int64(len(exe)), SHA256: sha}}}
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch {
		case strings.HasSuffix(r.URL.Path, "/channels/beta-tester42/manifest.json"):
			json.NewEncoder(w).Encode(m)
		case strings.HasSuffix(r.URL.Path, sha):
			w.Write([]byte(exe))
		default:
			http.NotFound(w, r)
		}
	}))
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	dir := t.TempDir()
	a := NewApp(dir)
	if v := a.View(); v.Channel != "main" || v.BetaUnlocked {
		t.Fatalf("BETA should start locked: %+v", v)
	}
	a.Pick("beta")
	if a.View().Channel != "main" {
		t.Fatal("picked BETA without a tester code")
	}
	a.EnterCode("wrong-code")
	if v := a.View(); v.BetaUnlocked || !v.Bad {
		t.Fatalf("a wrong code unlocked BETA: %+v", v)
	}
	a.EnterCode(" Tester42 ")
	if v := a.View(); !v.BetaUnlocked || v.Channel != "beta" {
		t.Fatalf("the right code did not unlock BETA: %+v", v)
	}
	// The code is remembered.
	if b := NewApp(dir); !b.View().BetaUnlocked || b.View().Channel != "beta" {
		t.Fatal("tester code not saved")
	}
	if v := a.View(); v.Button != "Install" || !v.CanPress {
		t.Fatalf("before install: %+v", v)
	}
	a.Press()
	v := a.View()
	if v.Button != "Play" || !v.CanPress || v.Installed != "b1" {
		t.Fatalf("after install: %+v", v)
	}
	if a.channels["beta"].Running() {
		t.Fatal("the game started without pressing Play")
	}
	// Damage the installed file without changing its size or time, so only
	// a full verify can spot it; Verify must repair it and not start the game.
	game := filepath.Join(dir, "games", "beta", "Game.exe")
	info, _ := os.Stat(game)
	os.WriteFile(game, append([]byte{exe[0] ^ 1}, []byte(exe[1:])...), 0o755)
	os.Chtimes(game, info.ModTime(), info.ModTime())
	a.Verify()
	if v := a.View(); v.Button != "Play" || !strings.Contains(v.Status, "Repaired 1") {
		t.Fatalf("verify did not repair: %+v", v)
	}
	if b, _ := os.ReadFile(game); string(b) != exe {
		t.Fatal("file not restored")
	}
	if a.channels["beta"].Running() {
		t.Fatal("verify started the game")
	}
	a.Verify()
	if v := a.View(); !strings.Contains(v.Status, "intact") {
		t.Fatalf("second verify: %+v", v)
	}
	a.Press()
	if v := a.View(); v.Button != "Running" {
		t.Fatalf("Play did not start the game: %+v", v)
	}
	waitForExit(t, a.channels["beta"])
}

// While a tester code is being checked the launcher is busy, so Play,
// Verify, the channel picker and a second code all wait for it.
func TestEnterCodeHoldsBusyDuringProbe(t *testing.T) {
	release := make(chan struct{})
	asked := make(chan struct{}, 1)
	m := updater.Manifest{Format: 1, Channel: "beta", Version: "b1", Exe: "Game.exe"}
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if strings.HasSuffix(r.URL.Path, "/channels/beta-tester42/manifest.json") {
			select {
			case asked <- struct{}{}:
			default:
			}
			<-release
			json.NewEncoder(w).Encode(m)
			return
		}
		http.NotFound(w, r)
	}))
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	a := NewApp(t.TempDir())
	done := make(chan struct{})
	go func() { a.EnterCode("tester42"); close(done) }()
	<-asked
	if v := a.View(); !v.Busy {
		t.Fatalf("not busy while the code is checked: %+v", v)
	}
	if a.claim(nil, func(v *View) {}) {
		t.Fatal("another action claimed the launcher during the code check")
	}
	a.Pick("main")
	go a.EnterCode("tester42") // returns at once: already busy
	close(release)
	<-done
	if v := a.View(); !v.BetaUnlocked || v.Channel != "beta" || v.Busy {
		t.Fatalf("after the code check: %+v", v)
	}
}

// "DEV BUILD" already says build; messages must not say "DEV BUILD build".
func TestDevBuildCopyNotDoubled(t *testing.T) {
	srv := httptest.NewServer(http.NotFoundHandler())
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	dir := t.TempDir()
	os.MkdirAll(filepath.Join(dir, "games"), 0o755)
	os.WriteFile(filepath.Join(dir, "games", "launcher-prefs.json"), []byte(`{"channel":"beta","beta_code":"tester42"}`), 0o644)
	a := NewApp(dir)
	a.Refresh()
	v := a.View()
	if v.Status != "The DEV BUILD has not been published yet." {
		t.Fatalf("status = %q", v.Status)
	}
	if strings.Contains(v.Status, "BUILD build") {
		t.Fatalf("doubled build: %q", v.Status)
	}
}

// A tester code the server rejects leaves the current channel's button as it was.
func TestRejectedCodeKeepsButton(t *testing.T) {
	srv := httptest.NewServer(http.NotFoundHandler())
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	a := NewApp(t.TempDir())
	a.update(func(v *View) { v.Busy, v.CanPress, v.Button = false, true, "Play Installed" })
	a.EnterCode("tester99")
	v := a.View()
	if v.Busy || !v.CanPress || !v.Bad || v.BetaUnlocked {
		t.Fatalf("after a rejected code: %+v", v)
	}
}

// The Voyager Test channel stays hidden until the DEV tester code is saved,
// then reads its own private folder (vtest-<code>) and installs on its own.
func TestVoyagerTestChannel(t *testing.T) {
	exe := "#!/bin/sh\nexit 0\n"
	sum := sha256.Sum256([]byte(exe))
	m := updater.Manifest{Format: 1, Channel: "vtest", Version: "vtest-abc1234", Exe: "Game.exe",
		Files: []updater.File{{Path: "Game.exe", Size: int64(len(exe)), SHA256: hex.EncodeToString(sum[:])}}}
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch {
		case strings.HasSuffix(r.URL.Path, "/channels/beta-tester42/manifest.json"):
			beta := m
			beta.Channel = "beta"
			json.NewEncoder(w).Encode(beta)
		case strings.HasSuffix(r.URL.Path, "/channels/vtest-tester42/manifest.json"):
			json.NewEncoder(w).Encode(m)
		default:
			http.NotFound(w, r)
		}
	}))
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	dir := t.TempDir()
	a := NewApp(dir)
	a.Pick("vtest")
	if a.View().Channel != "main" {
		t.Fatal("picked Voyager Test without a tester code")
	}
	a.EnterCode("tester42")
	a.Pick("vtest")
	v := a.View()
	if v.Channel != "vtest" || v.Label != "Voyager Test" || v.Latest != "vtest-abc1234" {
		t.Fatalf("Voyager Test not picked: %+v", v)
	}
	if got := a.channels["vtest"].InstallDir; got != filepath.Join(dir, "games", "vtest") {
		t.Fatalf("install folder %s", got)
	}
	if b := NewApp(dir); b.View().Channel != "vtest" {
		t.Fatal("Voyager Test pick not remembered")
	}
	a.Pick("nope")
	if a.View().Channel != "vtest" {
		t.Fatal("an unknown channel was picked")
	}
}

func waitForExit(t *testing.T, c *updater.Channel) {
	t.Helper()
	deadline := time.Now().Add(10 * time.Second)
	for c.Running() {
		if time.Now().After(deadline) {
			t.Fatal("child still running")
		}
		time.Sleep(10 * time.Millisecond)
	}
}
func TestSignOutCancelsPendingDEVLogin(t *testing.T) {
	service := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/v1/logout":
			w.WriteHeader(http.StatusNoContent)
		case "/v1/auth/redeem":
			json.NewEncoder(w).Encode(session{savedAccount: savedAccount{
				Refresh: "new", Player: Player{ID: "returning"},
			}, Token: "test"})
		default:
			http.NotFound(w, r)
		}
	}))
	defer service.Close()
	t.Setenv("RELAY_ACCOUNTS_URL", service.URL)
	dir := t.TempDir()
	a := NewApp(dir)
	if err := a.accounts.save(session{savedAccount: savedAccount{
		Refresh: "old", Player: Player{ID: "returning", ReauthForDev: true},
	}, Token: "test"}); err != nil {
		t.Fatal(err)
	}
	a.accountView("")
	opened := make(chan string, 1)
	finished := make(chan struct{})
	go func() {
		defer close(finished)
		a.signIn(func(u string) { opened <- u })
	}()
	defer a.cancelSignIn()
	var start string
	select {
	case start = <-opened:
	case <-finished:
		t.Fatal("sign-in ended before opening the browser")
	}
	u, err := url.Parse(start)
	if err != nil {
		t.Fatal(err)
	}
	a.signOut()
	// A late callback can race the listener closing. Either way it must
	// never restore the signed-out account in memory or on disk.
	q := u.Query()
	callback := "http://127.0.0.1:" + q.Get("port") + "/relay-auth?" + url.Values{
		"state": {q.Get("state")}, "code": {"test"},
	}.Encode()
	if resp, err := accountHTTP.Get(callback); err == nil {
		resp.Body.Close()
		if resp.StatusCode == http.StatusOK {
			t.Error("accepted callback after sign-out")
		}
	}
	select {
	case <-finished:
	case <-time.After(5 * time.Second):
		t.Fatal("pending login did not stop")
	}
	if v := a.View(); v.Waiting || v.Player.ID != "" || v.BetaUnlocked || newAccountClient(dir).Refresh != "" {
		t.Fatal("late DEV login restored signed-out account")
	}
}

// Pushes and manual builds share one manifest per channel. Protect the
// workflow-level lock against accidentally adding a checkout ref suffix.
func TestPublishConcurrencyByChannel(t *testing.T) {
	workflow, err := os.ReadFile("../.github/workflows/publish-launcher.yml")
	if err != nil {
		t.Fatal(err)
	}
	const group = `  group: publish-launcher-${{ inputs.mode == 'dry-run' && 'dry-run-' || '' }}${{ inputs.channel || (github.ref == 'refs/heads/main' && 'main' || 'beta') }}`
	yaml := strings.ReplaceAll(string(workflow), "\r\n", "\n")
	if !strings.Contains(yaml, "\nconcurrency:\n"+group+"\n") {
		t.Fatal("launcher publishes must share a lock per destination channel across refs")
	}
}

func TestAccountFlow(t *testing.T) {
	dir := t.TempDir()
	first, next, jwt := randomText(32), randomText(32), randomText(64)
	challenge := make(chan string, 1)
	code := randomText(32)
	service := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/v1/dev-channel" {
			if r.Header.Get("Authorization") != "Bearer "+jwt {
				t.Error("missing redeemed session")
				w.WriteHeader(403)
				return
			}
			json.NewEncoder(w).Encode(map[string]string{"code": "testgrant"})
			return
		}
		var data map[string]string
		if err := json.NewDecoder(r.Body).Decode(&data); err != nil {
			t.Error(err)
			http.Error(w, "invalid input", 400)
			return
		}
		token := first
		switch r.URL.Path {
		case "/v1/auth/redeem":
			hash := sha256.Sum256([]byte(data["verifier"]))
			if base64.RawURLEncoding.EncodeToString(hash[:]) != <-challenge || data["code"] != code {
				t.Error("invalid proof")
				http.Error(w, "invalid", 400)
				return
			}
		case "/v1/session":
			if data["refresh_token"] != first {
				t.Error("incorrect saved refresh token")
			}
			token = next
		default:
			http.NotFound(w, r)
			return
		}
		json.NewEncoder(w).Encode(session{savedAccount: savedAccount{Refresh: token, Player: Player{ID: "account", Name: "Voyager", Dev: true}}, Token: jwt, Lifetime: 86400})
	}))
	defer service.Close()
	t.Setenv("RELAY_ACCOUNTS_URL", service.URL)
	c := newAccountClient(dir)
	opened := make(chan string, 1)
	finished := make(chan error, 1)
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	go func() { finished <- c.login(ctx, func(u string) { opened <- u }) }()
	start, _ := url.Parse(<-opened)
	q := start.Query()
	challenge <- q.Get("challenge")
	callback := "http://127.0.0.1:" + q.Get("port") + "/relay-auth?"
	for _, state := range []string{randomText(16), q.Get("state")} {
		response, err := http.Get(callback + url.Values{"state": {state}, "code": {code}}.Encode())
		if err != nil {
			t.Fatal("callback unreachable")
		}
		io.Copy(io.Discard, response.Body)
		response.Body.Close()
		if (response.StatusCode == 200) != (state == q.Get("state")) {
			t.Fatal("unexpected callback outcome")
		}
	}
	if e := <-finished; e != nil {
		t.Fatal(e)
	}
	loaded := newAccountClient(dir)
	if !NewApp(dir).View().BetaUnlocked {
		t.Fatal("sign-in did not unlock DEV")
	}
	if loaded.Refresh != first {
		t.Fatal("redeemed account was not saved")
	}
	data, e := os.ReadFile(loaded.path)
	if e != nil {
		t.Fatal(e)
	}
	if runtime.GOOS == "windows" && strings.Contains(string(data), first) {
		t.Fatal("stored refresh token was plaintext")
	}
	if runtime.GOOS != "windows" {
		info, e := os.Stat(loaded.path)
		if e != nil || info.Mode().Perm() != 0600 {
			t.Fatal("account permissions")
		}
	}
	env, msg := loaded.play()
	if msg != "" || env[0] != "RELAY_SESSION_TOKEN="+jwt || env[1] != "RELAY_ACCOUNTS_URL="+service.URL || newAccountClient(dir).Refresh != next {
		t.Fatal("rotation or launch environment failed")
	}
	ctx2, stop := context.WithTimeout(context.Background(), 30*time.Millisecond)
	defer stop()
	if err := c.login(ctx2, func(string) {}); err != context.DeadlineExceeded {
		t.Fatal("timeout did not cancel login")
	}
}
func TestAccountLaunchEnv(t *testing.T) {
	if dest := os.Getenv("RELAY_TEST_ENV_OUTPUT"); dest != "" {
		if os.Getenv("RELAY_SESSION_TOKEN") != "" && os.Getenv("RELAY_ACCOUNTS_URL") != "" {
			if err := os.WriteFile(dest, []byte("present"), 0600); err != nil {
				t.Fatal(err)
			}
		}
		return
	}
	dir := t.TempDir()
	bin, err := os.ReadFile(os.Args[0])
	if err != nil {
		t.Fatal(err)
	}
	exe := "game.exe"
	if err = os.WriteFile(filepath.Join(dir, exe), bin, 0700); err != nil {
		t.Fatal(err)
	}
	state, _ := json.Marshal(updater.State{Exe: exe, Args: []string{"-test.run=^TestAccountLaunchEnv$"}})
	if err = os.WriteFile(filepath.Join(dir, updater.StateFile), state, 0600); err != nil {
		t.Fatal(err)
	}
	output := filepath.Join(dir, "result")
	t.Setenv("RELAY_TEST_ENV_OUTPUT", output)
	c := updater.Channel{InstallDir: dir}
	if err = c.Launch("RELAY_SESSION_TOKEN="+randomText(32), "RELAY_ACCOUNTS_URL=http://127.0.0.1"); err != nil {
		t.Fatal(err)
	}
	waitForExit(t, &c)
	if b, e := os.ReadFile(output); e != nil || string(b) != "present" {
		t.Fatal("child did not receive account environment")
	}
}

func TestAccountPlayFallbacks(t *testing.T) {
	for _, status := range []int{401, 403, 0} {
		t.Run(strconv.Itoa(status), func(t *testing.T) {
			service := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				w.WriteHeader(status)
				json.NewEncoder(w).Encode(map[string]string{"message": "Account banned until tomorrow."})
			}))
			t.Cleanup(service.Close)
			if status == 0 {
				service.Close()
			}
			t.Setenv("RELAY_ACCOUNTS_URL", service.URL)
			c := newAccountClient(t.TempDir())
			err := c.save(session{savedAccount: savedAccount{Refresh: randomText(32), Player: Player{ID: "account"}}, Token: randomText(64), Lifetime: 3600})
			if err != nil {
				t.Fatal(err)
			}
			env, msg := c.play()
			want := map[int]string{401: "Please sign in again.", 403: "Account banned until tomorrow.", 0: "Account server unreachable: online servers may refuse you."}
			if env[0] != "RELAY_SESSION_TOKEN=" || msg != want[status] {
				t.Fatal("incorrect offline fallback")
			}
			_, err = os.Stat(c.path)
			if (status == 401) != os.IsNotExist(err) {
				t.Fatal("unexpected on-disk sign-in state")
			}
		})
	}
}

func TestProfileSessionInvalidated(t *testing.T) {
	for _, revoked := range []bool{false, true} {
		t.Run(strconv.FormatBool(revoked), func(t *testing.T) {
			fresh := session{savedAccount: savedAccount{Refresh: randomText(32), Player: Player{ID: "account"}}, Token: randomText(32), Lifetime: 86400}
			service := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				switch r.URL.Path {
				case "/v1/session":
					if revoked {
						w.WriteHeader(401)
						return
					}
					json.NewEncoder(w).Encode(fresh)
				case "/v1/me/matches":
					if r.Header.Get("Authorization") != "Bearer "+fresh.Token {
						w.WriteHeader(401)
						return
					}
					json.NewEncoder(w).Encode([]Match{{Map: "Prime"}})
				default:
					t.Error("unexpected account request")
					w.WriteHeader(400)
				}
			}))
			defer service.Close()
			t.Setenv("RELAY_ACCOUNTS_URL", service.URL)
			a := NewApp(t.TempDir())
			old := fresh
			old.Token = randomText(32)
			old.Refresh = randomText(32)
			if e := a.accounts.save(old); e != nil {
				t.Fatal(e)
			}
			a.profile(true, "A\tPilot")
			if a.View().AccountMessage == "" {
				t.Fatal("internal tab accepted")
			}
			a.profile(false, "")
			v := a.View()
			if revoked {
				if v.Player.ID != "" || v.AccountMessage != "Please sign in again." {
					t.Fatal("revoked account still signed in")
				}
			} else if len(v.Matches) != 1 || v.AccountMessage != "" {
				t.Fatal("profile did not recover")
			}
			ctx, stop := context.WithCancel(context.Background())
			stop()
			if e := a.accounts.request(ctx, "/v1/auth/redeem", map[string]string{}, "", nil); e != context.Canceled {
				t.Fatal("lost cancellation")
			}
		})
	}
}

func TestAccountDEVAccess(t *testing.T) {
	for _, manual := range []bool{false, true} {
		t.Run(strconv.FormatBool(manual), func(t *testing.T) {
			dir := t.TempDir()
			const code = "rolegrant"
			token := randomText(32)
			var dev atomic.Bool
			dev.Store(true)
			var grants, grantFailure atomic.Int32
			srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				switch r.URL.Path {
				case "/v1/session":
					json.NewEncoder(w).Encode(session{savedAccount: savedAccount{Refresh: randomText(32), Player: Player{ID: "tester", Dev: dev.Load(), ReauthForDev: !dev.Load()}}, Token: token, Lifetime: 86400})
				case "/v1/dev-channel":
					if !dev.Load() || r.Method != "GET" || r.Header.Get("Authorization") != "Bearer "+token {
						t.Error("unexpected DEV grant request")
						w.WriteHeader(403)
						return
					}
					if status := grantFailure.Load(); status != 0 {
						w.WriteHeader(int(status))
						return
					}
					grants.Add(1)
					json.NewEncoder(w).Encode(map[string]string{"code": code})
				default:
					http.NotFound(w, r)
				}
			}))
			defer srv.Close()
			t.Setenv("RELAY_ACCOUNTS_URL", srv.URL)
			t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
			a := NewApp(dir)
			if manual {
				a.manualCode = "manualgrant"
				a.setBetaCode(a.manualCode)
				a.savePrefs("main")
			}
			if err := a.accounts.save(session{savedAccount: savedAccount{Refresh: randomText(32), Player: Player{ID: "initial"}}, Token: "initial"}); err != nil {
				t.Fatal(err)
			}
			refresh := func() {
				t.Helper()
				if err := a.accounts.refresh(context.Background()); err != nil {
					t.Fatal(err)
				}
				a.accountView("")
			}
			refresh()
			if !a.View().BetaUnlocked || a.View().Player.ReauthForDev || grants.Load() != 1 {
				t.Fatal("role grant was not applied")
			}
			effective := code
			if manual {
				effective = "manualgrant"
			}
			if a.channels["beta"].ServerPath() != updater.BetaPath(effective) || a.channels["vtest"].ServerPath() != updater.VoyagerTestPath(effective) {
				t.Fatal("private channel paths were not configured")
			}
			a.Pick("vtest")
			a = NewApp(dir)
			if a.View().Channel != "vtest" || !a.View().BetaUnlocked {
				t.Fatal("grant did not survive restart")
			}
			if !manual && a.loadPrefs().BetaCode != "" {
				t.Fatal("account grant became a typed tester code")
			}
			installed := filepath.Join(dir, "games", "vtest", "installed.txt")
			if err := os.MkdirAll(filepath.Dir(installed), 0700); err != nil {
				t.Fatal(err)
			}
			if err := os.WriteFile(installed, []byte("installed"), 0600); err != nil {
				t.Fatal(err)
			}
			grantFailure.Store(503)
			refresh()
			if a.accounts.DevCode != code || a.View().Channel != "vtest" {
				t.Fatal("transient grant failure erased access")
			}
			grantFailure.Store(403)
			refresh()
			if a.accounts.DevCode != "" || a.View().AccountMessage == "" {
				t.Fatal("denied grant was retained")
			}
			grantFailure.Store(0)
			refresh()
			a.Pick("vtest")
			dev.Store(false)
			a = NewApp(dir)
			a.Start(false)
			v := a.View()
			if v.BetaUnlocked != manual || !v.Player.ReauthForDev || grants.Load() != 2 {
				t.Fatal("revocation or reauth state incorrect")
			}
			wantChannel := "main"
			if manual {
				wantChannel = "vtest"
			}
			if v.Channel != wantChannel || NewApp(dir).View().Channel != wantChannel {
				t.Fatal("selected channel was not reconciled")
			}
			if _, err := os.Stat(installed); err != nil {
				t.Fatal("installed files were removed")
			}
		})
	}
}

// The first manifest request can be held while a second request finishes.
type buildServer struct {
	version       atomic.Int32
	pause         atomic.Bool
	pauseDownload atomic.Bool
	asked         chan struct{}
	release       chan struct{}
	broken        atomic.Bool // game file downloads fail
}

func installedApp(t *testing.T) (*App, *buildServer) {
	t.Helper()
	exe, args := testGame(t)
	sum := sha256.Sum256([]byte(exe))
	game := updater.File{Path: "Game.exe", Size: int64(len(exe)), SHA256: hex.EncodeToString(sum[:])}
	b := &buildServer{asked: make(chan struct{}), release: make(chan struct{})}
	b.version.Store(1)
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if strings.HasPrefix(r.URL.Path, "/objects/") && b.pauseDownload.Swap(false) {
			close(b.asked)
			select {
			case <-b.release:
			case <-r.Context().Done():
				return
			}
		}
		if b.broken.Load() && strings.HasPrefix(r.URL.Path, "/objects/") {
			http.Error(w, "down", http.StatusServiceUnavailable)
			return
		}
		if strings.HasSuffix(r.URL.Path, game.SHA256) {
			io.WriteString(w, exe)
			return
		}
		if r.URL.Path != "/channels/main/manifest.json" {
			for i := 1; i <= 4; i++ {
				data := strings.Repeat("x", i)
				h := sha256.Sum256([]byte(data))
				if strings.HasSuffix(r.URL.Path, hex.EncodeToString(h[:])) {
					io.WriteString(w, data)
					return
				}
			}
			http.NotFound(w, r)
			return
		}
		n := int(b.version.Load())
		if b.pause.Swap(false) {
			close(b.asked)
			select {
			case <-b.release:
			case <-time.After(5 * time.Second):
				return
			case <-r.Context().Done():
				return
			}
		}
		if n == 0 {
			http.NotFound(w, r)
			return
		}
		v := strconv.Itoa(n)
		h := sha256.Sum256([]byte(strings.Repeat("x", n)))
		json.NewEncoder(w).Encode(updater.Manifest{Format: 1, Channel: "main", Version: v, Exe: game.Path, Args: args,
			Notes: []updater.Note{{Title: v}}, News: &updater.News{Headline: v},
			Files: []updater.File{game, {Path: "build.txt", Size: int64(n), SHA256: hex.EncodeToString(h[:])}}})
	}))
	t.Cleanup(srv.Close)
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	a := NewApp(t.TempDir())
	a.Refresh()
	a.Press()
	if v := a.View(); v.Button != "Play" || v.Installed != "1" {
		t.Fatalf("setup: %+v", v)
	}
	return a, b
}

func TestPlayOffersUpdateAndInstallChecksAgain(t *testing.T) {
	a, b := installedApp(t)
	c := a.channels["main"]
	b.version.Store(2)
	a.Press()
	if v := a.View(); v.Button != "Update" || !v.CanPress || v.Installed != "1" || v.Latest != "2" || !strings.Contains(v.Status, updater.SizeText(2)) || !strings.Contains(v.Status, "newer") || c.Running() {
		t.Fatalf("stale play: %+v", v)
	}
	b.version.Store(3)
	a.Press()
	got, err := os.ReadFile(filepath.Join(c.InstallDir, "build.txt"))
	if v := a.View(); err != nil || string(got) != "xxx" || v.Installed != "3" || v.Latest != "3" || v.Button != "Play" || c.Running() {
		t.Fatalf("stale update: %+v, file %q, %v", v, got, err)
	}
	b.version.Store(4)
	a.Press()
	b.version.Store(3)
	a.Press()
	if v := a.View(); v.Button != "Play" || v.Busy || c.Running() {
		t.Fatalf("withdrawn update launched: %+v", v)
	}
}

func TestDisconnectedPlay(t *testing.T) {
	a, _ := installedApp(t)
	c := a.channels["main"]
	a.mu.Lock()
	c.BaseURL = ""
	a.mu.Unlock()
	a.Press()
	if v := a.View(); v.Button != "Running" {
		t.Fatalf("disconnected Play: %+v", v)
	}
	waitForExit(t, c)
}

func TestOfflinePlayAndUpdate(t *testing.T) {
	a, b := installedApp(t)
	b.version.Store(2)
	a.Press()
	b.version.Store(0)
	a.Press()
	if v := a.View(); v.Button != "Play Installed" || !v.CanPress || !v.Bad || v.Busy {
		t.Fatalf("unpublished update: %+v", v)
	}
	a.Press()
	if v := a.View(); v.Button != "Running" {
		t.Fatalf("offline Play Installed: %+v", v)
	}
	waitForExit(t, a.channels["main"])
}

func TestPlayManifestTimeout(t *testing.T) {
	a, b := installedApp(t)
	a.manifestTimeout = 150 * time.Millisecond
	b.pause.Store(true)
	defer close(b.release)
	start := time.Now()
	a.Press()
	select {
	case <-b.asked:
	default:
		t.Fatal("Play skipped the manifest")
	}
	if v := a.View(); v.Button != "Running" || time.Since(start) > 3*time.Second {
		t.Fatalf("slow Play: %+v after %s", v, time.Since(start))
	}
	waitForExit(t, a.channels["main"])
}

func TestQuietCheck(t *testing.T) {
	a, b := installedApp(t)
	before := a.View()
	a.quietCheck()
	if !reflect.DeepEqual(before, a.View()) {
		t.Fatal("unchanged check replaced the install message")
	}
	b.version.Store(0)
	a.quietCheck()
	if !reflect.DeepEqual(before, a.View()) {
		t.Fatal("failed check changed the view")
	}
	a.Refresh()
	if a.View().Button != "Play Installed" {
		t.Fatal("expected offline play")
	}
	b.version.Store(1)
	a.quietCheck()
	if v := a.View(); v.Button != "Play" || v.Bad {
		t.Fatalf("did not recover: %+v", v)
	}
	b.version.Store(2)
	a.quietInterval = 10 * time.Millisecond
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	go func() { defer close(done); a.watchUpdates(ctx) }()
	defer func() { cancel(); <-done }()
	for end := time.Now().Add(3 * time.Second); a.View().Button != "Update" && time.Now().Before(end); {
		time.Sleep(5 * time.Millisecond)
	}
	v := a.View()
	if v.Button != "Update" || v.Busy || v.Latest != "2" || v.News == nil || v.News.Headline != "2" || len(v.Notes) != 1 || v.Notes[0].Title != "2" || !strings.Contains(v.Versions[0].State, updater.SizeText(2)) {
		t.Fatalf("quiet update: %+v", v)
	}
}

func TestPressDuringQuietCheck(t *testing.T) {
	a, b := installedApp(t)
	b.version.Store(2)
	b.pause.Store(true)
	done := make(chan struct{})
	go func() { defer close(done); a.quietCheck() }()
	select {
	case <-b.asked:
	case <-time.After(3 * time.Second):
		close(b.release)
		t.Fatal("probe did not start")
	}
	if v := a.View(); v.Button != "Play" || v.Busy || v.News == nil || v.News.Headline != "1" {
		t.Errorf("probe flickered: %+v", v)
	}
	b.version.Store(3)
	a.Press()
	pressed := a.View()
	close(b.release)
	<-done
	if pressed.Button != "Update" || pressed.Latest != "3" || !reflect.DeepEqual(pressed, a.View()) {
		t.Fatalf("click dropped or stale result applied: %+v -> %+v", pressed, a.View())
	}
}

// Damage that keeps a file's size and time is only seen by Verify, so Try
// Again after a failed repair must look for it the same way.
func TestTryAgainFinishesRepair(t *testing.T) {
	a, b := installedApp(t)
	c := a.channels["main"]
	file := filepath.Join(c.InstallDir, "build.txt")
	info, err := os.Stat(file)
	if err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(file, []byte("y"), 0o644); err != nil {
		t.Fatal(err)
	}
	if err := os.Chtimes(file, info.ModTime(), info.ModTime()); err != nil {
		t.Fatal(err)
	}
	b.broken.Store(true)
	a.Verify()
	if v := a.View(); v.Button != "Try Again" {
		t.Fatalf("failed repair: %+v", v)
	}
	b.broken.Store(false)
	a.Press()
	got, _ := os.ReadFile(file)
	if v := a.View(); string(got) != "x" || v.Button != "Play" || v.Busy || c.Running() {
		t.Fatalf("not repaired: file %q, %+v", got, v)
	}
}

func TestMissingFileIsNotANewerBuild(t *testing.T) {
	a, _ := installedApp(t)
	c := a.channels["main"]
	if err := os.Remove(filepath.Join(c.InstallDir, "build.txt")); err != nil {
		t.Fatal(err)
	}
	a.Press()
	if v := a.View(); v.Button != "Update" || strings.Contains(v.Status, "newer") || c.Running() {
		t.Fatalf("missing file: %+v", v)
	}
}

func TestAccountDuringPress(t *testing.T) {
	service := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/v1/logout" {
			w.WriteHeader(204)
			return
		}
		json.NewEncoder(w).Encode(session{savedAccount: savedAccount{Refresh: "new", Player: Player{ID: "player"}}, Token: "session"})
	}))
	defer service.Close()
	t.Setenv("RELAY_ACCOUNTS_URL", service.URL)
	a, b := installedApp(t)
	b.version.Store(2)
	a.Refresh()
	b.pauseDownload.Store(true)
	done := make(chan struct{})
	go func() { defer close(done); a.Press() }()
	defer func() { close(b.release); <-done }()
	select {
	case <-b.asked:
	case <-time.After(time.Second):
		t.Fatal("Press did not start")
	}
	wait := func(id string) {
		t.Helper()
		for end := time.Now().Add(time.Second); time.Now().Before(end); time.Sleep(time.Millisecond) {
			if v := a.View(); !v.Waiting && v.Player.ID == id {
				return
			}
		}
		t.Fatal("account view blocked by Press")
	}
	opened := make(chan string, 1)
	login := func() { a.signIn(func(u string) { opened <- u }) }
	go login()
	var u *url.URL
	select {
	case start := <-opened:
		u, _ = url.Parse(start)
	case <-time.After(2 * time.Second):
		t.Fatal("sign-in did not start")
	}
	q := u.Query()
	resp, err := accountHTTP.Get("http://127.0.0.1:" + q.Get("port") + "/relay-auth?code=test&state=" + q.Get("state"))
	if err != nil {
		t.Fatal(err)
	}
	resp.Body.Close()
	wait("player")
	go login()
	select {
	case <-opened:
	case <-time.After(time.Second):
		t.Fatal("second sign-in blocked")
	}
	go a.signOut()
	canceled := make(chan struct{})
	go func() { a.cancelSignIn(); a.cancelSignIn(); close(canceled) }()
	select {
	case <-canceled:
	case <-time.After(time.Second):
		t.Fatal("cancel blocked")
	}
	wait("")
}

func TestSharedRefresh(t *testing.T) {
	var current atomic.Int32
	service := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var body map[string]string
		json.NewDecoder(r.Body).Decode(&body)
		if body["refresh_token"] != strconv.Itoa(int(current.Load())) {
			w.WriteHeader(401)
			return
		}
		json.NewEncoder(w).Encode(session{savedAccount: savedAccount{Refresh: strconv.Itoa(int(current.Add(1))), Player: Player{ID: "one"}}, Token: "token"})
	}))
	defer service.Close()
	t.Setenv("RELAY_ACCOUNTS_URL", service.URL)
	dir := t.TempDir()
	a := newAccountClient(dir)
	if err := a.save(session{savedAccount: savedAccount{Refresh: "0", Player: Player{ID: "one"}}, Token: "token"}); err != nil {
		t.Fatal(err)
	}
	b := newAccountClient(dir)
	for _, c := range []*accountClient{a, b, a} {
		if _, msg := c.play(); msg != "" {
			t.Fatal(msg)
		}
	}
	if err := a.clear(); err != nil {
		t.Fatal(err)
	}
	if _, msg := b.play(); msg == "" || current.Load() != 3 || b.Refresh != "" {
		t.Fatal("reused a removed sign-in")
	}
}

func TestFirstCheckRetry(t *testing.T) {
	a := NewApp(t.TempDir())
	for _, err := range []error{io.ErrUnexpectedEOF, updater.ErrNotPublished} {
		a.checked(&a.view, a.channels["main"], checkResult{err: err})
		if v := a.View(); v.CanPress != (err != updater.ErrNotPublished) || v.CanPress && v.Button != "Try Again" {
			t.Fatal(v.Button, v.CanPress)
		}
	}
}

func TestStartupAndCodeDeadlines(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		select {
		case <-r.Context().Done():
		case <-time.After(2 * time.Second):
		}
	}))
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	a := NewApp(t.TempDir())
	a.manifestTimeout = 50 * time.Millisecond
	start := time.Now()
	a.Start(true)
	a.EnterCode("tester42")
	if time.Since(start) > time.Second || a.View().Busy {
		t.Fatal("JSON requests exceeded deadline")
	}
}

func TestSelfUpdateWarningSurvivesCheck(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { w.WriteHeader(503) }))
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	a := NewApp(t.TempDir())
	a.Start(true)
	v := a.View()
	if !strings.Contains(v.Status, "503") || !strings.Contains(v.Status, "Could not update this app.") {
		t.Fatal(v.Status)
	}
}

func TestRefreshSaveFailure(t *testing.T) {
	dir := t.TempDir()
	c := newAccountClient(dir)
	initial := session{savedAccount: savedAccount{Refresh: "0", Player: Player{ID: "one"}}, Token: "token"}
	if err := c.save(initial); err != nil {
		t.Fatal(err)
	}
	games := filepath.Dir(c.path)
	var calls atomic.Int32
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		n := int(calls.Add(1))
		var body map[string]string
		json.NewDecoder(r.Body).Decode(&body)
		if body["refresh_token"] != strconv.Itoa(n-1) {
			t.Errorf("replayed refresh on call %d", n)
			w.WriteHeader(401)
			return
		}
		// Block writes after the shared token was read, leaving its old file intact.
		if n <= 2 {
			if err := os.Rename(games, games+".saved"); err != nil {
				t.Error(err)
			}
			if err := os.WriteFile(games, nil, 0600); err != nil {
				t.Error(err)
			}
		}
		next := initial
		next.Refresh = strconv.Itoa(n)
		json.NewEncoder(w).Encode(next)
	}))
	defer srv.Close()
	c.base = srv.URL
	for range 2 {
		_, msg := c.play()
		if msg == "" || strings.Contains(msg, dir) {
			t.Errorf("save warning: %q", msg)
		}
		if err := os.Remove(games); err != nil {
			t.Fatal(err)
		}
		if err := os.Rename(games+".saved", games); err != nil {
			t.Fatal(err)
		}
	}
	if _, msg := c.play(); msg != "" || newAccountClient(dir).Refresh != "3" {
		t.Fatalf("retry: %q, refresh %q", msg, c.Refresh)
	}
}

func TestVerifyManifestTimeout(t *testing.T) {
	a, b := installedApp(t)
	a.manifestTimeout = 150 * time.Millisecond
	b.pause.Store(true)
	defer close(b.release)
	start := time.Now()
	a.Verify()
	if v := a.View(); v.Busy || !v.CanPress || v.Button != "Play Installed" || time.Since(start) > 3*time.Second {
		t.Fatalf("after timeout: %+v", v)
	}
}

func TestChangedTesterCode(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/channels/beta-new-code/manifest.json" {
			http.NotFound(w, r)
			return
		}
		json.NewEncoder(w).Encode(updater.Manifest{Format: 1, Channel: "beta", Version: "new", Exe: "Game.exe", Files: []updater.File{{Path: "Game.exe", Size: 1, SHA256: strings.Repeat("a", 64)}}})
	}))
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	for _, mode := range []string{"signed", "grant", "later", "manual"} {
		t.Run(mode, func(t *testing.T) {
			a := NewApp(t.TempDir())
			a.manualCode = "old-code"
			a.setBetaCode(a.manualCode)
			a.accounts.Player = Player{ID: "one", Dev: true}
			if mode == "grant" {
				a.accounts.DevCode = "new-code"
			}
			a.accountView("")
			a.Pick("beta")
			if mode != "grant" && !a.View().ReplaceCode {
				t.Fatal("replacement unavailable")
			}
			switch mode {
			case "later":
				a.accounts.DevCode = "new-code"
				a.accountView("")
			case "manual", "signed":
				if mode == "manual" {
					a.accounts.Player = Player{}
					a.accountView("")
				}
				a.EnterCode("new-code")
			}
			if v := a.View(); v.Latest != "new" || !v.CanPress || v.ReplaceCode {
				t.Fatalf("replacement failed: %+v", v)
			}
			want := "new-code"
			if mode == "grant" || mode == "later" {
				want = ""
			}
			if a.loadPrefs().BetaCode != want {
				t.Fatal("wrong persisted tester code")
			}
		})
	}
}
