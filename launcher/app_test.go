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
