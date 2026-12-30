package stream

import (
	"net"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"encoding/json"
)

func parse(t *testing.T, s string) packet {
	t.Helper()
	var p packet
	if err := json.Unmarshal([]byte(s), &p); err != nil {
		t.Fatal(err)
	}
	return p
}

func inMatch(t *testing.T, kills string, extra string) packet {
	return parse(t, `{"v":1,"phase":"online match","match":{"map":"Relay Prime","mode":"5v5","time":100,"me":{"id":"keel","voyager":"Keel","kills":`+kills+`}`+extra+`}}`)
}

func TestMatchFollowing(t *testing.T) {
	var g tracker
	at := time.Now()
	step := func(p packet) news { at = at.Add(time.Second); return g.feed(p, at) }
	menu := parse(t, `{"v":1,"phase":"menu"}`)
	if n := step(menu); n.entered || n.left {
		t.Fatal("the menu is not a match")
	}
	if n := step(inMatch(t, "3", "")); !n.entered {
		t.Fatal("entering a match")
	}
	if at = at.Add(clipDelay); g.play(at) != "" {
		t.Fatal("kills from before the app opened are not a play")
	}
	step(inMatch(t, "4", ""))
	step(inMatch(t, "5", ""))
	step(inMatch(t, "6", ""))
	if g.play(at.Add(time.Second)) != "" {
		t.Fatal("too early: more kills could follow")
	}
	if got := g.play(at.Add(clipDelay)); got != "Keel Triple Kill" {
		t.Fatalf("got %q", got)
	}
	if g.play(at.Add(2*clipDelay)) != "" {
		t.Fatal("a play is saved once")
	}
	step(inMatch(t, "7", ""))
	at = at.Add(streakGap)
	step(inMatch(t, "8", ""))
	if got := g.play(at.Add(clipDelay)); got != "" {
		t.Fatalf("two single kills are not a play: %q", got)
	}
	if n := step(inMatch(t, "8", `,"over":true,"won":true`)); n.clip != "Keel Win" || g.wins != 1 {
		t.Fatal("a win counts and is a clip")
	}
	if n := step(inMatch(t, "8", `,"over":true,"won":true`)); n.clip != "" || g.wins != 1 {
		t.Fatal("a win counts once")
	}
	if n := step(menu); !n.left {
		t.Fatal("leaving a match")
	}
	step(inMatch(t, "0", ""))
	step(inMatch(t, "0", `,"over":true,"won":false`))
	if n := g.lost(at.Add(time.Second)); n.left {
		t.Fatal("a second of silence is not a closed game")
	}
	if n := g.lost(at.Add(2 * feedStale)); !n.left {
		t.Fatal("a closed game ends the match")
	}
	step(inMatch(t, "0", `,"over":true,"won":false`))
	if g.wins != 1 || g.losses != 1 {
		t.Fatalf("record %d-%d", g.wins, g.losses)
	}
	if n := step(parse(t, `{"v":1,"phase":"practice","match":{"map":"Relay Prime","me":{"kills":9}}}`)); !n.left || n.entered {
		t.Fatal("practice is not a match")
	}
}

