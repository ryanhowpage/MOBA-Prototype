package main

import (
	"embed"
	"encoding/json"
	"errors"
	"fmt"
	"io/fs"
	"net/http"
	"strings"
	"time"
)

//go:embed overlay ui.html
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
	shown.ChatURL, shown.AlertsURL, shown.CardsSecret = "", "", ""
	return obj{
		"obs": e.obsState, "note": e.obsNote, "obs_version": e.version,
		"live": e.live, "live_time": e.liveTime, "live_trouble": e.liveTrouble,
		"recording": e.recording, "record_time": e.recordTime,
		"scene": e.scene, "scenes": sceneOrder, "hidden": e.scene == sceneHidden, "hotkey": e.hotkey,
		"mic": e.micOn, "has_mic": e.mic != "", "mic_heard": time.Since(e.heard) < 2*time.Second, "mics": e.mics, "game_sound": e.gameOn, "pc_sound": e.pcOn,
		"windows": e.windows, "cameras": e.cameras,
		"game": game, "clips": clips, "clips_note": e.clipsNote, "clips_on": e.buffer,
		"settings": shown, "chat_link": s.ChatURL != "", "alerts_link": s.AlertsURL != "",
		"cards_secret": s.CardsSecret != "", "cards_note": e.cardsNote, "cards_live": e.cardsLive, "cards_good": e.cardsGood,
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
		"streamer": s.Streamer, "link": "relaymoba.com", "camera": s.Camera != "" && s.CameraOn,
		"chat":     s.widgetURL(srcChat) != "",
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
}

func (e *engine) do(o order) error {
	switch o.Action {
	case "scene":
		return e.show(o.Value)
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
	case "timer":
		return e.restartTimer()
	case "start_obs":
		if obsRunning() {
			return errors.New("OBS is already open")
		}
		return startOBS()
	case "get_obs":
		return openTarget("https://obsproject.com/download")
	case "set_up", "reset":
		e.mu.Lock()
		c := e.obs
		e.mu.Unlock()
		if c == nil {
			return errNotReady
		}
		return e.setUp(c, o.Action == "reset")
	case "shape":
		// The large window of the scene on show, or else Claude beside a demo.
		p := layout[sceneBoth][1]
		if now := e.state()["scene"]; now == sceneClaude || now == sceneTools {
			p = layout[now.(string)][1]
		}
		return shapeWindow(e.settings().windowFor(p.source), int(p.w), int(p.h))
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
	mux.HandleFunc("GET /settings.js", func(rw http.ResponseWriter, r *http.Request) {
		raw, _ := json.Marshal(e.overlaySettings())
		rw.Header().Set("Content-Type", "text/javascript; charset=utf-8")
		fmt.Fprintf(rw, "window.RELAY_SETTINGS = %s;\n", raw)
	})
	mux.HandleFunc("GET /api/state", func(rw http.ResponseWriter, r *http.Request) { answer(rw, e.state()) })
	mux.HandleFunc("GET /api/preview.jpg", func(rw http.ResponseWriter, r *http.Request) {
		raw, err := e.preview()
		if err != nil {
			http.Error(rw, err.Error(), http.StatusServiceUnavailable)
			return
		}
		rw.Header().Set("Content-Type", "image/jpeg")
		rw.Write(raw)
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
		err := e.change(func(s *settings) error {
			keep, ready, secret := s.Layout, s.SoundReady, s.CardsSecret
			// Only the fields in the request change.
			if err := json.NewDecoder(http.MaxBytesReader(rw, r.Body, 1<<16)).Decode(s); err != nil {
				return err
			}
			s.Layout, s.SoundReady = keep, ready
			s.Channel = strings.TrimPrefix(strings.TrimSpace(s.Channel), "@")
			if s.Channel != "" && !channelName.MatchString(s.Channel) {
				return errors.New("That is not a Twitch channel name")
			}
			var ok1, ok2 bool
			s.ChatURL, ok1 = widgetLink(s.ChatURL)
			s.AlertsURL, ok2 = widgetLink(s.AlertsURL)
			if !ok1 || !ok2 {
				return errors.New("A widget link starts with https://")
			}
			s.CardsClient, s.CardsChannel = strings.TrimSpace(s.CardsClient), strings.TrimSpace(s.CardsChannel)
			if s.CardsClient != "" && !clientID.MatchString(s.CardsClient) {
				return errors.New("That is not a Twitch client ID")
			}
			if s.CardsChannel != "" && !channelID.MatchString(s.CardsChannel) {
				return errors.New("The channel number has only digits")
			}
			if s.CardsSecret = strings.TrimSpace(s.CardsSecret); s.CardsSecret != "" && s.CardsSecret != secret {
				if _, err := (cardKeys{secret: s.CardsSecret}).token(time.Now()); err != nil {
					return err
				}
				locked, err := protect(s.CardsSecret)
				if err != nil {
					return err
				}
				s.CardsSecret = locked
			}
			s.MusicVolume = min(max(s.MusicVolume, 0), 100)
			s.StartMinutes = min(max(s.StartMinutes, 0), 120)
			return nil
		})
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
