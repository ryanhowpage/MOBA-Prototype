package stream

import (
	"encoding/json"
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"

	"github.com/gorilla/websocket"
)

// fakeOBS answers like an OBS that already has the Relay collection, with
// only what the sound setup needs. muted holds every sound source.
type fakeOBS struct {
	kinds   []string
	special obj
	muted   map[string]bool
	set     []string // SetInputSettings, in order
	refuse  func(request string, d obj) bool
}

func (f *fakeOBS) answer(request string, d obj) (obj, int) {
	name, _ := d["inputName"].(string)
	if f.refuse != nil && f.refuse(request, d) {
		return nil, 500
	}
	_, there := f.muted[name]
	switch request {
	case "GetSceneCollectionList":
		return obj{"currentSceneCollectionName": collection}, 0
	case "GetInputKindList":
		return obj{"inputKinds": f.kinds}, 0
	case "GetSpecialInputs":
		return f.special, 0
	case "GetInputList":
		rows := []obj{}
		for n := range f.muted {
			rows = append(rows, obj{"inputName": n})
		}
		return obj{"inputs": rows}, 0
	case "CreateInput":
		f.muted[name] = false
	case "GetInputMute":
		if !there {
			return nil, obsNotFound
		}
		return obj{"inputMuted": f.muted[name]}, 0
	case "SetInputMute":
		f.muted[name] = d["inputMuted"].(bool)
	case "SetInputSettings":
		f.set = append(f.set, name)
	}
	return obj{"sceneItemId": 1, "baseWidth": 1920, "baseHeight": 1080}, 0
}

func (f *fakeOBS) dial(t *testing.T) *obsClient {
	t.Helper()
	return dialFake(t, f.answer)
}

// dialFake connects to an OBS that answers with answer.
func dialFake(t *testing.T, answer func(string, obj) (obj, int)) *obsClient {
	t.Helper()
	up := websocket.Upgrader{}
	s := httptest.NewServer(http.HandlerFunc(func(rw http.ResponseWriter, r *http.Request) {
		ws, err := up.Upgrade(rw, r, nil)
		if err != nil {
			return
		}
		defer ws.Close()
		ws.WriteJSON(obj{"op": 0, "d": obj{}})
		var m obsMessage
		if ws.ReadJSON(&m) != nil {
			return
		}
		ws.WriteJSON(obj{"op": 2, "d": obj{}})
		for ws.ReadJSON(&m) == nil {
			var q struct {
				RequestType, RequestID string
				RequestData            obj
			}
			json.Unmarshal(m.D, &q)
			data, code := answer(q.RequestType, q.RequestData)
			ws.WriteJSON(obj{"op": 7, "d": obj{"requestType": q.RequestType, "requestId": q.RequestID,
				"requestStatus": obj{"result": code == 0, "code": code}, "responseData": data}})
		}
	}))
	t.Cleanup(s.Close)
	c, err := dialOBS(s.Listener.Addr().(*net.TCPAddr).Port, "")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(c.close)
	return c
}

func TestSoundSetup(t *testing.T) {
	all := []string{kind.window, kind.browser, kind.sound, kind.mic, kind.pc}
	build := func(f *fakeOBS, e *engine) error { return e.build(f.dial(t), false) }
	fresh := func() *engine { return playEngine(t, filepath.Join(t.TempDir(), "s.json"), "http://127.0.0.1:1") }

	f, e := &fakeOBS{kinds: all, muted: map[string]bool{}}, fresh()
	if err := build(f, e); err != nil || f.muted[srcMic] || !f.muted[srcPC] || e.mic != srcMic || e.pc != srcPC {
		t.Fatalf("no sound in OBS yet: %v, %v", err, f.muted)
	}
	f.muted[srcMic], f.muted[srcPC] = true, false
	if err := build(f, e); err != nil || !f.muted[srcMic] || f.muted[srcPC] {
		t.Fatalf("connecting again leaves both as they are: %v, %v", err, f.muted)
	}

	f = &fakeOBS{kinds: all, special: obj{"mic1": "Mic/Aux", "desktop1": "Desktop Audio"}, muted: map[string]bool{"Mic/Aux": true, "Desktop Audio": true}}
	if err := build(f, fresh()); err != nil || !f.muted[srcMic] || !f.muted[srcPC] {
		t.Fatalf("a mic that was off stays off: %v, %v", err, f.muted)
	}
	f.muted = map[string]bool{"Mic/Aux": false, "Desktop Audio": true}
	if err := build(f, fresh()); err != nil || f.muted[srcMic] || !f.muted["Mic/Aux"] {
		t.Fatalf("a mic that was on moves to the app's own: %v, %v", err, f.muted)
	}

	f = &fakeOBS{kinds: []string{kind.window, kind.browser, kind.mic, kind.pc}, muted: map[string]bool{}}
	if err := build(f, fresh()); err != nil || f.muted[srcPC] {
		t.Fatalf("without per-program sound viewers hear the PC: %v, %v", err, f.muted)
	}

	f, e = &fakeOBS{kinds: all, muted: map[string]bool{}}, fresh()
	f.refuse = func(request string, d obj) bool { return request == "SetInputMute" }
	if err := build(f, e); err == nil || f.muted[srcPC] {
		t.Fatal("the mute was refused:", err)
	}
	f.refuse = nil
	if err := build(f, e); err != nil || !f.muted[srcPC] || f.muted[srcMic] {
		t.Fatalf("the next try mutes it: %v, %v", err, f.muted)
	}
}