func TestWindows(t *testing.T) {
	list := []choice{
		{"", "The Relay | Play:Chrome_WidgetWin_1:chrome.exe"},
		{"", "The Relay Launcher:webview:RelayLauncher.exe"},
		{"", "main.tscn - The Relay:Engine:Godot_v4.7.1-stable_win64.exe"},
		{"", "Claude - Google Chrome:Chrome_WidgetWin_1:chrome.exe"},
	}
	if got := findGame(list); got != "" {
		t.Fatalf("no game open, got %q", got)
	}
	if got := findClaude(list); got != list[3].Value {
		t.Fatalf("Claude in a tab, got %q", got)
	}
	list = append(list, choice{"", "The Relay:Engine:MOBA-BETA.exe"}, choice{"", "Claude:Chrome_WidgetWin_1:claude.exe"})
	if got := findGame(list); got != list[4].Value {
		t.Fatalf("game, got %q", got)
	}
	if got := findClaude(list); got != list[5].Value {
		t.Fatalf("the Claude app comes first, got %q", got)
	}
	if got := findTools(list); got != "" {
		t.Fatalf("Design Tools is closed, got %q", got)
	}
	list = append(list, choice{"", "Relay Design Tools:webview:RelayDesignTools (1).exe"})
	if got := findTools(list); got != list[6].Value {
		t.Fatalf("Design Tools, got %q", got)
	}
	if title, _, exe := windowParts("a#3Ab #22:C:x.exe"); title != "a:b #" || exe != "x.exe" {
		t.Fatalf("%q %q", title, exe)
	}
	if !sameWindow("Old title:C:claude.exe", "New title:C:Claude.exe") || sameWindow("a:C:chrome.exe", "b:C:chrome.exe") {
		t.Fatal("same window")
	}
}

func TestRemoteKeepsWhatIsThere(t *testing.T) {
	file := filepath.Join(t.TempDir(), "a", "config.json")
	if err := enableRemote(file); err != nil {
		t.Fatal(err)
	}
	r := readRemote(file)
	if !r.enabled || r.port != 4455 || len(r.password) < 20 {
		t.Fatalf("fresh: enabled %v, port %d, password length %d", r.enabled, r.port, len(r.password))
	}
	os.WriteFile(file, []byte(`{broken`), 0o600)
	if err := enableRemote(file); err == nil {
		t.Fatal("a file it can't read must be left alone")
	}
	if raw, _ := os.ReadFile(file); string(raw) != "{broken" {
		t.Fatalf("changed to %s", raw)
	}
	os.WriteFile(file, []byte(`{"server_enabled":false,"server_port":5000,"server_password":"mine","alerts_enabled":true}`), 0o600)
	enableRemote(file)
	raw, _ := os.ReadFile(file)
	if r = readRemote(file); !r.enabled || r.port != 5000 || r.password != "mine" || !strings.Contains(string(raw), "alerts_enabled") {
		t.Fatalf("kept: %s", raw)
	}
}

// playEngine is an engine on a PC where Play is on.
func playEngine(t *testing.T, file, base string) *engine {
	t.Helper()
	e := newEngine(file, base)
	e.set.Mode, e.set.PlayAllowed = modePlay, true
	e.set.musicFile = placeMusic(filepath.Dir(file))
	return e
}

