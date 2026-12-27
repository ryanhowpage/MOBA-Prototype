package stream

import (
	"cmp"
	"errors"
	"fmt"
	"slices"
	"time"
)

// Everything lives in one scene collection of its own, so Ryan's other OBS
// setups are never touched.
const collection = "The Relay Stream"

// Raise when the way sources are placed changes, and say in buildScenes what
// an older layout needs. 2: the camera is cropped to its box.
const layoutVersion = 2

const (
	sceneStarting = "Starting Soon"
	sceneGame     = "Gameplay"
	sceneClaude   = "Claude Big"
	sceneBoth     = "Claude + Demo"
	sceneDemo     = "Demo Big"
	sceneTools    = "Design Tools"
	sceneBreak    = "Break"
	sceneEnding   = "Ending"
	sceneHidden   = "Screen Hidden"

	srcClaude    = "Claude Window"
	srcDemo      = "Demo Window"
	srcTools     = "Design Tools Window"
	srcGame      = "The Relay"
	srcCamera    = "Camera"
	srcGameSound = "Game Sound"
	srcMusic     = "Idle Music"
	srcMic       = "Microphone"
	srcPC        = "Everything on PC"
	srcChat      = "Chat"
	srcAlerts    = "Alerts"
	srcStage     = "Backdrop"
)

// sceneOrder is the order of the buttons in the app. OBS lists new scenes in
// the order they are made.
var sceneOrder = []string{sceneStarting, sceneGame, sceneClaude, sceneBoth, sceneDemo, sceneTools, sceneBreak, sceneEnding, sceneHidden}

var pages = map[string]string{
	sceneStarting: "starting", sceneGame: "gameplay", sceneClaude: "dev-claude", sceneBoth: "dev-both", sceneDemo: "dev-demo", sceneTools: "dev-tools",
	sceneBreak: "break", sceneEnding: "ending", sceneHidden: "hidden",
}

// place is one source in one scene, in 1920x1080 pixels. Sources go from the
// bottom layer to the top one.
type place struct {
	source     string
	x, y, w, h float64
	fill       bool // cover the box and crop the rest, instead of fitting inside
	off        bool // in the scene, but switched off in Edit Scenes
}

func full(source string) place { return place{source, 0, 0, 1920, 1080, false, false} }

func overlayName(scene string) string { return scene + " Overlay" }

var layout = map[string][]place{
	sceneStarting: {{srcMusic, 0, 0, 0, 0, false, false}, full(overlayName(sceneStarting)), {srcAlerts, 760, 40, 400, 300, false, false}},
	sceneGame: {{srcGameSound, 0, 0, 0, 0, false, false}, full(srcGame), {srcCamera, 1564, 560, 340, 191, true, false},
		full(overlayName(sceneGame)), {srcChat, 16, 318, 320, 240, false, false}, {srcAlerts, 1340, 70, 400, 300, false, false}},
	sceneClaude: {{srcGameSound, 0, 0, 0, 0, false, false}, {srcClaude, 24, 132, 1456, 920, false, false}, {srcCamera, 1504, 132, 392, 294, true, false},
		full(overlayName(sceneClaude)), {srcChat, 1504, 758, 392, 294, false, false}, {srcAlerts, 552, 180, 400, 300, false, false}},
	sceneBoth: {{srcGameSound, 0, 0, 0, 0, false, false}, {srcClaude, 24, 132, 736, 920, false, false}, {srcDemo, 784, 132, 1112, 626, false, false},
		{srcCamera, 1200, 812, 312, 240, true, false}, full(overlayName(sceneBoth)),
		{srcChat, 1536, 812, 360, 240, false, false}, {srcAlerts, 1140, 180, 400, 300, false, false}},
	sceneDemo: {{srcGameSound, 0, 0, 0, 0, false, false}, {srcDemo, 24, 132, 1456, 819, false, false}, {srcClaude, 1504, 132, 392, 490, false, false},
		full(overlayName(sceneDemo)), {srcChat, 1504, 791, 392, 261, false, false}, {srcAlerts, 552, 180, 400, 300, false, false}},
	sceneTools: {{srcGameSound, 0, 0, 0, 0, false, false}, {srcTools, 24, 132, 1456, 920, false, false}, {srcCamera, 1504, 132, 392, 294, true, false},
		full(overlayName(sceneTools)), {srcChat, 1504, 758, 392, 294, false, false}, {srcAlerts, 552, 180, 400, 300, false, false}},
	sceneBreak:  {{srcMusic, 0, 0, 0, 0, false, false}, full(overlayName(sceneBreak)), {srcAlerts, 760, 40, 400, 300, false, false}},
	sceneEnding: {{srcMusic, 0, 0, 0, 0, false, false}, full(overlayName(sceneEnding)), {srcAlerts, 760, 40, 400, 300, false, false}},
	sceneHidden: {full(overlayName(sceneHidden))},
}

