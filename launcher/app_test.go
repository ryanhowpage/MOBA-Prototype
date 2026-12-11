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
	"runtime"
	"strconv"
	"strings"
	"testing"
	"time"

	"relaylauncher/updater"
)

// Pressing the button on an out-of-date install only updates; the game
// starts on the next press (Play).
func TestUpdateDoesNotLaunch(t *testing.T) {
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
func TestAccountFlow(t *testing.T) {
	dir := t.TempDir()
	first, next, jwt := randomText(32), randomText(32), randomText(64)
	challenge := make(chan string, 1)
	code := randomText(32)
	service := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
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
		json.NewEncoder(w).Encode(session{savedAccount: savedAccount{Refresh: token, Player: Player{ID: "account", Name: "Voyager"}}, Token: jwt, Lifetime: 86400})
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
