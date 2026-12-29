package stream

import (
	"errors"
	"maps"
	"math"
	"net/url"
	"slices"
	"strings"
	"unicode/utf8"
)

// Edit Scenes: what a person changed about the scenes of Play. The settings
// hold only the changes; layout has where everything starts.

// spot is a change to one part of one scene.
type spot struct {
	X   float64 `json:"x"` // in 1920x1080 pixels
	Y   float64 `json:"y"`
	W   float64 `json:"w"` // 0: not moved
	H   float64 `json:"h"`
	Off bool    `json:"off"`
}

// ownScene is a scene made in the app, as a copy of one of sceneOrder.
type ownScene struct {
	Name string `json:"name"`
	From string `json:"from"`
}

// parts are the sources that can be moved, from the bottom layer to the top.
var parts = []string{srcGame, srcClaude, srcDemo, srcTools, srcCamera, srcChat, srcAlerts}

var partNames = map[string]string{srcGame: "Game", srcClaude: "Claude Window", srcDemo: "Demo Window", srcTools: "Design Tools",
	srcCamera: "Webcam", srcChat: "Chat", srcAlerts: "Alerts"}

// newBox is where a part starts in a scene that has no place for it.
var newBox = map[string]place{
	srcGame: {srcGame, 480, 270, 960, 540, false, false}, srcClaude: {srcClaude, 480, 230, 960, 620, false, false},
	srcDemo: {srcDemo, 480, 270, 960, 540, false, false}, srcTools: {srcTools, 480, 230, 960, 620, false, false},
	srcCamera: {srcCamera, 1480, 780, 416, 234, true, false}, srcChat: {srcChat, 1504, 440, 392, 294, false, false},
	srcAlerts: {srcAlerts, 760, 40, 400, 300, false, false},
}

// scenes lists every scene of Play, Screen Hidden last.
func (s settings) scenes() []string {
	all := slices.Clone(sceneOrder[:len(sceneOrder)-1])
	for _, o := range s.Scenes {
		all = append(all, o.Name)
	}
	return append(all, sceneHidden)
}

// from is the scene a scene was copied from, or itself.
func (s settings) from(scene string) string {
	for _, o := range s.Scenes {
		if o.Name == scene {
			return o.From
		}
	}
	return scene
}

func isWindow(source string) bool {
	return source == srcGame || source == srcClaude || source == srcDemo || source == srcTools
}

// layoutOf is a scene's layers with the changes in. A part that was moved goes
// over the scene's own page, which may be solid where it is now, and so does
// everything that belongs above it.
func (s settings) layoutOf(scene string) []place {
	from := s.from(scene)
	changes := s.Parts[scene]
	var under, over []place
	covered, raised := false, false
	home := map[string]place{} // the parts this scene starts with
	above := map[string]bool{} // and those over its page
	for _, p := range layout[from] {
		if p.source == overlayName(from) {
			covered = true
		} else if slices.Contains(parts, p.source) {
			home[p.source], above[p.source] = p, covered
		}
	}
	lift := map[string]bool{}
	for _, source := range parts {
		p, here := home[source]
		change, changed := changes[source]
		if !here && !changed {
			continue
		}
		if !here {
			p = newBox[source]
		}
		if change.W > 0 {
			p.x, p.y, p.w, p.h = change.X, change.Y, change.W, change.H
		}
		p.off = change.Off
		moved := (!here || change.W > 0) && !(source == srcGame && from == sceneGame)
		if moved && !p.off && isWindow(source) {
			raised = true
		}
		home[source] = p
		if above[source] || moved || raised && !(source == srcGame && from == sceneGame) {
			lift[source] = true
			over = append(over, p)
		}
	}
	for _, p := range layout[from] {
		if p.source == overlayName(from) {
			p.source = overlayName(scene)
		} else if slices.Contains(parts, p.source) {
			if lift[p.source] {
				continue
			}
			p = home[p.source]
		}
		under = append(under, p)
	}
	return append(under, over...)
}

// showsIn says whether a source is on in a scene. known is false for the
// app's own pages, which always are.
func (s settings) showsIn(p place) (show, known bool) {
	show, known = s.shows(p.source)
	return show && !p.off, known
}

// pageURL is the page a scene's overlay shows.
func (s settings) pageURL(base, scene string) string {
	u := base + "/overlay/" + pages[s.from(scene)] + ".html"
	if s.from(scene) != scene {
		u += "?scene=" + url.QueryEscape(scene)
	}
	return u
}