func TestHalfAppliedChange(t *testing.T) {
	f := &fakeOBS{kinds: []string{kind.window, kind.browser, kind.camera}, muted: map[string]bool{}}
	e := playEngine(t, filepath.Join(t.TempDir(), "s.json"), "http://127.0.0.1:1")
	c := f.dial(t)
	pick := func(camera string) error { return e.change(func(s *settings) error { s.Camera = camera; return nil }) }
	e.set.Camera = "A"
	e.obs = c
	if err := e.build(c, false); err != nil {
		t.Fatal(err)
	}
	f.set = nil
	if err := e.change(func(s *settings) error { s.Channel = "relay"; return nil }); err != nil || len(f.set) != 1 || f.set[0] != srcChat {
		t.Fatal("only the chat changed:", err, f.set)
	}
	f.refuse = func(request string, d obj) bool { return request == "GetSceneItemId" }
	e.set.CameraOn = false
	if err := e.change(func(s *settings) error { s.Camera, s.CameraOn = "B", true; return nil }); err == nil {
		t.Fatal("a refused change must say so")
	}
	f.refuse, f.set = nil, nil
	if err := pick("A"); err != nil || len(f.set) != 1 || f.set[0] != srcCamera {
		t.Fatal("going back sets the camera again:", err, f.set)
	}
}

func TestMusicFile(t *testing.T) {
	dir := t.TempDir()
	old := filepath.Join(dir, "idle-music.ogg")
	os.WriteFile(old, []byte("before"), 0o600)
	path := placeMusic(dir)
	if path == "" {
		t.Skip("build.sh makes the music")
	}
	if _, err := os.Stat(old); err == nil || path == old {
		t.Fatal("new music needs a new name, and the old file goes")
	}
	if again := placeMusic(dir); again != path {
		t.Fatal(again)
	}
}

func TestRefusedSceneChanges(t *testing.T) {
	e := playEngine(t, filepath.Join(t.TempDir(), "s.json"), "")
	f := &fakeOBS{kinds: []string{kind.window, kind.browser, kind.sound, kind.mic, kind.pc}, muted: map[string]bool{}}
	e.obs, e.obsState = f.dial(t), obsReady
	move := order{Scene: sceneClaude, Source: srcClaude, X: 100, W: 400, H: 300}
	if err := e.movePart(move); err != nil {
		t.Fatal(err)
	}
	check := func(want float64) {
		t.Helper()
		for _, s := range []settings{e.settings(), loadSettings(e.file)} {
			if got := s.Parts[sceneClaude][srcClaude].X; got != want {
				t.Fatalf("saved X = %v, want %v", got, want)
			}
		}
	}
	check(100)
	f.refuse = func(request string, d obj) bool { return request == "SetSceneItemTransform" }
	move.X = 200
	if e.movePart(move) == nil {
		t.Fatal("expected a refused move")
	}
	check(100)
	if e.build(e.obs, true) == nil {
		t.Fatal("expected a refused reset")
	}
	check(100)
	f.refuse = nil
	if err := e.build(e.obs, true); err != nil {
		t.Fatal(err)
	}
	check(0)
}

func TestRefusedNewSceneLeavesNothing(t *testing.T) {
	e := playEngine(t, filepath.Join(t.TempDir(), "s.json"), "")
	f := &fakeOBS{kinds: []string{kind.window, kind.browser, kind.sound, kind.mic, kind.pc}, muted: map[string]bool{}}
	scenes := map[string]bool{}
	e.obs, e.obsState = dialFake(t, func(request string, d obj) (obj, int) {
		out, code := f.answer(request, d)
		name, _ := d["sceneName"].(string)
		switch {
		case code != 0:
		case request == "CreateScene":
			scenes[name] = true
		case request == "RemoveScene":
			delete(scenes, name)
		case request == "GetSceneList":
			rows := []obj{}
			for scene := range scenes {
				rows = append(rows, obj{"sceneName": scene})
			}
			return obj{"scenes": rows}, 0
		}
		return out, code
	}), obsReady
	f.refuse = func(request string, d obj) bool { return request == "SetSceneItemTransform" }
	if e.newScene("Mine", sceneClaude) == nil || scenes["Mine"] || len(e.settings().Scenes) != 0 {
		t.Fatal("a refused scene must not stay in OBS or the settings")
	}
	f.refuse = nil
	if err := e.newScene("Mine", sceneClaude); err != nil {
		t.Fatal("the name must be free again:", err)
	}
}
