package main

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

// Written by Godot 4.7.1 (its real layout), with everything a log could give
// away put into it.
const crashLog = `Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org
Vulkan 1.3.260 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 3060

DedicatedServer: chat [team] Zorblax (Rivet, Blue): meet me at the pub
DedicatedServer: Zorblax paused the match
ERROR: Cannot write C:\Users\Bob Smith\AppData\Roaming\x.txt
   at: push_error (core/variant/variant_utility.cpp:1023)
   GDScript backtrace (most recent call first):
       [0] _initialize (res://net/client_world.gd:4)
WARNING: no answer from 192.168.1.4:7777 or 2001:db8::ff00:42:8329 or play.example.com:7777
   at: push_warning (core/variant/variant_utility.cpp:1033)
ERROR: session eyJhbGciOiJSUzI1NiJ9.eyJzdWIiOiJib2IifQ.c2lnbmF0dXJl refused for Sky Pilot, mail bob@example.com
   at: push_error (core/variant/variant_utility.cpp:1023)
ERROR: refresh q8Zr3Kx0Vn2Lw7Tb5Yc1Df9Gh4Jm6Ps8Qa0Ue2Ri4Ot
ERROR: GET https://accounts.relaymoba.com/v1/me?token=abc failed
ERROR: can't write user://replays/Zorblax vs Bob.rly
SCRIPT ERROR: Invalid access to property or key 'Zorblax' on a base object of type 'Dictionary'.
   at: boom (res://visuals/fx_kits/a_rather_long_file_name_node_3d.gd:812)
ERROR: same thing
   at: tick (res://core/game.gd:12)
Zorblax said hi
DedicatedServer: chat [team] Zorblax (Rivet, Blue): Using Device: my phone 555
ERROR: Can't open 'C:/Users/O'Brien/AppData/x.cfg' (error 7).
ERROR: Can't open file "/home/O'Brien/x (1).cfg" now
ERROR: Can't resolve hostname: bobs-server.ddns.net
ERROR: friend 147167901663218910 or 1471679016632189105 is away
ERROR: Cannot open ..\..\Users\Pat\x.txt
ERROR: Node not found: "Lobby/Seats/Zorblax" (relative to "/root/O'Zorblax").
ERROR: Can't add child 'Zor'blax' to 'Quarkle', already has a parent 'Quarkle'.
ERROR: hello pobrien2 and SkyPilot
ERROR: Condition "!is_inside_tree()" is true. Returning: Transform3D()
ERROR: Failed loading resource: "res://art/x.png".
ERROR: same thing
   at: tick (res://core/game.gd:12)

================================================================
CrashHandlerException: Program crashed with signal 11
Engine version: Godot Engine v4.7.1.stable.official (a13da4feb8d8aefc283c3763d33a2f170a18d541)
Dumping the backtrace. Please include this when reporting the bug on: https://github.com/godotengine/godot/issues
[1] 7ff6a1b2c3d4 (TheRelay.exe+3f4d54a) - C:\Users\Bob Smith\games\main\TheRelay.exe [0x7ff6a1b2c3d4]
-- END OF C++ BACKTRACE --
================================================================
GDScript backtrace (most recent call first):
    [0] boom (res://visuals/ability_fx.gd:812)
-- END OF GDSCRIPT BACKTRACE --
================================================================
`

func TestReportLeavesOutPrivateThings(t *testing.T) {
	got := errorLines(crashLog, newScrubber([]string{"Bob Smith", "Bob", "Smith", "Sky Pilot", "O'Brien", "pobrien", ""}))
	for _, private := range []string{"Zorblax", "Bob", "Smith", "Sky", "pub", "chat", "192.168", "2001:", "8329", "example.com", "eyJ",
		"q8Zr3", "token", "Users", "AppData", "relaymoba", "C:", "Brien", "ddns", "14716", "Pat", "blax", "Quarkle", "Pilot", "obrien", "phone", "(1)"} {
		if strings.Contains(got, private) {
			t.Errorf("%q is in the report", private)
		}
	}
	for _, useful := range []string{"(res://net/client_world.gd:4)", "variant_utility.cpp:1023", "a_rather_long_file_name_node_3d.gd:812",
		"type 'Dictionary'", "(2 times)", `Condition "!is_inside_tree()" is true. Returning: Transform3D()`, `"res://art/x.png"`, "v4.7.1.stable.official", "Program crashed with signal 11", "TheRelay.exe+3f4d54a", "[0] boom (res://visuals/ability_fx.gd:812)"} {
		if !strings.Contains(got, useful) {
			t.Errorf("%q is missing from the report", useful)
		}
	}
	if t.Failed() {
		t.Log(got)
	}
	if c := graphicsCard(crashLog); c != "NVIDIA - NVIDIA GeForce RTX 3060" {
		t.Errorf("graphics card %q", c)
	}
	if long := errorLines(strings.Repeat("ERROR: "+strings.Repeat("é", 900)+"\n", 3)+strings.Repeat(crashLog, 400), newScrubber(nil)); len(long) > reportBytes {
		t.Errorf("the report is %d bytes", len(long))
	}
}

