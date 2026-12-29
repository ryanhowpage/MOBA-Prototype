package main

import (
	_ "embed"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"slices"
	"strings"
	"sync"
	"time"

	"relaylauncher/updater"
)

// Version is this app's own version. Changing it publishes a new one
// (.github/workflows/publish-launcher-app.yml).
const Version = "0.1.1"

const defaultBase = "https://ewr1.vultrobjects.com/relay-updates/"

//go:embed opener.gd
var opener []byte

// Row is one replay in the window's list.
type Row struct {
	ID     string `json:"id"` // its path
	Title  string `json:"title"`
	Detail string `json:"detail"`
	State  string `json:"state"` // "Ready", "218 MB to download" or why it can't open
	Can    bool   `json:"can"`
}

// View is everything the window shows.
type View struct {
	Rows     []Row   `json:"rows"`
	Status   string  `json:"status"`
	Bad      bool    `json:"bad"`
	Busy     bool    `json:"busy"`
	Percent  float64 `json:"percent"`
	Unlocked bool    `json:"unlocked"` // a tester code is saved
	Stored   string  `json:"stored"`   // size of the downloaded versions, "" when there are none
	Version  string  `json:"version"`
}

type settings struct {
	Code    string   `json:"beta_code,omitempty"`
	Folders []string `json:"folders,omitempty"`
}

// App is the app without its window.
type App struct {
	dir  string // where everything it downloads goes
	base string
	push func(View)

	mu       sync.Mutex
	view     View
	settings settings
	builds   []Build
	replays  []Replay
	playing  *updater.Channel
}

// NewApp keeps its files in "replay versions" next to exeDir's exe.
func NewApp(exeDir string) *App {
	a := &App{dir: filepath.Join(exeDir, "replay versions"), base: defaultBase}
	if env := os.Getenv("RELAY_LAUNCHER_URL"); env != "" {
		a.base = strings.TrimSuffix(env, "/") + "/"
	}
	if b, err := os.ReadFile(a.settingsPath()); err == nil {
		_ = json.Unmarshal(b, &a.settings)
	}
	if !updater.ValidCode(a.settings.Code) {
		// The launcher keeps the same code when it was typed in there.
		var prefs settings
		if b, err := os.ReadFile(filepath.Join(exeDir, "games", "launcher-prefs.json")); err == nil {
			_ = json.Unmarshal(b, &prefs)
		}
		a.settings.Code = ""
		if updater.ValidCode(prefs.Code) {
			a.settings.Code = prefs.Code
		}
	}
	a.view.Version = Version
	return a
}

func (a *App) settingsPath() string { return filepath.Join(a.dir, "settings.json") }

func (a *App) saveSettings() {
	b, _ := json.MarshalIndent(a.settings, "", "\t")
	_ = os.MkdirAll(a.dir, 0o755)
	_ = os.WriteFile(a.settingsPath(), b, 0o644)
}

func (a *App) update(f func(v *View)) {
	a.mu.Lock()
	f(&a.view)
	a.view.Unlocked = a.settings.Code != ""
	v := a.view
	push := a.push
	a.mu.Unlock()
	if push != nil {
		push(v)
	}
}

// View is what the window shows now.
func (a *App) View() View {
	a.mu.Lock()
	defer a.mu.Unlock()
	return a.view
}

func (a *App) say(text string, bad bool) {
	a.update(func(v *View) { v.Status, v.Bad = text, bad })
}

// claim starts one piece of work, unless another is still going.
func (a *App) claim(text string) bool {
	a.mu.Lock()
	busy := a.view.Busy
	a.view.Busy = true
	a.mu.Unlock()
	if busy {
		return false
	}
	a.update(func(v *View) { v.Status, v.Bad, v.Percent = text, false, 0 })
	return true
}

func (a *App) done(text string, bad bool) {
	a.update(func(v *View) { v.Busy, v.Percent, v.Status, v.Bad = false, 0, text, bad })
}