// pageLayouts tells each overlay page what is still where the page expects it,
// and which frames to draw for the rest.
func (s settings) pageLayouts() obj {
	out := obj{}
	for _, scene := range s.scenes() {
		if scene == sceneHidden {
			continue
		}
		from := s.from(scene)
		key := pages[from]
		if from != scene {
			key = "own:" + scene
		}
		at, frames := obj{}, [][]float64{}
		for _, p := range s.layoutOf(scene) {
			show, known := s.showsIn(p)
			if !known || p.w == 0 {
				continue
			}
			// The page keeps a window's frame while the window is closed.
			show = show || isWindow(p.source) && !p.off
			home := slices.ContainsFunc(layout[from], func(q place) bool {
				return q.source == p.source && q.x == p.x && q.y == p.y && q.w == p.w && q.h == p.h
			})
			if home {
				at[p.source] = show
			} else if show && p.source != srcAlerts {
				solid := 1.0
				if p.source == srcGame && from == sceneGame {
					solid = 0
				}
				frames = append(frames, []float64{p.x, p.y, p.w, p.h, solid})
			}
		}
		out[key] = obj{"at": at, "frames": frames}
	}
	return out
}

type scenePart struct {
	Source string  `json:"source"`
	Name   string  `json:"name"`
	X      float64 `json:"x"`
	Y      float64 `json:"y"`
	W      float64 `json:"w"`
	H      float64 `json:"h"`
	On     bool    `json:"on"`
	Ready  bool    `json:"ready"` // a window or webcam is picked for it
}

// sceneParts is what Edit Scenes shows. Where a part was moved in OBS itself,
// that is where it is.
func (e *engine) sceneParts(scene string) (obj, error) {
	set := e.settings()
	if err := set.editable(scene); err != nil {
		return nil, err
	}
	c, err := e.client()
	if err != nil {
		return nil, err
	}
	video, err := c.call("GetVideoSettings", nil)
	if err != nil {
		return nil, err
	}
	kx, ky := num(video, "baseWidth")/1920, num(video, "baseHeight")/1080
	got, err := c.call("GetSceneItemList", obj{"sceneName": scene})
	if err != nil {
		return nil, err
	}
	seen := map[string]map[string]any{}
	rows, _ := got["sceneItems"].([]any)
	for _, r := range rows {
		o, _ := r.(map[string]any)
		seen[str(o, "sourceName")], _ = o["sceneItemTransform"].(map[string]any)
	}
	layers := set.layoutOf(scene)
	out := []scenePart{}
	for _, source := range parts {
		p, on := newBox[source], false
		if i := slices.IndexFunc(layers, func(q place) bool { return q.source == source }); i >= 0 {
			p, on = layers[i], !layers[i].off
			if t := seen[source]; num(t, "boundsWidth") > 0 && num(t, "alignment") == 5 {
				p.x, p.y, p.w, p.h = num(t, "positionX")/kx, num(t, "positionY")/ky, num(t, "boundsWidth")/kx, num(t, "boundsHeight")/ky
			}
		}
		ready, _ := set.shows(source)
		out = append(out, scenePart{source, partNames[source], math.Round(p.x), math.Round(p.y), math.Round(p.w), math.Round(p.h), on, ready})
	}
	return obj{"ok": true, "scene": scene, "own": set.from(scene) != scene, "changed": len(set.Parts[scene]) > 0, "parts": out}, nil
}

func (s settings) editable(scene string) error {
	if scene == sceneHidden || !slices.Contains(s.scenes(), scene) {
		return errors.New("No such scene")
	}
	return nil
}

// withPart is the settings with one part changed. The maps are shared by
// copies of the settings, so they are never written to.
func (s settings) withPart(scene, source string, change func(*spot)) settings {
	all, one := maps.Clone(s.Parts), maps.Clone(s.Parts[scene])
	if all == nil {
		all = map[string]map[string]spot{}
	}
	if one == nil {
		one = map[string]spot{}
	}
	p := one[source]
	change(&p)
	one[source] = p
	all[scene], s.Parts = one, all
	return s
}

// withoutChanges puts a scene back as it was made. A part it didn't start with
// stays known, switched off: OBS still has it.
func (s settings) withoutChanges(scene string) settings {
	all, one := maps.Clone(s.Parts), map[string]spot{}
	for source := range s.Parts[scene] {
		if !slices.ContainsFunc(layout[s.from(scene)], func(p place) bool { return p.source == source }) {
			one[source] = spot{Off: true}
		}
	}
	delete(all, scene)
	if len(one) > 0 {
		all[scene] = one
	}
	s.Parts = all
	return s
}

// editScene saves a change only after OBS accepts it. moved says which
// parts to put in their place; the others stay where OBS has them.
func (e *engine) editScene(scene, sourceScene string, change func(settings, *obsClient) (settings, error), moved func(source string) bool) error {
	e.turn.Lock()
	defer e.turn.Unlock()
	c, err := e.client()
	if err != nil {
		return err
	}
	e.work.Lock()
	defer e.work.Unlock()
	current := e.settings()
	if err := current.editable(sourceScene); err != nil {
		return err
	}
	next, err := change(current, c)
	if err != nil {
		return err
	}
	b, err := newBuilder(c, next, e.base)
	if err != nil {
		return err
	}
	// A new scene that didn't work out can't stay in OBS: the app wouldn't
	// list it, and its name would be taken.
	isNew := !slices.Contains(e.settings().scenes(), scene)
	undo := func() {
		if isNew {
			c.call("RemoveScene", obj{"sceneName": scene})
			c.call("RemoveInput", obj{"inputName": overlayName(scene)})
		}
	}
	if err = b.scene(scene, moved); err != nil {
		undo()
		return err
	}
	// Other settings may have changed while OBS was answering.
	err = e.saveChange(func(s *settings) error {
		s.Scenes, s.Parts = next.Scenes, next.Parts
		return nil
	})
	if err != nil {
		undo()
	}
	return err
}

