package stream

import (
	"crypto/sha256"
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
	obsUnmade  = "unmade"  // connected, and the game has not made the broadcast scenes
	obsReady   = "ready"
)

type clip struct {
	Name string `json:"name"`
	At   string `json:"at"`
	path string
}

type engine struct {
	// turn keeps a look at OBS and a change of mode apart. Taken before every
	// other lock.
	turn sync.Mutex
	mu   sync.Mutex
	// engineExe is The Relay's own engine, "" where there is none.
	engineExe string
	// carrier is this app while it still has to unpack the engine it carries
	// into engineHome.
	carrier, engineHome, engineProblem string
	engineAt                           time.Time            // its last start by this app
	engineWhy                          string               // why it could not run
	trying                             map[string]cameraTry // by source, with work held
	file                               string
	base                               string
	set                                settings
	// work keeps scene building, window changes and switches one at a time.
	work sync.Mutex
	// applied is what the sources in OBS were last set to, and after it what
	// failed halfway since. Guarded by work.
	applied []settings
	// switching keeps scene switches one at a time, so an automatic one can
	// never land on top of Hide Screen.
	switching sync.Mutex

	obs      *obsClient
	obsState string
	obsNote  string
	version  string
	films    bool // it can send a moving preview (film.go)

	live, recording        bool
	liveTime, recordTime   string
	liveTrouble            bool
	liveError              string // why the stream ended, from the Relay engine
	scene                  string
	since                  time.Time // when the Starting Soon countdown began, zero while that scene is off
	mic, pc                string    // the sources behind the Mic and Everything on PC buttons
	heard                  time.Time // when the mic last picked something up
	micOn, gameOn, pcOn    bool
	windows, cameras, mics []choice
	game                   tracker
	tips                   []byte
	starting               map[string]time.Time // outputs on their way up, by their OBS event, and when to stop waiting
	startError             string               // why the last one never began
	beforeMatch            string
	clipName               string
	clips                  []clip
	clipsNote              string
	buffer                 bool
	leftMatch              time.Time
	cardsNote              string
	cardsLive              bool
	cardsGood              bool // Twitch took the keys
	bufferMine             bool // this app started OBS's replay buffer, so it may stop it
	hotkey                 bool
	wake                   chan struct{} // makes run look at OBS now
	camerasAt              time.Time
	webcams                [2]string // each caster's webcam in OBS, "" for none
	webcamThere            [2]bool   // the scenes have a place for it
	calls                  []choice  // Discord's open windows
	hasCall, callOn        bool      // the scenes have the call's sound, and it is on
	callSeen               [2]int    // the most windows open at once with the title of each call
	callsChecked           bool      // calls left from the last broadcast are gone
	callNote               string
	told                   [2]string // the casters' names the game has
}

func newEngine(file, base string) *engine {
	set := loadSettings(file)
	if set.PlayAllowed { // only its scenes have music
		set.musicFile = placeMusic(filepath.Dir(file))
	}
	return &engine{file: file, base: base, set: set, obsState: obsClosed, wake: make(chan struct{}, 1), starting: map[string]time.Time{}, trying: map[string]cameraTry{},
		told: [2]string{set.Streamer, set.Caster2}}
}

// placeMusic puts the music where OBS can read it, and says where. It is ""
// when this build has none (build.sh makes it).
func placeMusic(dir string) string {
	raw, err := files.ReadFile("overlay/music/idle.ogg")
	if err != nil {
		return ""
	}
	// OBS keeps the file open, so new music gets a new name.
	path := filepath.Join(dir, fmt.Sprintf("idle-music-%.4x.ogg", sha256.Sum256(raw)))
	if there, err := os.Stat(path); err != nil || there.Size() != int64(len(raw)) {
		if os.MkdirAll(dir, 0o700) != nil || os.WriteFile(path, raw, 0o600) != nil {
			return ""
		}
	}
	old, _ := filepath.Glob(filepath.Join(dir, "idle-music*.ogg"))
	for _, f := range old {
		if f != path {
			os.Remove(f) // one still in use goes the next time
		}
	}
	return path
}

func (e *engine) settings() settings {
	e.mu.Lock()
	defer e.mu.Unlock()
	return e.set
}