// gameData is where the game keeps its settings and replays on this computer.
func gameData() string {
	switch runtime.GOOS {
	case "windows":
		return filepath.Join(os.Getenv("APPDATA"), "Godot", "app_userdata")
	default:
		if d := os.Getenv("XDG_DATA_HOME"); d != "" {
			return filepath.Join(d, "godot", "app_userdata")
		}
		home, _ := os.UserHomeDir()
		return filepath.Join(home, ".local", "share", "godot", "app_userdata")
	}
}

// The game's two data folders: its project names on LIVE and DEV.
var gameFolders = []string{"Ryan's Relay", "Ryan's Relay BETA"}

// Refresh reads the archive's lists and every replay folder.
func (a *App) Refresh() {
	if !a.claim("Looking for replays...") {
		return
	}
	a.load()
	text := "Pick a replay to watch it in the version it was recorded on."
	if len(a.View().Rows) == 0 {
		text = "No replays found on this computer. Open a replay file to start."
	}
	a.mu.Lock()
	none := len(a.builds) == 0
	a.mu.Unlock()
	if none {
		a.done("The list of old versions can't be reached. Check your internet connection and try again.", true)
		return
	}
	a.done(text, false)
}

func (a *App) load() {
	a.mu.Lock()
	code := a.settings.Code
	folders := slices.Clone(a.settings.Folders)
	a.mu.Unlock()
	builds, _, _ := fetchBuilds(a.base, code, a.dir)
	for _, name := range gameFolders {
		folders = append(folders, filepath.Join(gameData(), name, "replays"))
	}
	var replays []Replay
	seen := map[string]bool{}
	for _, folder := range folders {
		files, _ := os.ReadDir(folder)
		for _, f := range files {
			p := filepath.Join(folder, f.Name())
			if seen[p] || f.IsDir() || !strings.EqualFold(filepath.Ext(p), ".rrep") {
				continue
			}
			seen[p] = true
			if r, err := ReadReplay(p); err == nil {
				replays = append(replays, r)
			}
		}
	}
	slices.SortStableFunc(replays, func(x, y Replay) int { return y.Started.Compare(x.Started) })
	a.mu.Lock()
	a.builds, a.replays = builds, replays
	a.mu.Unlock()
	a.showRows()
}

func (a *App) showRows() {
	a.mu.Lock()
	builds, replays, unlocked := a.builds, a.replays, a.settings.Code != ""
	a.mu.Unlock()
	rows := []Row{}
	for _, r := range replays {
		row := Row{ID: r.Path, Title: title(r), Detail: detail(r)}
		b := pick(builds, r)
		switch {
		case b != nil && a.channel(b).State().Version == b.Version:
			row.State, row.Can = "Ready", true
		case b != nil:
			row.State, row.Can = updater.SizeText(b.size())+" to download", true
		case !unlocked:
			row.State = "Needs a tester code"
		default:
			row.State = "Version not in the archive"
		}
		rows = append(rows, row)
	}
	stored := folderSize(filepath.Join(a.dir, "builds"))
	a.update(func(v *View) {
		v.Rows, v.Stored = rows, ""
		if stored > 0 {
			v.Stored = updater.SizeText(stored)
		}
	})
}

func title(r Replay) string {
	text := r.Map
	if text == "" {
		text = "Match"
	}
	if r.TeamSize > 0 && r.TeamCount > 1 {
		size := make([]string, r.TeamCount)
		for i := range size {
			size[i] = fmt.Sprint(r.TeamSize)
		}
		text += " " + strings.Join(size, "v")
	}
	if len(r.Teams) == r.TeamCount && r.TeamCount > 1 {
		text += " · " + strings.Join(r.Teams, " vs ")
	}
	return text
}