// The browser pages behind chat and alerts are drawn at these sizes.
var widgetSize = map[string][2]int{srcChat: {400, 300}, srcAlerts: {800, 600}}

// everywhere is what every scene has under its layout. A new scene collection
// comes without the mic and PC sound of OBS's own audio settings, so the app
// brings its own.
var everywhere = []place{full(srcStage), {srcMic, 0, 0, 0, 0, false, false}, {srcPC, 0, 0, 0, 0, false, false}}

// kinds names the OBS source types. The tests swap in what a Linux OBS has.
type kinds struct {
	window, windowField                    string
	sound, soundField, camera, cameraField string
	sizeField                              string // a webcam's list of sizes
	media                                  string
	mic, pc                                string // both pick a device_id
	browser                                string
	browserSettings                        func(url string, w, h int) obj
	color                                  string
}

var kind = kinds{
	window: "window_capture", windowField: "window",
	sound: "wasapi_process_output_capture", soundField: "window",
	camera: "dshow_input", cameraField: "video_device_id", sizeField: "resolution",
	media: "ffmpeg_source",
	mic:   "wasapi_input_capture", pc: "wasapi_output_capture",
	browser: "browser_source",
	browserSettings: func(url string, w, h int) obj {
		return obj{"url": url, "width": w, "height": h, "css": "", "is_local_file": false, "shutdown": false,
			"restart_when_active": false, "reroute_audio": false}
	},
	color: "color_source_v3",
}

var errLive = errors.New("OBS is live or recording with another scene collection. Stop that first, then try again.")

// openCollection switches OBS to a scene collection. With create it is made the
// first time (made is true then), without it a missing one is left missing. It says so instead of switching while OBS
// is live or recording.
func openCollection(c *obsClient, collection string, create bool, busy func(*obsClient) (bool, error)) (made bool, err error) {
	list, err := c.call("GetSceneCollectionList", nil)
	if err != nil {
		return false, err
	}
	if str(list, "currentSceneCollectionName") == collection {
		return false, nil
	}
	request := "CreateSceneCollection"
	made = true
	if slices.Contains(names(list, "sceneCollections", ""), collection) {
		request, made = "SetCurrentSceneCollection", false
	} else if !create {
		return false, nil
	}
	if on, err := busy(c); err != nil {
		return false, err
	} else if on {
		return false, errLive
	}
	if _, err = c.call(request, obj{"sceneCollectionName": collection}); err != nil {
		return false, err
	}
	for range 40 {
		list, err = c.call("GetSceneCollectionList", nil)
		if err != nil {
			return made, err
		}
		if str(list, "currentSceneCollectionName") == collection {
			return made, nil
		}
		time.Sleep(250 * time.Millisecond)
	}
	return made, errors.New("OBS did not switch to the Relay scenes")
}

// buildScenes makes whatever is missing. With reset it also puts every
// source back in its place and order; recrop does that for the camera alone.
// fresh says the collection was made just
// now: only then does it pick the scene on show and clear OBS's empty one away.
// muted says how a sound source starts out when it is made.
func buildScenes(c *obsClient, set settings, base string, reset, recrop, fresh bool, muted map[string]bool) error {
	b, err := newBuilder(c, set, base)
	if err != nil {
		return err
	}
	b.muted = muted
	before := slices.Clone(b.scenes)
	fills := map[string]bool{srcCamera: recrop}
	for _, scene := range set.scenes() {
		if err := b.scene(scene, func(source string) bool { return reset || fills[source] }); err != nil {
			return err
		}
	}
	if fresh {
		if _, err = c.call("SetCurrentProgramScene", obj{"sceneName": sceneStarting}); err != nil {
			return err
		}
		// OBS starts a new collection with one empty scene.
		for _, s := range before {
			if slices.Contains(set.scenes(), s) {
				continue
			}
			c.call("RemoveScene", obj{"sceneName": s})
		}
	}
	return applySources(c, set, nil, base)
}

// builder makes scenes and what is in them.
type builder struct {
	c                    *obsClient
	set                  settings
	base                 string
	have, scenes, inputs []string // what OBS can make, and has
	kx, ky               float64  // OBS's pixels for one of ours
	muted                map[string]bool
}

