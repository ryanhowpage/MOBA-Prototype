package stream

import (
	"errors"
	"slices"
	"time"
)

// The app streams two things. Play is a match of your own and the work on the
// game, with scenes this app builds (scenes.go). Cast is a match you spectate:
// the game makes those scenes and switches them itself (core/obs_link.gd), so
// here the app only goes live, records, hides the screen and sets the sound.
const (
	modePlay = "play"
	modeCast = "cast"
)

// The game's names in OBS (core/obs_link.gd).
const (
	castCollection = "The Relay Broadcast"
	castMic        = "Caster Microphone"
	castSound      = "The Relay Sound"
	castCamera     = "Caster 1 Camera"
	castWaiting    = "Waiting"
)

// castScenes are the ones a finished set up always has. Collections from
// before the Standings scene are fine too.
var castScenes = []string{castWaiting, "Draft", "Match", "Replay", "Results"}

var errUnmade = errors.New("The broadcast scenes don't exist yet. Open the Spectator, turn on Link OBS and press Set Up Scenes")

func (s settings) collection() string {
	if s.Mode == modeCast {
		return castCollection
	}
	return collection
}

func (s settings) gameSound() string {
	if s.Mode == modeCast {
		return castSound
	}
	return srcGameSound
}

// setMode changes what the app streams. OBS shows another set of scenes for
// each, so a running stream or recording has to end first.
func (e *engine) setMode(mode string) error {
	if mode != modePlay && mode != modeCast {
		return errors.New("Unknown mode")
	}
	e.turn.Lock()
	defer e.turn.Unlock()
	set := e.settings()
	if mode == modePlay && !set.PlayAllowed {
		return errors.New("Only Cast is on for this PC")
	}
	if mode == set.Mode {
		return nil
	}
	if err := e.idle(); err != nil {
		return err
	}
	e.stopBuffer()
	e.work.Lock()
	defer e.work.Unlock()
	e.switching.Lock()
	defer e.switching.Unlock()
	e.mu.Lock()
	defer e.mu.Unlock()
	next := e.set
	next.Mode, next.BeforeHidden = mode, ""
	if err := saveSettings(e.file, next); err != nil {
		return err
	}
	e.set, e.applied, e.camerasAt = next, nil, time.Time{}
	e.mic, e.pc, e.micOn, e.gameOn, e.pcOn = "", "", false, false, false
	e.beforeMatch, e.tips, e.game = "", nil, tracker{wins: e.game.wins, losses: e.game.losses}
	e.clipsNote, e.since = "", time.Time{}
	if e.obs != nil {
		e.obsState, e.obsNote = obsOther, ""
	}
	return nil
}

// idle says whether OBS is free to show other scenes.
func (e *engine) idle() error {
	c := e.connected()
	if c == nil {
		return nil
	}
	on, err := e.busy(c)
	if err != nil {
		return err
	}
	if on {
		return errors.New("End the stream and the recording first")
	}
	return nil
}

// busy is also true while a stream or recording is still starting.
func (e *engine) busy(c *obsClient) (bool, error) {
	e.mu.Lock()
	starting := len(e.starting) > 0
	e.mu.Unlock()
	if starting {
		return true, nil
	}
	return busy(c)
}

// busy asks OBS whether it is live or recording.
func busy(c *obsClient) (bool, error) {
	for _, request := range []string{"GetStreamStatus", "GetRecordStatus"} {
		got, err := c.call(request, nil)
		if err != nil {
			return false, err
		}
		if yes(got, "outputActive") || yes(got, "outputStarting") { // the second is the Relay engine's
			return true, nil
		}
	}
	return false, nil
}

func (e *engine) connected() *obsClient {
	e.mu.Lock()
	defer e.mu.Unlock()
	return e.obs
}

// stopBuffer ends the replay buffer if this app started it.
func (e *engine) stopBuffer() {
	e.mu.Lock()
	c, mine := e.obs, e.bufferMine
	e.buffer, e.bufferMine = false, false
	e.mu.Unlock()
	if c != nil && mine {
		c.call("StopReplayBuffer", nil)
	}
}

// openScenes shows this mode's scenes in OBS if they exist. Nothing is ever
// made here: a first set up waits for its button.
func (e *engine) openScenes() error {
	e.turn.Lock()
	defer e.turn.Unlock()
	c := e.connected()
	if c == nil {
		return nil
	}
	set := e.settings()
	list, err := c.call("GetSceneCollectionList", nil)
	if err != nil {
		return err
	}
	if !slices.Contains(names(list, "sceneCollections", ""), set.collection()) {
		return nil
	}
	return e.setUp(c, false)
}

// ------------------------------------------------------------------- cast

// castState says how far the broadcast scenes are.
func castState(c *obsClient) (string, error) {
	list, err := c.call("GetSceneCollectionList", nil)
	if err != nil {
		return "", err
	}
	if str(list, "currentSceneCollectionName") != castCollection {
		if slices.Contains(names(list, "sceneCollections", ""), castCollection) {
			return obsOther, nil
		}
		return obsUnmade, nil
	}
	got, err := c.call("GetSceneList", nil)
	if err != nil {
		return "", err
	}
	have := names(got, "scenes", "sceneName")
	for _, s := range castScenes {
		if !slices.Contains(have, s) {
			return obsUnmade, nil // the game is still at it, or stopped halfway
		}
	}
	return obsReady, nil
}

