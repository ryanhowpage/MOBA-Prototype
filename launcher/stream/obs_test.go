//go:build !windows

package stream

import (
	"bytes"
	"image"
	"image/color"
	"image/draw"
	"image/jpeg"
	"image/png"
	"math"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"
	"time"
)

// Runs against a real OBS when RELAY_OBS_PORT names one. Linux has no window
// capture of the Windows kind, so the X11 one stands in, and pictures of the
// overlay pages (RELAY_OBS_PAGES) stand in where OBS has no browser source.
// With RELAY_OBS_WINDOWS, claude.png and demo.png from that folder stand in
// for the windows, for a build machine whose graphics can't capture any.
func linuxKinds(pictures string) {
	kind.window, kind.windowField = "xcomposite_input", "capture_window"
	if os.Getenv("RELAY_OBS_WINDOWS") != "" {
		kind.window, kind.windowField = "image_source", "file"
	}
	kind.sound, kind.soundField = "pulse_output_capture", "device_id"
	kind.mic, kind.pc = "pulse_input_capture", "pulse_output_capture"
	kind.camera, kind.cameraField = "image_source", "file" // the Linux camera plugin crashes with no camera
	kind.browser = "image_source"
	kind.browserSettings = func(url string, w, h int) obj {
		return obj{"file": filepath.Join(pictures, pageName(url)+".png")}
	}
}

func pageName(url string) string {
	name, _, _ := strings.Cut(filepath.Base(strings.Split(url, "?")[0]), ".")
	return name
}

