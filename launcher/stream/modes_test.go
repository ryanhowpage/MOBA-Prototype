package stream

import (
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"
	"time"
)

// studioOBS is a fakeOBS with collections and scenes, as Cast looks at them.
type studioOBS struct {
	fakeOBS
	open        string
	collections map[string][]string // their scenes
	program     string
	live        bool
	inputs      map[string]obj // settings by input, in the open collection
	asked       []string
}

func (f *studioOBS) answer(request string, d obj) (obj, int) {
	f.asked = append(f.asked, request)
	name, _ := d["inputName"].(string)
	scene, _ := d["sceneName"].(string)
	switch request {
	case "GetSceneCollectionList":
		var all []string
		for c := range f.collections {
			all = append(all, c)
		}
		return obj{"currentSceneCollectionName": f.open, "sceneCollections": all}, 0
	case "SetCurrentSceneCollection", "CreateSceneCollection":
		f.open = d["sceneCollectionName"].(string)
		if f.collections[f.open] == nil {
			f.collections[f.open] = []string{"Scene"}
		}
	case "GetStreamStatus", "GetRecordStatus":
		return obj{"outputActive": f.live && request == "GetStreamStatus"}, 0
	case "GetSceneList":
		rows := []obj{}
		for _, s := range f.collections[f.open] {
			rows = append(rows, obj{"sceneName": s})
		}
		return obj{"scenes": rows, "currentProgramSceneName": f.program}, 0
	case "CreateScene":
		f.collections[f.open] = append(f.collections[f.open], scene)
	case "GetCurrentProgramScene":
		return obj{"currentProgramSceneName": f.program}, 0
	case "SetCurrentProgramScene":
		f.program = scene
	case "GetInputSettings":
		if f.inputs[name] == nil {
			return nil, obsNotFound
		}
		return obj{"inputSettings": f.inputs[name]}, 0
	case "SetInputSettings":
		if f.inputs[name] == nil {
			return nil, obsNotFound
		}
		for k, v := range d["inputSettings"].(obj) {
			f.inputs[name][k] = v
		}
	default:
		return f.fakeOBS.answer(request, d)
	}
	return obj{}, 0
}

func newStudio() *studioOBS {
	return &studioOBS{open: "Mine", program: "Scene", collections: map[string][]string{"Mine": {"Scene"}},
		inputs:  map[string]obj{castMic: {"device_id": "default"}, castCamera: {}},
		fakeOBS: fakeOBS{kinds: []string{kind.window, kind.browser, kind.color, kind.mic, kind.pc, kind.sound}, muted: map[string]bool{castMic: false, castSound: false}}}
}

func casting(t *testing.T, f *studioOBS) (*engine, *obsClient) {
	t.Helper()
	e := newEngine(filepath.Join(t.TempDir(), "s.json"), "http://127.0.0.1:1")
	c := dialFake(t, f.answer)
	e.obs, e.obsState = c, obsOther
	return e, c
}

func look(t *testing.T, e *engine, c *obsClient) {
	t.Helper()
	if err := e.poll(c, false); err != nil {
		t.Fatal(err)
	}
}

func TestCastFollowsTheGamesScenes(t *testing.T) {
	f := newStudio()
	e, c := casting(t, f)
	if look(t, e, c); e.obsState != obsUnmade {
		t.Fatal("no broadcast scenes yet:", e.obsState)
	}
	if err := e.do(order{Action: "set_up"}); err != errUnmade || f.open != "Mine" {
		t.Fatal("the app must leave making them to the game:", err, f.open)
	}
	f.collections[castCollection] = slices.Clone(castScenes[:2])
	if look(t, e, c); e.obsState != obsOther {
		t.Fatal("they exist, but another collection is open:", e.obsState)
	}
	f.open = castCollection
	if look(t, e, c); e.obsState != obsUnmade || slices.Contains(f.collections[castCollection], sceneHidden) {
		t.Fatal("the game is still making them:", e.obsState)
	}
	f.collections[castCollection], f.program = slices.Clone(castScenes), "Match"
	look(t, e, c)
	if e.obsState != obsReady || e.mic != castMic || !e.set.Linked || !slices.Contains(f.collections[castCollection], sceneHidden) {
		t.Fatalf("ready: %s, mic %q, scenes %v", e.obsState, e.mic, f.collections[castCollection])
	}
	look(t, e, c)
	if !e.micOn || !e.gameOn || e.scene != "Match" {
		t.Fatal("sound and scene:", e.micOn, e.gameOn, e.scene)
	}
	for _, want := range []string{sceneHidden, "Match"} {
		if err := e.hide(); err != nil || f.program != want {
			t.Fatal("hide, then show:", err, f.program)
		}
	}
	for _, a := range []string{"scene", "clip", "reset", "timer"} {
		if e.do(order{Action: a, Value: sceneGame}) == nil {
			t.Fatal(a, "is part of Play")
		}
	}
	if err := e.toggleSound("game"); err != nil {
		t.Fatal(err)
	}
	if f.open = "Mine"; f.program == "" {
		t.Fatal()
	}
	if look(t, e, c); e.obsState != obsOther {
		t.Fatal("the caster opened their own scenes:", e.obsState)
	}
	if slices.Contains(f.asked, "CreateSceneCollection") || slices.Contains(f.asked, "StartReplayBuffer") {
		t.Fatal("not for Cast:", f.asked)
	}
}

