package main

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"relaylauncher/updater"
)

// Pressing the button on an out-of-date install only updates; the game
// starts on the next press (Play).
func TestUpdateDoesNotLaunch(t *testing.T) {
	exe := "#!/bin/sh\nexit 0\n"
	sum := sha256.Sum256([]byte(exe))
	sha := hex.EncodeToString(sum[:])
	m := updater.Manifest{Format: 1, Channel: "beta", Version: "b1", Exe: "Game.exe",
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
	os.WriteFile(game, []byte(strings.Replace(exe, "exit 0", "exit 9", 1)), 0o755)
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
		case strings.HasSuffix(r.URL.Path, "/channels/beta-tester42/manifest.json"),
			strings.HasSuffix(r.URL.Path, "/channels/vtest-tester42/manifest.json"):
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