func newBuilder(c *obsClient, set settings, base string) (*builder, error) {
	b := &builder{c: c, set: set, base: base}
	got, err := c.call("GetInputKindList", obj{"unversioned": false})
	if err != nil {
		return nil, err
	}
	b.have = names(got, "inputKinds", "")
	for _, k := range []string{kind.window, kind.browser} {
		if !slices.Contains(b.have, k) {
			return nil, fmt.Errorf("this OBS has no %s. Reinstall OBS Studio from obsproject.com", k)
		}
	}
	video, err := c.call("GetVideoSettings", nil)
	if err != nil {
		return nil, err
	}
	b.kx, b.ky = num(video, "baseWidth")/1920, num(video, "baseHeight")/1080
	list, err := c.call("GetSceneList", nil)
	if err != nil {
		return nil, err
	}
	b.scenes = names(list, "scenes", "sceneName")
	list, err = c.call("GetInputList", nil)
	b.inputs = names(list, "inputs", "inputName")
	return b, err
}

// scene makes what a scene misses. moved says which of the sources that are
// there go to their place; then the app's layers go back in order as well.
func (b *builder) scene(scene string, moved func(source string) bool) error {
	c := b.c
	if !slices.Contains(b.scenes, scene) {
		if _, err := c.call("CreateScene", obj{"sceneName": scene}); err != nil {
			return err
		}
		b.scenes = append(b.scenes, scene)
	}
	items, err := c.call("GetSceneItemList", obj{"sceneName": scene})
	if err != nil {
		return err
	}
	ids, on := map[string]float64{}, map[string]bool{}
	rows, _ := items["sceneItems"].([]any)
	for _, r := range rows {
		o, _ := r.(map[string]any)
		ids[str(o, "sourceName")], on[str(o, "sourceName")] = num(o, "sceneItemId"), o["sceneItemEnabled"] != false
	}
	// A solid layer at the bottom, so nothing behind can ever show black
	// holes, and Screen Hidden covers even if its page fails to load.
	layers := slices.Concat(everywhere, b.set.layoutOf(scene))
	reorder := len(b.set.Parts[scene]) > 0
	var order []float64 // the ids, from the bottom up
	for _, p := range layers {
		id, there := ids[p.source]
		if !there {
			if id, err = b.add(scene, p); err != nil {
				return err
			} else if id < 0 {
				continue
			}
			on[p.source] = true
		}
		ref := obj{"sceneName": scene, "sceneItemId": id}
		place := !there || moved(p.source)
		reorder = reorder || place
		order = append(order, id)
		if place && p.w > 0 {
			bounds := "OBS_BOUNDS_SCALE_INNER"
			if p.fill {
				bounds = "OBS_BOUNDS_SCALE_OUTER"
			}
			ref["sceneItemTransform"] = obj{"positionX": p.x * b.kx, "positionY": p.y * b.ky, "alignment": 5,
				"boundsType": bounds, "boundsAlignment": 0, "boundsWidth": p.w * b.kx, "boundsHeight": p.h * b.ky,
				"cropToBounds": p.fill, // OBS 31 and newer; older ones ignore it
				"rotation":     0, "scaleX": 1, "scaleY": 1}
			if _, err = c.call("SetSceneItemTransform", ref); err != nil {
				return err
			}
			delete(ref, "sceneItemTransform")
		}
		if show, known := b.set.showsIn(p); known && show != on[p.source] && (!there || slices.Contains(parts, p.source)) {
			ref["sceneItemEnabled"] = show
			if _, err = c.call("SetSceneItemEnabled", ref); err != nil {
				return err
			}
			delete(ref, "sceneItemEnabled")
		}
		if place {
			ref["sceneItemLocked"] = true
			if _, err = c.call("SetSceneItemLocked", ref); err != nil {
				return err
			}
		}
	}
	if !reorder {
		return nil
	}
	return b.order(scene, order)
}