// buildCast makes the broadcast scenes ready for this app: they get the scene
// behind Hide Screen, and this PC's mic and webcam. Everything else in them
// belongs to the game. Hold work.
func (e *engine) buildCast(c *obsClient) error {
	state, err := castState(c)
	if err != nil {
		return err
	}
	if state != obsReady {
		e.mu.Lock()
		e.obsState = state
		e.mu.Unlock()
		if state == obsUnmade {
			return errUnmade
		}
		return nil
	}
	if err = makeCover(c, e.base); err != nil {
		return err
	}
	if err = e.applyCast(c); err != nil {
		return err
	}
	mic := ""
	if e.hasInput(c, castMic) {
		mic = castMic
	}
	e.mu.Lock()
	defer e.mu.Unlock()
	e.mic, e.pc = mic, ""
	e.obsState, e.obsNote = obsReady, ""
	if !e.set.Linked {
		e.set.Linked = true
		return saveSettings(e.file, e.set)
	}
	return nil
}

// makeCover adds the Screen Hidden scene: a solid layer, so nothing can show
// through even if the page over it fails to load, and the page.
func makeCover(c *obsClient, base string) error {
	list, err := c.call("GetSceneList", nil)
	if err != nil {
		return err
	}
	if !slices.Contains(names(list, "scenes", "sceneName"), sceneHidden) {
		if _, err = c.call("CreateScene", obj{"sceneName": sceneHidden}); err != nil {
			return err
		}
	}
	items, err := c.call("GetSceneItemList", obj{"sceneName": sceneHidden})
	if err != nil {
		return err
	}
	there := names(items, "sceneItems", "sourceName")
	video, err := c.call("GetVideoSettings", nil)
	if err != nil {
		return err
	}
	got, err := c.call("GetInputKindList", obj{"unversioned": false})
	if err != nil {
		return err
	}
	have := names(got, "inputKinds", "")
	for i, source := range []string{srcStage, overlayName(sceneHidden)} {
		if slices.Contains(there, source) {
			continue
		}
		k, s, ok := sourceSettings(source, sceneHidden, settings{}, base, have)
		if !ok || !slices.Contains(have, k) {
			continue
		}
		made, err := c.call("CreateInput", obj{"sceneName": sceneHidden, "inputName": source, "inputKind": k, "inputSettings": s})
		if err != nil {
			return err
		}
		ref := obj{"sceneName": sceneHidden, "sceneItemId": made["sceneItemId"]}
		ref["sceneItemTransform"] = obj{"positionX": 0, "positionY": 0, "alignment": 5, "boundsType": "OBS_BOUNDS_STRETCH",
			"boundsAlignment": 0, "boundsWidth": video["baseWidth"], "boundsHeight": video["baseHeight"]}
		if _, err = c.call("SetSceneItemTransform", ref); err != nil {
			return err
		}
		delete(ref, "sceneItemTransform")
		ref["sceneItemIndex"] = i
		if _, err = c.call("SetSceneItemIndex", ref); err != nil {
			return err
		}
	}
	return nil
}

// applyCast hands the mic and webcam picked in the app to the broadcast
// scenes, once for each change, so a pick made in the game or in OBS stays.
// Hold work.
func (e *engine) applyCast(c *obsClient) error {
	set := e.settings()
	push := func(input, field, value string) error {
		_, err := c.call("SetInputSettings", obj{"inputName": input, "inputSettings": obj{field: value}, "overlay": true})
		if obsCode(err) == obsNotFound {
			return nil // scenes from before the webcams
		}
		return err
	}
	done := set
	if set.MicDevice != set.CastMic {
		if set.CastMic != "" || set.MicDevice != "default" {
			if err := push(castMic, "device_id", set.MicDevice); err != nil {
				return err
			}
		}
		done.CastMic = set.MicDevice
	}
	if set.Camera != set.CastCamera {
		keep := false
		if set.CastCamera == "" { // the first time, a webcam picked in the game wins
			got, err := c.call("GetInputSettings", obj{"inputName": castCamera})
			if obsCode(err) == obsNotFound {
				return e.keepCast(done) // the webcam waits until there is a place for it
			} else if err != nil {
				return err
			}
			now, _ := got["inputSettings"].(map[string]any)
			keep = str(now, kind.cameraField) != ""
		}
		if !keep {
			if err := push(castCamera, kind.cameraField, set.Camera); err != nil {
				return err
			}
		}
		done.CastCamera = set.Camera
	}
	return e.keepCast(done)
}

func (e *engine) keepCast(done settings) error {
	e.mu.Lock()
	defer e.mu.Unlock()
	if e.set.CastMic == done.CastMic && e.set.CastCamera == done.CastCamera {
		return nil
	}
	e.set.CastMic, e.set.CastCamera = done.CastMic, done.CastCamera
	return saveSettings(e.file, e.set)
}

// findDevices refreshes the lists of webcams and mics for Cast.
func (e *engine) findDevices(c *obsClient) {
	e.work.Lock()
	look := time.Since(e.camerasAt) > 20*time.Second
	if look {
		e.camerasAt = time.Now()
	}
	e.work.Unlock()
	if !look {
		return
	}
	cams, _ := choices(c, castCamera, kind.cameraField)
	mics, _ := choices(c, castMic, "device_id")
	e.mu.Lock()
	e.cameras, e.mics = cams, mics
	e.mu.Unlock()
}
