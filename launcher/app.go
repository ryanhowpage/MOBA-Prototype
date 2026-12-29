package main

import (
	"context"
	_ "embed"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"reflect"
	"slices"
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
const Version = "1.1.2"

// private reports whether a channel needs the tester code. vtest is the
// Voyager Test channel: DEV plus unreleased Voyagers, for playing them against
// bots before they ship. The DEV tester code unlocks it.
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
	News           *updater.News  `json:"news"`
	// ArtBase is where News pictures are downloaded from, or "" when the
	// update server isn't a web address (a test folder): then the window
	// shows its built-in art.
	ArtBase string `json:"artBase"`
	// Versions is one row per version the player can pick.
	Versions []VersionRow `json:"versions"`
	Button   string       `json:"button"`
	CanPress bool         `json:"canPress"`
	Busy     bool         `json:"busy"`
	Status   string       `json:"status"`
	Bad      bool         `json:"bad"`
	Percent  float64      `json:"percent"`
	Version  string       `json:"version"`
	// BetaUnlocked is true once a tester code is saved; until then the
	// dropdown offers only Main.
	BetaUnlocked bool `json:"betaUnlocked"`
	ReplaceCode  bool `json:"replaceCode"`
	// Crash asks about a crash report; nil when there is nothing to ask.
	Crash *CrashView `json:"crash"`
}

// VersionRow is one entry of the version list: State is what pressing the
// button there would do, "" while it isn't known yet.
type VersionRow struct {
	ID    string `json:"id"`
	State string `json:"state"`
}

// App holds the launcher's state between the UI and the updater.
type App struct {
	// The revision also catches a completed action (Busy went true and
	// false again) or a switch away and back while a probe was in flight.
	revision        uint64 // guarded by mu
	signingOut      int    // guarded by mu
	manifestTimeout time.Duration
	quietInterval   time.Duration
	channelMu       sync.Mutex // serializes channel operations with changes to account grants
	// repair marks versions where Verify found damage it couldn't fix yet.
	// Only a full re-hash finds it again. Guarded by channelMu.
	repair      map[string]bool
	manualCode  string
	accounts    *accountClient
	flowMu      sync.Mutex
	cancelLogin context.CancelFunc
	mu          sync.Mutex
	dir         string
	channelIDs  []string
	channels    map[string]*updater.Channel
	view        View
	rows        map[string]string // version list states by channel, guarded by mu
	othersBusy  bool              // checkOthers is running, guarded by mu
	othersAgain bool              // and should run once more when it's done
	betaCode    string
	push        func(View) // sends the view to the window
	// launchArgs are added to gameArgs when the game starts, if set.
	launchArgs func() []string
	runMu      sync.Mutex  // guards the last-run record on disk
	crash      crashReport // what Send Report would send, guarded by mu
	crashQueue []pendingCrash
	// noCrashReports is Don't Ask Again, guarded by mu.
	noCrashReports bool
}

type prefs struct {
	Channel  string `json:"channel"`
	BetaCode string `json:"beta_code,omitempty"`
	// NoCrashReports is set by Don't Ask Again on the crash question.
	NoCrashReports bool `json:"no_crash_reports,omitempty"`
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
	a := &App{
		channelIDs: appChannels(), dir: dir, manifestTimeout: 8 * time.Second, quietInterval: 5 * time.Minute,
		repair: map[string]bool{}, channels: map[string]*updater.Channel{}, rows: map[string]string{},
	}
	a.accounts = newAccountClient(dir)
	a.view.Player = a.accounts.Player
	url := baseURL(dir)
	if strings.HasPrefix(url, "http") {
		a.view.ArtBase = url
	}
	for _, id := range a.channelIDs {
		a.channels[id] = &updater.Channel{ID: id, BaseURL: url, InstallDir: filepath.Join(dir, "games", id), ExtraArgs: gameArgs(),
			Started: a.gameStarted, Exited: a.gameClosed}
	}
	p := a.loadPrefs()
	a.noCrashReports = p.NoCrashReports
	if updater.ValidCode(p.BetaCode) {
		a.manualCode = p.BetaCode
		a.setBetaCode(p.BetaCode)
	} else if a.accounts.Player.Dev && a.accounts.Player.ID != "" && updater.ValidCode(a.accounts.DevCode) {
		a.setBetaCode(a.accounts.DevCode)
	}
	a.view.Channel = "main"
	if a.channels[p.Channel] != nil && private(p.Channel) && a.betaCode != "" {
		a.view.Channel = p.Channel
	}
	a.view.Version = appVersion()
	return a
}