func TestServer(t *testing.T) {
	const host = "127.0.0.1:47841"
	file := filepath.Join(t.TempDir(), "settings.json")
	e := playEngine(t, file, "http://"+host)
	h := e.handler(host)
	ask := func(method, target, body, askHost, origin string) *httptest.ResponseRecorder {
		r := httptest.NewRequest(method, target, strings.NewReader(body))
		r.Host = askHost
		if origin != "" {
			r.Header.Set("Origin", origin)
		}
		w := httptest.NewRecorder()
		h.ServeHTTP(w, r)
		return w
	}
	if ask("GET", "/api/state", "", "evil.example", "").Code != http.StatusForbidden {
		t.Fatal("another host name must be refused")
	}
	if ask("POST", "/api/do", `{}`, host, "https://evil.example").Code != http.StatusForbidden {
		t.Fatal("another website must be refused")
	}
	good := func(body string) string {
		return ask("POST", "/api/settings", body, host, "http://"+host).Body.String()
	}
	if got := good(`{"task":"Fixing \u003cb\u003e","alerts_url":"https://x.example/alert?token=abc","channel":"@Some_One"}`); !strings.Contains(got, `"ok":true`) {
		t.Fatal(got)
	}
	if got := good(`{"alerts_url":"javascript:1"}`); strings.Contains(got, `"ok":true`) {
		t.Fatal("bad link accepted")
	}
	if got := good(`{"channel":"a/../b"}`); strings.Contains(got, `"ok":true`) {
		t.Fatal("bad channel accepted")
	}
	s := loadSettings(file)
	if s.Task != "Fixing <b>" || s.Channel != "Some_One" || !s.FollowMatch {
		t.Fatalf("saved %+v", s)
	}
	state := ask("GET", "/api/state", "", host, "").Body.String()
	if strings.Contains(state, "token=abc") || !strings.Contains(state, `"alerts_link":true`) {
		t.Fatal("the alerts link must not leave the app")
	}
	if got := good(`{"cards_secret":"not base64!"}`); strings.Contains(got, `"ok":true`) {
		t.Fatal("bad secret accepted")
	}
	good(`{"cards_secret":"c2VjcmV0LXNlY3JldA==","cards_client":"abcdefghijklmnopqrstuvwxyz0123","cards_channel":"12345"}`)
	good(`{"task":"Fixing \u003cb\u003e"}`)
	state = ask("GET", "/api/state", "", host, "").Body.String()
	if k, problem := e.cardKeys(); problem != "" || k.secret != "c2VjcmV0LXNlY3JldA==" || strings.Contains(state, "c2VjcmV0") || !strings.Contains(state, `"cards_secret":true`) {
		t.Fatal("the extension secret must be kept and never shown")
	}
	js := ask("GET", "/settings.js", "", host, "").Body.String()
	if strings.Contains(js, "<b>") || strings.Contains(js, "token=abc") || !strings.HasPrefix(js, "window.RELAY_SETTINGS = {") {
		t.Fatal(js)
	}
	if ask("GET", "/", "", host, "").Header().Get("X-Frame-Options") != "DENY" {
		t.Fatal("the app must not be framed")
	}
	e.onPacket("game", inMatch(t, "2", ""))
	if js = ask("GET", "/settings.js", "", host, "").Body.String(); !strings.Contains(js, `"voyager":"Keel"`) || !strings.Contains(js, "Relay Prime, 5v5") {
		t.Fatal(js)
	}
	for _, p := range []string{"/", "/overlay/gameplay.html", "/overlay/overlay.js"} {
		if ask("GET", p, "", host, "").Code != 200 {
			t.Fatal(p)
		}
	}
}

func TestFeedAnswersTheGame(t *testing.T) {
	got := make(chan packet, 1)
	var tips atomic.Bool
	feed, err := listenFeed(tips.Load, func(_ string, p packet) { got <- p })
	if err != nil {
		t.Skip("port in use: ", err)
	}
	defer feed.Close()
	game, err := net.Dial("udp4", feed.LocalAddr().String())
	if err != nil {
		t.Fatal(err)
	}
	defer game.Close()
	game.Write([]byte(`{"v":99,"phase":"menu"}`))
	game.Write([]byte(`{"v":1,"phase":"menu","tips":[{"slot":"Q"}]}`))
	if p := <-got; p.Phase != "menu" || len(p.Tips) == 0 {
		t.Fatalf("%+v", p)
	}
	// Without Viewer Cards the game is spared the work.
	game.SetReadDeadline(time.Now().Add(100 * time.Millisecond))
	if _, err = game.Read(make([]byte, 8)); err == nil {
		t.Fatal("the game works out tooltips nobody shows")
	}
	tips.Store(true)
	game.Write([]byte(`{"v":1,"phase":"menu"}`))
	<-got
	game.SetReadDeadline(time.Now().Add(2 * time.Second))
	if _, err = game.Read(make([]byte, 8)); err != nil {
		t.Fatal("the game never hears that the app is open: ", err)
	}
}

