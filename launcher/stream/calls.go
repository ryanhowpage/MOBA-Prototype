package stream

import (
	"errors"
	"slices"
	"strings"
)

// A caster somewhere else can be on a Discord call: the call, popped out into
// its own window, stands where their webcam would, and Discord's sound goes to
// the stream. The app makes these sources; core/obs_link.gd frames the picture.
const (
	castPicture   = "The Relay Broadcast Window"
	castCallSound = "Caster Call Sound"
	// callPrefix marks a caster's camera that is a window, not a webcam.
	callPrefix = "call:"
)

var castCalls = [2]string{"Caster 1 Call", "Caster 2 Call"}

// cameraScenes are the ones with places for the casters' cameras.
var cameraScenes = []string{"Draft", "Match", castStandings}

func isDiscord(window string) bool {
	_, _, exe := windowParts(window)
	return slices.Contains([]string{"discord.exe", "discordptb.exe", "discordcanary.exe"}, strings.ToLower(exe))
}

// findCalls lists Discord's open windows. False when OBS didn't say.
func (e *engine) findCalls(c *obsClient) bool {
	all, err := choices(c, castPicture, kind.windowField)
	if err != nil {
		return false // keep the last list
	}
	calls := []choice{}
	for _, w := range all {
		if isDiscord(w.Value) {
			title, _, _ := windowParts(w.Value)
			calls = append(calls, choice{title, callPrefix + w.Value})
		}
	}
	e.mu.Lock()
	e.calls = calls
	e.mu.Unlock()
	return true
}

func (e *engine) openCalls(value string) (n int) {
	e.mu.Lock()
	defer e.mu.Unlock()
	for _, w := range e.calls {
		if w.Value == value {
			n++
		}
	}
	return n
}

// onCall says whether a caster is on a call, with the camera on or off.
func (s settings) onCall() bool {
	return slices.ContainsFunc(s.LastWebcams[:], func(v string) bool { return strings.HasPrefix(v, callPrefix) })
}

func (e *engine) showsCall() bool {
	e.mu.Lock()
	defer e.mu.Unlock()
	return strings.HasPrefix(e.webcams[0], callPrefix) || strings.HasPrefix(e.webcams[1], callPrefix)
}

func muteCall(c *obsClient, mute bool) error {
	_, err := c.call("SetInputMute", obj{"inputName": castCallSound, "inputMuted": mute})
	if obsCode(err) == obsNotFound {
		return nil
	}
	return err
}

// watchCalls keeps Discord's other windows and calls off the stream. OBS finds
// a window by its title alone, so once a call's window closes it would take
// any other with that title, such as Discord's main window on the same channel.
func (e *engine) watchCalls(c *obsClient) error {
	e.mu.Lock()
	first := !e.callsChecked
	e.callsChecked = true
	running := e.live || e.recording || len(e.starting) > 0
	webcams := e.webcams
	e.mu.Unlock()
	for who, v := range webcams {
		e.mu.Lock()
		last := e.set.LastWebcams[who]
		if v != "" && v != last { // picked in the game or in OBS
			e.set.LastWebcams[who], last = v, v
		}
		e.mu.Unlock()
		if !strings.HasPrefix(last, callPrefix) {
			continue
		}
		open := e.openCalls(last)
		if first && !running && open == 0 { // left from the last broadcast
			if err := e.setWebcam(who, ""); err != nil {
				return err
			}
			continue
		}
		if v == "" {
			continue
		}
		e.mu.Lock()
		closed := open < max(1, e.callSeen[who])
		e.callSeen[who] = max(open, e.callSeen[who])
		e.mu.Unlock()
		if closed {
			if err := e.putWebcam(who, "", true); err != nil {
				return err
			}
			e.mu.Lock()
			e.callNote = "The Discord call's window closed or changed its title, so that camera is off. Viewers can still hear Discord until you pick No Camera or turn Call Sound off."
			e.mu.Unlock()
		}
	}
	// Without a call, nobody expects Discord to be heard: not the next private
	// call, nor a ping.
	e.mu.Lock()
	idle := e.callOn && !e.set.onCall()
	if idle {
		e.callOn = false
	}
	e.mu.Unlock()
	if idle {
		return muteCall(c, true)
	}
	return nil
}

