package stream

import (
	"archive/zip"
	"bytes"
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
	items       map[string][]string // each scene's sources
	sizes       []string            // a webcam's
	dark        bool                // no source has a picture
	discord     []string            // Discord's open windows
	webcams     []obj               // what OBS lists, nil for a stand-in
	told        [][]any             // the casters' names sent to the game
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
	case "GetSceneItemList":
		rows := []obj{}
		for i, n := range f.items[scene] {
			rows = append(rows, obj{"sourceName": n, "sceneItemId": i + 1, "sceneItemIndex": i, "sceneItemTransform": obj{"positionX": 5, "width": 9}})
		}
		return obj{"sceneItems": rows}, 0
	case "CreateSceneItem", "CreateInput":
		if source, ok := d["sourceName"].(string); ok {
			name = source
		}
		if f.inputs[name] == nil {
			if request == "CreateSceneItem" {
				return nil, obsNotFound
			}
			f.inputs[name] = obj{}
			f.fakeOBS.answer(request, d)
		}
		f.items[scene] = append(f.items[scene], name)
		return obj{"sceneItemId": len(f.items[scene])}, 0
	case "SetSceneItemTransform":
		if tf := d["sceneItemTransform"].(obj); f.webcams == nil && f.items["Draft"] != nil && scene != sceneHidden && (len(tf) != 1 || tf["positionX"] != 5.0) {
			return nil, 400 // only what OBS lets a program set
		}
	case "GetInputPropertiesListPropertyItems":
		if name == castPicture {
			rows := []obj{{"itemName": "y", "itemValue": "Notes:Notepad:notepad.exe"}}
			for _, w := range f.discord {
				rows = append(rows, obj{"itemName": "x", "itemValue": w})
			}
			return obj{"propertyItems": rows}, 0
		}
		if d["propertyName"] == "resolution" {
			rows := []obj{}
			for _, size := range f.sizes {
				rows = append(rows, obj{"itemName": size, "itemValue": size})
			}
			return obj{"propertyItems": rows}, 0
		}
		if f.webcams != nil {
			if f.inputs[name] == nil {
				return nil, obsNotFound
			}
			return obj{"propertyItems": f.webcams}, 0
		}
	case "GetSourceScreenshot":
		if f.dark {
			return nil, 702
		}
		return obj{"imageData": "data:image/jpg;base64,AAAA"}, 0
	case "BroadcastCustomEvent":
		f.told = append(f.told, d["eventData"].(obj)[castersKey].([]any))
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
	return &studioOBS{items: map[string][]string{}, open: "Mine", program: "Scene", collections: map[string][]string{"Mine": {"Scene"}},
		inputs:  map[string]obj{castMic: {"device_id": "default"}, castCamera: {}, castCamera2: {}},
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

// On air the lists rest, until somebody reaches for one.
func TestAWebcamPluggedInOnAir(t *testing.T) {
	f := newStudio()
	e, c := casting(t, f)
	plug := func(name string) { f.webcams = append(f.webcams, obj{"itemName": name, "itemValue": name}) }
	count := func(want int, why string) {
		t.Helper()
		if len(e.cameras) != want || len(e.mics) != want {
			t.Fatal(why, e.cameras, e.mics)
		}
	}
	plug("desk")
	e.findDevices(c, false)
	count(1, "first look")
	plug("spare")
	e.live, e.camerasAt = true, time.Now().Add(-time.Hour)
	e.findDevices(c, false)
	count(1, "a stream isn't disturbed")
	e.do(order{Action: "devices"})
	count(1, "nothing is touched in somebody else's scenes")
	e.obsState = obsReady
	if err := e.do(order{Action: "devices"}); err != nil {
		t.Fatal(err)
	}
	count(2, "the spare shows on air")
	plug("third")
	e.do(order{Action: "devices"})
	count(2, "not twice in a row")
	e.live, e.camerasAt = false, time.Now().Add(-time.Minute)
	e.findDevices(c, false)
	count(3, "off air it looks by itself")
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
	e.onPacket("game", inMatch(t, "0", ""))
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
	os.WriteFile(file, []byte(`{"streamer":`), 0o600)
	if s := loadSettings(file); s.Streamer != "" {
		t.Fatal("a damaged file must not put a name on air:", s.Streamer)
	}
	os.WriteFile(was, []byte(`{"streamer":"An`), 0o600)
	if err := importSettings(file, was); err != nil || !loadSettings(file).PlayAllowed {
		t.Fatal("a damaged old file must not stop the app:", err)
	}
	os.Remove(file)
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
	a.e.set.Caster2 = "Ben"
	if got := a.GameArgs(); len(got) != 3 || got[2] != "--caster2=Ben" {
		t.Fatal(got)
	}
	a.e.set.Caster2, a.e.set.Uses, a.e.engineExe = "", usesRelay, "/x/"+engineExe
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
	if findGame([]choice{{"", "Ryan's Relay:Engine:MOBA-Prototype.exe"}}) != "" {
		t.Fatal("a game still starting may be the Spectator")
	}
	game := "The Relay:Engine:MOBA-Prototype.exe"
	if sameWindow(game, "The Relay DEV BUILD:Engine:MOBA-Prototype.exe") || windowSettings(srcGame, game)["priority"] != 1 {
		t.Fatal("OBS would show the Spectator once the game closes")
	}
}

func TestFollowsOneGame(t *testing.T) {
	menu, match := parse(t, `{"v":1,"phase":"menu"}`), inMatch(t, "0", "")
	var g tracker
	at, in, out := time.Now(), 0, 0
	step := func(from string, p packet) {
		at = at.Add(250 * time.Millisecond)
		if !g.follows(from, p, at) {
			return
		}
		n := g.feed(p, at)
		if n.entered {
			in++
		}
		if n.left {
			out++
		}
	}
	step("b", menu)
	for range 20 {
		step("a", match)
		step("b", menu)
	}
	for range 20 {
		step("a", inMatch(t, "3", `,"over":true,"won":true`))
		step("b", menu)
	}
	if in != 1 || out != 0 || g.wins != 1 {
		t.Fatal(in, out, g.wins)
	}
	step("a", menu)
	step("b", match)
	if in != 2 || out != 1 || g.from != "b" {
		t.Fatal("the other game's match", in, out, g.from)
	}
	at = at.Add(2 * feedStale)
	g.lost(at)
	step("a", menu)
	if g.from != "a" {
		t.Fatal("b closed")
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

// While OBS connects to the server it calls the stream inactive.
func TestStartingCountsAsLive(t *testing.T) {
	f := newStudio()
	e, c := casting(t, f)
	e.set.PlayAllowed = true
	f.open, f.collections[castCollection] = castCollection, slices.Clone(castScenes)
	f.collections[collection] = slices.Clone(sceneOrder)
	look(t, e, c)
	if err := e.do(order{Action: "live"}); err != nil {
		t.Fatal(err)
	}
	look(t, e, c)
	if e.live || e.do(order{Action: "mode", Value: modePlay}) == nil || e.set.Mode != modeCast || f.open != castCollection {
		t.Fatal("the mode changed under a starting stream")
	}
	if e.setStreamer(usesOBS) == nil || e.state()["starting"] != true {
		t.Fatal("still starting")
	}
	f.open = "Mine"
	if e.do(order{Action: "set_up"}) == nil || f.open != "Mine" {
		t.Fatal("the scenes changed under a starting stream")
	}
	f.open = castCollection
	e.outputChanged(streamEvent, "OBS_WEBSOCKET_OUTPUT_STOPPED")
	if err := e.do(order{Action: "mode", Value: modePlay}); err != nil || f.open != collection {
		t.Fatal("it gave up, so the mode is free again:", err)
	}
}

func TestShowScreenAfterARestart(t *testing.T) {
	f := newStudio()
	f.open, f.program, f.collections[castCollection] = castCollection, "Match", slices.Clone(castScenes)
	e, c := casting(t, f)
	look(t, e, c)
	if err := e.hide(); err != nil || f.program != sceneHidden {
		t.Fatal(err, f.program)
	}
	again := newEngine(e.file, e.base)
	again.obs, again.obsState = c, obsOther
	look(t, again, c)
	if err := again.hide(); err != nil || f.program != "Match" {
		t.Fatal(err, f.program)
	}
}

// OBS says yes to a recording whose folder is gone, then never begins.
func TestStartThatNeverBegins(t *testing.T) {
	f := newStudio()
	f.open, f.collections[castCollection] = castCollection, slices.Clone(castScenes)
	e, c := casting(t, f)
	look(t, e, c)
	never := func() (bool, error) { return true, nil }
	if err := e.startUp(recordEvent, never); err != nil {
		t.Fatal(err)
	}
	look(t, e, c)
	if e.idle() == nil || e.startUp(recordEvent, never) == nil {
		t.Fatal("it may still begin")
	}
	e.starting[recordEvent] = time.Now().Add(-time.Second)
	look(t, e, c)
	if err := e.idle(); err != nil || !strings.Contains(e.liveError, "recording folder") {
		t.Fatal("stuck:", err, e.liveError)
	}
	if err := e.startUp(recordEvent, never); err != nil {
		t.Fatal(err)
	}
	look(t, e, c)
	if e.liveError != "" {
		t.Fatal("an old error:", e.liveError)
	}
}

func TestCasters(t *testing.T) {
	f := newStudio()
	f.open, f.collections[castCollection] = castCollection, slices.Clone(castScenes)
	e, c := casting(t, f)
	if e.do(order{Action: "webcam", Value: "desk"}) == nil {
		t.Fatal("the scenes aren't open yet")
	}
	look(t, e, c)
	look(t, e, c)
	cams := func() [2]any {
		return [2]any{f.inputs[castCamera][kind.cameraField], f.inputs[castCamera2][kind.cameraField]}
	}
	do := func(o order, want [2]any) {
		t.Helper()
		if err := e.do(o); err != nil || cams() != want {
			t.Fatal(o, err, cams())
		}
	}
	if e.do(order{Action: "webcam_toggle", Who: 1}) == nil || e.do(order{Action: "webcam", Who: 2, Value: "x"}) == nil {
		t.Fatal("no webcam picked yet, and there are two casters")
	}
	do(order{Action: "webcam", Value: "desk"}, [2]any{"desk", nil})
	do(order{Action: "webcam", Who: 1, Value: "side"}, [2]any{"desk", "side"})
	if e.do(order{Action: "webcam", Who: 1, Value: "desk"}) == nil {
		t.Fatal("one webcam can't be both casters'")
	}
	do(order{Action: "webcam_toggle"}, [2]any{"", "side"})
	if err := e.apply(); err != nil || cams()[0] != "" || e.settings().Camera != "desk" {
		t.Fatal("it stays off, and Play keeps it:", err, cams())
	}
	f.inputs[castCamera2][kind.cameraField] = "picked in the game"
	look(t, e, c)
	do(order{Action: "webcam_toggle", Who: 1}, [2]any{"", ""})
	do(order{Action: "webcam_toggle", Who: 1}, [2]any{"", "picked in the game"})
	do(order{Action: "webcam_toggle"}, [2]any{"desk", "picked in the game"})

	if len(f.told) != 0 {
		t.Fatal("the names didn't change:", f.told)
	}
	e.change(func(s *settings) error { s.Streamer, s.Caster2 = "Ana", "Ben"; return nil })
	look(t, e, c)
	look(t, e, c)
	if len(f.told) != 1 || !slices.Equal(f.told[0], []any{"Ana", "Ben"}) {
		t.Fatal("the game hears new names once:", f.told)
	}
	e.hearNames(obj{castersKey: []any{"Ana", "App"}, "from": "app"})
	e.hearNames(obj{castersKey: []any{"Cy"}, "from": "game"})
	e.hearNames(obj{castersKey: []any{" Cy ", strings.Repeat("x", 50)}, "from": "game"})
	look(t, e, c)
	if s := loadSettings(e.file); s.Streamer != "Cy" || len(s.Caster2) != 40 || len(f.told) != 1 {
		t.Fatal("names typed in the game:", s.Streamer, s.Caster2, f.told)
	}
}

func TestDiscordCall(t *testing.T) {
	f := newStudio()
	f.open, f.collections[castCollection] = castCollection, slices.Clone(castScenes)
	f.items["Draft"], f.items["Match"] = []string{castPicture, castCamera, castCamera2}, []string{castPicture, castCamera}
	f.discord = []string{"General:Chrome:Discord.exe"}
	e, c := casting(t, f)
	for range 2 {
		if err := e.poll(c, true); err != nil {
			t.Fatal(err)
		}
	}
	if len(e.calls) != 1 || e.calls[0] != (choice{"General", "call:General:Chrome:Discord.exe"}) {
		t.Fatal("only Discord's windows:", e.calls)
	}
	call := e.calls[0].Value
	if e.setWebcam(1, "call:Notes:Notepad:notepad.exe") == nil {
		t.Fatal("no other program")
	}
	for range 2 { // the second time everything is there
		if err := e.setWebcam(1, call); err != nil {
			t.Fatal(err)
		}
	}
	has := func(scene, source string) int {
		n := 0
		for _, s := range f.items[scene] {
			if s == source {
				n++
			}
		}
		return n
	}
	if has("Draft", castCalls[1]) != 1 || has("Match", castCalls[1]) != 0 || has("Waiting", castCallSound) != 1 || has("Match", castCallSound) != 1 {
		t.Fatal("where they are:", f.items)
	}
	if f.inputs[castCalls[1]][kind.windowField] != "General:Chrome:Discord.exe" || f.inputs[castCalls[1]]["priority"] != 1.0 || f.inputs[castCamera2][kind.cameraField] != "" {
		t.Fatal(f.inputs)
	}
	if look(t, e, c); e.webcams[1] != call || !e.callOn || e.faceOf(1) != castCalls[1] {
		t.Fatal("the state:", e.webcams, e.callOn)
	}
	if e.setWebcam(0, call) == nil {
		t.Fatal("one call can't be both casters'")
	}
	if err := e.toggleWebcam(1); err != nil || f.inputs[castCalls[1]][kind.windowField] != "" || !e.callOn {
		t.Fatal("camera off, voice on:", err, f.inputs)
	}
	if err := e.toggleWebcam(1); err != nil || e.webcams[1] != call {
		t.Fatal(err, e.webcams)
	}
	if err := e.do(order{Action: "sound", Value: "call"}); err != nil {
		t.Fatal(err)
	}
	if err := e.setWebcam(1, "side"); err != nil || f.inputs[castCalls[1]][kind.windowField] != "" || f.inputs[castCamera2][kind.cameraField] != "side" {
		t.Fatal("back to a webcam:", err, f.inputs)
	}
	if e.settings().Camera != "" {
		t.Fatal("a call is never Play's webcam")
	}
	muted := func() bool { return f.muted[castCallSound] }
	if !muted() || e.set.onCall() {
		t.Fatal("nobody is on a call, so Discord is off")
	}
	slow := func() {
		t.Helper()
		if err := e.poll(c, true); err != nil {
			t.Fatal(err)
		}
	}
	window := func(who int) any { return f.inputs[castCalls[who]][kind.windowField] }
	pick := func(who int) {
		t.Helper()
		if err := e.setWebcam(who, call); err != nil || window(who) != "General:Chrome:Discord.exe" || muted() {
			t.Fatal(err, f.inputs, f.muted)
		}
	}
	// Its window closes: off at once, before another one can take its place.
	pick(1)
	slow()
	f.discord = nil
	slow()
	if window(1) != "" || e.callNote == "" || muted() {
		t.Fatal("closed:", window(1), e.callNote, muted())
	}
	if e.toggleWebcam(1) == nil {
		t.Fatal("it isn't open")
	}
	// The main window shows the same channel, and then the call closes.
	f.discord = []string{"General:Chrome:Discord.exe"}
	pick(1)
	f.discord = append(f.discord, f.discord[0])
	if slow(); window(1) == "" {
		t.Fatal("the call is still open")
	}
	if e.setWebcam(1, call) == nil {
		t.Fatal("which of the two?")
	}
	f.discord = f.discord[:1]
	if slow(); window(1) != "" {
		t.Fatal("this may be the main window")
	}
	if err := e.setWebcam(1, ""); err != nil || !muted() {
		t.Fatal("No Camera ends the call:", err)
	}
	pick(1)
	delete(f.inputs, castCamera2)
	if err := e.setWebcam(1, ""); err != nil || !muted() || e.set.onCall() || window(1) != "" {
		t.Fatal("No Camera must end the call even without a webcam source:", err)
	}
	// A webcam from Setup, or from the game, ends caster 1's call.
	pick(0)
	if err := e.change(func(s *settings) error { s.Camera = "new"; return nil }); err != nil || window(0) != "" || f.inputs[castCamera][kind.cameraField] != "new" {
		t.Fatal(err, f.inputs)
	}
	if slow(); !muted() {
		t.Fatal("and its sound")
	}
	pick(0)
	f.inputs[castCamera][kind.cameraField] = "from the game"
	slow()
	if slow(); window(0) != "" || !muted() {
		t.Fatal("picked in the game:", window(0), muted())
	}
	// Left from the last broadcast.
	pick(0)
	f.discord = nil
	e.callsChecked = false
	if slow(); window(0) != "" || !muted() || e.set.onCall() {
		t.Fatal("a call from last time:", window(0), muted())
	}
}

// The scenes on DEV before the looks have no cameras. The app adds them.
func TestOldScenesGetCameras(t *testing.T) {
	f := newStudio()
	f.open, f.collections[castCollection] = castCollection, slices.Clone(castScenes)
	delete(f.inputs, castCamera)
	delete(f.inputs, castCamera2)
	f.webcams = []obj{{"itemName": "Desk Cam", "itemValue": "desk"}, {"itemName": "Side Cam", "itemValue": "side"}}
	e, c := casting(t, f)
	for range 2 {
		if err := e.poll(c, true); err != nil {
			t.Fatal(err)
		}
	}
	if len(e.cameras) != 2 || f.inputs[castCamera] != nil {
		t.Fatal("the webcams are listed, and nothing is on air for it:", e.cameras, f.items)
	}
	if err := e.setWebcam(1, "side"); err != nil || f.inputs[castCamera2][kind.cameraField] != "side" {
		t.Fatal(err, f.inputs)
	}
	if err := e.setWebcam(0, "desk"); err != nil || f.inputs[castCamera][kind.cameraField] != "desk" {
		t.Fatal(err, f.inputs)
	}
	if !slices.Contains(f.items["Match"], castCamera) || slices.Contains(f.items["Match"], castCamera2) || !slices.Contains(f.items["Draft"], castCamera2) {
		t.Fatal(f.items)
	}
}

// An exe with the engine's zip at its end sets the engine up, and uses it.
func TestCarriedEngine(t *testing.T) {
	dir := t.TempDir()
	pack := func(name string, files ...string) string {
		var b bytes.Buffer
		b.WriteString("the program itself")
		z := zip.NewWriter(&b)
		for _, f := range files {
			w, _ := z.Create(f)
			w.Write([]byte(f))
		}
		z.Close()
		p := filepath.Join(dir, name)
		if err := os.WriteFile(p, b.Bytes(), 0o600); err != nil {
			t.Fatal(err)
		}
		return p
	}
	local := filepath.Join(dir, "local")
	bin := filepath.Join(local, "RelayEngine", "bin", "64bit")
	start := func(exe string) *engine {
		t.Helper()
		a, err := New(Options{Dir: dir, OldDir: filepath.Join(dir, "none"), Exe: exe, Engine: bin})
		if err != nil {
			t.Fatal(err)
		}
		return a.e
	}
	plain := filepath.Join(dir, "plain.exe")
	os.WriteFile(plain, []byte("only a program"), 0o600)
	if e := start(plain); e.carrier != "" || e.settings().Uses != usesOBS {
		t.Fatal("nothing to unpack")
	}
	bad := start(pack("bad.exe", "RelayEngine/bin/64bit/RelayEngine.exe", "RelayEngine/../../out.txt"))
	bad.setUpEngine()
	if _, err := os.Stat(filepath.Join(local, "RelayEngine")); err == nil || bad.engineProblem == "" || bad.settings().Uses != usesOBS {
		t.Fatal("a bad package:", bad.engineProblem)
	}
	exe := pack("app.exe", "RelayEngine/", "RelayEngine/bin/64bit/RelayEngine.exe", "RelayEngine/data/a.txt", "other.txt")
	e := start(exe)
	if e.state()["engine_setup"] != true || e.settings().Uses != usesOBS {
		t.Fatal("not set up yet")
	}
	e.setUpEngine()
	raw, _ := os.ReadFile(filepath.Join(local, "RelayEngine", "data", "a.txt"))
	left, _ := os.ReadDir(local)
	if string(raw) != "RelayEngine/data/a.txt" || len(left) != 1 || e.state()["engine_setup"] != false || e.host().(relayEngine).exe != filepath.Join(bin, engineExe) {
		t.Fatal(string(raw), left, e.engineProblem)
	}
	if e = start(exe); e.carrier != "" || e.settings().Uses != usesRelay {
		t.Fatal("the next start uses it")
	}
	about := func(version string) string {
		p := pack("v"+version+".exe", "RelayEngine/bin/64bit/RelayEngine.exe", "RelayEngine/b.txt")
		raw, _ := os.ReadFile(p)
		var b bytes.Buffer
		z := zip.NewWriter(&b)
		old, _ := zip.NewReader(bytes.NewReader(raw), int64(len(raw)))
		for _, f := range old.File {
			z.Copy(f)
		}
		w, _ := z.Create("RelayEngine/ABOUT.txt")
		w.Write([]byte("The Relay Streaming Engine " + version + "\n\nBuilt on OBS Studio 99.0.0"))
		z.Close()
		os.WriteFile(p, b.Bytes(), 0o600)
		return p
	}
	newer := start(about("0.10.0"))
	if newer.carrier == "" || newer.settings().Uses != usesRelay {
		t.Fatal("a newer engine is taken")
	}
	newer.setUpEngine()
	if _, err := os.Stat(filepath.Join(local, "RelayEngine", "data", "a.txt")); err == nil || newer.host().(relayEngine).exe != filepath.Join(bin, engineExe) {
		t.Fatal("the old one is still there", newer.engineProblem)
	}
	if left, _ := os.ReadDir(local); len(left) != 1 {
		t.Fatal(left)
	}
	if start(about("0.9.1")).carrier != "" || start(about("0.10.0")).carrier != "" {
		t.Fatal("an older or the same one is not")
	}
	if err := e.setStreamer(usesOBS); err != nil {
		t.Fatal(err)
	}
	if e = start(exe); e.settings().Uses != usesOBS {
		t.Fatal("OBS was picked")
	}
}

// A webcam sends its best picture instead of 640x480.
func TestWebcamSize(t *testing.T) {
	was := kind.sizeField
	kind.sizeField = "resolution"
	defer func() { kind.sizeField = was }()
	f := newStudio()
	f.open, f.collections[castCollection] = castCollection, slices.Clone(castScenes)
	f.items["Draft"] = []string{castPicture, castCamera, castCamera2}
	f.sizes = []string{"640x480", "1280x720", "1920x1080", "2560x1440"}
	e, c := casting(t, f)
	slow := func(typ any, size any) {
		t.Helper()
		if err := e.poll(c, true); err != nil {
			t.Fatal(err)
		}
		if s := f.inputs[castCamera]; s["res_type"] != typ || s["resolution"] != size {
			t.Fatal(s)
		}
	}
	look(t, e, c)
	slow(nil, nil)
	if err := e.setWebcam(0, "desk"); err != nil {
		t.Fatal(err)
	}
	f.dark = true
	slow(nil, nil) // it isn't showing anything yet
	f.dark, f.live = false, true
	e.live = true
	slow(nil, nil)
	f.live, e.live = false, false
	slow(1.0, "1920x1080")
	slow(1.0, "1920x1080")
	if len(e.trying) != 0 {
		t.Fatal("it works")
	}
	// Another webcam, which lists a size it doesn't send.
	if err := e.setWebcam(0, "side"); err != nil {
		t.Fatal(err)
	}
	f.sizes = []string{"640x480", "1280x720"}
	slow(0.0, "1920x1080")
	slow(1.0, "1280x720")
	f.dark = true
	slow(1.0, "1280x720")
	e.trying[castCamera] = cameraTry{"side", time.Now().Add(-time.Minute)}
	slow(0.0, "1280x720")
	f.dark = false
	slow(0.0, "1280x720") // once is enough
	// Going live in the middle of a try doesn't leave the camera black.
	f.inputs[castCamera] = obj{kind.cameraField: "third"}
	slow(1.0, "1280x720")
	f.dark, f.live = true, true
	e.trying[castCamera] = cameraTry{"third", time.Now().Add(-time.Minute)}
	slow(0.0, "1280x720")
	f.dark, f.live = false, false
	// A size picked in OBS stays.
	f.inputs[castCamera] = obj{kind.cameraField: "mine", "res_type": 1.0, "resolution": "800x600"}
	slow(1.0, "800x600")
}

func TestSceneChanges(t *testing.T) {
	s := defaults()
	s.Camera, s.CameraOn = "cam", true
	order := func(scene string) (out []string) {
		for _, p := range s.layoutOf(scene) {
			if !p.off {
				out = append(out, p.source)
			}
		}
		return out
	}
	for scene, places := range layout { // untouched scenes are as they were
		if got := s.layoutOf(scene); len(got) != len(places) {
			t.Fatal(scene, got)
		}
		for i, p := range s.layoutOf(scene) {
			if p != places[i] {
				t.Fatal(scene, i, p)
			}
		}
	}
	before := s
	s = s.withPart(sceneClaude, srcDemo, func(p *spot) { p.X, p.Y, p.W, p.H = 10, 20, 300, 200 })
	if len(before.Parts) != 0 {
		t.Fatal("copies of the settings share their maps")
	}
	// A window over the page takes the webcam, chat and alerts along.
	if got := order(sceneClaude); !slices.Equal(got, []string{srcGameSound, srcClaude, overlayName(sceneClaude), srcDemo, srcCamera, srcChat, srcAlerts}) {
		t.Fatal(got)
	}
	page := s.pageLayouts()["dev-claude"].(obj)
	if at := page["at"].(obj); at[srcClaude] != true || at[srcCamera] != true || at[srcChat] != false {
		t.Fatal(page)
	}
	if f := page["frames"].([][]float64); len(f) != 1 || !slices.Equal(f[0], []float64{10, 20, 300, 200, 1}) {
		t.Fatal(page)
	}
	// Gameplay's game stays behind the rest, whatever its size.
	s = s.withPart(sceneGame, srcGame, func(p *spot) { p.W, p.H = 960, 540 })
	if got := order(sceneGame); got[1] != srcGame {
		t.Fatal(got)
	}
	s = s.withoutChanges(sceneClaude)
	if got := order(sceneClaude); slices.Contains(got, srcDemo) || s.Parts[sceneClaude][srcDemo] != (spot{Off: true}) {
		t.Fatal(got, s.Parts)
	}
}

func TestRecordWaitsForModeSwitch(t *testing.T) {
	e, _ := casting(t, newStudio())
	// During a switch the client isn't ready yet. Record must wait for the
	// result of the switch before checking it.
	e.turn.Lock()
	done := make(chan error, 1)
	go func() { done <- e.toggleRecord() }()
	select {
	case err := <-done:
		e.turn.Unlock()
		t.Fatal("record checked the client mid-switch", err)
	case <-time.After(50 * time.Millisecond):
	}
	e.mu.Lock()
	e.obsState = obsReady
	e.mu.Unlock()
	e.turn.Unlock()
	if err := <-done; err != nil {
		t.Fatal(err)
	}
}

func TestCopiedSceneWindow(t *testing.T) {
	e := playEngine(t, filepath.Join(t.TempDir(), "s.json"), "")
	e.scene = "My Tools"
	e.set.Scenes = []ownScene{{e.scene, sceneTools}}
	state := e.state()
	if state["settings"].(settings).from(state["scene"].(string)) != sceneTools {
		t.Fatal("the Fit button needs the original scene")
	}
}
