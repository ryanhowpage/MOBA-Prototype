package main

import (
	_ "embed"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"

	"relaylauncher/updater"
)

// config.json is baked into the exe: the update server's public address.
// The Builds thread sets it once the storage bucket exists. A launcher.cfg
// next to the exe (one line: base_url=https://...) or the RELAY_LAUNCHER_URL
// environment variable overrides it, for testing.
//
//go:embed config.json
var bakedConfig []byte

// Version is the launcher's own version, shown in the corner.
const Version = "1.0.2"

var channelIDs = []string{"main", "beta"}

// View is everything the window shows; the UI renders it as-is.
type View struct {
	Channel   string         `json:"channel"`
	Label     string         `json:"label"`
	Installed string         `json:"installed"`
	Latest    string         `json:"latest"`
	Notes     []updater.Note `json:"notes"`
	Button    string         `json:"button"`
	CanPress  bool           `json:"canPress"`
	Busy      bool           `json:"busy"`
	Status    string         `json:"status"`
	Bad       bool           `json:"bad"`
	Percent   float64        `json:"percent"`
	Version   string         `json:"version"`
}

// App holds the launcher's state between the UI and the updater.
type App struct {
	mu       sync.Mutex
	dir      string
	channels map[string]*updater.Channel
	view     View
	checkErr map[string]error
	push     func(View) // sends the view to the window
}

func baseURL(dir string) string {
	var cfg struct {
		BaseURL string `json:"base_url"`
	}
	_ = json.Unmarshal(bakedConfig, &cfg)
	url := cfg.BaseURL
	if b, err := os.ReadFile(filepath.Join(dir, "launcher.cfg")); err == nil {
		for _, line := range strings.Split(string(b), "\n") {
			if k, v, ok := strings.Cut(strings.TrimSpace(line), "="); ok && strings.TrimSpace(k) == "base_url" {
				url = strings.Trim(strings.TrimSpace(v), `"`)
			}
		}
	}
	if env := os.Getenv("RELAY_LAUNCHER_URL"); env != "" {
		url = env
	}
	url = strings.TrimSpace(url)
	if url != "" && !strings.HasSuffix(url, "/") {
		url += "/"
	}
	return url
}

// NewApp sets up both channels next to the launcher exe.
func NewApp(dir string) *App {
	a := &App{dir: dir, channels: map[string]*updater.Channel{}, checkErr: map[string]error{}}
	url := baseURL(dir)
	for _, id := range channelIDs {
		a.channels[id] = &updater.Channel{ID: id, BaseURL: url, InstallDir: filepath.Join(dir, "games", id)}
	}
	a.view.Channel = a.loadPref()
	a.view.Version = Version
	return a
}

func (a *App) prefPath() string { return filepath.Join(a.dir, "games", "launcher-prefs.json") }

func (a *App) loadPref() string {
	var p struct{ Channel string }
	if b, err := os.ReadFile(a.prefPath()); err == nil {
		_ = json.Unmarshal(b, &p)
	}
	if p.Channel == "main" {
		return "main"
	}
	return "beta"
}

func (a *App) savePref(id string) {
	os.MkdirAll(filepath.Dir(a.prefPath()), 0o755)
	b, _ := json.Marshal(map[string]string{"channel": id})
	os.WriteFile(a.prefPath(), b, 0o644)
}

func (a *App) update(f func(v *View)) {
	a.mu.Lock()
	f(&a.view)
	v := a.view
	a.mu.Unlock()
	if a.push != nil {
		a.push(v)
	}
}

// View returns a copy of the current view.
func (a *App) View() View {
	a.mu.Lock()
	defer a.mu.Unlock()
	return a.view
}

// Start runs the self-update check, then checks the picked channel.
func (a *App) Start(selfUpdate bool) (restarting bool) {
	if selfUpdate && a.channels["main"].BaseURL != "" {
		updater.CleanOldLauncher()
		a.update(func(v *View) { v.Busy = true; v.Status = "Checking for a newer launcher..." })
		ok, err := updater.SelfUpdate(a.channels["main"].BaseURL, nil)
		if ok {
			return true
		}
		if err != nil {
			a.update(func(v *View) { v.Status = "Could not update the launcher. Carrying on with this one." })
		}
	}
	a.Refresh()
	go a.watchGame()
	return false
}

// Pick switches the dropdown's channel.
func (a *App) Pick(id string) {
	if id != "main" && id != "beta" {
		return
	}
	if a.View().Busy {
		return
	}
	a.savePref(id)
	a.update(func(v *View) { v.Channel = id })
	a.Refresh()
}

