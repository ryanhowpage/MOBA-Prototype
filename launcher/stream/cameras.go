package stream

import (
	"errors"
	"slices"
	"time"
)

// The game's Set Up Scenes makes the casters' cameras, but scenes from before
// that have none. So the app adds one when it is picked, just as the game
// would: same name, same box (core/obs_looks.gd, with two casters on).
type cameraBox struct{ x, y, w, h float64 }

var cameraBoxes = map[string][2]cameraBox{
	"Draft":       {{540, 462, 412, 284}, {968, 462, 412, 284}},
	"Match":       {{16, 786, 364, 204}, {}}, // the first caster only
	castStandings: {{1286, 146, 287, 294}, {1585, 146, 287, 294}},
}

// webcamLister is a source that only exists so that OBS lists the webcams
// before any caster has one. It sits in the app's own scene, switched off.
const webcamLister = "Webcam List"

// listWebcams asks OBS for the webcams on this PC.
func listWebcams(c *obsClient) ([]choice, error) {
	for _, source := range []string{castCamera, castCamera2, webcamLister} {
		cams, err := choices(c, source, kind.cameraField)
		if obsCode(err) != obsNotFound {
			return cams, err
		}
	}
	if _, err := c.call("CreateInput", obj{"sceneName": sceneHidden, "inputName": webcamLister, "inputKind": kind.camera, "inputSettings": obj{}, "sceneItemEnabled": false}); err != nil {
		return nil, err
	}
	return choices(c, webcamLister, kind.cameraField)
}

// makeCamera adds a caster's camera to every scene that has a place for it.
func makeCamera(c *obsClient, who int) error {
	video, err := c.call("GetVideoSettings", nil)
	if err != nil {
		return err
	}
	kx, ky := num(video, "baseWidth")/1920, num(video, "baseHeight")/1080
	made := false
	for _, scene := range cameraScenes {
		box := cameraBoxes[scene][who]
		if box.w == 0 {
			continue
		}
		items, err := c.call("GetSceneItemList", obj{"sceneName": scene})
		if obsCode(err) == obsNotFound {
			continue
		} else if err != nil {
			return err
		}
		made = true
		if slices.Contains(names(items, "sceneItems", "sourceName"), castCameras[who]) {
			continue
		}
		id, err := addSource(c, scene, castCameras[who], kind.camera, obj{})
		if err != nil {
			return err
		}
		if _, err = c.call("SetSceneItemTransform", obj{"sceneName": scene, "sceneItemId": id, "sceneItemTransform": obj{
			"positionX": box.x * kx, "positionY": box.y * ky, "alignment": 5, "boundsType": "OBS_BOUNDS_SCALE_OUTER", "boundsAlignment": 0,
			"boundsWidth": box.w * kx, "boundsHeight": box.h * ky, "cropToBounds": true}}); err != nil {
			return err
		}
	}
	if !made {
		return errors.New("The broadcast scenes are missing. Press Set Up Scenes in the Spectator")
	}
	return nil
}

// tunedKey is in a camera's settings: the webcam this app picked a size for.
const tunedKey = "relay_tuned"

// cameraTry is a size being tried: a webcam can list one it then doesn't send.
type cameraTry struct {
	webcam string
	since  time.Time
}

// tuneCamera asks a webcam for its best picture. Left alone, many of them send
// 640x480. A size picked in OBS stays. While busy (live or recording) only a
// try that is under way goes on, because the picture blinks.
// Hold work.
func (e *engine) tuneCamera(c *obsClient, name string, busy bool) error {
	if _, trying := e.trying[name]; kind.sizeField == "" || busy && !trying {
		return nil
	}
	got, err := c.call("GetInputSettings", obj{"inputName": name})
	if obsCode(err) == obsNotFound {
		return nil
	} else if err != nil {
		return err
	}
	now, _ := got["inputSettings"].(map[string]any)
	webcam, tuned, custom := str(now, kind.cameraField), str(now, tunedKey), num(now, "res_type") == 1
	set := func(change obj) error {
		_, err := c.call("SetInputSettings", obj{"inputName": name, "inputSettings": change, "overlay": true})
		return err
	}
	try, trying := e.trying[name]
	switch {
	case trying && try.webcam == webcam && tuned == webcam:
		if _, err := e.picture(name, 64); err == nil {
			delete(e.trying, name)
		} else if time.Since(try.since) > 6*time.Second {
			delete(e.trying, name)
			return set(obj{"res_type": 0})
		}
		return nil
	case busy || webcam == "" || tuned == webcam || custom && tuned == "":
		return nil
	case custom: // the size of the webcam before this one
		return set(obj{"res_type": 0, tunedKey: ""})
	}
	if _, err := e.picture(name, 64); err != nil {
		return nil // still starting, or another program has it
	}
	sizes, err := choices(c, name, kind.sizeField)
	if err != nil {
		return err
	}
	for _, size := range []string{"1920x1080", "1280x720"} {
		if slices.ContainsFunc(sizes, func(s choice) bool { return s.Value == size }) {
			e.trying[name] = cameraTry{webcam, time.Now()}
			return set(obj{"res_type": 1, kind.sizeField: size, tunedKey: webcam})
		}
	}
	return set(obj{tunedKey: webcam})
}

// tuneCameras does it for every camera of the mode that is open.
func (e *engine) tuneCameras(c *obsClient, cast bool) error {
	e.work.Lock()
	defer e.work.Unlock()
	e.mu.Lock()
	busy := e.live || e.recording || len(e.starting) > 0
	e.mu.Unlock()
	cameras := []string{srcCamera}
	if cast {
		cameras = castCameras[:]
	}
	for _, name := range cameras {
		if err := e.tuneCamera(c, name, busy); err != nil {
			return err
		}
	}
	return nil
}
