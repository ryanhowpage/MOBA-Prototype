package main

import (
	"context"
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
const Version = "1.0.11"

// vtest is the Voyager Test channel: DEV plus unreleased Voyagers, for
// playing them against bots before they ship. The DEV tester code unlocks it.
var channelIDs = []string{"main", "beta", "vtest"}

// private reports whether a channel needs the tester code.
func private(id string) bool { return id == "beta" || id == "vtest" }

// View is everything the window shows; the UI renders it as-is.
type View struct {
	Player         Player         `json:"player"`
	Matches        []Match        `json:"matches"`
	Waiting        bool           `json:"waiting"`
	AccountMessage string         `json:"accountMessage"`
	Channel        string         `json:"channel"`
	Label          string         `json:"label"`
	Installed      string         `json:"installed"`
	Latest         string         `json:"latest"`
	Notes          []updater.Note `json:"notes"`
	Button         string         `json:"button"`
	CanPress       bool           `json:"canPress"`
	Busy           bool           `json:"busy"`
	Status         string         `json:"status"`
	Bad            bool           `json:"bad"`
	Percent        float64        `json:"percent"`
	Version        string         `json:"version"`
	// BetaUnlocked is true once a tester code is saved; until then the
	// dropdown offers only Main.
	BetaUnlocked bool `json:"betaUnlocked"`
}

// App holds the launcher's state between the UI and the updater.
type App struct {
	channelMu   sync.Mutex // serializes channel operations with changes to account grants
	manualCode  string
	accounts    *accountClient
	flowMu      sync.Mutex
	cancelLogin context.CancelFunc
	mu          sync.Mutex
	dir         string
	channels    map[string]*updater.Channel
	view        View
	checkErr    map[string]error
	betaCode    string
	push        func(View) // sends the view to the window
}

type prefs struct {
	Channel  string `json:"channel"`
	BetaCode string `json:"beta_code,omitempty"`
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

// NewApp sets up every channel next to the launcher exe.
func NewApp(dir string) *App {
	a := &App{dir: dir, channels: map[string]*updater.Channel{}, checkErr: map[string]error{}}
	a.accounts = newAccountClient(dir)
	a.view.Player = a.accounts.Player
	url := baseURL(dir)
	for _, id := range channelIDs {
		a.channels[id] = &updater.Channel{ID: id, BaseURL: url, InstallDir: filepath.Join(dir, "games", id)}
	}
	p := a.loadPrefs()
	if updater.ValidCode(p.BetaCode) {
		a.manualCode = p.BetaCode
		a.setBetaCode(p.BetaCode)
	} else if a.accounts.Player.Dev && a.accounts.Player.ID != "" && updater.ValidCode(a.accounts.DevCode) {
		a.setBetaCode(a.accounts.DevCode)
	}
	a.view.Channel = "main"
	if private(p.Channel) && a.betaCode != "" {
		a.view.Channel = p.Channel
	}
	a.view.Version = Version
	return a
}

func (a *App) setBetaCode(code string) {
	a.betaCode = code
	a.channels["beta"].Path = updater.BetaPath(code)
	a.channels["vtest"].Path = updater.VoyagerTestPath(code)
	a.view.BetaUnlocked = code != ""
}

func (a *App) prefPath() string { return filepath.Join(a.dir, "games", "launcher-prefs.json") }

func (a *App) loadPrefs() prefs {
	var p prefs
	if b, err := os.ReadFile(a.prefPath()); err == nil {
		_ = json.Unmarshal(b, &p)
	}
	return p
}

func (a *App) savePrefs(channel string) {
	os.MkdirAll(filepath.Dir(a.prefPath()), 0o755)
	a.mu.Lock()
	b, _ := json.Marshal(prefs{Channel: channel, BetaCode: a.manualCode})
	a.mu.Unlock()
	os.WriteFile(a.prefPath(), b, 0o644)
}

// claim marks the launcher busy in one locked step, only if nothing else is
// running and ok (when given) agrees with the current view, then runs set on
// the view. Two actions started at once can't both go ahead.
func (a *App) claim(ok func(v View) bool, set func(v *View)) bool {
	a.mu.Lock()
	if a.view.Busy || (ok != nil && !ok(a.view)) {
		a.mu.Unlock()
		return false
	}
	a.view.Busy = true
	set(&a.view)
	v := a.view
	a.mu.Unlock()
	if a.push != nil {
		a.push(v)
	}
	return true
}

// EnterCode unlocks DEV with a tester code: it must match a published DEV
// build on the server. The launcher stays busy while the server is asked, so
// Play, Update, Verify and the channel picker wait for it.
func (a *App) EnterCode(code string) {
	if !a.channelMu.TryLock() {
		return
	}
	defer a.channelMu.Unlock()
	if a.View().Player.ID != "" {
		return
	}
	code = strings.ToLower(strings.TrimSpace(code))
	if !updater.ValidCode(code) {
		if a.View().Busy {
			return
		}
		a.update(func(v *View) { v.Status, v.Bad = "That tester code isn't recognized.", true })
		return
	}
	canPress := false
	if !a.claim(nil, func(v *View) {
		canPress = v.CanPress
		v.Status, v.Bad, v.CanPress = "Checking the tester code...", false, false
	}) {
		return
	}
	probe := &updater.Channel{ID: "beta", Path: updater.BetaPath(code), BaseURL: a.channels["beta"].BaseURL}
	var m updater.Manifest
	err := probe.FetchJSON("channels/"+probe.ServerPath()+"/manifest.json", &m)
	if err == nil && m.Channel != probe.ID {
		err = fmt.Errorf("expected DEV manifest, got %q", m.Channel)
	}
	if err != nil {
		msg := "That tester code isn't recognized."
		if !errors.Is(err, updater.ErrNotPublished) {
			msg = sentence(err.Error())
		}
		// The picked channel didn't change: give its button back.
		a.update(func(v *View) { v.Busy, v.CanPress, v.Status, v.Bad = false, canPress, msg, true })
		return
	}
	a.mu.Lock()
	a.manualCode = code
	a.setBetaCode(code)
	a.mu.Unlock()
	a.savePrefs("beta")
	// Stay busy until Refresh has the DEV manifest, so Play can't start a
	// launch with no manifest in between. Refresh clears Busy.
	a.update(func(v *View) { v.Channel = "beta" })
	a.Refresh()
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
	a.channelMu.Lock()
	defer a.channelMu.Unlock()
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
	a.accounts.mu.Lock()
	var msg string
	if a.accounts.Refresh != "" {
		if err := a.accounts.refresh(context.Background()); err != nil {
			msg = err.Error()
		}
	}
	a.accounts.mu.Unlock()
	a.syncAccountView(msg)
	a.Refresh()
	go a.watchGame()
	return false
}

// Pick switches the dropdown's channel.
func (a *App) Pick(id string) {
	if !a.channelMu.TryLock() {
		return
	}
	defer a.channelMu.Unlock()
	a.mu.Lock()
	unlocked := a.betaCode != ""
	a.mu.Unlock()
	if _, ok := a.channels[id]; !ok || (private(id) && !unlocked) {
		return
	}
	// Claimed in one locked step so a code check or Play started at the
	// same moment can't race it. Refresh clears Busy.
	if !a.claim(nil, func(v *View) { v.Channel, v.CanPress = id, false }) {
		return
	}
	a.savePrefs(id)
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
				v.Status = fmt.Sprintf("The %s has not been published yet.", updater.BuildName(id))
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

func (a *App) showRetry(err error) {
	a.update(func(v *View) {
		v.Busy, v.CanPress, v.Bad = false, true, true
		v.Button = "Try Again"
		v.Status = sentence(err.Error())
	})
}

// Press runs the main button. When files need downloading it only installs
// them and turns the button into Play; the game starts only on a press of
// Play, never straight after an update.
func (a *App) Press() {
	if !a.channelMu.TryLock() {
		return
	}
	defer a.channelMu.Unlock()
	v0 := a.View()
	if v0.Busy || !v0.CanPress {
		return
	}
	id := v0.Channel
	c := a.channels[id]
	if !a.claim(func(v View) bool { return v.CanPress && v.Channel == id }, func(v *View) {
		v.CanPress, v.Bad = false, false
	}) {
		return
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
			a.showRetry(err)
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
	env, msg := a.accounts.play()
	if a.syncAccountView(msg) {
		a.Refresh()
		return
	}
	if err := c.Launch(env...); err != nil {
		a.showRetry(err)
		return
	}
	a.update(func(v *View) {
		v.Busy = false
		v.Button, v.CanPress = "Running", false
		v.Status = updater.Label(id) + " is running. Updates wait until it closes."
	})
}

// Verify re-checks every installed file of the picked version against the
// server and re-downloads any that are missing or damaged. It never starts
// the game.
func (a *App) Verify() {
	if !a.channelMu.TryLock() {
		return
	}
	defer a.channelMu.Unlock()
	v0 := a.View()
	if v0.Busy {
		return
	}
	id := v0.Channel
	c := a.channels[id]
	label := updater.Label(id)
	if c.State().Version == "" {
		a.update(func(v *View) {
			v.Status, v.Bad = "The "+label+" game isn't installed yet, so there's nothing to verify.", false
		})
		return
	}
	if c.Running() {
		a.update(func(v *View) { v.Status, v.Bad = "Close the "+label+" game first.", true })
		return
	}
	if !a.claim(func(v View) bool { return v.Channel == id }, func(v *View) {
		v.CanPress, v.Bad, v.Percent = false, false, 0
		v.Button = "Verifying"
	}) {
		return
	}
	err := c.Verify(func(done, total int64, text string) {
		a.update(func(v *View) {
			if total > 0 {
				v.Percent = 100 * float64(done) / float64(total)
			}
			v.Status = text + "..."
		})
	})
	if err != nil {
		a.update(func(v *View) {
			v.Busy, v.CanPress, v.Bad = false, c.State().Version != "", true
			v.Button = "Play Installed"
			v.Status = sentence(err.Error())
		})
		return
	}
	damaged := len(c.Needed)
	if damaged > 0 {
		a.update(func(v *View) { v.Button = "Repairing" })
		err = c.Update(func(done, total int64, text string) {
			a.update(func(v *View) {
				if total > 0 {
					v.Percent = 100 * float64(done) / float64(total)
					v.Status = fmt.Sprintf("Repairing %d file(s)... %s of %s", damaged, updater.SizeText(done), updater.SizeText(total))
				}
			})
		})
		if err != nil {
			a.showRetry(err)
			return
		}
	} else if c.UpdateNeeded() {
		// Files are fine but the record is behind the server: install the record.
		_ = c.Update(nil)
	}
	a.update(func(v *View) {
		v.Busy, v.CanPress, v.Bad, v.Percent = false, true, false, 100
		v.Installed = c.State().Version
		v.Button = "Play"
		if damaged > 0 {
			v.Status = fmt.Sprintf("Repaired %d file(s). Everything checks out now.", damaged)
		} else {
			v.Status = "All game files are verified and intact."
		}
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
		if !a.channelMu.TryLock() {
			continue
		}
		v := a.View()
		if v.Button == "Running" && !v.Busy && !a.channels[v.Channel].Running() {
			a.Refresh()
		}
		a.channelMu.Unlock()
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