func (a *App) setBetaCode(code string) {
	if code != a.betaCode {
		a.view.ReplaceCode = false
		a.revision++
		for id := range a.rows {
			if private(id) && id != a.view.Channel {
				delete(a.rows, id)
			}
		}
	}
	a.betaCode = code
	if c := a.channels["beta"]; c != nil {
		c.Path = updater.BetaPath(code)
	}
	if c := a.channels["vtest"]; c != nil {
		c.Path = updater.VoyagerTestPath(code)
	}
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
	b, _ := json.Marshal(prefs{Channel: channel, BetaCode: a.manualCode, NoCrashReports: a.noCrashReports})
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
	a.revision++
	a.view.Busy = true
	set(&a.view)
	v := a.snapshot()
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
	if !a.tryChannel() {
		return
	}
	defer a.channelMu.Unlock()
	if v := a.View(); v.Player.ID != "" && !v.ReplaceCode {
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
	probe := &updater.Channel{ID: "beta", Path: updater.BetaPath(code), Client: updater.TimedClient(a.manifestTimeout), BaseURL: a.channels["beta"].BaseURL}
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
	v := a.snapshot()
	a.mu.Unlock()
	if a.push != nil {
		a.push(v)
	}
}

// View returns a copy of the current view.
func (a *App) View() View {
	a.mu.Lock()
	defer a.mu.Unlock()
	return a.snapshot()
}

// snapshot is the view with its version list filled in. Call it holding mu.
func (a *App) snapshot() View {
	v := a.view
	v.Versions = nil
	for _, id := range a.channelIDs {
		if !private(id) || a.betaCode != "" {
			v.Versions = append(v.Versions, VersionRow{id, a.rows[id]})
		}
	}
	return v
}

// opensHere reports whether this app can open the build the server has. Only
// newer builds have the spectator screens.
func opensHere(c *updater.Channel) bool {
	return !isSpectator() || c.Manifest == nil || slices.Contains(c.Manifest.Features, spectatorFeature)
}

// rowState describes a checked channel for the version list.
func rowState(c *updater.Channel, err error, running bool) string {
	have := c.State().Version
	switch {
	case running:
		return "Running"
	case errors.Is(err, updater.ErrNotPublished):
		return "Not Published Yet"
	case err != nil && have != "":
		return "Installed"
	case err != nil:
		return "Not Installed"
	case !opensHere(c):
		return "Not Ready Yet"
	case !c.UpdateNeeded():
		return "Up To Date"
	}
	word := "Update"
	if have == "" {
		word = "Install"
	}
	if c.NeededBytes == 0 {
		return word + " Ready"
	}
	return word + " · " + updater.SizeText(c.NeededBytes)
}

// othersTimeout is how long the version list waits for each answer.
const othersTimeout = 15 * time.Second

// checkOthers asks the server about every version except the picked one, for
// the version list. It uses its own Channel values, so it never disturbs an
// update, and leaves the picked version's row to Refresh, Press and Verify.
// Asked again while it is running, it runs once more when it is done.
func (a *App) checkOthers() {
	a.mu.Lock()
	defer a.mu.Unlock()
	a.othersAgain = true
	if a.othersBusy {
		return
	}
	a.othersBusy = true
	for a.othersAgain {
		a.othersAgain = false
		a.mu.Unlock()
		a.checkOthersOnce()
		a.mu.Lock()
	}
	a.othersBusy = false
}

func (a *App) checkOthersOnce() {
	for _, id := range a.channelIDs {
		a.mu.Lock()
		c := a.channels[id]
		probe := &updater.Channel{ID: id, Path: c.Path, BaseURL: c.BaseURL, InstallDir: c.InstallDir,
			Client: updater.TimedClient(othersTimeout)}
		skip := a.view.Channel == id || (private(id) && a.betaCode == "")
		a.mu.Unlock()
		if skip {
			continue
		}
		err := probe.Check()
		state := rowState(probe, err, c.Running())
		a.mu.Lock()
		// Revalidate and publish in the same critical section. A transient
		// outage must not erase a known download size on the idle sweep.
		if a.view.Channel == id || c.Path != probe.Path || a.rows[id] == state ||
			(err != nil && !errors.Is(err, updater.ErrNotPublished) && a.rows[id] != "") {
			a.mu.Unlock()
			continue
		}
		a.rows[id] = state
		v := a.snapshot()
		a.mu.Unlock()
		if a.push != nil {
			a.push(v)
		}
	}
}

// Start runs the self-update check, then checks the picked channel.
func (a *App) Start(selfUpdate bool) bool {
	return a.start(selfUpdate, nil)
}

// ready runs once the current executable is safe to read for engine setup.
func (a *App) start(selfUpdate bool, ready func()) (restarting bool) {
	a.channelMu.Lock()
	defer a.channelMu.Unlock()
	var warning string
	if selfUpdate && a.channels["main"].BaseURL != "" {
		updater.CleanOldLauncher()
		a.update(func(v *View) { v.Busy = true; v.Status = "Checking for updates..." })
		ok, err := updater.SelfUpdate(a.channels["main"].BaseURL, releaseFolder(), a.manifestTimeout)
		if ok {
			return true
		}
		if err != nil {
			warning = "Could not update this app. Carrying on with this version."
		}
	}
	if ready != nil {
		ready()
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
	if warning != "" {
		a.update(func(v *View) { v.Status = strings.TrimSpace(v.Status + " " + warning) })
	}
	go a.watchGame()
	go a.watchUpdates(context.Background())
	return false
}

// Quiet results hold channelMu only inside mu. Wait for that short
// handoff, but never queue a second click behind a foreground operation.
func (a *App) tryChannel() bool {
	a.mu.Lock()
	defer a.mu.Unlock()
	return a.channelMu.TryLock()
}

// Pick switches the dropdown's channel.
func (a *App) Pick(id string) {
	if !a.tryChannel() {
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
		a.revision++
		v.Label = label
		v.Installed = orText(have, "nothing yet")
		v.Latest = "checking..."
		v.Notes = nil
		v.News = nil
		v.Button = "Checking"
		v.CanPress = false
		v.Busy = true
		v.Status = ""
		v.Bad = false
		v.Percent = 0
	})
	probe := a.probe(c)
	err := probe.Check()
	// A missing Voyager Test build says nothing about the DEV tester code.
	if id == "beta" && errors.Is(err, updater.ErrNotPublished) && a.manualCode != "" {
		a.update(func(v *View) { v.ReplaceCode = true })
		if a.syncGrants() {
			probe = a.probe(c)
			err = probe.Check()
		}
	}
	useCheck(c, probe)
	result := describeCheck(c, err, c.Running())
	a.update(func(v *View) {
		if v.Channel == id {
			a.checked(v, c, result)
		}
	})
	go a.checkOthers()
}

// Read the install record and compare files outside the UI locks.
type checkResult struct {
	have, row       string
	running, needed bool
	err             error
}

func describeCheck(c *updater.Channel, err error, running bool) checkResult {
	return checkResult{have: c.State().Version, row: rowState(c, err, running),
		running: running, needed: err == nil && c.UpdateNeeded(), err: err}
}

// checked publishes the picked version and its row together, holding mu.
func (a *App) checked(v *View, c *updater.Channel, result checkResult) {
	have, running, err := result.have, result.running, result.err
	if c.ID == "beta" && (err == nil || errors.Is(err, updater.ErrNotPublished)) {
		v.ReplaceCode = err != nil
	}
	a.rows[c.ID] = result.row
	v.Installed = orText(have, "nothing yet")
	v.Busy, v.Bad, v.Percent = false, err != nil, 0
	v.CanPress = !running
	switch {
	case err != nil:
		v.Latest, v.Status = "unknown", sentence(err.Error())
		if errors.Is(err, updater.ErrNotPublished) {
			v.Latest = "not published yet"
			v.Status = fmt.Sprintf("The %s has not been published yet.", updater.BuildName(c.ID))
		}
		v.Button = "Install"
		if have != "" {
			v.Button = "Play Installed"
		}
		if have == "" {
			if errors.Is(err, updater.ErrNotPublished) {
				v.CanPress = false
			} else {
				v.Button = "Try Again"
			}
		}
	case running:
		v.Button = "Running"
		v.Status = updater.Label(c.ID) + " is running. Updates wait until it closes."
	case !opensHere(c):
		v.Button, v.Status, v.CanPress = "Not Ready Yet", notReadyText, false
	case !result.needed:
		v.Button, v.Status = "Play", "Up to date."
	case have == "":
		v.Button, v.Status = "Install", updater.SizeText(c.NeededBytes)+" to download."
	case have == c.Manifest.Version:
		v.Button, v.Status = "Update", "Some game files need repair. "+updater.SizeText(c.NeededBytes)+" to download."
	default:
		v.Button = "Update"
		v.Status = "A newer build is available. " + updater.SizeText(c.NeededBytes) + " to download."
		if c.NeededBytes == 0 {
			v.Status = "A newer build is ready to install."
		}
	}
	if err == nil {
		v.Latest, v.Notes, v.News = c.Manifest.Version, c.Manifest.Notes, c.Manifest.News
	}
}

// A probe has no process or launch callbacks. Only its manifest GET has
// a deadline. The install channel keeps its usual client for large files.
func (a *App) probe(c *updater.Channel) *updater.Channel {
	return &updater.Channel{ID: c.ID, Path: c.Path, BaseURL: c.BaseURL,
		InstallDir: c.InstallDir, Client: updater.TimedClient(a.manifestTimeout)}
}

func useCheck(c, probe *updater.Channel) {
	c.Manifest, c.Needed, c.NeededBytes = probe.Manifest, probe.Needed, probe.NeededBytes
}

func (a *App) watchUpdates(ctx context.Context) {
	tick := time.NewTicker(a.quietInterval)
	defer tick.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-tick.C:
			a.quietCheck()
		}
	}
}