func TestRealOBS(t *testing.T) {
	if os.Getenv("RELAY_OBS_PORT") == "" {
		t.Skip("RELAY_OBS_PORT is not set")
	}
	pictures := os.Getenv("RELAY_OBS_PAGES")
	linuxKinds(pictures)
	e := playEngine(t, filepath.Join(t.TempDir(), "settings.json"), "http://127.0.0.1:1")
	go e.run()
	wait := func(what string, f func() bool) {
		t.Helper()
		for range 60 {
			e.mu.Lock()
			ok := f()
			e.mu.Unlock()
			if ok {
				return
			}
			time.Sleep(250 * time.Millisecond)
		}
		e.mu.Lock()
		defer e.mu.Unlock()
		t.Fatalf("%s: state %s, note %q, scene %q", what, e.obsState, e.obsNote, e.scene)
	}
	must := func(what string, err error) {
		t.Helper()
		if err != nil {
			t.Fatalf("%s: %v", what, err)
		}
	}
	wait("connects", func() bool { return e.obs != nil && (e.obsState == obsOther || e.obsState == obsReady) })
	must("set up", e.do(order{Action: "set_up"}))
	wait("ready on the first scene", func() bool { return e.obsState == obsReady && e.scene == sceneStarting })
	c := e.obs
	scenes, err := c.call("GetSceneList", nil)
	must("scenes", err)
	if n := len(names(scenes, "scenes", "sceneName")); n != len(sceneOrder) {
		t.Fatalf("%d scenes", n)
	}
	count := func() (n int) {
		for _, s := range sceneOrder {
			items, err := c.call("GetSceneItemList", obj{"sceneName": s})
			must(s, err)
			rows, _ := items["sceneItems"].([]any)
			n += len(rows)
		}
		return
	}
	wait("the scenes have their own mic, on, and the PC's sound, off", func() bool {
		return e.mic == srcMic && e.pc == srcPC && e.micOn && !e.pcOn
	})
	must("mic off", e.toggleSound("mic"))
	wait("mic off", func() bool { return !e.micOn })
	must("mic on", e.toggleSound("mic"))
	if e.set.musicFile != "" {
		media := func(want string) bool {
			got, err := c.call("GetMediaInputStatus", obj{"inputName": srcMusic})
			return err == nil && str(got, "mediaState") == "OBS_MEDIA_STATE_"+want
		}
		wait("music on the first scene", func() bool { return media("PLAYING") })
		vol, err := c.call("GetInputVolume", obj{"inputName": srcMusic})
		if must("volume", err); math.Abs(num(vol, "inputVolumeMul")-.25) > .01 {
			t.Fatal("volume", vol)
		}
		must("quieter", e.change(func(s *settings) error { s.MusicVolume = 20; return nil }))
		vol, err = c.call("GetInputVolume", obj{"inputName": srcMusic})
		if must("volume", err); math.Abs(num(vol, "inputVolumeMul")-.04) > .01 {
			t.Fatal("volume", vol)
		}
	}
	before := count()
	must("reset", e.do(order{Action: "reset"}))
	if after := count(); after != before {
		t.Fatalf("a second build added sources: %d, then %d", before, after)
	}
	stills := os.Getenv("RELAY_OBS_WINDOWS")
	if stills == "" {
		wait("window list", func() bool { return len(e.windows) > 0 })
	}
	pick := func(title string) string {
		if stills != "" {
			return filepath.Join(stills, strings.ToLower(title)+".png")
		}
		for _, w := range e.windows {
			if len(w.Name) >= len(title) && w.Name[:len(title)] == title {
				return w.Value
			}
		}
		t.Fatalf("no window %q in %+v", title, e.windows)
		return ""
	}
	claude, demo, tools := pick("Claude"), pick("Demo"), ""
	if stills != "" {
		tools = pick("Tools")
	}
	must("windows", e.change(func(s *settings) error {
		s.Claude, s.Demo, s.Tools, s.Game, s.Camera, s.CameraOn = claude, demo, tools, demo, "", false
		return nil
	}))
	for _, s := range sceneOrder {
		if err := e.do(order{Action: "scene", Value: s}); err != nil {
			t.Fatalf("%s: %v (state %s, note %q, obs %v)", s, err, e.obsState, e.obsNote, e.obs != nil)
		}
		time.Sleep(1200 * time.Millisecond)
		raw, err := e.preview()
		must("preview", err)
		os.WriteFile(filepath.Join(pictures, "obs-"+pages[s]+".jpg"), raw, 0o644)
	}
	// A 4:3 camera fills its wide box and stays inside it.
	pink := image.NewUniform(color.RGBA{255, 0, 255, 255})
	face := image.NewRGBA(image.Rect(0, 0, 640, 480))
	draw.Draw(face, face.Bounds(), pink, image.Point{}, draw.Src)
	file, err := os.Create(filepath.Join(t.TempDir(), "camera.png"))
	must("camera picture", err)
	must("camera picture", png.Encode(file, face))
	file.Close()
	must("camera", e.change(func(s *settings) error { s.Camera, s.CameraOn = file.Name(), true; return nil }))
	// Gameplay is the scene whose frame has nothing to hide a camera that is too big.
	for _, p := range layout[sceneGame] {
		if p.source != srcCamera {
			continue
		}
		must("camera scene", e.show(sceneGame))
		time.Sleep(1200 * time.Millisecond)
		raw, err := e.preview()
		must("preview", err)
		os.WriteFile(filepath.Join(pictures, "obs-camera.jpg"), raw, 0o644)
		shot, err := jpeg.Decode(bytes.NewReader(raw))
		must("preview picture", err)
		k := float64(shot.Bounds().Dx()) / 1920
		camera := func(x, y float64) bool {
			r, g, b, _ := shot.At(int(x*k), int(y*k)).RGBA()
			return r > 0xC000 && g < 0x4000 && b > 0xC000
		}
		midX, midY := p.x+p.w/2, p.y+p.h/2
		for _, off := range []float64{10, -10} { // just inside, then just outside
			for _, at := range [][2]float64{{p.x + off, midY}, {p.x + p.w - off, midY}, {midX, p.y + off}, {midX, p.y + p.h - off}} {
				if camera(at[0], at[1]) != (off > 0) {
					t.Errorf("the camera doesn't fill its box exactly, see %v", at)
				}
			}
		}
	}
	// Setups from before the crop get it, and nothing else of theirs moves.
	transform := func(source string, set obj) obj {
		id, err := c.call("GetSceneItemId", obj{"sceneName": sceneGame, "sourceName": source})
		must("item", err)
		ref := obj{"sceneName": sceneGame, "sceneItemId": id["sceneItemId"]}
		if set != nil {
			ref["sceneItemTransform"] = set
			_, err = c.call("SetSceneItemTransform", ref)
			must("move", err)
		}
		got, err := c.call("GetSceneItemTransform", ref)
		must("transform", err)
		o, _ := got["sceneItemTransform"].(map[string]any)
		return o
	}
	transform(srcCamera, obj{"cropToBounds": false})
	transform(srcChat, obj{"positionX": 50})
	e.set.Layout = 1
	must("update", e.do(order{Action: "set_up"}))
	if !yes(transform(srcCamera, nil), "cropToBounds") || num(transform(srcChat, nil), "positionX") != 50 {
		t.Fatal("an update must crop the camera and leave the rest", transform(srcCamera, nil), transform(srcChat, nil))
	}
	must("no camera", e.change(func(s *settings) error { s.Camera, s.CameraOn = "", false; return nil }))
	must("back to dev", e.show(sceneBoth))
	// Review of PR 1171: the window goes when it is cleared, a hidden screen
	// stays hidden whatever the match does, and a missing scene comes back
	// without touching the others.
	enabled := func(scene, source string) bool {
		id, err := c.call("GetSceneItemId", obj{"sceneName": scene, "sourceName": source})
		must("item", err)
		got, err := c.call("GetSceneItemEnabled", obj{"sceneName": scene, "sceneItemId": id["sceneItemId"]})
		must("enabled", err)
		return yes(got, "sceneItemEnabled")
	}
	if !enabled(sceneBoth, srcDemo) {
		t.Fatal("a picked window must show")
	}
	if enabled(sceneTools, srcTools) != (tools != "") {
		t.Fatal("Design Tools shows when it is picked")
	}
	if e.set.musicFile != "" {
		must("music off", e.change(func(s *settings) error { s.Music = false; return nil }))
		if enabled(sceneBreak, srcMusic) {
			t.Fatal("the music must go when it is turned off")
		}
		must("music on", e.change(func(s *settings) error { s.Music = true; return nil }))
		if !enabled(sceneBreak, srcMusic) {
			t.Fatal("the music must come back")
		}
	}
	must("clear demo", e.change(func(s *settings) error { s.Demo = ""; return nil }))
	if enabled(sceneBoth, srcDemo) || !enabled(sceneBoth, srcClaude) {
		t.Fatal("a cleared window must go, the others stay")
	}
	// Hidden in OBS itself: a change to another window leaves it alone.
	id, err := c.call("GetSceneItemId", obj{"sceneName": sceneBoth, "sourceName": srcClaude})
	must("claude item", err)
	_, err = c.call("SetSceneItemEnabled", obj{"sceneName": sceneBoth, "sceneItemId": id["sceneItemId"], "sceneItemEnabled": false})
	must("eye icon", err)
	must("demo again", e.change(func(s *settings) error { s.Demo = demo; return nil }))
	if enabled(sceneBoth, srcClaude) || !enabled(sceneBoth, srcDemo) {
		t.Fatal("a source hidden in OBS came back")
	}
	must("claude off", e.change(func(s *settings) error { s.Claude = neverShow; return nil }))
	must("claude on", e.change(func(s *settings) error { s.Claude = claude; return nil }))
	if !enabled(sceneBoth, srcClaude) {
		t.Fatal("picking the window again shows it")
	}
	must("hide", e.hide())
	must("late switch", e.showInstead(sceneBoth, sceneGame))
	if now, _ := e.onAir(); now != sceneHidden {
		t.Fatalf("a late switch showed %s over Hide Screen", now)
	}
	must("unhide", e.hide())
	_, err = c.call("RemoveScene", obj{"sceneName": sceneStarting})
	must("remove", err)
	_, err = c.call("CreateScene", obj{"sceneName": "Mine"})
	must("own scene", err)
	must("repair", e.do(order{Action: "set_up"}))
	scenes, err = c.call("GetSceneList", nil)
	must("scenes", err)
	if n := len(names(scenes, "scenes", "sceneName")); n != len(sceneOrder)+1 || str(scenes, "currentProgramSceneName") != sceneBoth {
		t.Fatalf("%d scenes, showing %s", n, str(scenes, "currentProgramSceneName"))
	}
	must("own scene away", func() error { _, err := c.call("RemoveScene", obj{"sceneName": "Mine"}); return err }())
	if stills != "" {
		// OBS reports no size for a source until it has drawn it once.
		a, ok := e.gameArea(c)
		for n := 0; !ok && n < 20; n++ {
			if e.scene != sceneBoth {
				t.Fatalf("scene %q", e.scene)
			}
			time.Sleep(100 * time.Millisecond)
			if a, ok = e.gameArea(c); ok {
				t.Logf("the size came after %d tries", n+1)
			}
		}
		if want := (area{784.0 / 1920, (132 + .25) / 1080, 1112.0 / 1920, 625.5 / 1080}); !ok || math.Abs(a.x-want.x)+math.Abs(a.y-want.y)+math.Abs(a.w-want.w)+math.Abs(a.h-want.h) > .002 {
			t.Fatalf("the game sits at %+v (%v), want %+v", a, ok, want)
		}
		// Viewer Cards find the game on a copied scene too, and only while it shows.
		must("copy", e.do(order{Action: "new_scene", Value: "My Both", Scene: sceneBoth}))
		must("show copy", e.show("My Both"))
		wait("copy shown", func() bool { return e.scene == "My Both" })
		_, ok = e.gameArea(c)
		for n := 0; !ok && n < 20; n++ {
			time.Sleep(100 * time.Millisecond)
			_, ok = e.gameArea(c)
		}
		if !ok {
			t.Fatal("no cards on a copied scene")
		}
		must("demo off", e.do(order{Action: "switch_part", Scene: "My Both", Source: srcDemo}))
		if _, ok := e.gameArea(c); ok {
			t.Fatal("cards over a game that is switched off")
		}
		must("back", e.show(sceneBoth))
		wait("back", func() bool { return e.scene == sceneBoth })
		must("copy away", e.do(order{Action: "delete_scene", Scene: "My Both"}))
	}
	must("hide", e.hide())
	wait("hidden", func() bool { return e.scene == sceneHidden })
	must("unhide", e.hide())
	wait("back", func() bool { return e.scene == sceneBoth })

	e.onPacket("game", inMatch(t, "0", ""))
	wait("a match switches to Gameplay", func() bool { return e.scene == sceneGame })
	if os.Getenv("RELAY_OBS_CLIPS") != "" {
		wait("replay buffer", func() bool { return e.buffer })
		time.Sleep(3 * time.Second)
		must("clip", e.saveClip("Keel Double Kill"))
		wait("clip kept", func() bool { return len(e.clips) == 1 })
		if _, err := os.Stat(e.clips[0].path); err != nil {
			t.Fatal(err)
		}
		t.Log("clip:", e.clips[0].path)
	}
	e.onPacket("game", parse(t, `{"v":1,"phase":"menu"}`))
	wait("and back after it", func() bool { return e.scene == sceneBoth })
	must("record", e.toggleRecord())
	wait("recording", func() bool { return e.recording })
	time.Sleep(time.Second)
	must("stop", e.toggleRecord())
	wait("stopped", func() bool { return !e.recording })
	if err := e.toggleLive(); err == nil {
		e.toggleLive()
		t.Fatal("going live without a stream key must explain itself")
	} else {
		t.Log("go live without a key:", err)
	}
	t.Log("clips note:", e.clipsNote)
}

