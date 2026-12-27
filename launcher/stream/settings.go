package stream

import (
	"encoding/json"
	"net/url"
	"os"
	"path/filepath"
	"regexp"
	"strings"
)

type step struct {
	Text string `json:"text"`
	Done bool   `json:"done"`
}

// settings is everything the app remembers, in one file on this computer.
type settings struct {
	Streamer  string `json:"streamer"`
	Task      string `json:"task"`
	DemoLabel string `json:"demo_label"`
	Steps     []step `json:"steps"`

	StartTitle   string `json:"start_title"`
	StartText    string `json:"start_text"`
	StartMinutes int    `json:"start_minutes"`
	BreakText    string `json:"break_text"`
	EndText      string `json:"end_text"`

	// OBS's own names for the windows, "Title:Class:program.exe".
	Claude string `json:"claude"`
	Demo   string `json:"demo"`
	Tools  string `json:"tools"` // Relay Design Tools
	Game   string `json:"game"`

	Camera   string `json:"camera"`
	CameraOn bool   `json:"camera_on"`
	// OBS's name for the mic, "default" for the one Windows uses.
	MicDevice string `json:"mic_device"`
	// The game's music on the Starting Soon, Break and Ending scenes.
	Music       bool `json:"music"`
	MusicVolume int  `json:"music_volume"`
	musicFile   string
	// SoundReady is false until the mic and PC sound were set up to the end.
	SoundReady bool `json:"sound_ready"`

	// The channel name is enough for chat. The two links can hold a private
	// widget token, so the page only ever hears whether they are set.
	Channel   string `json:"channel"`
	ChatURL   string `json:"chat_url"`
	AlertsURL string `json:"alerts_url"`

	// Viewer cards. The secret is locked to this Windows account (protect)
	// and, like the links, never goes back to the page.
	Cards        bool   `json:"cards"`
	CardsClient  string `json:"cards_client"`
	CardsSecret  string `json:"cards_secret"`
	CardsChannel string `json:"cards_channel"`

	FollowMatch bool `json:"follow_match"`
	AutoClips   bool `json:"auto_clips"`
	Layout      int  `json:"layout"`
	// Edit Scenes: the scenes made there, and what was changed in each scene by
	// source. Copies of the settings share these, so never write into them.
	Scenes []ownScene                 `json:"own_scenes"`
	Parts  map[string]map[string]spot `json:"parts"`

	// Mode is modePlay or modeCast. Play is Ryan's own: it only opens on a PC
	// that used Relay Stream before, or where the app was started with -play.
	Mode        string `json:"mode"`
	PlayAllowed bool   `json:"play_allowed"`
	// Uses is the program that streams, usesOBS or usesRelay. The Relay engine
	// needs the stream key, locked to this Windows account like the secret.
	Uses       string `json:"uses"`
	UsesPicked bool   `json:"uses_picked"` // in Setup. Without it, the engine is used where there is one
	StreamKey  string `json:"stream_key"`
	// Linked is true once the broadcast scenes were seen in OBS: from then on
	// the game links to OBS by itself.
	Linked bool `json:"linked"`
	// The mic and webcam the broadcast scenes got last.
	CastMic    string `json:"cast_mic"`
	CastCamera string `json:"cast_camera"`
	// Caster2 is the second caster's name; the first one's is Streamer.
	Caster2 string `json:"caster2"`
	// LastWebcams is what each caster's camera goes back to when it's turned on.
	LastWebcams [2]string `json:"last_webcams"`
	// BeforeHidden is the scene that Show Screen goes back to.
	BeforeHidden string `json:"before_hidden"`
}

func defaults() settings {
	return settings{
		Task: "What I'm building today", DemoLabel: "Demo", Steps: []step{},
		StartTitle: "Starting soon", StartText: "Building and playing The Relay", StartMinutes: 5,
		BreakText: "Taking a short break", EndText: "Play The Relay at relaymoba.com",
		FollowMatch: true, AutoClips: true, Cards: true, MicDevice: "default", Music: true, MusicVolume: 50,
	}
}

// neverShow is the choice to keep a window off the stream, so the app doesn't
// find it again by itself.
const neverShow = "-"

// windowFor is the window a source shows, or "" for none.
func (s settings) windowFor(source string) string {
	w := s.Game
	switch source {
	case srcClaude:
		w = s.Claude
	case srcDemo:
		w = s.Demo
	case srcTools:
		w = s.Tools
	}
	if w == neverShow {
		return ""
	}
	return w
}

var channelName = regexp.MustCompile(`^[A-Za-z0-9_]{3,25}$`)

func (s settings) widgetURL(source string) string {
	if source == srcAlerts {
		return s.AlertsURL
	}
	if s.ChatURL != "" {
		return s.ChatURL
	}
	if channelName.MatchString(s.Channel) {
		return "https://www.twitch.tv/popout/" + strings.ToLower(s.Channel) + "/chat?darkpopout"
	}
	return ""
}