// order stacks the app's layers from the bottom up. They only trade places
// with each other, so a layer somebody added in OBS stays where it is.
func (b *builder) order(scene string, want []float64) error {
	items, err := b.c.call("GetSceneItemList", obj{"sceneName": scene})
	if err != nil {
		return err
	}
	rows, _ := items["sceneItems"].([]any)
	at := func(r any, field string) float64 { o, _ := r.(map[string]any); return num(o, field) }
	slices.SortFunc(rows, func(x, y any) int { return cmp.Compare(at(x, "sceneItemIndex"), at(y, "sceneItemIndex")) })
	now := []float64{}
	for _, r := range rows {
		now = append(now, at(r, "sceneItemId"))
	}
	// A layer can be removed in OBS while we look.
	want = slices.DeleteFunc(slices.Clone(want), func(id float64) bool { return !slices.Contains(now, id) })
	target, next := slices.Clone(now), 0
	for i, id := range now {
		if slices.Contains(want, id) {
			target[i], next = want[next], next+1
		}
	}
	for i, id := range target {
		if now[i] == id {
			continue
		}
		if _, err = b.c.call("SetSceneItemIndex", obj{"sceneName": scene, "sceneItemId": id, "sceneItemIndex": i}); err != nil {
			return err
		}
		// OBS moves everything in between by one.
		from := slices.Index(now, id)
		now = slices.Insert(slices.Delete(now, from, from+1), i, id)
	}
	return nil
}

// add puts a source into a scene, making it first where OBS doesn't have it.
// The id is -1 when this OBS can't make it.
func (b *builder) add(scene string, p place) (float64, error) {
	var made obj
	var err error = &obsError{Code: obsNotFound}
	if slices.Contains(b.inputs, p.source) {
		made, err = b.c.call("CreateSceneItem", obj{"sceneName": scene, "sourceName": p.source})
	}
	// OBS can still list a source it is just deleting.
	if obsCode(err) == obsNotFound {
		k, s, ok := sourceSettings(p.source, scene, b.set, b.base, b.have)
		if !ok {
			return -1, nil
		}
		made, err = b.c.call("CreateInput", obj{"sceneName": scene, "inputName": p.source, "inputKind": k, "inputSettings": s})
		b.inputs = append(b.inputs, p.source)
		if err == nil && b.muted[p.source] {
			_, err = b.c.call("SetInputMute", obj{"inputName": p.source, "inputMuted": true})
		}
		if err == nil && p.source == srcMusic {
			err = setMusicVolume(b.c, b.set) // it may start playing right here
		}
	}
	return num(made, "sceneItemId"), err
}

// sourceSettings is what a source is made with. ok is false when this OBS
// can't make it (an old OBS without per-program sound).
func sourceSettings(source, scene string, set settings, base string, have []string) (string, obj, bool) {
	switch source {
	case srcStage:
		return kind.color, obj{"color": 0xFF1A0F0B, "width": 1920, "height": 1080}, slices.Contains(have, kind.color)
	case srcClaude, srcDemo, srcTools, srcGame:
		return kind.window, windowSettings(source, set.windowFor(source)), true
	case srcGameSound:
		return kind.sound, obj{kind.soundField: set.windowFor(srcGame), "priority": priority(set.windowFor(srcGame))}, slices.Contains(have, kind.sound)
	case srcMusic:
		return kind.media, musicSettings(set), set.musicFile != "" && slices.Contains(have, kind.media)
	case srcMic:
		return kind.mic, obj{"device_id": set.MicDevice}, slices.Contains(have, kind.mic)
	case srcPC:
		return kind.pc, obj{"device_id": "default"}, slices.Contains(have, kind.pc)
	case srcCamera:
		return kind.camera, obj{kind.cameraField: set.Camera}, slices.Contains(have, kind.camera)
	case srcChat, srcAlerts:
		size := widgetSize[source]
		return kind.browser, kind.browserSettings(set.widgetURL(source), size[0], size[1]), true
	}
	return kind.browser, kind.browserSettings(set.pageURL(base, scene), 1920, 1080), true
}

func setMusicVolume(c *obsClient, set settings) error {
	// The ear hears half the slider as about half as loud.
	v := float64(set.MusicVolume) / 100
	_, err := c.call("SetInputVolume", obj{"inputName": srcMusic, "inputVolumeMul": v * v})
	return err
}

func musicSettings(set settings) obj {
	return obj{"is_local_file": true, "local_file": set.musicFile, "looping": true, "restart_on_activate": true}
}

// priority is how OBS looks for a window: 2 follows the program even when its
// title changes, 1 needs the same title.
func priority(window string) int {
	if byTitle(window) {
		return 1
	}
	return 2
}

func windowSettings(source, window string) obj {
	return obj{kind.windowField: window, "method": 2, "priority": priority(window), "cursor": true, "client_area": true}
}

