package main

import (
	"bytes"
	"crypto/sha256"
	"encoding/binary"
	"encoding/hex"
	"encoding/json"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"relaylauncher/updater"
)

// variant writes a value the way Godot's store_var does.
func variant(v any) []byte {
	var b bytes.Buffer
	u32 := func(n int) { binary.Write(&b, binary.LittleEndian, uint32(n)) }
	text := func(s string) {
		u32(len(s))
		b.WriteString(s)
		b.Write(make([]byte, (4-len(s)%4)%4))
	}
	switch v := v.(type) {
	case string:
		u32(4)
		text(v)
	case int:
		u32(2)
		u32(v)
	case []string: // Array[String], with its type written down
		u32(28 | 1<<16)
		u32(4)
		u32(len(v))
		for _, s := range v {
			b.Write(variant(s))
		}
	case map[string]any:
		u32(27)
		u32(len(v))
		for k, x := range v {
			b.Write(variant(k))
			b.Write(variant(x))
		}
	}
	return b.Bytes()
}

func writeReplay(t *testing.T, path string, header map[string]any) {
	t.Helper()
	var b bytes.Buffer
	for _, v := range []any{"RRREPLAY", 2, header} {
		one := variant(v)
		binary.Write(&b, binary.LittleEndian, uint32(len(one)))
		b.Write(one)
	}
	b.WriteString("chunks follow")
	if err := os.WriteFile(path, b.Bytes(), 0o644); err != nil {
		t.Fatal(err)
	}
}

func cupHeader() map[string]any {
	return map[string]any{"protocol": 149, "build": "Patch 0.18 · ad9a973 · protocol 149", "map": "delta", "map_name": "The Delta",
		"team_size": 3, "team_count": 3, "team_names": []string{"Nova Nine", "St. Elmo", "Iron Comets"}, "started_at": "2026-12-26T17:30:00"}
}

func TestReadsAReplayHeader(t *testing.T) {
	p := filepath.Join(t.TempDir(), "a.rrep")
	writeReplay(t, p, cupHeader())
	r, err := ReadReplay(p)
	if err != nil {
		t.Fatal(err)
	}
	if r.Protocol != 149 || r.Commit() != "ad9a973" || r.Patch() != "0.18" {
		t.Fatalf("read %+v", r)
	}
	if got := title(r); got != "The Delta 3v3v3 · Nova Nine vs St. Elmo vs Iron Comets" {
		t.Fatal(got)
	}
	if !r.Started.Equal(time.Date(2026, 12, 26, 17, 30, 0, 0, time.UTC)) {
		t.Fatal(r.Started)
	}
}

func TestRefusesFilesThatAreNotReplays(t *testing.T) {
	good := filepath.Join(t.TempDir(), "good.rrep")
	writeReplay(t, good, cupHeader())
	whole, _ := os.ReadFile(good)
	for name, data := range map[string][]byte{"empty": nil, "text": []byte("hello, this is only text"),
		"cut short": whole[:60], "huge size": {0xFF, 0xFF, 0xFF, 0xFF, 4, 0, 0, 0}} {
		p := filepath.Join(t.TempDir(), "bad.rrep")
		os.WriteFile(p, data, 0o644)
		if _, err := ReadReplay(p); err == nil {
			t.Errorf("%s was read as a replay", name)
		}
	}
}

func TestRefusesImpossibleTeams(t *testing.T) {
	for _, key := range []string{"team_count", "team_size"} {
		h := cupHeader()
		h[key] = 1 << 28
		p := filepath.Join(t.TempDir(), "odd.rrep")
		writeReplay(t, p, h)
		if _, err := ReadReplay(p); err == nil {
			t.Errorf("a replay with a huge %s was read", key)
		}
	}
}

func TestPicksTheBuildThatPlaysAReplay(t *testing.T) {
	b := func(channel, version, commit string, protocol, day int) Build {
		return Build{Channel: channel, Version: version, Commit: commit, Protocol: protocol,
			Published: time.Date(2026, 12, day, 0, 0, 0, 0, time.UTC).Format(time.RFC3339)}
	}
	r := Replay{Protocol: 149, Build: "Patch 0.18 · ad9a973 · protocol 149", Started: time.Date(2026, 12, 26, 17, 0, 0, 0, time.UTC)}
	older, near, later := b("beta", "0.18.80", "1111111", 149, 24), b("beta", "0.18.89", "2222222", 149, 26), b("beta", "0.18.93", "3333333", 149, 28)
	exact := b("beta", "0.18.90", "ad9a973-dirty", 149, 28)
	vtest, other := b("vtest", "vtest-1", "4444444", 149, 25), b("main", "0.18", "ad9a973", 150, 26)
	for _, c := range []struct {
		name   string
		builds []Build
		want   string
	}{
		{"its own code", []Build{older, near, exact, later}, "0.18.90"},
		{"the newest from before the match", []Build{later, older, near}, "0.18.89"},
		{"the first after it", []Build{b("beta", "0.18.95", "5555555", 149, 30), later}, "0.18.93"},
		{"DEV over Voyager Test", []Build{vtest, later}, "0.18.93"},
		{"Voyager Test when it's alone", []Build{other, vtest}, "vtest-1"},
		{"never another protocol", []Build{other}, ""},
	} {
		got := ""
		if p := pick(c.builds, r); p != nil {
			got = p.Version
		}
		if got != c.want {
			t.Errorf("%s: picked %q, want %q", c.name, got, c.want)
		}
	}
}

