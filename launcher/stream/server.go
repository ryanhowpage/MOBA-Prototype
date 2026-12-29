package stream

import (
	"embed"
	"encoding/json"
	"errors"
	"fmt"
	"io/fs"
	"net/http"
	"slices"
	"strings"
	"time"

	"relaylauncher/shared"
)

//go:embed overlay page ui.html
var files embed.FS

// The Stream Deck plugin and OBS both look for the app here.
const appPort = 47841

func (e *engine) state() obj {
	e.mu.Lock()
	defer e.mu.Unlock()
	s := e.set
	game := obj{"open": e.game.open(time.Now()), "wins": e.game.wins, "losses": e.game.losses}
	if game["open"] == true {
		p := e.game.last
		p.Tips = nil
		game["info"] = p
	}
	clips := e.clips
	if clips == nil {
		clips = []clip{}
	}
	shown := s
	shown.Parts = nil
	shown.AlertsURL, shown.CardsSecret, shown.StreamKey = "", "", ""
	scenes := s.scenes()
	if s.Mode == modeCast {
		scenes = append(slices.Clone(castScenes), "Standings", sceneHidden)
	}
	return obj{
		"obs": e.obsState, "note": e.obsNote, "obs_version": e.version, "films": e.films,
		"live": e.live, "starting": len(e.starting) > 0, "live_time": e.liveTime, "live_trouble": e.liveTrouble, "live_error": e.liveError,
		"recording": e.recording, "record_time": e.recordTime,
		"mode": s.Mode, "play_allowed": s.PlayAllowed, "streamer": s.Uses, "relay_engine": e.engineExe != "", "engine_setup": e.carrier != "", "stream_key": s.StreamKey != "",
		"scene": e.scene, "scenes": scenes, "hidden": e.scene == sceneHidden, "hotkey": e.hotkey,
		"mic": e.micOn, "has_mic": e.mic != "", "mic_heard": time.Since(e.heard) < 2*time.Second, "mics": e.mics, "game_sound": e.gameOn, "pc_sound": e.pcOn,
		"windows": e.windows, "cameras": e.cameras, "webcams": e.webcams, "calls": e.calls, "has_call": e.hasCall && s.onCall(), "call_note": e.callNote, "call_sound": e.callOn,
		"game": game, "clips": clips, "clips_note": e.clipsNote, "clips_on": e.buffer,
		"settings": shown, "alerts_link": s.AlertsURL != "",
		"cards_secret": s.CardsSecret != "", "cards_note": e.cardsNote, "cards_live": e.cardsLive, "cards_good": e.cardsGood,
		"timer_on": s.from(e.scene) == sceneStarting,
	}
}

// overlaySettings is the /settings.js the overlay pages read.
func (e *engine) overlaySettings() obj {
	e.mu.Lock()
	defer e.mu.Unlock()
	s := e.set
	steps := []string{}
	for _, t := range s.Steps {
		if t.Done {
			steps = append(steps, "x "+t.Text)
		} else if t.Text != "" {
			steps = append(steps, t.Text)
		}
	}
	game := obj{"detail": "The Relay", "build": ""}
	if e.game.open(time.Now()) {
		p := e.game.last
		if p.Channel != "main" {
			game["build"] = "DEV"
		}
		game["detail"] = map[string]string{"menu": "In the menus", "lobby": "In a lobby", "loading": "Loading in", "practice": "Practice", "tutorial": "Tutorial", "replay": "Watching a replay"}[p.Phase]
		if m := p.Match; m != nil && p.real() {
			game["detail"] = m.Map + ", " + m.Mode
			if m.Me != nil {
				game["voyager"], game["id"] = m.Me.Voyager, m.Me.ID
			}
			if m.Spectating {
				game["detail"] = "Spectating " + m.Map
			}
		}
		if n := e.game.wins + e.game.losses; n > 0 {
			game["record"] = fmt.Sprintf("%dW %dL", e.game.wins, e.game.losses)
		}
	}
	since := int64(0)
	if !e.since.IsZero() {
		since = e.since.UnixMilli()
	}
	return obj{
		"streamer": s.Streamer, "link": "relaymoba.com", "scenes": s.pageLayouts(),
		"game":     game,
		"dev":      obj{"task": s.Task, "demoLabel": s.DemoLabel, "steps": steps},
		"starting": obj{"title": s.StartTitle, "today": s.StartText, "minutes": s.StartMinutes, "since": since},
		"break":    obj{"title": "Back in a moment", "today": s.BreakText},
		"ending":   obj{"title": "Thanks for watching", "today": s.EndText},
	}
}

type order struct {
	Action string `json:"action"`
	Value  string `json:"value"`
	Who    int    `json:"who"` // a caster, 0 or 1
	// Edit Scenes.
	Scene  string  `json:"scene"`
	Source string  `json:"source"`
	On     bool    `json:"on"`
	X      float64 `json:"x"`
	Y      float64 `json:"y"`
	W      float64 `json:"w"`
	H      float64 `json:"h"`
}

