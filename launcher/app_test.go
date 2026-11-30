package main

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"net/http"
	"net/http/httptest"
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
		case strings.HasSuffix(r.URL.Path, "/beta/manifest.json"):
			json.NewEncoder(w).Encode(m)
		case strings.HasSuffix(r.URL.Path, sha):
			w.Write([]byte(exe))
		default:
			http.NotFound(w, r)
		}
	}))
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	a := NewApp(t.TempDir())
	a.Pick("beta")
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
	a.Press()
	if v := a.View(); v.Button != "Running" {
		t.Fatalf("Play did not start the game: %+v", v)
	}
}