func TestExitCodes(t *testing.T) {
	for code, bad := range map[uint32]bool{0: false, 0x40010004: false, 0xC000013A: false, 1: true, 3: true, 0xC0000005: true, 0xE0000001: true} {
		if name, got := exitName(int(code)); got != bad || name == "" {
			t.Errorf("exit %#x: %q %v", code, name, got)
		}
	}
	// Windows gives large codes; Go keeps them positive on 64-bit.
	if name, _ := exitName(int(int32(-1073741819))); name != "0xC0000005 (access violation)" {
		t.Error(name)
	}
}

// crashApp is a launcher whose games write their logs under a test folder.
func crashApp(t *testing.T, accounts string) (*App, string) {
	t.Helper()
	srv := httptest.NewServer(http.NotFoundHandler())
	t.Cleanup(srv.Close)
	t.Setenv("RELAY_LAUNCHER_URL", srv.URL)
	t.Setenv("RELAY_ACCOUNTS_URL", accounts)
	t.Setenv("APPDATA", t.TempDir())
	dir := t.TempDir()
	os.MkdirAll(filepath.Join(dir, "games"), 0o755)
	return NewApp(dir), dir
}

func writeLog(t *testing.T, text string) {
	t.Helper()
	p := logPath("main")
	os.MkdirAll(filepath.Dir(p), 0o755)
	if err := os.WriteFile(p, []byte(text), 0o644); err != nil {
		t.Fatal(err)
	}
}

func TestCrashIsSentOnlyWhenAsked(t *testing.T) {
	var got []crashReport
	var firstID string
	fail := true
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/v1/crashes" || r.Header.Get("Authorization") != "" {
			t.Errorf("%s with sign-in %q", r.URL.Path, r.Header.Get("Authorization"))
		}
		var c crashReport
		json.NewDecoder(r.Body).Decode(&c)
		if fail {
			firstID = c.SubmissionID
			w.WriteHeader(502)
			return
		}
		if firstID == "" || c.SubmissionID != firstID {
			t.Errorf("retry changed submission ID: %q -> %q", firstID, c.SubmissionID)
		}
		got = append(got, c)
		w.WriteHeader(201)
		w.Write([]byte("{}"))
	}))
	defer srv.Close()
	a, _ := crashApp(t, srv.URL)
	a.accounts.token = "a-session"
	main := a.channels["main"]

	a.gameStarted(main)
	writeLog(t, crashLog)
	a.gameClosed(main, 0)
	if a.View().Crash != nil {
		t.Fatal("asked after a normal exit")
	}
	a.gameStarted(main)
	a.gameClosed(main, 0xC0000005)
	c := a.View().Crash
	if c == nil || c.Title != "The Game Crashed" || !strings.HasPrefix(c.When, "Main stopped working today at ") {
		t.Fatalf("question: %+v", c)
	}
	a.SkipCrash(c.ID, false)
	if a.View().Crash != nil || len(got) != 0 {
		t.Fatal("Don't Send")
	}

	a.gameStarted(main)
	a.gameClosed(main, 3)
	c = a.View().Crash
	a.SendCrash("another", "", false)
	a.SendCrash(c.ID, "", false)
	if v := a.View().Crash; v == nil || v.Sending || v.Message == "" {
		t.Fatalf("after a failure: %+v", v)
	}
	fail = false
	a.SendCrash(c.ID, " fighting at 10.0.0.7 ", false)
	if a.View().Crash != nil || len(got) != 1 || got[0].Note != "fighting at <address>" {
		t.Fatalf("sent: %+v", got)
	}
	// The player saw everything that was sent.
	r := got[0]
	for _, s := range []string{r.SubmissionID, r.Build, r.Launcher, r.Windows, r.Graphics, r.Memory, r.Exit, r.Log} {
		if !strings.Contains(c.Text, s) {
			t.Errorf("%q was not shown", s)
		}
	}
	a.SendCrash(c.ID, "", false)
	if len(got) != 1 {
		t.Fatal("sent twice")
	}

	a.gameStarted(main)
	a.gameClosed(main, 3)
	a.SkipCrash(a.View().Crash.ID, true)
	if b := NewApp(a.dir); !b.noCrashReports {
		t.Fatal("Don't Ask Again was not saved")
	}
	a.savePrefs("main")
	a.gameStarted(main)
	a.gameClosed(main, 3)
	if a.View().Crash != nil {
		t.Fatal("asked again after Don't Ask Again")
	}
}