// applySources brings the sources in line with the settings: which windows,
// camera, chat and alerts, and this app's own address. before is every state
// OBS may be in: the last one that was applied, and any that failed halfway
// since. With nil everything is set; otherwise it only touches what the change is about: setting a camera or window
// again restarts it, and a source hidden in OBS itself has to stay hidden.
func applySources(c *obsClient, set settings, before []settings, base string) error {
	input := func(name string, s obj) error {
		_, err := c.call("SetInputSettings", obj{"inputName": name, "inputSettings": s, "overlay": true})
		if obsCode(err) == obsNotFound {
			return nil
		}
		return err
	}
	changed := func(f func(settings) string) bool {
		return before == nil || slices.ContainsFunc(before, func(b settings) bool { return f(b) != f(set) })
	}
	for _, scene := range set.scenes() {
		if before != nil {
			break // their address is the app's own
		}
		if err := input(overlayName(scene), kind.browserSettings(set.pageURL(base, scene), 1920, 1080)); err != nil {
			return err
		}
	}
	for _, s := range []string{srcClaude, srcDemo, srcTools, srcGame} {
		if w := set.windowFor(s); w != "" && changed(func(v settings) string { return v.windowFor(s) }) {
			if err := input(s, windowSettings(s, w)); err != nil {
				return err
			}
		}
	}
	if game := set.windowFor(srcGame); game != "" && changed(func(v settings) string { return v.windowFor(srcGame) }) {
		if err := input(srcGameSound, obj{kind.soundField: game, "priority": priority(game)}); err != nil {
			return err
		}
	}
	if set.Camera != "" && changed(func(v settings) string { return v.Camera }) {
		if err := input(srcCamera, obj{kind.cameraField: set.Camera}); err != nil {
			return err
		}
	}
	if changed(func(v settings) string { return v.MicDevice }) {
		if err := input(srcMic, obj{"device_id": set.MicDevice}); err != nil {
			return err
		}
	}
	if before == nil && set.musicFile != "" {
		if err := input(srcMusic, musicSettings(set)); err != nil {
			return err
		}
	}
	if changed(func(v settings) string { return fmt.Sprint(v.MusicVolume) }) {
		if err := setMusicVolume(c, set); err != nil && obsCode(err) != obsNotFound {
			return err
		}
	}
	for _, s := range []string{srcChat, srcAlerts} {
		if !changed(func(v settings) string { return v.widgetURL(s) }) {
			continue
		}
		size := widgetSize[s]
		if err := input(s, kind.browserSettings(set.widgetURL(s), size[0], size[1])); err != nil {
			return err
		}
	}
	for _, scene := range set.scenes() {
		for _, p := range set.layoutOf(scene) {
			show, known := set.showsIn(p)
			if !known {
				continue
			}
			if !changed(func(v settings) string { on, _ := v.shows(p.source); return fmt.Sprint(on) }) {
				continue
			}
			got, err := c.call("GetSceneItemId", obj{"sceneName": scene, "sourceName": p.source})
			if obsCode(err) == obsNotFound {
				continue
			} else if err != nil {
				return err
			}
			if _, err = c.call("SetSceneItemEnabled", obj{"sceneName": scene, "sceneItemId": got["sceneItemId"], "sceneItemEnabled": show}); err != nil {
				return err
			}
		}
	}
	return nil
}

// shows says whether a source has something to show. known is false for the
// app's own pages, which always do.
func (s settings) shows(source string) (show, known bool) {
	switch source {
	case srcCamera:
		return s.Camera != "" && s.CameraOn, true
	case srcClaude, srcDemo, srcTools, srcGame:
		return s.windowFor(source) != "", true
	case srcMusic:
		return s.Music, true
	case srcGameSound:
		return s.windowFor(srcGame) != "", true
	case srcChat, srcAlerts:
		return s.widgetURL(source) != "", true
	}
	return true, false
}

type choice struct {
	Name  string `json:"name"`
	Value string `json:"value"`
}

// choices lists what OBS offers for a source's setting: open windows, cameras.
func choices(c *obsClient, source, field string) ([]choice, error) {
	got, err := c.call("GetInputPropertiesListPropertyItems", obj{"inputName": source, "propertyName": field})
	if err != nil {
		return nil, err
	}
	out := []choice{}
	rows, _ := got["propertyItems"].([]any)
	for _, r := range rows {
		o, _ := r.(map[string]any)
		v := str(o, "itemValue")
		if v != "" && o["itemEnabled"] != false {
			out = append(out, choice{str(o, "itemName"), v})
		}
	}
	return out, nil
}
