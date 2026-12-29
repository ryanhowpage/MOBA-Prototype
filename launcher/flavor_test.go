package main

import (
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"testing"

	"relaylauncher/updater"
)

func asSpectator(t *testing.T) {
	t.Helper()
	spectator.Store(true)
	t.Cleanup(func() { spectator.Store(false) })
}

// The Spectator app offers a build only when it has the spectator screens,
// and never offers Voyager Test.
func TestSpectatorNeedsAReadyBuild(t *testing.T) {
	asSpectator(t)
	a := NewApp(t.TempDir())
	if a.channels["vtest"] != nil || len(a.View().Versions) != 1 {
		t.Fatalf("wrong versions: %+v", a.View())
	}
	c := a.channels["main"]
	c.Manifest = &updater.Manifest{Version: "0.17", Files: []updater.File{{Path: "Game.exe"}}}
	a.update(func(v *View) { a.checked(v, c, describeCheck(c, nil, false)) })
	if v := a.View(); v.CanPress || v.Button != "Not Ready Yet" || v.Status != notReadyText || v.Versions[0].State != "Not Ready Yet" {
		t.Fatalf("an old build was offered: %+v", v)
	}
	c.Manifest.Features = []string{spectatorFeature}
	a.update(func(v *View) { a.checked(v, c, describeCheck(c, nil, false)) })
	if v := a.View(); !v.CanPress || v.Button != "Install" {
		t.Fatalf("a ready build was not offered: %+v", v)
	}
}

// The launcher never minds what a build can do.
func TestLauncherOpensEveryBuild(t *testing.T) {
	a := NewApp(t.TempDir())
	c := a.channels["main"]
	c.Manifest = &updater.Manifest{Version: "0.17"}
	if !opensHere(c) || c.ExtraArgs != nil || a.channels["vtest"] == nil {
		t.Fatal("the launcher took on the Spectator app's rules")
	}
}

func TestSpectatorStartsTheGameItsWay(t *testing.T) {
	if os.PathSeparator != '/' {
		t.Skip("needs a shell script as the game")
	}
	asSpectator(t)
	dir := t.TempDir()
	a := NewApp(dir)
	c := a.channels["main"]
	os.MkdirAll(c.InstallDir, 0o755)
	os.WriteFile(filepath.Join(c.InstallDir, "Game.exe"), []byte("#!/bin/sh\necho \"$@\" > said.tmp && mv said.tmp said\n"), 0o755)
	os.WriteFile(filepath.Join(c.InstallDir, ".relay-install.json"), []byte(`{"version":"1","exe":"Game.exe","args":["--own"],"channel":"main"}`), 0o644)
	if err := c.Launch(); err != nil {
		t.Fatal(err)
	}
	waitForExit(t, c)
	said, _ := os.ReadFile(filepath.Join(c.InstallDir, "said"))
	if got := strings.Fields(string(said)); !reflect.DeepEqual(got, []string{"--own", "--", "--spectator"}) {
		t.Fatalf("the game got %q", got)
	}
}

func TestSpectatorTesterCode(t *testing.T) {
	asSpectator(t)
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/channels/beta-tester42/manifest.json" {
			http.NotFound(w, r)
			return
		}
		fmt.Fprint(w, `{"channel":"beta"}`)
	}))
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	dir := t.TempDir()
	a := NewApp(dir)
	a.EnterCode("tester42")
	for _, app := range []*App{a, NewApp(dir)} {
		if v := app.View(); v.Channel != "beta" || !v.BetaUnlocked || app.channels["beta"].Path != updater.BetaPath("tester42") || len(v.Versions) != 2 {
			t.Fatalf("DEV code not applied: %+v", v)
		}
	}
	a.savePrefs("vtest")
	b := NewApp(dir)
	if v := b.View(); v.Channel != "main" || !v.BetaUnlocked || b.channels[v.Channel] == nil {
		t.Fatalf("unsupported saved channel: %+v", v)
	}
}

func TestSpectatorSignIn(t *testing.T) {
	asSpectator(t)
	srv := httptest.NewServer(http.NotFoundHandler())
	defer srv.Close()
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	for _, code := range []string{"tester42", ""} {
		a := NewApp(t.TempDir())
		a.accounts.Player = Player{ID: "1", Dev: code != ""}
		a.accounts.DevCode = code
		a.accountView("")
		if v := a.View(); v.Player.ID != "1" || v.BetaUnlocked != (code != "") || a.channels["beta"].Path != updater.BetaPath(code) || a.channels["vtest"] != nil {
			t.Fatalf("wrong access after sign-in: %+v", v)
		}
	}
}

func TestSpectatorRechecksBeforeInstallAndVerify(t *testing.T) {
	a, b := installedApp(t)
	b.version.Store(2)
	a.Refresh()
	asSpectator(t)
	for _, action := range []func(){a.Press, a.Verify} {
		action()
		if v := a.View(); v.Busy || v.CanPress || v.Button != "Not Ready Yet" || a.channels["main"].State().Version != "1" {
			t.Fatalf("incompatible update: %+v", v)
		}
	}
}
func TestVerifyRecordFailure(t *testing.T) {
	a, _ := installedApp(t)
	c := a.channels["main"]
	record := filepath.Join(c.InstallDir, updater.StateFile)
	s, err := os.ReadFile(record)
	if err != nil {
		t.Fatal(err)
	}
	if err = os.WriteFile(record, []byte(strings.Replace(string(s), `"1"`, `"0"`, 1)), 0644); err != nil {
		t.Fatal(err)
	}
	if err = os.Mkdir(record+".tmp", 0755); err != nil {
		t.Fatal(err)
	}
	a.Verify()
	if v := a.View(); v.Busy || !v.Bad || !strings.Contains(v.Status, "install record") {
		t.Fatalf("record failure: %+v", v)
	}
}