func (a *App) idle() bool {
	return !a.view.Busy && !a.view.Waiting && a.signingOut == 0 && a.view.Button != "Running"
}

func (a *App) quietCheck() {
	a.mu.Lock()
	if !a.idle() {
		a.mu.Unlock()
		return
	}
	c := a.channels[a.view.Channel]
	probe, rev := a.probe(c), a.revision
	a.mu.Unlock()
	if c.Running() {
		return
	}
	have := probe.State().Version
	go a.checkOthers()
	if probe.Check() != nil {
		return
	}
	result := describeCheck(probe, nil, c.Running())
	if result.running || result.have != have {
		return
	}
	a.mu.Lock()
	unchanged := a.view.Button != "Play Installed" && a.view.Latest == probe.Manifest.Version &&
		a.rows[c.ID] == result.row && reflect.DeepEqual(a.view.Notes, probe.Manifest.Notes) &&
		reflect.DeepEqual(a.view.News, probe.Manifest.News)
	if unchanged || !a.idle() || rev != a.revision || a.view.Channel != probe.ID ||
		c.Path != probe.Path || c.InstallDir != probe.InstallDir || !a.channelMu.TryLock() {
		a.mu.Unlock()
		return
	}
	useCheck(c, probe)
	a.checked(&a.view, c, result)
	v := a.snapshot()
	a.channelMu.Unlock()
	a.mu.Unlock()
	if a.push != nil {
		a.push(v)
	}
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
	if !a.tryChannel() {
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
		v.CanPress, v.Bad, v.Percent = false, false, 0
		v.Button, v.Status = "Checking", "Checking for updates..."
	}) {
		return
	}
	play := v0.Button == "Play" || v0.Button == "Play Installed"
	probe := a.probe(c)
	var err error
	if a.repair[id] {
		err = probe.Verify(nil)
	} else {
		err = probe.Check()
	}
	if err == nil {
		useCheck(c, probe)
		if len(probe.Needed) == 0 {
			delete(a.repair, id)
		}
	}
	result := describeCheck(probe, err, c.Running())
	// A click authorizes one action. Never turn Play into a download
	// or a now-unnecessary install into a launch.
	offlinePlay := play && err != nil && c.InstalledExe() != ""
	if result.running || (err == nil && !opensHere(c)) || (err != nil && !offlinePlay) ||
		(play && result.needed) || (!play && !result.needed) {
		a.update(func(v *View) {
			a.checked(v, c, result)
			if err != nil && result.have == "" && !result.running {
				v.Button, v.CanPress = "Try Again", true
			}
		})
		return
	}
	if err == nil {
		a.update(func(v *View) {
			v.Latest, v.Notes, v.News = c.Manifest.Version, c.Manifest.Notes, c.Manifest.News
		})
	}
	if !play {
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
		delete(a.repair, id)
		a.update(func(v *View) {
			v.Busy, v.CanPress = false, true
			v.Percent = 100
			v.Installed = c.State().Version
			a.rows[id] = "Up To Date"
			v.Button = "Play"
			v.Status = updater.Label(id) + " is up to date. Press " + openWord() + " to start."
		})
		return
	}
	a.update(func(v *View) { v.Status = "Starting the " + updater.Label(id) + " game..." })
	env, msg := a.accounts.play()
	if a.syncAccountView(msg) {
		a.Refresh()
		return
	}
	if a.launchArgs != nil {
		c.ExtraArgs = append(gameArgs(), a.launchArgs()...)
	}
	if err := c.Launch(env...); err != nil {
		a.showRetry(err)
		return
	}
	a.update(func(v *View) {
		v.Busy = false
		a.rows[id] = "Running"
		v.Button, v.CanPress = "Running", false
		v.Status = updater.Label(id) + " is running. Updates wait until it closes."
	})
}

