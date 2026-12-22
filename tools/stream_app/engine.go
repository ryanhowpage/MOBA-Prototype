package main

import (
	"encoding/base64"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
	"sync"
	"time"
)

var errNoOBS = errors.New("OBS Studio is not installed on this PC")

// What the app tells the page about OBS.
const (
	obsMissing = "missing" // not installed
	obsClosed  = "closed"  // press Start OBS
	obsLocked  = "locked"  // open, but its remote control is off
	obsOther   = "other"   // connected, another scene collection is showing
	obsReady   = "ready"
)

type clip struct {
	Name string `json:"name"`
	At   string `json:"at"`
	path string
}

type engine struct {
	mu   sync.Mutex
	file string
	base string
	set  settings
	// work keeps scene building, window changes and switches one at a time.
	work sync.Mutex

	obs      *obsClient
	obsState string
	obsNote  string
	version  string

	live, recording      bool
	liveTime, recordTime string
	liveTrouble          bool
	scene                string
	mic, pc              string // OBS's names for the two global sound sources
	micOn, gameOn, pcOn  bool
	windows, cameras     []choice
	game                 tracker
	tips                 []byte
	beforeHidden         string
	beforeMatch          string
	clipName             string
	clips                []clip
	clipsNote            string
	buffer               bool
	leftMatch            time.Time
	cardsNote            string
	cardsLive            bool
	hotkey               bool
}

func newEngine(file, base string) *engine {
	return &engine{file: file, base: base, set: loadSettings(file), obsState: obsClosed}
}

func (e *engine) settings() settings {
	e.mu.Lock()
	defer e.mu.Unlock()
	return e.set
}

// change edits the settings, saves them and updates the sources in OBS.
func (e *engine) change(f func(*settings) error) error {
	e.mu.Lock()
	next := e.set
	next.Steps = slices.Clone(e.set.Steps)
	if err := f(&next); err != nil {
		e.mu.Unlock()
		return err
	}
	old := e.set
	e.set = next
	err := saveSettings(e.file, next)
	c, ready := e.obs, e.obsState == obsReady
	e.mu.Unlock()
	if err != nil {
		return err
	}
	sources := func(s settings) [8]string {
		return [8]string{s.Claude, s.Demo, s.Game, s.Camera, s.Channel, s.ChatURL, s.AlertsURL, fmt.Sprint(s.CameraOn)}
	}
	if ready && sources(old) != sources(next) {
		e.work.Lock()
		defer e.work.Unlock()
		return applySources(c, next, e.base)
	}
	return nil
}

// run keeps the app connected to OBS and its picture of OBS up to date.
func (e *engine) run() {
	for {
		c := e.connect()
		if c == nil {
			time.Sleep(2 * time.Second)
			continue
		}
		go e.watchEvents(c)
		e.prepare(c)
		for n := 0; ; n++ {
			if err := e.poll(c, n%3 == 0); err != nil {
				select {
				case <-c.closed:
				default:
					time.Sleep(time.Second)
					continue
				}
			}
			select {
			case <-c.closed:
			case <-time.After(time.Second):
				continue
			}
			break
		}
		e.mu.Lock()
		e.obs, e.obsState, e.obsNote = nil, obsClosed, ""
		e.live, e.recording, e.buffer, e.scene = false, false, false, ""
		e.mu.Unlock()
	}
}

func (e *engine) connect() *obsClient {
	r := obsRemote()
	state, note := obsClosed, ""
	defer func() {
		e.mu.Lock()
		if e.obs == nil {
			e.obsState, e.obsNote = state, note
		}
		e.mu.Unlock()
	}()
	if !obsRunning() {
		return nil
	}
	if !r.enabled {
		state = obsLocked
		return nil
	}
	c, err := dialOBS(r.port, r.password)
	if err != nil {
		// Still starting, or its password changed since it was read.
		if errors.Is(err, errPassword) {
			state, note = obsLocked, err.Error()
		} else {
			note = "Waiting for OBS"
		}
		return nil
	}
	e.mu.Lock()
	e.obs, e.obsState, e.obsNote = c, obsOther, ""
	if v, err := c.callLocked(&e.mu, "GetVersion"); err == nil {
		e.version = str(v, "obsVersion")
	}
	e.mu.Unlock()
	return c
}

// callLocked makes a call without holding the lock meanwhile.
func (c *obsClient) callLocked(mu *sync.Mutex, request string) (obj, error) {
	mu.Unlock()
	defer mu.Lock()
	return c.call(request, nil)
}