func (e *engine) do(o order) error {
	cast := e.settings().Mode == modeCast
	if cast && slices.Contains([]string{"scene", "timer", "reset", "shape", "next_step", "clip", "move_part", "switch_part", "reset_scene", "new_scene", "delete_scene"}, o.Action) {
		return errors.New("That is part of Play. In Cast the scenes change by themselves")
	}
	switch o.Action {
	case "mode":
		if err := e.setMode(o.Value); err != nil {
			return err
		}
		return e.openScenes()
	case "streamer":
		return e.setStreamer(o.Value)
	case "scene":
		return e.show(o.Value)
	case "move_part":
		return e.movePart(o)
	case "switch_part":
		return e.switchPart(o)
	case "reset_scene":
		return e.resetScene(o.Scene)
	case "new_scene":
		return e.newScene(o.Value, o.Scene)
	case "delete_scene":
		return e.deleteScene(o.Scene)
	case "hide":
		return e.hide()
	case "live":
		return e.toggleLive()
	case "record":
		return e.toggleRecord()
	case "clip":
		return e.saveClip("Clip")
	case "clips":
		return e.openClips()
	case "sound":
		return e.toggleSound(o.Value)
	case "webcam":
		return e.setWebcam(o.Who, o.Value)
	case "webcam_toggle":
		return e.toggleWebcam(o.Who)
	case "timer":
		return e.restartTimer()
	case "start_obs":
		return e.host().start()
	case "get_obs":
		return openTarget("https://obsproject.com/download")
	case "devices":
		e.turn.Lock()
		defer e.turn.Unlock()
		e.mu.Lock()
		c, ready := e.obs, e.obsState == obsReady
		e.mu.Unlock()
		if c != nil && ready { // listing can add a source, so only to our own scenes
			e.findDevices(c, true)
		}
		return nil
	case "set_up", "reset":
		e.turn.Lock()
		defer e.turn.Unlock()
		c := e.connected()
		if c == nil {
			return errNotReady
		}
		return e.setUp(c, o.Action == "reset")
	case "shape":
		// The large window of the scene on show, or else Claude beside a demo.
		set := e.settings()
		scene := e.state()["scene"].(string)
		if from := set.from(scene); from != sceneClaude && from != sceneTools {
			scene = sceneBoth
		}
		want := layout[set.from(scene)][1].source
		for _, p := range set.layoutOf(scene) {
			if p.source == want {
				return shapeWindow(set.windowFor(want), int(p.w), int(p.h))
			}
		}
		return errors.New("That window isn't in this scene")
	case "next_step":
		return e.change(func(s *settings) error {
			for i := range s.Steps {
				if !s.Steps[i].Done {
					s.Steps[i].Done = true
					return nil
				}
			}
			return errors.New("Every step is done")
		})
	}
	return errors.New("Unknown action")
}