func TestCastMicAndWebcam(t *testing.T) {
	f := newStudio()
	f.open, f.collections[castCollection] = castCollection, slices.Clone(castScenes)
	f.inputs[castMic]["device_id"], f.inputs[castCamera][kind.cameraField] = "picked in OBS", "picked in the game"
	e, c := casting(t, f)
	mic := func() any { return f.inputs[castMic]["device_id"] }
	cam := func() any { return f.inputs[castCamera][kind.cameraField] }
	if look(t, e, c); mic() != "picked in OBS" {
		t.Fatal("nothing was picked in the app:", mic())
	}
	change := func(f func(s *settings)) {
		t.Helper()
		if err := e.change(func(s *settings) error { f(s); return nil }); err != nil {
			t.Fatal(err)
		}
	}
	change(func(s *settings) { s.Camera = "desk" })
	if cam() != "picked in the game" {
		t.Fatal("the first time, the game's pick stays:", cam())
	}
	change(func(s *settings) { s.Camera, s.MicDevice = "side", "usb" })
	if cam() != "side" || mic() != "usb" {
		t.Fatal("a change in the app goes to OBS:", cam(), mic())
	}
	f.inputs[castCamera][kind.cameraField] = "again in the game"
	change(func(s *settings) { s.MicDevice = "default" })
	if cam() != "again in the game" || mic() != "default" {
		t.Fatal("only what changed goes to OBS:", cam(), mic())
	}
}

func TestChangingMode(t *testing.T) {
	f := newStudio()
	e, c := casting(t, f)
	if err := e.setMode(modePlay); err == nil || e.set.Mode != modeCast {
		t.Fatal("Play is off on a caster's PC")
	}
	e.set.PlayAllowed = true
	f.live = true
	if err := e.do(order{Action: "mode", Value: modePlay}); err == nil || e.set.Mode != modeCast {
		t.Fatal("not while live")
	}
	f.live = false
	if err := e.do(order{Action: "mode", Value: modePlay}); err != nil || e.set.Mode != modePlay || f.open != "Mine" {
		t.Fatal("the first Play waits for its button:", err, f.open)
	}
	if err := e.do(order{Action: "set_up"}); err != nil || f.open != collection || e.obsState != obsReady || e.mic != srcMic {
		t.Fatal(err, f.open, e.obsState, e.mic)
	}
	f.collections[castCollection] = slices.Clone(castScenes)
	if err := e.do(order{Action: "mode", Value: modeCast}); err != nil || f.open != castCollection || e.obsState != obsReady || e.mic != castMic {
		t.Fatal("scenes that exist open by themselves:", err, f.open, e.obsState, e.mic)
	}
	e.onPacket(inMatch(t, "0", ""))
	if e.game.inMatch {
		t.Fatal("the match on screen is not the caster's own")
	}
	if err := e.do(order{Action: "mode", Value: modePlay}); err != nil || f.open != collection || e.obsState != obsReady {
		t.Fatal(err, f.open, e.obsState)
	}
	if again := loadSettings(e.file); again.Mode != modePlay || !again.PlayAllowed {
		t.Fatal("the mode is remembered")
	}
	look(t, e, c)
}