// Runs against the same real OBS as TestRealOBS, with the broadcast scenes
// made as core/obs_link.gd makes them.
func TestRealCast(t *testing.T) {
	if os.Getenv("RELAY_OBS_PORT") == "" {
		t.Skip("RELAY_OBS_PORT is not set")
	}
	linuxKinds(os.Getenv("RELAY_OBS_PAGES"))
	e := newEngine(filepath.Join(t.TempDir(), "s.json"), "http://127.0.0.1:1")
	go e.run()
	wait := func(what string, f func() bool) {
		t.Helper()
		for range 80 {
			e.mu.Lock()
			ok := f()
			e.mu.Unlock()
			if ok {
				return
			}
			time.Sleep(250 * time.Millisecond)
		}
		t.Fatalf("%s: state %s, note %q, scene %q", what, e.obsState, e.obsNote, e.scene)
	}
	must := func(what string, err error) {
		t.Helper()
		if err != nil {
			t.Fatalf("%s: %v", what, err)
		}
	}
	wait("connects", func() bool { return e.obs != nil && e.obsState != obsClosed })
	c := e.connected()
	list, err := c.call("GetSceneCollectionList", nil)
	must("collections", err)
	if !slices.Contains(names(list, "sceneCollections", ""), castCollection) {
		wait("no scenes yet", func() bool { return e.obsState == obsUnmade })
		_, err = c.call("CreateSceneCollection", obj{"sceneCollectionName": castCollection})
		must("collection", err)
		for i, s := range castScenes {
			_, err = c.call("CreateScene", obj{"sceneName": s})
			must(s, err)
			if s == "Draft" {
				_, err = c.call("CreateInput", obj{"sceneName": s, "inputName": castCamera2, "inputKind": kind.camera, "inputSettings": obj{}})
				must(castCamera2, err)
			}
			if i > 0 {
				continue
			}
			for name, k := range map[string]string{castMic: kind.mic, castSound: kind.sound, castCamera: kind.camera} {
				_, err = c.call("CreateInput", obj{"sceneName": s, "inputName": name, "inputKind": k, "inputSettings": obj{}})
				must(name, err)
			}
		}
	} else {
		must("open", e.do(order{Action: "set_up"}))
	}
	wait("ready", func() bool { return e.obsState == obsReady && e.mic == castMic && e.micOn && e.gameOn })
	// Scenes from before the cameras: the app adds them, listed first.
	lister := obj{"sceneName": sceneHidden, "inputName": webcamLister, "inputKind": kind.camera, "inputSettings": obj{}, "sceneItemEnabled": false}
	if got, err := c.call("GetSceneItemList", obj{"sceneName": sceneHidden}); err != nil {
		t.Fatal(err)
	} else if !slices.Contains(names(got, "sceneItems", "sourceName"), webcamLister) {
		_, err = c.call("CreateInput", lister)
		must("lister", err)
	}
	for range 2 {
		must("make the camera", makeCamera(c, 0))
	}
	for _, scene := range []string{"Draft", "Match"} {
		got, err := c.call("GetSceneItemList", obj{"sceneName": scene})
		must(scene, err)
		n := 0
		for _, s := range names(got, "sceneItems", "sourceName") {
			if s == castCamera {
				n++
			}
		}
		if n != 1 {
			t.Fatal(scene, "has", names(got, "sceneItems", "sourceName"))
		}
	}
	if wins := os.Getenv("RELAY_OBS_WINDOWS"); wins != "" { // a picture stands in for the call
		window := filepath.Join(wins, "claude.png")
		for range 2 {
			must("make the call", makeCall(c, 1, window))
		}
		must("call", setCall(c, 1, window))
		items, err := c.call("GetSceneItemList", obj{"sceneName": "Draft"})
		must("draft", err)
		if got := names(items, "sceneItems", "sourceName"); !slices.Equal(got, []string{castCamera2, castCalls[1], castCamera, castCallSound}) {
			t.Fatal("Draft has", got)
		}
		e.readWebcams(c)
		var raw []byte
		for range 20 { // OBS loads the picture in its own time
			if raw, err = e.picture(e.faceOf(1), 320); err == nil {
				break
			}
			time.Sleep(100 * time.Millisecond)
		}
		must("the call's picture", err)
		img, err := jpeg.Decode(bytes.NewReader(raw))
		must("the call's picture", err)
		if r, g, b, _ := img.At(160, 90).RGBA(); e.faceOf(1) != castCalls[1] || r+g+b < 0x4000 {
			t.Fatal("the call shows nothing:", e.webcams, r, g, b)
		}
		must("call sound", e.toggleSound("call"))
	}
	_, err = c.call("SetCurrentProgramScene", obj{"sceneName": "Match"})
	must("match", err)
	must("hide", e.hide())
	time.Sleep(time.Second)
	raw, err := e.preview()
	must("preview", err)
	os.WriteFile(filepath.Join(os.Getenv("RELAY_OBS_PAGES"), "obs-cast-hidden.jpg"), raw, 0o644)
	must("show", e.hide())
	if now, _ := e.onAir(); now != "Match" {
		t.Fatal("back on", now)
	}
	must("mic off", e.toggleSound("mic"))
	wait("mic off", func() bool { return !e.micOn })
	must("mic on", e.toggleSound("mic"))
	must("record", e.toggleRecord())
	wait("recording", func() bool { return e.recording })
	e.mu.Lock()
	e.set.PlayAllowed = true
	e.mu.Unlock()
	if e.setMode(modePlay) == nil {
		t.Fatal("not while recording")
	}
	must("stop", e.toggleRecord())
	wait("stopped", func() bool { return !e.recording })
	must("play", e.do(order{Action: "mode", Value: modePlay}))
	must("play scenes", e.do(order{Action: "set_up"}))
	wait("play", func() bool { return e.obsState == obsReady && e.mic == srcMic })
	must("cast again", e.do(order{Action: "mode", Value: modeCast}))
	wait("cast", func() bool { return e.obsState == obsReady && e.mic == castMic })
	if err := e.toggleLive(); err == nil {
		e.toggleLive()
		t.Fatal("going live without a stream key must explain itself")
	}
}