// callSettings shows one window. Its title has to match: with the call closed,
// OBS would otherwise show Discord's main window with its chats.
func callSettings(window string) obj {
	return obj{kind.windowField: window, "method": 2, "priority": 1, "cursor": false, "client_area": true}
}

// setCall points a caster's call at a window. "" shows nothing, and is fine
// where there never was a call.
func setCall(c *obsClient, who int, window string) error {
	_, err := c.call("SetInputSettings", obj{"inputName": castCalls[who], "inputSettings": callSettings(window), "overlay": true})
	if window == "" && obsCode(err) == obsNotFound {
		return nil
	}
	return err
}

// makeCall adds the caster's call to every scene that has their camera, right
// over it, and Discord's sound to every broadcast scene.
func makeCall(c *obsClient, who int, window string) error {
	got, err := c.call("GetInputKindList", obj{"unversioned": false})
	if err != nil {
		return err
	}
	have := names(got, "inputKinds", "")
	placed := false
	for _, scene := range cameraScenes {
		items, err := c.call("GetSceneItemList", obj{"sceneName": scene})
		if obsCode(err) == obsNotFound {
			continue
		} else if err != nil {
			return err
		}
		rows, _ := items["sceneItems"].([]any)
		var camera map[string]any
		there := false
		for _, r := range rows {
			item, _ := r.(map[string]any)
			switch str(item, "sourceName") {
			case castCameras[who]:
				camera = item
			case castCalls[who]:
				there = true
			}
		}
		if placed = placed || there; there || camera == nil {
			continue
		}
		id, err := addSource(c, scene, castCalls[who], kind.window, callSettings(""))
		if err != nil {
			return err
		}
		was, _ := camera["sceneItemTransform"].(map[string]any)
		place := obj{}
		for _, k := range []string{"positionX", "positionY", "alignment", "boundsType", "boundsAlignment", "boundsWidth", "boundsHeight", "cropToBounds"} {
			size := strings.HasSuffix(k, "Width") || strings.HasSuffix(k, "Height")
			if v, ok := was[k]; ok && !(size && num(was, k) < 1) { // OBS refuses its own 0
				place[k] = v
			}
		}
		if _, err = c.call("SetSceneItemTransform", obj{"sceneName": scene, "sceneItemId": id, "sceneItemTransform": place}); err != nil {
			return err
		}
		if _, err = c.call("SetSceneItemIndex", obj{"sceneName": scene, "sceneItemId": id, "sceneItemIndex": num(camera, "sceneItemIndex") + 1}); err != nil {
			return err
		}
		placed = true
	}
	if !placed {
		return errors.New("The broadcast scenes have no place for this camera yet. Press Set Up Scenes in the Spectator")
	}
	if !slices.Contains(have, kind.sound) {
		return nil // an OBS without it still shows the picture
	}
	for _, scene := range append(slices.Clone(castScenes), castStandings, sceneHidden) {
		items, err := c.call("GetSceneItemList", obj{"sceneName": scene})
		if obsCode(err) == obsNotFound {
			continue
		} else if err != nil {
			return err
		}
		if slices.Contains(names(items, "sceneItems", "sourceName"), castCallSound) {
			continue
		}
		if _, err = addSource(c, scene, castCallSound, kind.sound, obj{}); err != nil {
			return err
		}
	}
	_, err = c.call("SetInputSettings", obj{"inputName": castCallSound, "inputSettings": obj{kind.soundField: window, "priority": 2}, "overlay": true})
	return err
}

// addSource puts a source in a scene, and makes it if it is new.
func addSource(c *obsClient, scene, name, kind string, settings obj) (any, error) {
	got, err := c.call("CreateSceneItem", obj{"sceneName": scene, "sourceName": name})
	if err != nil {
		got, err = c.call("CreateInput", obj{"sceneName": scene, "inputName": name, "inputKind": kind, "inputSettings": settings})
	}
	return got["sceneItemId"], err
}

// faceOf is the source that shows a caster now.
func (e *engine) faceOf(who int) string {
	e.mu.Lock()
	defer e.mu.Unlock()
	if strings.HasPrefix(e.webcams[who], callPrefix) {
		return castCalls[who]
	}
	return castCameras[who]
}