// change edits the settings, saves them and updates the sources in OBS.
func (e *engine) change(f func(*settings) error) error {
	if err := e.saveChange(f); err != nil {
		return err
	}
	return e.apply()
}

func (e *engine) saveChange(f func(*settings) error) error {
	e.mu.Lock()
	defer e.mu.Unlock()
	next := e.set
	next.Steps = slices.Clone(e.set.Steps)
	if err := f(&next); err != nil {
		return err
	}
	if err := saveSettings(e.file, next); err != nil {
		return err
	}
	e.set = next
	return nil
}

// apply brings OBS in line with the settings as they are now, if they changed
// since the last time that worked.
func (e *engine) apply() error {
	e.work.Lock()
	defer e.work.Unlock()
	e.mu.Lock()
	set, c, ready := e.set, e.obs, e.obsState == obsReady
	e.mu.Unlock()
	if set.Mode == modeCast {
		if !ready {
			return nil
		}
		return e.applyCast(c)
	}
	other := func(b settings) bool { return sources(b) != sources(set) }
	if !ready || (e.applied != nil && !slices.ContainsFunc(e.applied, other)) {
		return nil
	}
	if err := applySources(c, set, e.applied, e.base); err != nil {
		if e.applied != nil && !slices.ContainsFunc(e.applied, func(b settings) bool { return !other(b) }) {
			e.applied = append(e.applied, set)
		}
		return err
	}
	e.applied = []settings{set}
	e.note("")
	return nil
}

func sources(s settings) [11]string {
	return [11]string{s.Claude, s.Demo, s.Tools, s.Game, s.Camera, s.Channel, s.AlertsURL, fmt.Sprint(s.CameraOn), s.MicDevice, fmt.Sprint(s.Music), fmt.Sprint(s.MusicVolume)}
}

// run keeps the app connected to OBS and its picture of OBS up to date.
func (e *engine) run() {
	e.setUpEngine()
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
			case <-e.wake:
				continue
			}
			break
		}
		e.mu.Lock()
		e.obs, e.obsState, e.obsNote, e.starting = nil, obsClosed, "", map[string]time.Time{}
		e.liveError, e.startError = "", ""
		e.callsChecked, e.callSeen, e.callNote = false, [2]int{}, ""
		e.live, e.recording, e.buffer, e.bufferMine, e.scene = false, false, false, false, ""
		e.since = time.Time{}
		e.mu.Unlock()
		e.work.Lock()
		e.applied, e.camerasAt = nil, time.Time{}
		e.work.Unlock()
	}
}