// prepare finishes connecting when OBS already shows the Relay scenes.
func (e *engine) prepare(c *obsClient) {
	list, err := c.call("GetSceneCollectionList", nil)
	if err == nil && str(list, "currentSceneCollectionName") == collection {
		err = e.setUp(c, false)
	}
	if err != nil {
		e.note(err.Error())
	}
}

func (e *engine) note(s string) {
	e.mu.Lock()
	e.obsNote = s
	e.mu.Unlock()
}

// setUp opens the Relay scenes and makes what is missing.
func (e *engine) setUp(c *obsClient, reset bool) error {
	e.work.Lock()
	defer e.work.Unlock()
	if err := openCollection(c); err != nil {
		return err
	}
	set := e.settings()
	first := set.Layout == 0
	if err := buildScenes(c, set, e.base, reset || set.Layout != layoutVersion); err != nil {
		return err
	}
	special, err := c.call("GetSpecialInputs", nil)
	if err != nil {
		return err
	}
	pc, mic := str(special, "desktop1"), str(special, "mic1")
	if first && pc != "" && e.hasInput(c, srcGameSound) {
		// Viewers hear the game, not every program on the PC.
		if _, err = c.call("SetInputMute", obj{"inputName": pc, "inputMuted": true}); err != nil {
			return err
		}
	}
	e.mu.Lock()
	e.set.Layout = layoutVersion
	err = saveSettings(e.file, e.set)
	e.pc, e.mic = pc, mic
	e.obsState, e.obsNote = obsReady, ""
	e.mu.Unlock()
	return err
}

func (e *engine) hasInput(c *obsClient, name string) bool {
	_, err := c.call("GetInputMute", obj{"inputName": name})
	return err == nil
}

func (e *engine) poll(c *obsClient, slow bool) error {
	stream, err := c.call("GetStreamStatus", nil)
	if err != nil {
		return err
	}
	record, err := c.call("GetRecordStatus", nil)
	if err != nil {
		return err
	}
	scene, err := c.call("GetCurrentProgramScene", nil)
	if err != nil {
		return err
	}
	e.mu.Lock()
	e.live, e.liveTime = yes(stream, "outputActive"), clock(num(stream, "outputDuration"))
	total, skipped := num(stream, "outputTotalFrames"), num(stream, "outputSkippedFrames")
	e.liveTrouble = yes(stream, "outputReconnecting") || num(stream, "outputCongestion") > .5 || (total > 600 && skipped/total > .02)
	e.recording, e.recordTime = yes(record, "outputActive"), clock(num(record, "outputDuration"))
	e.scene = str(scene, "currentProgramSceneName")
	ready, pc, mic := e.obsState == obsReady, e.pc, e.mic
	e.mu.Unlock()
	if !ready {
		return nil
	}
	list, err := c.call("GetSceneCollectionList", nil)
	if err != nil {
		return err
	}
	if str(list, "currentSceneCollectionName") != collection {
		e.mu.Lock()
		e.obsState = obsOther
		e.mu.Unlock()
		return nil
	}
	on := func(name string) bool {
		if name == "" {
			return false
		}
		m, err := c.call("GetInputMute", obj{"inputName": name})
		return err == nil && !yes(m, "inputMuted")
	}
	micOn, gameOn, pcOn := on(mic), on(srcGameSound), on(pc)
	e.mu.Lock()
	e.micOn, e.gameOn, e.pcOn = micOn, gameOn, pcOn
	e.mu.Unlock()
	e.keepBuffer(c)
	if slow {
		return e.findWindows(c)
	}
	return nil
}

// findWindows refreshes the lists of windows and cameras, and connects the
// Claude and game windows by itself when they open.
func (e *engine) findWindows(c *obsClient) error {
	wins, err := choices(c, srcDemo, kind.windowField)
	if err != nil {
		return err
	}
	cams, _ := choices(c, srcCamera, kind.cameraField)
	e.mu.Lock()
	e.windows, e.cameras = wins, cams
	set := e.set
	e.mu.Unlock()
	open := func(v string) bool {
		return slices.ContainsFunc(wins, func(w choice) bool { return sameWindow(v, w.Value) })
	}
	claude, game := set.Claude, set.Game
	if !open(claude) {
		if w := findClaude(wins); w != "" {
			claude = w
		}
	}
	if !open(game) {
		if w := findGame(wins); w != "" {
			game = w
		}
	}
	if claude != set.Claude || game != set.Game {
		return e.change(func(s *settings) error { s.Claude, s.Game = claude, game; return nil })
	}
	return nil
}

