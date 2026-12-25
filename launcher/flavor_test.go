package main

import (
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
	if a.channels["vtest"] != nil || len(a.View().Versions) != 1 || a.View().App != "spectator" {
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