// server is a storage folder with one LIVE build whose "game" is a script that
// writes down what it was started with.
func server(t *testing.T, protocol int) (base string) {
	t.Helper()
	root := t.TempDir()
	game := "#!/bin/sh\n{ echo \"$RELAY_REPLAY\"; echo \"$XDG_DATA_HOME\"; cat override.cfg; ls; } > \"$RELAY_TEST_OUT\"\n"
	sum := sha256.Sum256([]byte(game))
	hash := hex.EncodeToString(sum[:])
	put := func(p string, b []byte) {
		full := filepath.Join(root, filepath.FromSlash(p))
		os.MkdirAll(filepath.Dir(full), 0o755)
		os.WriteFile(full, b, 0o644)
	}
	put("objects/"+hash[:2]+"/"+hash, []byte(game))
	index, _ := json.Marshal(map[string]any{"format": 1, "builds": []map[string]any{{"channel": "main", "version": "0.17", "commit": "659eb90",
		"protocol": protocol, "published": "2026-12-21T21:33:07Z", "exe": "MOBA.exe", "args": []string{},
		"files": []map[string]any{{"path": "MOBA.exe", "size": len(game), "sha256": hash}}}}})
	put("channels/archive/index.json", index)
	return "file:///" + strings.TrimPrefix(filepath.ToSlash(root), "/")
}

func startApp(t *testing.T, base string) (*App, string) {
	t.Helper()
	t.Setenv("RELAY_LAUNCHER_URL", base)
	home := t.TempDir()
	t.Setenv("XDG_DATA_HOME", home)
	t.Setenv("APPDATA", home)
	game := filepath.Join(gameData(), "Ryan's Relay")
	replays := filepath.Join(game, "replays")
	os.MkdirAll(replays, 0o755)
	os.WriteFile(filepath.Join(game, "keybinds.cfg"), []byte("mine"), 0o644)
	return NewApp(t.TempDir()), replays
}

func TestDownloadsTheVersionOnceAndOpensTheReplayInIt(t *testing.T) {
	if os.PathSeparator == '\\' {
		t.Skip("the stand-in game is a shell script")
	}
	app, replays := startApp(t, server(t, 134))
	out := filepath.Join(t.TempDir(), "out")
	t.Setenv("RELAY_TEST_OUT", out)
	replay := filepath.Join(replays, "replay_1.rrep")
	h := cupHeader()
	h["protocol"], h["build"] = 134, "Patch 0.17 · 659eb90 · protocol 134"
	writeReplay(t, replay, h)

	app.Refresh()
	if v := app.View(); len(v.Rows) != 1 || !v.Rows[0].Can || !strings.HasSuffix(v.Rows[0].State, "to download") {
		t.Fatalf("list: %+v", v)
	}
	app.Watch(replay)
	if v := app.View(); v.Bad || v.Rows[0].State != "Ready" {
		t.Fatalf("after opening: %+v", v)
	}
	for i := 0; i < 100; i++ {
		app.mu.Lock()
		closed := app.playing == nil
		app.mu.Unlock()
		if closed {
			break
		}
		time.Sleep(20 * time.Millisecond)
	}
	said, _ := os.ReadFile(out)
	data := filepath.Join(app.dir, "data")
	for _, want := range []string{replay + "\n", data + "\n", "ReplayOpener=\"*/", "opener.gd"} {
		if !strings.Contains(string(said), want) {
			t.Errorf("the old version didn't get %q:\n%s", want, said)
		}
	}
	if b, _ := os.ReadFile(filepath.Join(data, "godot", "app_userdata", "Ryan's Relay", "keybinds.cfg")); string(b) != "mine" {
		t.Error("the player's keys weren't copied to the old version")
	}

	// The archive can be out of reach from now on.
	checkOfflineReady(t, app)

	app.DeleteVersions()
	if v := app.View(); v.Bad || v.Stored != "" || !strings.HasSuffix(v.Rows[0].State, "to download") {
		t.Fatalf("after deleting: %+v", v)
	}
	if _, err := os.Stat(replay); err != nil {
		t.Fatal("deleting the versions took the replay too")
	}
}