// sameWindow says whether OBS would still find the window: titles change all
// the time, except that a browser is only the same window with the same title.
func sameWindow(a, b string) bool {
	_, ca, ea := windowParts(a)
	_, cb, eb := windowParts(b)
	return a == b || (ea != "" && !isBrowser(a) && ca == cb && strings.EqualFold(ea, eb))
}

func clock(ms float64) string {
	s := int(ms / 1000)
	if s >= 3600 {
		return fmt.Sprintf("%d:%02d:%02d", s/3600, s/60%60, s%60)
	}
	return fmt.Sprintf("%d:%02d", s/60, s%60)
}

var errNotReady = errors.New("OBS is not ready yet")

func (e *engine) client() (*obsClient, error) {
	e.mu.Lock()
	defer e.mu.Unlock()
	if e.obs == nil || e.obsState != obsReady {
		return nil, errNotReady
	}
	return e.obs, nil
}

func (e *engine) show(scene string) error {
	if !slices.Contains(sceneOrder, scene) {
		return errors.New("No such scene")
	}
	c, err := e.client()
	if err != nil {
		return err
	}
	if _, err = c.call("SetCurrentProgramScene", obj{"sceneName": scene}); err != nil {
		return err
	}
	e.mu.Lock()
	e.scene = scene
	e.mu.Unlock()
	return nil
}

// hide covers the stream at once; a second press goes back.
func (e *engine) hide() error {
	e.mu.Lock()
	scene, back := e.scene, e.beforeHidden
	e.mu.Unlock()
	if scene == sceneHidden {
		if back == "" {
			back = sceneBreak
		}
		return e.show(back)
	}
	if err := e.show(sceneHidden); err != nil {
		return err
	}
	e.mu.Lock()
	e.beforeHidden = scene
	e.mu.Unlock()
	return nil
}

func (e *engine) toggleLive() error {
	c, err := e.client()
	if err != nil {
		return err
	}
	status, err := c.call("GetStreamStatus", nil)
	if err != nil {
		return err
	}
	if yes(status, "outputActive") {
		_, err = c.call("StopStream", nil)
		return err
	}
	service, err := c.call("GetStreamServiceSettings", nil)
	if err != nil {
		return err
	}
	// Only whether a key is there: it is never kept or passed on.
	s, _ := service["streamServiceSettings"].(map[string]any)
	if str(s, "key") == "" && str(service, "streamServiceType") == "rtmp_common" {
		return errors.New("Connect your Twitch account in OBS first: Settings, then Stream")
	}
	_, err = c.call("StartStream", nil)
	return err
}

func (e *engine) toggleRecord() error {
	c, err := e.client()
	if err != nil {
		return err
	}
	_, err = c.call("ToggleRecord", nil)
	return err
}

func (e *engine) toggleSound(which string) error {
	c, err := e.client()
	if err != nil {
		return err
	}
	e.mu.Lock()
	mic, pc := e.mic, e.pc
	e.mu.Unlock()
	name := map[string]string{"mic": mic, "game": srcGameSound, "pc": pc}[which]
	if name == "" {
		return errors.New("OBS has no such sound source")
	}
	got, err := c.call("ToggleInputMute", obj{"inputName": name})
	if err != nil {
		return err
	}
	on := !yes(got, "inputMuted")
	// The whole PC's sound includes the game: both at once would echo.
	other := map[string]string{"game": pc, "pc": srcGameSound}[which]
	if on && other != "" {
		if _, err = c.call("SetInputMute", obj{"inputName": other, "inputMuted": true}); err != nil && obsCode(err) != obsNotFound {
			return err
		}
	}
	e.mu.Lock()
	defer e.mu.Unlock()
	switch which {
	case "mic":
		e.micOn = on
	case "game":
		e.gameOn, e.pcOn = on, e.pcOn && !on
	case "pc":
		e.pcOn, e.gameOn = on, e.gameOn && !on
	}
	return nil
}

// ------------------------------------------------------------------- clips

