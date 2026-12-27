package stream

import (
	"errors"
	"slices"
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