// Verify re-checks every installed file of the picked version against the
// server and re-downloads any that are missing or damaged. It never starts
// the game.
func (a *App) Verify() {
	if !a.tryChannel() {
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
	probe := a.probe(c)
	err := probe.Verify(func(done, total int64, text string) {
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
	useCheck(c, probe)
	if !opensHere(c) {
		result := describeCheck(c, nil, false)
		a.update(func(v *View) { a.checked(v, c, result) })
		return
	}
	damaged := len(c.Needed)
	a.repair[id] = damaged > 0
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
		delete(a.repair, id)
	} else if c.UpdateNeeded() {
		// Files are fine but the record is behind the server: install the record.
		if err := c.Update(nil); err != nil {
			a.showRetry(err)
			return
		}
	}
	a.update(func(v *View) {
		v.Busy, v.CanPress, v.Bad, v.Percent = false, true, false, 100
		v.Installed = c.State().Version
		a.rows[id] = "Up To Date"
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
		a.checkLastRuns()
		if !a.tryChannel() {
			continue
		}
		v := a.View()
		if v.Button == "Running" && !v.Busy && !a.channels[v.Channel].Running() {
			a.Refresh()
		} else {
			// A game started from another version's page has closed.
			for _, row := range v.Versions {
				if row.ID != v.Channel && row.State == "Running" && !a.channels[row.ID].Running() {
					a.update(func(*View) { delete(a.rows, row.ID) })
					go a.checkOthers()
				}
			}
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