// Refresh checks the server for the picked channel and sets the button.
func (a *App) Refresh() {
	id := a.View().Channel
	c := a.channels[id]
	label := updater.Label(id)
	have := c.State().Version
	a.update(func(v *View) {
		v.Label = label
		v.Installed = orText(have, "nothing yet")
		v.Latest = "checking..."
		v.Notes = nil
		v.Button = "Checking"
		v.CanPress = false
		v.Busy = true
		v.Status = ""
		v.Bad = false
		v.Percent = 0
	})
	err := c.Check(nil)
	a.mu.Lock()
	a.checkErr[id] = err
	a.mu.Unlock()
	a.update(func(v *View) {
		if v.Channel != id {
			return
		}
		v.Busy = false
		switch {
		case err == nil:
			v.Latest = c.Manifest.Version
			v.Notes = c.Manifest.Notes
			switch {
			case c.Running():
				v.Button, v.CanPress = "Running", false
				v.Status = label + " is running. Updates wait until it closes."
				return
			case !c.UpdateNeeded():
				v.Button, v.Status = "Play", "Up to date."
			case have == "":
				v.Button, v.Status = "Install", updater.SizeText(c.NeededBytes)+" to download."
			default:
				v.Button = "Update"
				v.Status = updater.SizeText(c.NeededBytes) + " to download."
				if c.NeededBytes == 0 {
					v.Status = "Ready to install."
				}
			}
			v.CanPress = true
		default:
			if errors.Is(err, updater.ErrNotPublished) {
				v.Latest = "not published yet"
				v.Status = fmt.Sprintf("The %s build has not been published yet.", label)
			} else {
				v.Latest = "unknown"
				v.Status = sentence(err.Error())
			}
			// Offline or nothing published: still let them play what's installed.
			v.Bad = true
			v.Button = "Install"
			if have != "" {
				v.Button = "Play Installed"
			}
			v.CanPress = have != "" && !c.Running()
		}
	})
}

// Press runs the main button. When files need downloading it only installs
// them and turns the button into Play; the game starts only on a press of
// Play, never straight after an update.
func (a *App) Press() {
	v0 := a.View()
	if v0.Busy || !v0.CanPress {
		return
	}
	id := v0.Channel
	c := a.channels[id]
	a.update(func(v *View) { v.Busy, v.CanPress, v.Bad = true, false, false })
	fail := func(err error) {
		a.update(func(v *View) {
			v.Busy, v.CanPress, v.Bad = false, true, true
			v.Button = "Try Again"
			v.Status = sentence(err.Error())
		})
	}
	if c.UpdateNeeded() {
		a.update(func(v *View) { v.Button = "Updating" })
		err := c.Update(func(done, total int64, text string) {
			a.update(func(v *View) {
				if total > 0 {
					v.Percent = 100 * float64(done) / float64(total)
					v.Status = fmt.Sprintf("%s... %s of %s", text, updater.SizeText(done), updater.SizeText(total))
				} else {
					v.Status = text + "..."
				}
			})
		})
		if err != nil {
			fail(err)
			return
		}
		a.update(func(v *View) {
			v.Busy, v.CanPress = false, true
			v.Percent = 100
			v.Installed = c.State().Version
			v.Button = "Play"
			v.Status = updater.Label(id) + " is up to date. Press Play to start."
		})
		return
	}
	a.update(func(v *View) { v.Status = "Starting the " + updater.Label(id) + " game..." })
	if err := c.Launch(); err != nil {
		fail(err)
		return
	}
	a.update(func(v *View) {
		v.Busy = false
		v.Button, v.CanPress = "Running", false
		v.Status = updater.Label(id) + " is running. Updates wait until it closes."
	})
}

// OpenFolder is the path of the picked channel's install folder.
func (a *App) InstallDir() string {
	d := a.channels[a.View().Channel].InstallDir
	os.MkdirAll(d, 0o755)
	return d
}

// watchGame re-checks once the game we launched closes.
func (a *App) watchGame() {
	for range time.Tick(time.Second) {
		v := a.View()
		if v.Button == "Running" && !v.Busy && !a.channels[v.Channel].Running() {
			a.Refresh()
		}
	}
}

func orText(s, alt string) string {
	if s == "" {
		return alt
	}
	return s
}

func sentence(s string) string {
	if s == "" {
		return s
	}
	s = strings.ToUpper(s[:1]) + s[1:]
	if !strings.HasSuffix(s, ".") {
		s += "."
	}
	return s
}