func detail(r Replay) string {
	parts := []string{}
	if !r.Started.IsZero() {
		parts = append(parts, r.Started.Local().Format("Mon, Jan 2, 2006, 3:04 PM"))
	}
	if p := r.Patch(); p != "" {
		parts = append(parts, "Patch "+p)
	}
	return strings.Join(append(parts, fmt.Sprintf("Protocol %d", r.Protocol)), " · ")
}

func folderSize(dir string) (n int64) {
	_ = filepath.WalkDir(dir, func(_ string, d os.DirEntry, err error) error {
		if err == nil && !d.IsDir() {
			if info, e := d.Info(); e == nil {
				n += info.Size()
			}
		}
		return nil
	})
	return n
}

func (a *App) channel(b *Build) *updater.Channel {
	return &updater.Channel{ID: b.Channel, BaseURL: a.base, InstallDir: filepath.Join(a.dir, "builds", b.folder())}
}

// EnterCode unlocks DEV and Voyager Test replays with a tester code.
func (a *App) EnterCode(code string) bool {
	code = strings.ToLower(strings.TrimSpace(code))
	if !updater.ValidCode(code) {
		a.say("That tester code isn't recognized.", true)
		return false
	}
	if !a.claim("Checking the tester code...") {
		return false
	}
	if _, wrong, err := fetchBuilds(a.base, code, ""); wrong || err != nil {
		text := "That tester code isn't recognized."
		if !wrong {
			text = "The update server can't be reached. Try again in a moment."
		}
		a.done(text, true)
		return false
	}
	a.mu.Lock()
	a.settings.Code = code
	a.saveSettings()
	a.mu.Unlock()
	a.load()
	a.done("DEV replays are unlocked.", false)
	return true
}

// OpenFile plays a replay from anywhere, and lists its folder from then on.
func (a *App) OpenFile(path string) {
	// Another action can claim the app even after the drop queue saw it idle.
	for !a.claim("Opening the replay...") {
		time.Sleep(100 * time.Millisecond)
	}
	path, err := filepath.Abs(path)
	if err != nil {
		a.done(sentence(err.Error()), true)
		return
	}
	r, err := ReadReplay(path)
	if err != nil {
		a.done(sentence(err.Error()), true)
		return
	}
	folder := filepath.Dir(path)
	a.mu.Lock()
	known := slices.Contains(a.settings.Folders, folder)
	for _, name := range gameFolders {
		known = known || folder == filepath.Join(gameData(), name, "replays")
	}
	if !known {
		a.settings.Folders = append(a.settings.Folders, folder)
		a.saveSettings()
	}
	a.mu.Unlock()
	a.load()
	a.play(r)
}

// Watch plays a replay from the list.
func (a *App) Watch(path string) {
	if !a.claim("Opening the replay...") {
		return
	}
	r, err := ReadReplay(path)
	if err != nil {
		a.done(sentence(err.Error()), true)
		return
	}
	a.play(r)
}

// play gets the replay's version if it isn't here yet and opens the replay in
// it. The caller has claimed the app.
func (a *App) play(r Replay) {
	a.mu.Lock()
	b := pick(a.builds, r)
	unlocked := a.settings.Code != ""
	open := a.playing != nil
	a.mu.Unlock()
	if open {
		a.done("Close the replay that is open first.", true)
		return
	}
	if b == nil {
		text := fmt.Sprintf("No saved version plays this replay (protocol %d).", r.Protocol)
		if !unlocked {
			text = "This replay isn't from a LIVE version. If it is from DEV, enter your tester code first."
		}
		a.done(text, true)
		return
	}
	c := a.channel(b)
	if err := c.CheckBuild(b.manifest()); err != nil {
		a.done(sentence(err.Error()), true)
		return
	}
	if c.UpdateNeeded() {
		err := c.Update(func(done, total int64, text string) {
			a.update(func(v *View) {
				if total > 0 {
					v.Percent = 100 * float64(done) / float64(total)
				}
				v.Status = fmt.Sprintf("%s version %s: %s of %s", text, b.Version, updater.SizeText(done), updater.SizeText(total))
			})
		})
		if err != nil {
			a.done(sentence(err.Error()), true)
			return
		}
		a.showRows()
	}
	// Launch calls Started before it starts waiting for exit. Even a crash
	// immediately after process creation must leave the exit message last.
	c.Started = func(*updater.Channel) {
		a.done("The replay is opening in version "+b.Version+". Leave the match there to close it.", false)
	}
	if err := a.launch(c, r); err != nil {
		a.done(sentence(err.Error()), true)
	}
}