func (e *engine) handler(host string) http.Handler {
	mux := http.NewServeMux()
	overlay, err := fs.Sub(files, "overlay")
	if err != nil {
		panic(err)
	}
	mux.HandleFunc("GET /{$}", func(rw http.ResponseWriter, r *http.Request) {
		http.ServeFileFS(rw, r, files, "ui.html")
	})
	mux.Handle("GET /overlay/", http.StripPrefix("/overlay/", http.FileServerFS(overlay)))
	mux.Handle("GET /shared/", http.StripPrefix("/shared/", http.FileServerFS(shared.Files)))
	mux.Handle("GET /page/", http.FileServerFS(files))
	mux.HandleFunc("GET /settings.js", func(rw http.ResponseWriter, r *http.Request) {
		raw, _ := json.Marshal(e.overlaySettings())
		rw.Header().Set("Content-Type", "text/javascript; charset=utf-8")
		fmt.Fprintf(rw, "window.RELAY_SETTINGS = %s;\n", raw)
	})
	mux.HandleFunc("GET /api/state", func(rw http.ResponseWriter, r *http.Request) { answer(rw, e.state()) })
	mux.HandleFunc("GET /api/preview.jpg", func(rw http.ResponseWriter, r *http.Request) {
		var raw []byte
		var err error
		if i := slices.Index([]string{"0", "1"}, r.URL.Query().Get("caster")); i >= 0 {
			raw, err = e.picture(e.faceOf(i), 320)
		} else if r.URL.Query().Get("caster") == "me" {
			raw, err = e.picture(srcCamera, 320)
		} else if scene := r.URL.Query().Get("scene"); scene != "" && slices.Contains(e.settings().scenes(), scene) {
			raw, err = e.picture(scene, 960)
		} else {
			raw, err = e.preview()
		}
		if err != nil {
			http.Error(rw, err.Error(), http.StatusServiceUnavailable)
			return
		}
		rw.Header().Set("Content-Type", "image/jpeg")
		rw.Write(raw)
	})
	mux.HandleFunc("GET /api/film", e.film)
	mux.HandleFunc("GET /api/scene", func(rw http.ResponseWriter, r *http.Request) {
		got, err := e.sceneParts(r.URL.Query().Get("name"))
		if err != nil {
			done(rw, err)
			return
		}
		answer(rw, got)
	})
	mux.HandleFunc("POST /api/do", func(rw http.ResponseWriter, r *http.Request) {
		var o order
		err := json.NewDecoder(http.MaxBytesReader(rw, r.Body, 1<<16)).Decode(&o)
		if err == nil {
			err = e.do(o)
		}
		select {
		case e.wake <- struct{}{}: // the next look at OBS comes right away
		default:
		}
		done(rw, err)
	})
	mux.HandleFunc("POST /api/settings", func(rw http.ResponseWriter, r *http.Request) {
		keyChanged := false
		err := e.saveChange(func(s *settings) error {
			was := *s
			s.Scenes, s.Parts = nil, nil // JSON would write into the shared ones
			// Only the fields in the request change.
			if err := json.NewDecoder(http.MaxBytesReader(rw, r.Body, 1<<16)).Decode(s); err != nil {
				return err
			}
			// These are the app's own, or have an order of their own.
			s.Layout, s.SoundReady, s.Mode, s.PlayAllowed, s.Uses, s.UsesPicked = was.Layout, was.SoundReady, was.Mode, was.PlayAllowed, was.Uses, was.UsesPicked
			s.Linked, s.CastMic, s.CastCamera, s.BeforeHidden = was.Linked, was.CastMic, was.CastCamera, was.BeforeHidden
			s.LastWebcams, s.Scenes, s.Parts = was.LastWebcams, was.Scenes, was.Parts
			s.Channel = strings.TrimPrefix(strings.TrimSpace(s.Channel), "@")
			if s.Channel != "" && !channelName.MatchString(s.Channel) {
				return errors.New("That is not a Twitch channel name")
			}
			var ok bool
			if s.AlertsURL, ok = widgetLink(s.AlertsURL); !ok {
				return errors.New("A widget link starts with https://")
			}
			s.CardsClient, s.CardsChannel = strings.TrimSpace(s.CardsClient), strings.TrimSpace(s.CardsChannel)
			if s.CardsClient != "" && !clientID.MatchString(s.CardsClient) {
				return errors.New("That is not a Twitch client ID")
			}
			if s.CardsChannel != "" && !channelID.MatchString(s.CardsChannel) {
				return errors.New("The channel number has only digits")
			}
			if s.CardsSecret = strings.TrimSpace(s.CardsSecret); s.CardsSecret != "" && s.CardsSecret != was.CardsSecret {
				if _, err := (cardKeys{secret: s.CardsSecret}).token(time.Now()); err != nil {
					return err
				}
				locked, err := protect(s.CardsSecret)
				if err != nil {
					return err
				}
				s.CardsSecret = locked
			}
			if s.StreamKey = strings.TrimSpace(s.StreamKey); s.StreamKey != "" && s.StreamKey != was.StreamKey {
				locked, err := protect(s.StreamKey)
				if err != nil {
					return err
				}
				s.StreamKey = locked
			}
			keyChanged = s.StreamKey != was.StreamKey
			s.MusicVolume = min(max(s.MusicVolume, 0), 100)
			s.StartMinutes = min(max(s.StartMinutes, 0), 120)
			return nil
		})
		if err == nil && keyChanged {
			// Only the key waits for its turn: a slow OBS must not hold up
			// other settings. sendKey sends the newest one.
			e.turn.Lock()
			if c := e.connected(); c != nil {
				err = e.sendKey(c)
			}
			e.turn.Unlock()
		}
		if err == nil {
			err = e.apply()
		}
		done(rw, err)
	})
	return http.HandlerFunc(func(rw http.ResponseWriter, r *http.Request) {
		// Web pages always name themselves in Origin on a POST. The Stream
		// Deck plugin is not a web page and sends none.
		if from := r.Header.Get("Origin"); r.Host != host || (r.Method == http.MethodPost && from != "" && from != "http://"+host) {
			http.Error(rw, "Not allowed", http.StatusForbidden)
			return
		}
		rw.Header().Set("Cache-Control", "no-store")
		// A page that could frame this one could trick clicks into it.
		rw.Header().Set("X-Frame-Options", "DENY")
		rw.Header().Set("Content-Security-Policy", "frame-ancestors 'none'")
		rw.Header().Set("Cross-Origin-Resource-Policy", "same-origin")
		mux.ServeHTTP(rw, r)
	})
}

func answer(rw http.ResponseWriter, v any) {
	rw.Header().Set("Content-Type", "application/json")
	json.NewEncoder(rw).Encode(v)
}

func done(rw http.ResponseWriter, err error) {
	if err != nil {
		answer(rw, obj{"ok": false, "error": err.Error()})
		return
	}
	answer(rw, obj{"ok": true})
}