// keepBuffer runs OBS's replay buffer during matches, so a play that already
// happened can still be saved.
func (e *engine) keepBuffer(c *obsClient) {
	e.mu.Lock()
	want := e.set.AutoClips && (e.game.inMatch || time.Since(e.leftMatch) < 20*time.Second)
	enabled, noted := e.set.AutoClips, e.clipsNote
	e.mu.Unlock()
	status, err := c.call("GetReplayBufferStatus", nil)
	note := ""
	if err != nil && enabled {
		if noted == "" {
			c.call("SetProfileParameter", obj{"parameterCategory": "SimpleOutput", "parameterName": "RecRB", "parameterValue": "true"})
			c.call("SetProfileParameter", obj{"parameterCategory": "SimpleOutput", "parameterName": "RecRBTime", "parameterValue": "30"})
			c.call("SetProfileParameter", obj{"parameterCategory": "AdvOut", "parameterName": "RecRB", "parameterValue": "true"})
			c.call("SetProfileParameter", obj{"parameterCategory": "AdvOut", "parameterName": "RecRBTime", "parameterValue": "30"})
		}
		note = "Close OBS and start it again once to turn clips on"
	}
	active := err == nil && yes(status, "outputActive")
	if err == nil && want != active {
		request := "StopReplayBuffer"
		if want {
			request = "StartReplayBuffer"
		}
		if _, err = c.call(request, nil); err == nil {
			active = want
		} else if want {
			note = "OBS could not start its replay buffer. Check the recording settings in OBS"
		}
	}
	e.mu.Lock()
	e.buffer, e.clipsNote = active, note
	e.mu.Unlock()
}

func (e *engine) saveClip(name string) error {
	c, err := e.client()
	if err != nil {
		return err
	}
	e.mu.Lock()
	on := e.buffer
	e.mu.Unlock()
	if !on {
		return errors.New("Clips are only running during a match")
	}
	e.mu.Lock()
	e.clipName = name
	e.mu.Unlock()
	_, err = c.call("SaveReplayBuffer", nil)
	return err
}

var unsafeName = regexp.MustCompile(`[^A-Za-z0-9 ._-]+`)

func (e *engine) watchEvents(c *obsClient) {
	for {
		select {
		case <-c.closed:
			return
		case ev := <-c.events:
			switch ev.Type {
			case "ReplayBufferSaved":
				e.keepClip(str(ev.Data, "savedReplayPath"), time.Now())
			case "CurrentProgramSceneChanged":
				e.mu.Lock()
				e.scene = str(ev.Data, "sceneName")
				e.mu.Unlock()
			}
		}
	}
}

// keepClip gives a saved clip a name that says what happened in it.
func (e *engine) keepClip(path string, now time.Time) {
	e.mu.Lock()
	defer e.mu.Unlock()
	name := e.clipName
	e.clipName = ""
	if name == "" {
		name = "Clip"
	}
	want := filepath.Join(filepath.Dir(path), now.Format("2006-01-02 15-04-05 ")+unsafeName.ReplaceAllString(name, "")+filepath.Ext(path))
	if os.Rename(path, want) == nil {
		path = want
	}
	e.clips = append([]clip{{name, now.Format("3:04 PM"), path}}, e.clips...)
	if len(e.clips) > 20 {
		e.clips = e.clips[:20]
	}
}

func (e *engine) openClips() error {
	e.mu.Lock()
	dir := ""
	if len(e.clips) > 0 {
		dir = filepath.Dir(e.clips[0].path)
	}
	c := e.obs
	e.mu.Unlock()
	if dir == "" && c != nil {
		if got, err := c.call("GetRecordDirectory", nil); err == nil {
			dir = str(got, "recordDirectory")
		}
	}
	if dir == "" {
		return errors.New("No clips yet")
	}
	return openTarget(dir)
}

// ----------------------------------------------------------------- the game

func (e *engine) onPacket(p packet) {
	now := time.Now()
	e.mu.Lock()
	n := e.game.feed(p, now)
	if len(p.Tips) > 0 {
		e.tips = p.Tips
	}
	if n.left {
		e.leftMatch = now
	}
	follow, scene, back := e.set.FollowMatch && e.obsState == obsReady, e.scene, e.beforeMatch
	clips := e.set.AutoClips
	play := e.game.play(now)
	target := ""
	if follow && n.entered && (scene == sceneBoth || scene == sceneDemo) {
		e.beforeMatch, target = scene, sceneGame
	} else if n.left {
		if follow && scene == sceneGame && back != "" {
			target = back
		}
		e.beforeMatch = ""
	}
	e.mu.Unlock()
	if target != "" {
		go e.show(target)
	}
	if n.clip != "" {
		play = n.clip
	}
	if clips && play != "" {
		go e.saveClip(play)
	}
}

func (e *engine) preview() ([]byte, error) {
	e.mu.Lock()
	c, scene := e.obs, e.scene
	e.mu.Unlock()
	if c == nil || scene == "" {
		return nil, errNotReady
	}
	got, err := c.call("GetSourceScreenshot", obj{"sourceName": scene, "imageFormat": "jpg", "imageWidth": 800, "imageCompressionQuality": 70})
	if err != nil {
		return nil, err
	}
	_, data, _ := strings.Cut(str(got, "imageData"), ",")
	return base64.StdEncoding.DecodeString(data)
}