// launch starts an installed version with the replay. An override.cfg next to
// the exe makes any Godot game load one more script, so versions from before
// this app open a replay by themselves too. The version gets its own data
// folder, so it can't change the settings of the game people play.
func (a *App) launch(c *updater.Channel, r Replay) error {
	exeDir := filepath.Dir(c.InstalledExe())
	script := filepath.Join(exeDir, "opener.gd")
	if err := os.WriteFile(script, opener, 0o644); err != nil {
		return fmt.Errorf("could not prepare the old version: %v", err)
	}
	cfg := fmt.Sprintf("[autoload]\n\nReplayOpener=%q\n", "*"+filepath.ToSlash(script))
	if err := os.WriteFile(filepath.Join(exeDir, "override.cfg"), []byte(cfg), 0o644); err != nil {
		return fmt.Errorf("could not prepare the old version: %v", err)
	}
	path, err := filepath.Abs(r.Path)
	if err != nil {
		return err
	}
	data := filepath.Join(a.dir, "data")
	copySettings(data)
	variable := "XDG_DATA_HOME"
	if runtime.GOOS == "windows" {
		variable = "APPDATA"
	}
	a.mu.Lock()
	a.playing = c
	a.mu.Unlock()
	c.Exited = func(_ *updater.Channel, code int) {
		a.mu.Lock()
		a.playing = nil
		a.mu.Unlock()
		if code != 0 {
			a.say("The old version closed with an error.", true)
		} else {
			a.say("Pick a replay to watch it in the version it was recorded on.", false)
		}
	}
	err = c.Launch("RELAY_REPLAY="+path, variable+"="+data)
	if err != nil {
		a.mu.Lock()
		a.playing = nil
		a.mu.Unlock()
	}
	return err
}

// copiedSettings are the player's screen, sound and key choices.
var copiedSettings = []string{"display_settings.cfg", "audio_settings.cfg", "keybinds.cfg", "cursor_settings.cfg", "hud.cfg"}

func copySettings(data string) {
	inside := "Godot"
	if runtime.GOOS != "windows" {
		inside = "godot"
	}
	for _, name := range gameFolders {
		to := filepath.Join(data, inside, "app_userdata", name)
		_ = os.MkdirAll(to, 0o755)
		for _, file := range copiedSettings {
			if b, err := os.ReadFile(filepath.Join(gameData(), name, file)); err == nil {
				_ = os.WriteFile(filepath.Join(to, file), b, 0o644)
			}
		}
	}
}

// DeleteVersions frees the space the downloaded versions take. They download
// again when a replay needs them.
func (a *App) DeleteVersions() {
	if !a.claim("Deleting the downloaded versions...") {
		return
	}
	a.mu.Lock()
	open := a.playing != nil
	a.mu.Unlock()
	if open {
		a.done("Close the replay that is open first.", true)
		return
	}
	err := os.RemoveAll(filepath.Join(a.dir, "builds"))
	a.showRows()
	if err != nil {
		a.done("Some files couldn't be deleted. Is an old version still open?", true)
		return
	}
	a.done("The downloaded versions are deleted. Your replays are still here.", false)
}

func sentence(s string) string {
	if s == "" {
		return s
	}
	return strings.TrimSuffix(strings.ToUpper(s[:1])+s[1:], ".") + "."
}