// Edit Scenes against the same real OBS: a webcam goes where it is put, over
// the page, also in scenes that had none.
func TestRealEdit(t *testing.T) {
	if os.Getenv("RELAY_OBS_PORT") == "" {
		t.Skip("RELAY_OBS_PORT is not set")
	}
	linuxKinds(os.Getenv("RELAY_OBS_PAGES"))
	file := filepath.Join(t.TempDir(), "s.json")
	e := playEngine(t, file, "http://127.0.0.1:1")
	go e.run()
	must := func(what string, err error) {
		t.Helper()
		if err != nil {
			t.Fatalf("%s: %v", what, err)
		}
	}
	ready := func() bool { return e.state()["obs"] == obsReady }
	for n := 0; e.connected() == nil && n < 60; n++ {
		time.Sleep(250 * time.Millisecond)
	}
	must("set up", e.do(order{Action: "set_up"}))
	if !ready() {
		t.Fatal(e.state()["note"])
	}
	must("a clean start", e.do(order{Action: "reset"}))
	pink := image.NewRGBA(image.Rect(0, 0, 640, 480))
	draw.Draw(pink, pink.Bounds(), image.NewUniform(color.RGBA{255, 0, 255, 255}), image.Point{}, draw.Src)
	face := filepath.Join(t.TempDir(), "face.png")
	f, err := os.Create(face)
	must("face", err)
	must("face", png.Encode(f, pink))
	f.Close()
	must("camera", e.change(func(s *settings) error { s.Camera, s.CameraOn = face, true; return nil }))
	seen := func(scene string, x, y float64) bool {
		t.Helper()
		for range 8 {
			time.Sleep(250 * time.Millisecond)
			raw, err := e.picture(scene, 960)
			must("picture", err)
			shot, err := jpeg.Decode(bytes.NewReader(raw))
			must("picture", err)
			if r, g, b, _ := shot.At(int(x/2), int(y/2)).RGBA(); r > 0xC000 && g < 0x4000 && b > 0xC000 {
				return true
			}
		}
		return false
	}
	cam := func(action, scene string, x, y, w, h float64, on bool) {
		t.Helper()
		must(action, e.do(order{Action: action, Scene: scene, Source: srcCamera, X: x, Y: y, W: w, H: h, On: on}))
	}
	must("show", e.show(sceneBreak))
	if seen(sceneBreak, 1600, 850) {
		t.Fatal("Break has no webcam yet")
	}
	cam("switch_part", sceneBreak, 0, 0, 0, 0, true)
	if !seen(sceneBreak, 1600, 850) {
		t.Fatal("the webcam isn't on Break")
	}
	cam("move_part", sceneBreak, 100, 200, 600, 400, false)
	if !seen(sceneBreak, 120, 220) || !seen(sceneBreak, 680, 580) {
		t.Fatal("not where it was put")
	}
	must("copy", e.do(order{Action: "new_scene", Value: "My  Scene", Scene: sceneBreak}))
	if again := loadSettings(file); len(again.Scenes) != 1 || again.from("My Scene") != sceneBreak || again.Parts["My Scene"][srcCamera].W != 600 {
		t.Fatal(again.Scenes, again.Parts)
	}
	cam("switch_part", sceneBreak, 0, 0, 0, 0, false)
	must("show", e.show("My Scene"))
	if seen(sceneBreak, 300, 300) || !seen("My Scene", 300, 300) {
		t.Fatal("each scene has its own webcam")
	}
	// The camera switch works for every scene, but not where it was taken out.
	must("off", e.change(func(s *settings) error { s.CameraOn = false; return nil }))
	if seen("My Scene", 300, 300) {
		t.Fatal("the camera is off")
	}
	must("on", e.change(func(s *settings) error { s.CameraOn = true; return nil }))
	if !seen("My Scene", 300, 300) || seen(sceneBreak, 300, 300) {
		t.Fatal("back on in the wrong places")
	}
	// The page of Claude Big is solid where the webcam goes.
	cam("move_part", sceneClaude, 200, 300, 400, 300, false)
	must("show", e.show(sceneClaude))
	if !seen(sceneClaude, 400, 450) {
		t.Fatal("under the page or the window")
	}
	got, err := e.sceneParts(sceneClaude)
	must("parts", err)
	at := got["parts"].([]scenePart)
	if i := slices.IndexFunc(at, func(p scenePart) bool { return p.Source == srcCamera }); at[i].X != 200 || at[i].W != 400 || !at[i].On || got["changed"] != true {
		t.Fatal(at)
	}
	must("undo", e.do(order{Action: "reset_scene", Scene: sceneClaude}))
	if got, err = e.sceneParts(sceneClaude); err != nil || got["changed"] != false || got["parts"].([]scenePart)[4].X != 1504 || seen(sceneClaude, 400, 450) {
		t.Fatal("not back in its place")
	}
	for what, o := range map[string]order{
		"a taken name":  {Action: "new_scene", Value: "gameplay", Scene: sceneBreak},
		"no name":       {Action: "new_scene", Value: " ", Scene: sceneBreak},
		"outside":       {Action: "move_part", Scene: sceneBreak, Source: srcCamera, X: 1800, W: 400, H: 300},
		"another thing": {Action: "move_part", Scene: sceneBreak, Source: srcMic, W: 400, H: 300},
		"a built-in":    {Action: "delete_scene", Scene: sceneBreak},
	} {
		if e.do(o) == nil {
			t.Fatal(what)
		}
	}
	must("show", e.show("My Scene"))
	if e.do(order{Action: "delete_scene", Scene: "My Scene"}) == nil {
		t.Fatal("it is on air")
	}
	// A copy starts with the music as it is: off. A layer added in OBS keeps
	// its place at the bottom, and one in the middle too.
	c := e.connected()
	stack := func(scene string) (out []string, music any) {
		t.Helper()
		items, err := c.call("GetSceneItemList", obj{"sceneName": scene})
		must("items", err)
		rows, _ := items["sceneItems"].([]any)
		out = make([]string, len(rows))
		for _, r := range rows {
			o := r.(map[string]any)
			out[int(num(o, "sceneItemIndex"))] = str(o, "sourceName")
			if str(o, "sourceName") == srcMusic {
				music = o["sceneItemEnabled"]
			}
		}
		return
	}
	must("music off", e.change(func(s *settings) error { s.Music = false; return nil }))
	must("copy", e.do(order{Action: "new_scene", Value: "Quiet", Scene: sceneBreak}))
	if _, on := stack("Quiet"); on != false && e.settings().musicFile != "" {
		t.Fatal("music plays in a new scene:", on)
	}
	for i, name := range []string{"Backdrop Of Mine", "Mine In Between"} {
		made, err := c.call("CreateInput", obj{"sceneName": "Quiet", "inputName": name, "inputKind": kind.color, "inputSettings": obj{}})
		must("mine", err)
		_, err = c.call("SetSceneItemIndex", obj{"sceneName": "Quiet", "sceneItemId": made["sceneItemId"], "sceneItemIndex": i * 3})
		must("mine", err)
	}
	before, _ := stack("Quiet")
	must("chat", e.do(order{Action: "switch_part", Scene: "Quiet", Source: srcAlerts}))
	cam("move_part", "Quiet", 500, 500, 300, 200, true)
	if after, _ := stack("Quiet"); !slices.Equal(before, after) || after[0] != "Backdrop Of Mine" || after[3] != "Mine In Between" {
		t.Fatal(before, after)
	}
	cam("move_part", sceneClaude, 200, 300, 400, 300, false)
	if got, _ := stack(sceneClaude); slices.Index(got, srcCamera) < slices.Index(got, overlayName(sceneClaude)) {
		t.Fatal(got)
	}
	must("delete", e.do(order{Action: "delete_scene", Scene: "Quiet"}))
	must("show", e.show(sceneBreak))
	must("delete", e.do(order{Action: "delete_scene", Scene: "My Scene"}))
	list, err := e.connected().call("GetSceneList", nil)
	must("scenes", err)
	if slices.Contains(names(list, "scenes", "sceneName"), "My Scene") || len(e.settings().Scenes) != 0 {
		t.Fatal("still there")
	}
	must("everything back", e.do(order{Action: "reset"}))
	if seen(sceneBreak, 300, 300) || seen(sceneBreak, 1600, 850) {
		t.Fatal("Break has a webcam again")
	}
}