func TestCrashQuestionsStayInOrder(t *testing.T) {
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var report crashReport
		if err := json.NewDecoder(r.Body).Decode(&report); err != nil || report.Channel != "beta" || report.Note != "second" {
			t.Errorf("wrong crash sent: %+v, %v", report, err)
		}
		w.WriteHeader(201)
		w.Write([]byte("{}"))
	}))
	defer srv.Close()
	a, _ := crashApp(t, srv.URL)
	ask := func(channel string) {
		a.askAboutCrash(gameRun{Channel: channel, Started: time.Now()}, "3", time.Now())
	}
	ask("main")
	first := a.View().Crash
	ask("beta")
	if first == nil || a.View().Crash != first {
		t.Fatal("second report replaced the active question")
	}
	a.SkipCrash(first.ID, false)
	second := a.View().Crash
	if second == nil || second.ID == first.ID || !strings.HasPrefix(second.When, "DEV ") {
		t.Fatalf("next question: %+v", second)
	}
	ask("main")
	a.SendCrash(second.ID, "second", false)
	third := a.View().Crash
	if third == nil || third.ID == second.ID || !strings.HasPrefix(third.When, "Main ") {
		t.Fatalf("next after sending: %+v", third)
	}
	ask("beta")
	a.SkipCrash(first.ID, true)
	if a.View().Crash != third || a.noCrashReports {
		t.Fatal("stale answer dismissed a later question")
	}
	a.SkipCrash(third.ID, true)
	if a.View().Crash != nil || len(a.crashQueue) != 0 || !a.noCrashReports {
		t.Fatal("Don't Ask Again left queued reports")
	}
}

// Main and DEV can run at the same time.
func TestTwoVersionsAtOnce(t *testing.T) {
	a, _ := crashApp(t, "http://127.0.0.1:1")
	a.gameStarted(a.channels["main"])
	a.gameStarted(a.channels["beta"])
	a.gameClosed(a.channels["beta"], 0)
	a.gameClosed(a.channels["main"], 0xC0000005)
	if c := a.View().Crash; c == nil || !strings.HasPrefix(c.When, "Main ") {
		t.Fatalf("question: %+v", c)
	}
}

// The launcher was closed while the game ran.
func TestCrashWhileTheLauncherWasClosed(t *testing.T) {
	a, dir := crashApp(t, "http://127.0.0.1:1")
	a.gameStarted(a.channels["main"])
	writeLog(t, "ERROR: only an error\n")
	b := NewApp(dir)
	b.checkLastRuns()
	if b.View().Crash != nil {
		t.Fatal("asked about a game that didn't crash")
	}
	a.gameStarted(a.channels["main"])
	writeLog(t, crashLog)
	b = NewApp(dir)
	b.checkLastRuns()
	if c := b.View().Crash; c == nil || !strings.Contains(c.Text, "Exit code: unknown") {
		t.Fatalf("question: %+v", c)
	}
	b = NewApp(dir)
	b.checkLastRuns()
	if b.View().Crash != nil {
		t.Fatal("asked twice about one crash")
	}
	// A log older than the game that ran last says nothing about it.
	a.gameStarted(a.channels["main"])
	old := time.Now().Add(-time.Hour)
	os.Chtimes(logPath("main"), old, old)
	b = NewApp(dir)
	b.checkLastRuns()
	if b.View().Crash != nil {
		t.Fatal("asked about an old log")
	}
}