func TestSettingsMoveOver(t *testing.T) {
	dir, old := t.TempDir(), t.TempDir()
	file, was := filepath.Join(dir, "s.json"), filepath.Join(old, "settings.json")
	if err := importSettings(file, was); err != nil {
		t.Fatal(err)
	}
	if s := loadSettings(file); s.PlayAllowed || s.Mode != modeCast || s.Streamer != "" || s.Uses != usesOBS {
		t.Fatalf("a caster's PC: %+v", s)
	}
	os.WriteFile(was, []byte(`{"streamer":"Ana","cards_secret":"locked","camera":"desk","layout":2,"sound_ready":true}`), 0o600)
	for range 2 { // a PC that had this app first, then a new one
		if err := importSettings(file, was); err != nil {
			t.Fatal(err)
		}
		if s := loadSettings(file); !s.PlayAllowed || s.Streamer != "Ana" || s.CardsSecret != "locked" || s.Layout != 2 || !s.SoundReady || !s.FollowMatch {
			t.Fatalf("moved over: %+v", s)
		}
		os.Remove(file)
	}
	importSettings(file, was)
	if s := loadSettings(file); s.Mode != modePlay {
		t.Fatal("Relay Stream was for Play")
	}
	os.WriteFile(was, []byte(`{"streamer":"Ben"}`), 0o600)
	importSettings(file, was)
	if s := loadSettings(file); s.Streamer != "Ana" {
		t.Fatal("it only happens once")
	}
	if raw, _ := os.ReadFile(was); string(raw) != `{"streamer":"Ben"}` {
		t.Fatal("the old file stays as it is")
	}
}

func TestStreamKeyStaysHere(t *testing.T) {
	var sent obj
	f := newStudio()
	e := newEngine(filepath.Join(t.TempDir(), "s.json"), "http://127.0.0.1:1")
	c := dialFake(t, func(request string, d obj) (obj, int) {
		if request == "SetStreamServiceSettings" {
			sent = d["streamServiceSettings"].(obj)
			return obj{}, 0
		}
		return f.answer(request, d)
	})
	e.set.StreamKey, _ = protect("live_123")
	if err := e.sendKey(c); err != nil || sent != nil {
		t.Fatal("OBS has its own key")
	}
	e.set.Uses = usesRelay
	if err := e.sendKey(c); err != nil || sent["key"] != "live_123" {
		t.Fatal(err, sent)
	}
	if s := e.state(); s["stream_key"] != true || s["settings"].(settings).StreamKey != "" {
		t.Fatal("the page only hears that there is a key")
	}
	if e.setStreamer(usesOBS); e.set.Uses != usesOBS {
		t.Fatal("back to OBS")
	}
	if e.setStreamer(usesRelay) == nil {
		t.Fatal("there is no engine on this PC")
	}
}

func TestGameArgs(t *testing.T) {
	a := &App{e: newEngine(filepath.Join(t.TempDir(), "s.json"), "")}
	a.e.set.Streamer = ""
	if got := a.GameArgs(); len(got) != 0 {
		t.Fatal(got)
	}
	a.e.set.Linked, a.e.set.Streamer = true, "Ana Example"
	if got := a.GameArgs(); !slices.Equal(got, []string{"--link-obs", "--caster=Ana Example"}) {
		t.Fatal(got)
	}
	a.e.set.Uses, a.e.engineExe = usesRelay, "/x/"+engineExe
	if got := a.GameArgs(); len(got) != 3 || !strings.HasPrefix(got[1], "--obs-remote=") {
		t.Fatal(got)
	}
}

func TestSpectatorIsNotTheGame(t *testing.T) {
	for _, title := range []string{"The Relay Spectator", "The Relay Spectator DEV BUILD", "Control Window · The Relay Spectator"} {
		if w := findGame([]choice{{"", title + ":Engine:MOBA-Prototype.exe"}}); w != "" {
			t.Fatal("picked", w)
		}
	}
	if findGame([]choice{{"", "The Relay:Engine:MOBA-Prototype.exe"}}) == "" {
		t.Fatal("the game itself")
	}
}

func TestEngineStartsByItself(t *testing.T) {
	if os.PathSeparator != '/' {
		t.Skip("needs a shell script as the engine")
	}
	dir := t.TempDir()
	exe := filepath.Join(dir, engineExe)
	os.WriteFile(exe, []byte("#!/bin/sh\necho \"$@\" > \"$0.args\"\necho starting\necho \"The folder can't be written\" >&2\nexit 2\n"), 0o755)
	if findEngine(filepath.Join(dir, "none")) != "" || findEngine("", dir) != exe {
		t.Fatal("found", findEngine("", dir))
	}
	e := newEngine(filepath.Join(dir, "s.json"), "")
	e.set.Uses, e.engineExe = usesRelay, exe
	for n := 0; ; n++ {
		if e.connect() != nil || n > 100 {
			t.Fatal("no reason was given:", e.obsNote)
		}
		if e.obsState == obsClosed && e.obsNote == "The folder can't be written" {
			break
		}
		time.Sleep(20 * time.Millisecond)
	}
	if raw, _ := os.ReadFile(exe + ".args"); !strings.Contains(string(raw), "--remote "+e.engineRemote()+" --parent ") {
		t.Fatalf("started with %q", raw)
	}
}