func TestCountdown(t *testing.T) {
	e := playEngine(t, filepath.Join(t.TempDir(), "s.json"), "http://127.0.0.1:1")
	since := func() int64 { return e.overlaySettings()["starting"].(obj)["since"].(int64) }
	if since() != 0 || e.restartTimer() == nil {
		t.Fatal("no countdown before the scene shows")
	}
	e.setScene(sceneStarting)
	began := since()
	if began == 0 {
		t.Fatal("showing the scene starts it")
	}
	time.Sleep(3 * time.Millisecond)
	e.setScene(sceneStarting)
	e.setScene(sceneHidden)
	e.setScene(sceneStarting)
	if since() != began {
		t.Fatal("Hide Screen must not restart it")
	}
	if err := e.do(order{Action: "timer"}); err != nil || since() <= began {
		t.Fatal("Restart Timer:", err)
	}
	e.setScene(sceneGame)
	if since() != 0 {
		t.Fatal("leaving the scene ends it")
	}
}

func TestMicHeard(t *testing.T) {
	e := playEngine(t, filepath.Join(t.TempDir(), "s.json"), "http://127.0.0.1:1")
	e.mic = srcMic
	hear := func(name string, peak float64) bool {
		e.heard = time.Time{}
		e.listen(obj{"inputs": []any{map[string]any{"inputName": name, "inputLevelsMul": []any{[]any{0.0, peak, peak}}}}})
		return !e.heard.IsZero()
	}
	if !hear(srcMic, .1) || hear(srcMic, .001) || hear(srcGameSound, .5) {
		t.Fatal("only speech into the mic counts")
	}
}

func TestClearRunningKey(t *testing.T) {
	const host = "127.0.0.1:47841"
	e := playEngine(t, filepath.Join(t.TempDir(), "settings.json"), "")
	e.set.Uses = usesRelay
	var sent []string
	e.obs = dialFake(t, func(request string, d obj) (obj, int) {
		if request == "SetStreamServiceSettings" {
			sent = append(sent, d["streamServiceSettings"].(obj)["key"].(string))
		}
		return obj{}, 0
	})
	h := e.handler(host)
	for _, body := range []string{`{"stream_key":"test-key"}`, `{"task":"x"}`, `{"stream_key":" "}`} {
		r := httptest.NewRequest("POST", "/api/settings", strings.NewReader(body))
		r.Host = host
		w := httptest.NewRecorder()
		h.ServeHTTP(w, r)
		if !strings.Contains(w.Body.String(), `"ok":true`) {
			t.Fatal(w.Body.String())
		}
	}
	if len(sent) != 2 || sent[0] != "test-key" || sent[1] != "" || loadSettings(e.file).StreamKey != "" {
		t.Fatal("expected one key update and one clear")
	}
}

func TestRefusedKeyBlocksStart(t *testing.T) {
	e := playEngine(t, filepath.Join(t.TempDir(), "settings.json"), "")
	e.set.Uses = usesRelay
	var sends atomic.Int32
	e.obs, e.obsState = dialFake(t, func(request string, d obj) (obj, int) {
		switch request {
		case "SetStreamServiceSettings":
			sends.Add(1)
			return obj{}, 500
		case "GetStreamServiceSettings", "StartStream":
			t.Error("continued after refusing the saved key")
		}
		return obj{}, 0
	}), obsReady
	for range 2 {
		if e.toggleLive() == nil {
			t.Fatal("accepted a refused clear")
		}
	}
	if sends.Load() != 2 {
		t.Fatal("did not retry")
	}
}

func TestEditRechecksSource(t *testing.T) {
	e := playEngine(t, filepath.Join(t.TempDir(), "settings.json"), "")
	e.obs, e.obsState = dialFake(t, func(string, obj) (obj, int) { return obj{}, 0 }), obsReady
	err := e.editScene("copy", "deleted", func(s settings, _ *obsClient) (settings, error) {
		t.Fatal("edited a missing scene")
		return s, nil
	}, nil)
	if err == nil || err.Error() != "No such scene" {
		t.Fatal(err)
	}
}