func TestSaysWhyAReplayCannotOpen(t *testing.T) {
	app, replays := startApp(t, server(t, 134))
	p := filepath.Join(replays, "dev.rrep")
	writeReplay(t, p, cupHeader())
	app.Refresh()
	if s := app.View().Rows[0].State; s != "Needs a tester code" {
		t.Fatal(s)
	}
	app.Watch(p)
	if v := app.View(); !v.Bad || v.Busy || !strings.Contains(v.Status, "tester code") {
		t.Fatalf("%+v", v)
	}
	app.EnterCode("wrong-code")
	if v := app.View(); !v.Bad || v.Unlocked {
		t.Fatalf("a wrong code was taken: %+v", v)
	}
}

func TestNoCodeIsTakenWhileTheServerIsOutOfReach(t *testing.T) {
	app, _ := startApp(t, "http://127.0.0.1:1")
	os.MkdirAll(app.dir, 0o755)
	for _, channel := range []string{"main", "beta", "vtest"} {
		os.WriteFile(filepath.Join(app.dir, "archive-"+channel+".json"), []byte(`{"format":1,"builds":[]}`), 0o644)
	}
	app.settings.Code = "right-code"
	if app.EnterCode("other-code") {
		t.Fatal("old unlock counted as a new success")
	}
	if v := app.View(); !v.Bad || app.settings.Code != "right-code" {
		t.Fatalf("took %q: %+v", app.settings.Code, v)
	}
}

func TestListsTheFolderOfAnOpenedReplay(t *testing.T) {
	app, _ := startApp(t, server(t, 134))
	folder := t.TempDir()
	writeReplay(t, filepath.Join(folder, "cup.rrep"), cupHeader())
	t.Chdir(folder)
	app.OpenFile("cup.rrep")
	t.Chdir(filepath.Dir(folder))
	again := NewApp(filepath.Dir(app.dir))
	again.Refresh()
	if len(again.View().Rows) != 1 {
		t.Fatalf("%+v", again.View())
	}
}

func TestDeleteChecksPlayingAfterClaim(t *testing.T) {
	app, _ := startApp(t, server(t, 134))
	dir := filepath.Join(app.dir, "builds")
	if err := os.MkdirAll(dir, 0755); err != nil {
		t.Fatal(err)
	}
	app.push = func(v View) {
		if v.Busy {
			app.mu.Lock()
			app.playing = &updater.Channel{}
			app.mu.Unlock()
		}
	}
	app.DeleteVersions()
	if _, err := os.Stat(dir); err != nil || app.View().Busy || !app.View().Bad {
		t.Fatal("deleted an active version or left busy")
	}
}

// The end-to-end shell fixture is unavailable on Windows. Install its files
// without launching them so the offline assertion also runs there.
func TestOfflineReady(t *testing.T) {
	app, folder := startApp(t, server(t, 134))
	h := cupHeader()
	h["protocol"] = 134
	writeReplay(t, filepath.Join(folder, "game.rrep"), h)
	app.Refresh()
	if len(app.builds) != 1 {
		t.Fatal("no build")
	}
	b := &app.builds[0]
	c := app.channel(b)
	if err := c.CheckBuild(b.manifest()); err != nil {
		t.Fatal(err)
	}
	if err := c.Update(nil); err != nil {
		t.Fatal(err)
	}
	checkOfflineReady(t, app)
}

func checkOfflineReady(t *testing.T, app *App) {
	t.Helper()
	// A missing file returns 404 (unpublished), not a network outage.
	offline := httptest.NewServer(nil)
	offline.Close()
	t.Setenv("RELAY_LAUNCHER_URL", offline.URL)
	again := NewApp(filepath.Dir(app.dir))
	again.Refresh()
	if v := again.View(); len(v.Rows) != 1 || v.Rows[0].State != "Ready" || v.Bad {
		t.Fatalf("offline: %+v", v)
	}
}

func TestOpenFileWaitsForClaim(t *testing.T) {
	app, _ := startApp(t, server(t, 134))
	if !app.claim("refreshing") {
		t.Fatal("already busy")
	}
	finished := make(chan struct{})
	go func() {
		app.OpenFile(filepath.Join(app.dir, "missing.rrep"))
		close(finished)
	}()
	select {
	case <-finished:
		t.Fatal("lost the request while busy")
	case <-time.After(150 * time.Millisecond):
	}
	app.done("", false)
	select {
	case <-finished:
		if v := app.View(); !v.Bad || v.Busy {
			t.Fatalf("missing replay was not reported: %+v", v)
		}
	case <-time.After(2 * time.Second):
		t.Fatal("did not resume")
	}
}