// widgetLink accepts an https link, or "" to clear it.
func widgetLink(s string) (string, bool) {
	s = strings.TrimSpace(s)
	if s == "" {
		return "", true
	}
	u, err := url.Parse(s)
	return s, err == nil && u.Scheme == "https" && u.Host != ""
}

func loadSettings(file string) settings {
	s := defaults()
	if raw, err := os.ReadFile(file); err == nil {
		if json.Unmarshal(raw, &s) != nil {
			os.Rename(file, file+".broken")
			s = defaults()
		}
	}
	if s.Steps == nil {
		s.Steps = []step{}
	}
	if s.MicDevice == "" {
		s.MicDevice = "default"
	}
	if s.Uses != usesRelay {
		s.Uses = usesOBS
	}
	if !s.PlayAllowed {
		s.Mode = modeCast
	} else if s.Mode != modeCast {
		s.Mode = modePlay
	}
	return s
}

// importSettings takes over what the Relay Stream app remembered, the first
// time. Its own file stays as it is.
func importSettings(file, old string) error {
	_, err := os.Stat(file)
	fresh := os.IsNotExist(err)
	s := loadSettings(file)
	if raw, err := os.ReadFile(old); err == nil && !s.PlayAllowed {
		moved := s
		if json.Unmarshal(raw, &moved) == nil { // a damaged one leaves the defaults
			s = moved
		}
		s.PlayAllowed = true
		if fresh {
			s.Mode = modePlay
		}
	} else if !fresh {
		return nil
	}
	return saveSettings(file, s)
}

func saveSettings(file string, s settings) error {
	raw, err := json.MarshalIndent(s, "", "  ")
	if err != nil {
		return err
	}
	if err = os.MkdirAll(filepath.Dir(file), 0o700); err != nil {
		return err
	}
	if err = os.WriteFile(file+".new", raw, 0o600); err != nil {
		return err
	}
	return os.Rename(file+".new", file)
}

// windowParts splits OBS's "Title:Class:program.exe".
func windowParts(value string) (title, class, exe string) {
	p := strings.Split(value, ":")
	for i := range p {
		p[i] = strings.ReplaceAll(strings.ReplaceAll(p[i], "#3A", ":"), "#22", "#")
	}
	if len(p) != 3 {
		return value, "", ""
	}
	return p[0], p[1], p[2]
}

func isBrowser(value string) bool {
	_, _, exe := windowParts(value)
	switch strings.ToLower(exe) {
	case "chrome.exe", "msedge.exe", "firefox.exe", "brave.exe", "opera.exe", "vivaldi.exe":
		return true
	}
	return false
}

// findClaude picks the Claude desktop app, or a browser tab with Claude open.
func findClaude(windows []choice) string {
	tab := ""
	for _, w := range windows {
		title, _, exe := windowParts(w.Value)
		if strings.EqualFold(exe, "claude.exe") {
			return w.Value
		}
		if tab == "" && isBrowser(w.Value) && (strings.HasPrefix(title, "Claude") || strings.Contains(title, " - Claude")) {
			tab = w.Value
		}
	}
	return tab
}

// findTools picks Relay Design Tools. A second download is called
// "RelayDesignTools (1).exe".
func findTools(windows []choice) string {
	for _, w := range windows {
		if _, _, exe := windowParts(w.Value); strings.HasPrefix(strings.ToLower(exe), "relaydesigntools") {
			return w.Value
		}
	}
	return ""
}

// findGame picks the game client. The launcher and the website carry the
// same name, so the window has to be one Godot made. It gets this title once
// its menu is up; until then the Spectator looks the same.
func findGame(windows []choice) string {
	for _, w := range windows {
		title, class, exe := windowParts(w.Value)
		exe = strings.ToLower(exe)
		if isSpectator(w.Value) {
			continue
		}
		if class == "Engine" && !strings.Contains(exe, "godot") && strings.HasPrefix(title, "The Relay") {
			return w.Value
		}
	}
	return ""
}

// byTitle says whether only the title tells a window from others of the same
// program: browsers, and the game beside the Spectator.
func byTitle(value string) bool {
	title, class, _ := windowParts(value)
	return isBrowser(value) || (class == "Engine" && strings.HasPrefix(title, "The Relay"))
}

// isSpectator says whether a window belongs to the game opened for casting,
// which is the same program (core/spectator_app.gd, ui/control_window.gd).
func isSpectator(value string) bool {
	title, class, _ := windowParts(value)
	return class == "Engine" && (strings.HasPrefix(title, "The Relay Spectator") || strings.HasPrefix(title, "Control Window"))
}