func (e *engine) movePart(o order) error {
	set := e.settings()
	if err := set.editable(o.Scene); err != nil {
		return err
	}
	if !slices.Contains(parts, o.Source) {
		return errors.New("That can't be moved")
	}
	if o.W < 40 || o.H < 40 || o.X < 0 || o.Y < 0 || o.X+o.W > 1920.5 || o.Y+o.H > 1080.5 {
		return errors.New("It has to fit in the picture")
	}
	return e.editScene(o.Scene, o.Scene, func(s settings, _ *obsClient) (settings, error) {
		return s.withPart(o.Scene, o.Source, func(p *spot) { p.X, p.Y, p.W, p.H = o.X, o.Y, o.W, o.H }), nil
	}, func(source string) bool { return source == o.Source })
}

func (e *engine) switchPart(o order) error {
	if err := e.settings().editable(o.Scene); err != nil {
		return err
	}
	if !slices.Contains(parts, o.Source) {
		return errors.New("That can't be switched")
	}
	return e.editScene(o.Scene, o.Scene, func(s settings, _ *obsClient) (settings, error) {
		return s.withPart(o.Scene, o.Source, func(p *spot) { p.Off = !o.On }), nil
	}, func(string) bool { return false })
}

func (e *engine) resetScene(scene string) error {
	if err := e.settings().editable(scene); err != nil {
		return err
	}
	return e.editScene(scene, scene, func(s settings, _ *obsClient) (settings, error) { return s.withoutChanges(scene), nil }, func(string) bool { return true })
}

// newScene copies a scene.
func (e *engine) newScene(name, copyOf string) error {
	name = strings.Join(strings.Fields(name), " ")
	if name == "" || utf8.RuneCountInString(name) > 30 {
		return errors.New("Give the scene a name of up to 30 letters")
	}
	if err := e.settings().editable(copyOf); err != nil {
		return err
	}
	return e.editScene(name, copyOf, func(s settings, c *obsClient) (settings, error) {
		list, err := c.call("GetSceneList", nil)
		if err != nil {
			return s, err
		}
		taken := names(list, "scenes", "sceneName")
		// OBS keeps sources and scenes in one list of names.
		for _, n := range slices.Concat(taken, s.scenes(), parts, []string{srcMic, srcPC, srcMusic, srcGameSound, srcStage}) {
			if strings.EqualFold(n, name) || strings.EqualFold(overlayName(n), name) || strings.EqualFold(n, overlayName(name)) {
				return s, errors.New("That name is taken")
			}
		}
		if len(s.Scenes) >= 12 {
			return s, errors.New("That is a lot of scenes. Delete one first")
		}
		s.Scenes = append(slices.Clone(s.Scenes), ownScene{name, s.from(copyOf)})
		if changes := s.Parts[copyOf]; len(changes) > 0 {
			s.Parts = maps.Clone(s.Parts)
			s.Parts[name] = maps.Clone(changes)
		}
		return s, nil
	}, func(string) bool { return true })
}

func (e *engine) deleteScene(name string) error {
	e.turn.Lock()
	defer e.turn.Unlock()
	e.switching.Lock()
	defer e.switching.Unlock()
	set := e.settings()
	if set.from(name) == name {
		return errors.New("Only scenes you made can be deleted")
	}
	now, err := e.onAir()
	if err != nil {
		return err
	}
	if now == name {
		return errors.New("Viewers see this scene now. Show another one first")
	}
	c, err := e.client()
	if err != nil {
		return err
	}
	e.work.Lock()
	defer e.work.Unlock()
	for request, d := range map[string]obj{"RemoveScene": {"sceneName": name}, "RemoveInput": {"inputName": overlayName(name)}} {
		if _, err := c.call(request, d); err != nil && obsCode(err) != obsNotFound {
			return err
		}
	}
	e.mu.Lock()
	defer e.mu.Unlock()
	e.set.Scenes = slices.DeleteFunc(slices.Clone(e.set.Scenes), func(o ownScene) bool { return o.Name == name })
	e.set.Parts = maps.Clone(e.set.Parts)
	delete(e.set.Parts, name)
	if e.beforeMatch == name {
		e.beforeMatch = ""
	}
	return saveSettings(e.file, e.set)
}