func (e *engine) connect() *obsClient {
	host := e.host()
	e.mu.Lock()
	state, note := obsClosed, e.engineProblem
	e.mu.Unlock()
	defer func() {
		e.mu.Lock()
		if e.obs == nil {
			e.obsState, e.obsNote = state, note
		}
		e.mu.Unlock()
	}()
	if !host.running() {
		if ours, ok := host.(relayEngine); ok {
			note = e.wakeEngine(ours)
		}
		return nil
	}
	r := host.remote()
	if !r.enabled {
		if _, ours := host.(relayEngine); !ours {
			state = obsLocked
		}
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
	e.obs, e.obsState, e.obsNote, e.films = c, obsOther, "", false
	if v, err := c.callLocked(&e.mu, "GetVersion"); err == nil {
		e.version = str(v, "obsVersion")
		if ours := str(v, "relayEngineVersion"); ours != "" {
			e.version = ours
		}
		requests, _ := v["availableRequests"].([]any)
		e.films = slices.Contains(requests, any("StartPreview"))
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

// prepare finishes connecting when OBS already shows this mode's scenes.
func (e *engine) prepare(c *obsClient) {
	e.turn.Lock()
	defer e.turn.Unlock()
	err := e.sendKey(c)
	if err == nil && e.settings().Mode == modePlay {
		var list obj
		list, err = c.call("GetSceneCollectionList", nil)
		if err == nil && str(list, "currentSceneCollectionName") == collection {
			err = e.setUp(c, false)
		}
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
	if err := e.build(c, reset); err != nil {
		return err
	}
	return e.apply() // what changed while the scenes were being built
}

func (e *engine) build(c *obsClient, reset bool) error {
	e.work.Lock()
	defer e.work.Unlock()
	set := e.settings()
	if reset && set.Mode == modePlay {
		for _, scene := range set.scenes() {
			set = set.withoutChanges(scene)
		}
	}
	if set.Mode == modeCast {
		if _, err := openCollection(c, castCollection, false, e.busy); err != nil {
			return err
		}
		return e.buildCast(c)
	}
	made, err := openCollection(c, collection, true, e.busy)
	if err != nil {
		return err
	}
	special, err := c.call("GetSpecialInputs", nil)
	if err != nil {
		return err
	}
	pc, mic := str(special, "desktop1"), str(special, "mic1")
	muted, err := e.startMuted(c, made, pc, mic)
	if err != nil {
		return err
	}
	ready := set.SoundReady && e.hasInput(c, srcMic) && e.hasInput(c, srcPC)
	if err = e.soundReady(ready); err != nil {
		return err
	}
	if err = buildScenes(c, set, e.base, reset || set.Layout == 0, set.Layout < layoutVersion, made, muted); err != nil {
		return err
	}
	e.applied = []settings{set}
	if !ready {
		// Also when an earlier try stopped between making a source and muting it.
		for source, off := range muted {
			if off && e.hasInput(c, source) {
				if _, err = c.call("SetInputMute", obj{"inputName": source, "inputMuted": true}); err != nil {
					return err
				}
			}
		}
	}
	// The app's own sound sources take the place of OBS's: both at once would
	// echo, and send every program on the PC.
	for own, theirs := range map[string]*string{srcMic: &mic, srcPC: &pc} {
		if !e.hasInput(c, own) {
			continue
		}
		if *theirs != "" {
			if _, err = c.call("SetInputMute", obj{"inputName": *theirs, "inputMuted": true}); err != nil {
				return err
			}
		}
		*theirs = own
	}
	e.mu.Lock()
	next := e.set
	next.Layout, next.SoundReady = layoutVersion, true
	if reset && set.Mode == modePlay {
		next.Parts = set.Parts
	}
	if err = saveSettings(e.file, next); err == nil {
		e.set = next
	}
	e.pc, e.mic = pc, mic
	e.obsState, e.obsNote = obsReady, ""
	e.mu.Unlock()
	return err
}

// startMuted says which of the app's own sound sources start out off. They
// take over from OBS's, so a mic that was off stays off.
func (e *engine) startMuted(c *obsClient, made bool, pc, mic string) (map[string]bool, error) {
	kinds, err := c.call("GetInputKindList", obj{"unversioned": false})
	if err != nil {
		return nil, err
	}
	// Viewers hear the game, not every program on the PC, if this OBS can.
	muted := map[string]bool{srcPC: slices.Contains(names(kinds, "inputKinds", ""), kind.sound)}
	was := func(name string) (bool, error) {
		got, err := c.call("GetInputMute", obj{"inputName": name})
		return yes(got, "inputMuted"), err
	}
	if mic != "" {
		if muted[srcMic], err = was(mic); err != nil {
			return nil, err
		}
	}
	if pc != "" && !made {
		if muted[srcPC], err = was(pc); err != nil {
			return nil, err
		}
	}
	return muted, nil
}

func (e *engine) soundReady(on bool) error {
	e.mu.Lock()
	defer e.mu.Unlock()
	if e.set.SoundReady == on {
		return nil
	}
	e.set.SoundReady = on
	return saveSettings(e.file, e.set)
}

func (e *engine) hasInput(c *obsClient, name string) bool {
	there, _ := sound(c, name)
	return there
}

// sound says whether OBS has a source for sound, and whether it is on.
func sound(c *obsClient, name string) (there, on bool) {
	if name == "" {
		return false, false
	}
	m, err := c.call("GetInputMute", obj{"inputName": name})
	return err == nil, err == nil && !yes(m, "inputMuted")
}

func (e *engine) poll(c *obsClient, slow bool) error {
	e.turn.Lock()
	defer e.turn.Unlock()
	stream, err := c.call("GetStreamStatus", nil)
	if err != nil {
		return err
	}
	record, err := c.call("GetRecordStatus", nil)
	if err != nil {
		return err
	}
	// Under switching, so an answer from before a switch can't be stored after it.
	e.switching.Lock()
	scene, err := c.call("GetCurrentProgramScene", nil)
	if err == nil {
		e.mu.Lock()
		e.setScene(str(scene, "currentProgramSceneName"))
		e.mu.Unlock()
	}
	e.switching.Unlock()
	if err != nil {
		return err
	}
	e.mu.Lock()
	if yes(stream, "outputActive") && !e.live && !e.since.IsZero() {
		e.since = time.Now() // the first viewers get the whole countdown
	}
	e.liveError = ""
	if !yes(stream, "outputActive") {
		e.liveError = str(stream, "outputError")
	}
	e.live, e.liveTime = yes(stream, "outputActive"), clock(num(stream, "outputDuration"))
	total, skipped := num(stream, "outputTotalFrames"), num(stream, "outputSkippedFrames")
	e.liveTrouble = yes(stream, "outputReconnecting") || num(stream, "outputCongestion") > .5 || (total > 600 && skipped/total > .02)
	for event, status := range map[string]obj{streamEvent: stream, recordEvent: record} {
		until, on := e.starting[event]
		if yes(status, "outputActive") { // its event may be lost
			delete(e.starting, event)
			e.startError = ""
		} else if on && time.Now().After(until) && !yes(status, "outputStarting") {
			delete(e.starting, event)
			e.startError = "The stream didn't start. Check the stream settings in OBS"
			if event == recordEvent {
				e.startError = "The recording didn't start. Check the recording folder in OBS and the free space on that drive"
			}
		}
	}
	if e.liveError == "" {
		e.liveError = e.startError
	}
	e.recording, e.recordTime = yes(record, "outputActive"), clock(num(record, "outputDuration"))
	ready, pc, mic, set := e.obsState == obsReady, e.pc, e.mic, e.set
	e.mu.Unlock()
	cast := set.Mode == modeCast
	if cast {
		// The game makes these scenes, so they can come and go at any time.
		state, here, err := castState(c)
		if err != nil {
			return err
		}
		if state == obsReady && !ready {
			e.work.Lock()
			err = e.buildCast(c)
			e.work.Unlock()
			if err != nil {
				e.note(err.Error())
			}
			return nil
		}
		e.mu.Lock()
		e.obsState = state
		if state != obsReady {
			e.obsNote = ""
		}
		e.mu.Unlock()
		if !here {
			return nil
		}
	}
	if !ready {
		return nil
	}
	if !cast {
		list, err := c.call("GetSceneCollectionList", nil)
		if err != nil {
			return err
		}
		if str(list, "currentSceneCollectionName") != set.collection() {
			e.mu.Lock()
			e.obsState = obsOther
			e.mu.Unlock()
			return nil
		}
	}
	_, micOn := sound(c, mic)
	_, gameOn := sound(c, set.gameSound())
	_, pcOn := sound(c, pc)
	e.mu.Lock()
	e.micOn, e.gameOn, e.pcOn = micOn, gameOn, pcOn
	e.mu.Unlock()
	if cast {
		hasCall, callOn := sound(c, castCallSound)
		e.mu.Lock()
		e.hasCall, e.callOn = hasCall, callOn
		e.mu.Unlock()
		e.work.Lock()
		e.readWebcams(c)
		e.work.Unlock()
		e.tellNames(c)
	} else {
		e.checkGame()
		e.keepBuffer(c)
	}
	if slow {
		// Whatever OBS refused before gets another try.
		if err = e.apply(); err != nil {
			e.note(err.Error())
		}
		if err = e.tuneCameras(c, cast); err != nil {
			return err
		}
		if cast {
			e.findDevices(c, false)
		}
	}
	if cast {
		// A call on air is watched every second: another window could take its place.
		if (slow || e.showsCall()) && e.findCalls(c) {
			return e.watchCalls(c)
		}
		return nil
	}
	if slow {
		return e.findWindows(c)
	}
	return nil
}

// findDevices refreshes the lists of webcams and mics. Asking Windows for them
// is slow and they rarely change, so a stream or recording isn't disturbed for
// it, unless a list is empty or somebody is about to pick from one (asked).
func (e *engine) findDevices(c *obsClient, asked bool) {
	e.mu.Lock()
	leave := (e.live || e.recording) && len(e.cameras) > 0 && len(e.mics) > 0
	cast := e.set.Mode == modeCast
	e.mu.Unlock()
	e.work.Lock()
	ago := time.Since(e.camerasAt)
	look := asked && ago > 3*time.Second || !leave && ago > 20*time.Second
	if look {
		e.camerasAt = time.Now()
	}
	e.work.Unlock()
	if !look {
		return
	}
	mic := srcMic
	var cams []choice
	if cast {
		mic = castMic
		cams, _ = listWebcams(c) // the page says what to check when there are none
	} else {
		cams, _ = choices(c, srcCamera, kind.cameraField)
	}
	mics, _ := choices(c, mic, "device_id")
	e.mu.Lock()
	e.cameras, e.mics = cams, mics
	e.mu.Unlock()
}

// findWindows refreshes the lists of windows and cameras, and connects the
// Claude, Design Tools and game windows by itself when they open.
func (e *engine) findWindows(c *obsClient) error {
	wins, err := choices(c, srcDemo, kind.windowField)
	if err != nil {
		return err
	}
	e.findDevices(c, false)
	e.mu.Lock()
	e.windows = wins
	set := e.set
	e.mu.Unlock()
	open := func(v string) bool {
		return slices.ContainsFunc(wins, func(w choice) bool { return sameWindow(v, w.Value) && !isSpectator(w.Value) })
	}
	claude, tools, game := set.Claude, set.Tools, set.Game
	if claude != neverShow && !open(claude) {
		if w := findClaude(wins); w != "" {
			claude = w
		}
	}
	if tools != neverShow && !open(tools) {
		if w := findTools(wins); w != "" {
			tools = w
		}
	}
	if game != neverShow && !open(game) {
		if w := findGame(wins); w != "" {
			game = w
		}
	}
	if claude != set.Claude || tools != set.Tools || game != set.Game {
		return e.change(func(s *settings) error { s.Claude, s.Tools, s.Game = claude, tools, game; return nil })
	}
	return nil
}

// sameWindow says whether OBS would still find the window: titles change all
// the time, except where the title decides (byTitle).
func sameWindow(a, b string) bool {
	_, ca, ea := windowParts(a)
	_, cb, eb := windowParts(b)
	return a == b || (ea != "" && !byTitle(a) && ca == cb && strings.EqualFold(ea, eb))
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
	e.switching.Lock()
	defer e.switching.Unlock()
	return e.showNow(scene)
}

// showInstead switches only if viewers still see the scene in from, so the
// app never undoes a switch Ryan made in the meantime.
func (e *engine) showInstead(from, scene string) error {
	e.switching.Lock()
	defer e.switching.Unlock()
	now, err := e.onAir()
	if err != nil || now != from {
		return err
	}
	return e.showNow(scene)
}

// onAir asks OBS which scene viewers see. Hold switching.
func (e *engine) onAir() (string, error) {
	c, err := e.client()
	if err != nil {
		return "", err
	}
	got, err := c.call("GetCurrentProgramScene", nil)
	return str(got, "currentProgramSceneName"), err
}

// showNow does the switch. Hold switching.
func (e *engine) showNow(scene string) error {
	if e.settings().Mode == modePlay && !slices.Contains(e.settings().scenes(), scene) {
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
	e.setScene(scene)
	e.mu.Unlock()
	return nil
}

// setScene notes which scene viewers see. The countdown starts when Starting
// Soon comes on, and keeps running behind Hide Screen. Hold mu.
func (e *engine) setScene(scene string) {
	starting := e.set.from(scene) == sceneStarting
	if starting && e.since.IsZero() {
		e.since = time.Now()
	} else if !starting && scene != sceneHidden {
		e.since = time.Time{}
	}
	e.scene = scene
}

func (e *engine) restartTimer() error {
	e.mu.Lock()
	defer e.mu.Unlock()
	if e.set.from(e.scene) != sceneStarting {
		return errors.New("The timer starts by itself when you show Starting Soon")
	}
	e.since = time.Now()
	return nil
}

// hide covers the stream at once; a second press goes back.
func (e *engine) hide() error {
	e.switching.Lock()
	defer e.switching.Unlock()
	scene, err := e.onAir()
	if err != nil {
		return err
	}
	if scene == sceneHidden {
		e.mu.Lock()
		back := e.set.BeforeHidden
		e.mu.Unlock()
		if e.settings().Mode == modeCast {
			if back == "" {
				back = castWaiting
			}
		} else if !slices.Contains(e.settings().scenes(), back) {
			back = sceneBreak
		}
		return e.showNow(back)
	}
	if err = e.showNow(sceneHidden); err != nil {
		return err
	}
	e.mu.Lock()
	e.set.BeforeHidden = scene // on disk too: the app may restart meanwhile
	saveSettings(e.file, e.set)
	e.mu.Unlock()
	return nil
}

func (e *engine) toggleLive() error {
	e.turn.Lock() // the mode can't change in between
	defer e.turn.Unlock()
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
	// A settings save can persist a key (including a clear) that the engine
	// refused. Never start using the previous key.
	if err := e.sendKey(c); err != nil {
		return err
	}
	service, err := c.call("GetStreamServiceSettings", nil)
	if err != nil {
		return err
	}
	// Only whether a key is there: it is never kept or passed on.
	s, _ := service["streamServiceSettings"].(map[string]any)
	if str(s, "key") == "" && str(service, "streamServiceType") == "rtmp_common" {
		if e.settings().Uses == usesRelay {
			return errors.New("Add your stream key in Setup first")
		}
		return errors.New("Connect your Twitch account in OBS first: Settings, then Stream")
	}
	// The app's own picture of OBS can be a second old: ask again.
	list, err := c.call("GetSceneCollectionList", nil)
	if err != nil {
		return err
	}
	if str(list, "currentSceneCollectionName") != e.settings().collection() {
		return errors.New("OBS is showing other scenes. Open the Relay scenes first")
	}
	return e.startUp(streamEvent, func() (bool, error) {
		_, err := c.call("StartStream", nil)
		return true, err
	})
}

// OBS's events about the stream and the recording.
const (
	streamEvent = "StreamStateChanged"
	recordEvent = "RecordStateChanged"
)

// OBS can agree to start and then never begin, as with a recording folder that
// is gone, and says nothing about it. So a start is only believed for a while:
// until its first event, and from there until it runs.
const (
	startBegins = 5 * time.Second
	startEnds   = time.Minute
)

// startUp runs a start and counts its output as busy until OBS says that it
// runs or stopped: while OBS connects it still calls the output inactive.
func (e *engine) startUp(event string, start func() (on bool, err error)) error {
	e.mu.Lock()
	if _, on := e.starting[event]; on {
		e.mu.Unlock()
		return errors.New("It is still starting. Give it a moment")
	}
	e.starting[event], e.startError = time.Now().Add(startBegins), ""
	e.mu.Unlock()
	on, err := start()
	if err != nil || !on {
		e.mu.Lock()
		delete(e.starting, event)
		e.mu.Unlock()
	}
	return err
}

// outputChanged follows an output through OBS's events. It hears about a start
// made in OBS itself too.
func (e *engine) outputChanged(event, state string) {
	e.mu.Lock()
	defer e.mu.Unlock()
	switch state {
	case "OBS_WEBSOCKET_OUTPUT_STARTING":
		e.starting[event] = time.Now().Add(startEnds)
	case "OBS_WEBSOCKET_OUTPUT_STARTED", "OBS_WEBSOCKET_OUTPUT_STOPPED":
		delete(e.starting, event)
	}
}

func (e *engine) toggleRecord() error {
	e.turn.Lock()
	defer e.turn.Unlock()
	c, err := e.client()
	if err != nil {
		return err
	}
	return e.startUp(recordEvent, func() (bool, error) {
		got, err := c.call("ToggleRecord", nil)
		return yes(got, "outputActive"), err
	})
}

func (e *engine) toggleSound(which string) error {
	c, err := e.client()
	if err != nil {
		return err
	}
	e.mu.Lock()
	mic, pc := e.mic, e.pc
	e.mu.Unlock()
	name := map[string]string{"mic": mic, "game": e.settings().gameSound(), "pc": pc, "call": castCallSound}[which]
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
	case "call":
		e.callOn = on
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
	enabled, noted, mine := e.set.AutoClips, e.clipsNote, e.bufferMine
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
	// Only ever stop a replay buffer this app started.
	if err == nil && want != active && (want || mine) {
		request := "StopReplayBuffer"
		if want {
			request = "StartReplayBuffer"
		}
		if _, err = c.call(request, nil); err == nil {
			active, mine = want, want
		} else if want {
			note = "OBS could not start its replay buffer. Check the recording settings in OBS"
		}
	}
	e.mu.Lock()
	e.buffer, e.bufferMine, e.clipsNote = active, mine && active, note
	e.mu.Unlock()
}

func (e *engine) saveClip(name string) error {
	if e.settings().Mode == modeCast {
		return errors.New("Clips are part of Play")
	}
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
				if e.settings().Mode == modeCast {
					continue // a caster's own replay buffer
				}
				e.keepClip(str(ev.Data, "savedReplayPath"), time.Now())
			case streamEvent, recordEvent:
				e.outputChanged(ev.Type, str(ev.Data, "outputState"))
			case "CustomEvent":
				e.hearNames(ev.Data)
			case "InputVolumeMeters":
				e.listen(ev.Data)
			}
		}
	}
}

// listen notes when the mic picks something up. OBS sends the levels of every
// sound source 20 times a second.
func (e *engine) listen(levels obj) {
	e.mu.Lock()
	defer e.mu.Unlock()
	rows, _ := levels["inputs"].([]any)
	for _, r := range rows {
		o, _ := r.(map[string]any)
		if e.mic == "" || str(o, "inputName") != e.mic {
			continue
		}
		channels, _ := o["inputLevelsMul"].([]any)
		for _, ch := range channels {
			v, _ := ch.([]any) // average, peak, peak before the volume slider
			if len(v) < 2 {
				continue
			}
			if peak, _ := v[1].(float64); peak > .006 { // -44 dB: speech, not room noise
				e.heard = time.Now()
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

func (e *engine) onPacket(from string, p packet) {
	now := time.Now()
	e.mu.Lock()
	if e.set.Mode == modeCast || !e.game.follows(from, p, now) {
		e.mu.Unlock()
		return
	}
	n := e.game.feed(p, now)
	if len(p.Tips) > 0 {
		e.tips = p.Tips
	}
	play := e.game.play(now)
	if n.clip != "" {
		play = n.clip
	}
	clips := e.set.AutoClips
	e.follow(n, now)
	e.mu.Unlock()
	if clips && play != "" {
		go e.saveClip(play)
	}
}

// checkGame notices a game that closed in the middle of a match.
func (e *engine) checkGame() {
	now := time.Now()
	e.mu.Lock()
	defer e.mu.Unlock()
	e.follow(e.game.lost(now), now)
}

// follow switches scenes with the match. Hold mu.
func (e *engine) follow(n news, now time.Time) {
	if n.left {
		e.leftMatch = now
	}
	on, scene := e.set.FollowMatch && e.obsState == obsReady, e.scene
	if n.entered && on && slices.Contains([]string{sceneClaude, sceneBoth, sceneDemo, sceneTools}, e.set.from(scene)) {
		e.beforeMatch = scene
		go e.showInstead(scene, sceneGame)
	} else if n.left {
		if on && e.beforeMatch != "" {
			go e.showInstead(sceneGame, e.beforeMatch)
		}
		e.beforeMatch = ""
	}
}

// preview is a picture of what viewers see.
func (e *engine) preview() ([]byte, error) {
	e.mu.Lock()
	scene := e.scene
	e.mu.Unlock()
	return e.picture(scene, 960)
}

func (e *engine) picture(scene string, width int) ([]byte, error) {
	c := e.connected()
	if c == nil || scene == "" {
		return nil, errNotReady
	}
	got, err := c.call("GetSourceScreenshot", obj{"sourceName": scene, "imageFormat": "jpg", "imageWidth": width, "imageCompressionQuality": 75})
	if err != nil {
		return nil, err
	}
	_, data, _ := strings.Cut(str(got, "imageData"), ",")
	return base64.StdEncoding.DecodeString(data)
}
