package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/netip"
	"os"
	"os/user"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
	"time"

	"relaylauncher/updater"
)

// Crash reports. When the game this launcher started closes with an error, the
// window asks whether to send a report. Nothing is sent unless the player
// presses Send Report, and the window can show the report word for word.
//
// The game's log is never sent as it is: a game that hosts a match logs chat
// and player names. Only the lines the engine writes for errors and crashes
// are kept (errorLines), and scrub takes names, sign-in tokens, addresses and
// folder paths out of those.

// CrashView is the question the window asks. A new value replaces the old one
// on every change, because views already handed out point to it.
type CrashView struct {
	ID      string `json:"id"`
	Title   string `json:"title"`
	When    string `json:"when"`
	Text    string `json:"text"` // everything the report holds
	Message string `json:"message"`
	Sending bool   `json:"sending"`
}

// crashReport is what the account service gets (tools/accounts/crashes.go).
// CrashView.Text must show every field, so add new ones to text() too.
type crashReport struct {
	Channel  string `json:"channel"`
	Build    string `json:"build"`
	Launcher string `json:"launcher"`
	Windows  string `json:"windows"`
	Graphics string `json:"graphics"`
	Memory   string `json:"memory"`
	Exit     string `json:"exit"`
	Log      string `json:"log"`
	Note     string `json:"note"` // the player's own words
}

func (r crashReport) text() string {
	log := r.Log
	if log == "" {
		log = "The game wrote no error before it closed."
	}
	return fmt.Sprintf("Game: %s, build %s\nLauncher: %s\nWindows: %s\nGraphics: %s\nMemory: %s\nExit code: %s\n\n%s",
		updater.Label(r.Channel), r.Build, r.Launcher, r.Windows, r.Graphics, r.Memory, r.Exit, log)
}

const (
	logTail     = 512 << 10 // how much of the end of the log is read
	reportLines = 160
	reportBytes = 24 << 10
	noteRunes   = 500
)

// gameRun is the game this launcher started last. It is kept on disk while the
// game runs, so a launcher that was closed meanwhile can still look for a
// crash the next time it opens.
type gameRun struct {
	Channel string    `json:"channel"`
	Build   string    `json:"build"`
	Started time.Time `json:"started"`
}

func (a *App) runPath() string { return filepath.Join(a.dir, "games", "last-run.json") }

func (a *App) gameStarted(c *updater.Channel) {
	b, _ := json.Marshal(gameRun{c.ID, c.State().Version, time.Now()})
	os.WriteFile(a.runPath(), b, 0o644)
}

// gameClosed looks at how a game this launcher started ended.
func (a *App) gameClosed(c *updater.Channel, code int) {
	run, ok := a.takeRun()
	if !ok || run.Channel != c.ID {
		return
	}
	name, bad := exitName(code)
	if bad {
		a.askAboutCrash(run, name, time.Now())
	}
}

// checkLastRun looks for a crash in a game that ended while no launcher was
// watching it. Its exit code is gone, so only the engine's own crash text
// counts. It does nothing while that game still runs.
func (a *App) checkLastRun() {
	run, ok := a.readRun()
	if !ok {
		return
	}
	if c := a.channels[run.Channel]; c != nil && c.Running() {
		return
	}
	if _, ok = a.takeRun(); !ok {
		return
	}
	log, at := readLog(run)
	if strings.Contains(log, crashMark) {
		a.askAboutCrash(run, "unknown", at)
	}
}

func (a *App) readRun() (run gameRun, ok bool) {
	b, err := os.ReadFile(a.runPath())
	ok = err == nil && json.Unmarshal(b, &run) == nil && a.channels[run.Channel] != nil
	return run, ok
}

// takeRun reads the record and removes it, so each game is asked about once.
func (a *App) takeRun() (gameRun, bool) {
	a.runMu.Lock()
	defer a.runMu.Unlock()
	run, ok := a.readRun()
	os.Remove(a.runPath())
	return run, ok
}

func (a *App) askAboutCrash(run gameRun, exit string, at time.Time) {
	a.mu.Lock()
	off := a.noCrashReports
	a.mu.Unlock()
	if off {
		return
	}
	raw, _ := readLog(run)
	pc := pcInfo(graphicsCard(raw))
	report := crashReport{Channel: run.Channel, Build: run.Build, Launcher: Version, Exit: exit,
		Windows: pc.windows, Graphics: pc.graphics, Memory: pc.memory, Log: errorLines(raw, a.scrubber())}
	view := &CrashView{ID: randomText(6), Title: "The Game Crashed", Text: report.text()}
	did := "stopped working"
	if !strings.Contains(raw, crashMark) && !strings.HasPrefix(exit, "0x") {
		view.Title, did = "The Game Closed Unexpectedly", "closed without being asked to"
	}
	view.When = fmt.Sprintf("%s %s %s.", updater.Label(run.Channel), did, clock(at, time.Now()))
	a.update(func(v *View) { a.crash, v.Crash = report, view })
}

// SendCrash sends the report the window is showing, with the player's note.
func (a *App) SendCrash(id, note string, never bool) {
	a.mu.Lock()
	report := a.crash
	a.mu.Unlock()
	if !a.changeCrash(id, func(c *CrashView) { c.Sending, c.Message = true, "" }) {
		return
	}
	if never {
		a.stopCrashReports()
	}
	if r := []rune(strings.TrimSpace(note)); len(r) > 0 {
		report.Note = a.scrubber()(string(r[:min(len(r), noteRunes)]))
	}
	err := a.accounts.request(context.Background(), "/v1/crashes", report, "", nil)
	if err != nil {
		msg := "Could not send the report. Check your internet connection and try again."
		var refused *apiError
		if errors.As(err, &refused) {
			msg = refused.Error()
		}
		a.changeCrash(id, func(c *CrashView) { c.Sending, c.Message = false, msg })
		return
	}
	a.update(func(v *View) {
		if v.Crash != nil && v.Crash.ID == id {
			v.Crash = nil
		}
		if !v.Busy {
			v.Status, v.Bad = "Crash report sent. Thank you!", false
		}
	})
}

// SkipCrash closes the question. The report is dropped, not kept for later.
func (a *App) SkipCrash(id string, never bool) {
	if never {
		a.stopCrashReports()
	}
	a.update(func(v *View) {
		if v.Crash != nil && v.Crash.ID == id && !v.Crash.Sending {
			v.Crash, a.crash = nil, crashReport{}
		}
	})
}

// changeCrash edits the question if it is still the one the player answered
// and isn't being sent already, unless the change is what ends the sending.
func (a *App) changeCrash(id string, change func(*CrashView)) (ok bool) {
	a.update(func(v *View) {
		if v.Crash == nil || v.Crash.ID != id {
			return
		}
		c := *v.Crash
		change(&c)
		if c.Sending && v.Crash.Sending {
			return
		}
		v.Crash, ok = &c, true
	})
	return ok
}

// stopCrashReports is Don't Ask Again. Removing no_crash_reports from
// games/launcher-prefs.json turns the question back on.
func (a *App) stopCrashReports() {
	a.mu.Lock()
	a.noCrashReports = true
	channel := a.view.Channel
	a.mu.Unlock()
	a.savePrefs(channel)
}

func clock(at, now time.Time) string {
	if at.Format(time.DateOnly) == now.Format(time.DateOnly) {
		return "today at " + at.Format("3:04 PM")
	}
	return "on " + at.Format("January 2 at 3:04 PM")
}

// exitName describes a Windows exit code, and says whether it is a crash.
func exitName(code int) (string, bool) {
	switch c := uint32(code); c {
	case 0:
		return "0", false
	case 0x40010004, 0xC000013A: // Windows is shutting down, or signing out
		return "closed by Windows", false
	case 1:
		return "1 (closed from outside or by an error)", true
	case 3:
		return "3 (stopped after an error)", true
	default:
		names := map[uint32]string{
			0xC0000005: "access violation", 0xC00000FD: "stack overflow", 0xC0000409: "stack damaged",
			0xC0000374: "memory damaged", 0xC0000017: "out of memory", 0xC000001D: "illegal instruction",
			0xC0000094: "division by zero", 0x80000003: "breakpoint", 0xCFFFFFFF: "stopped responding",
			0xC0000135: "missing DLL", 0xC0000142: "DLL failed to start",
			0x887A0005: "graphics driver stopped", 0x887A0006: "graphics driver stopped responding",
		}
		if c < 0x10000 {
			return fmt.Sprint(c), true
		}
		if n := names[c]; n != "" {
			return fmt.Sprintf("0x%08X (%s)", c, n), true
		}
		return fmt.Sprintf("0x%08X", c), true
	}
}

// ---------------------------------------------------------------- the log

// crashMark is in the first line the engine's crash handler writes.
const crashMark = ": Program crashed"

// logPath is where the game keeps its log: Godot's user folder for the
// project's name (application/config/name in project.godot, which is still the
// old game name so nobody lost their settings). DEV and Voyager Test share one.
func logPath(channel string) string {
	name := "Ryan's Relay"
	if private(channel) {
		name += " BETA"
	}
	return filepath.Join(os.Getenv("APPDATA"), "Godot", "app_userdata", name, "logs", "godot.log")
}

// readLog is the end of the log the run wrote, and when it was last written.
func readLog(run gameRun) (string, time.Time) {
	f, err := os.Open(logPath(run.Channel))
	if err != nil {
		return "", time.Time{}
	}
	defer f.Close()
	info, err := f.Stat()
	// Some disks round file times, so allow a little.
	if err != nil || info.ModTime().Before(run.Started.Add(-3*time.Second)) {
		return "", time.Time{} // an older game's log
	}
	if skip := info.Size() - logTail; skip > 0 {
		f.Seek(skip, io.SeekStart)
	}
	b, _ := io.ReadAll(io.LimitReader(f, logTail))
	return strings.ToValidUTF8(strings.ReplaceAll(string(b), "\r\n", "\n"), "?"), info.ModTime()
}

var (
	// The lines Godot writes for an error, and the indented ones under it.
	errorStart = regexp.MustCompile(`^(USER )?(SCRIPT |SHADER )?(ERROR|WARNING): `)
	errorMore  = regexp.MustCompile(`^\s+(at: |GDScript backtrace|\[\d+\] )`)
	// The lines its crash handler writes.
	crashLine = regexp.MustCompile(`^(\w+: Program crashed|Engine version: |\[\d+\] |-- END OF |GDScript backtrace)`)
	usedCard  = regexp.MustCompile(`(?m)Using Device(?: #\d+)?: (.+)$`)
)

func graphicsCard(log string) string {
	if m := usedCard.FindStringSubmatch(log); m != nil {
		return strings.TrimSpace(m[1])
	}
	return ""
}

// errorLines is the error and crash part of a log, scrubbed. Everything else is
// left out: chat, names and other messages the game prints. An error that
// repeats is kept once, where it happened last, with a count.
func errorLines(log string, scrub func(string) string) string {
	var blocks []string
	count := map[string]int{}
	var crash, block []string
	flush := func() {
		if len(block) > 0 {
			b := strings.Join(block, "\n")
			if count[b]++; count[b] > 1 {
				blocks = slices.DeleteFunc(blocks, func(s string) bool { return s == b })
			}
			blocks = append(blocks, b)
		}
		block = nil
	}
	for _, line := range strings.Split(log, "\n") {
		line = strings.TrimRight(line, " \t\r")
		switch {
		case strings.Contains(line, crashMark) || len(crash) > 0:
			flush()
			if crashLine.MatchString(line) || errorMore.MatchString(line) {
				crash = append(crash, scrub(line))
			}
		case errorStart.MatchString(line):
			flush()
			block = []string{scrub(line)}
		case len(block) > 0 && errorMore.MatchString(line):
			block = append(block, scrub(line))
		default:
			flush()
		}
	}
	flush()
	// The newest errors that fit, then the crash itself.
	end := strings.Join(crash[:min(len(crash), reportLines)], "\n")
	lines, size := min(len(crash), reportLines), len(end)
	var out []string
	for i := len(blocks) - 1; i >= 0; i-- {
		b := blocks[i]
		if n := count[b]; n > 1 {
			b += fmt.Sprintf("\n   (%d times)", n)
		}
		lines, size = lines+strings.Count(b, "\n")+1, size+len(b)+1
		if lines > reportLines || size > reportBytes {
			break
		}
		out = append(out, b)
	}
	slices.Reverse(out)
	if end != "" {
		out = append(out, end)
	}
	text := strings.Join(out, "\n")
	return strings.ToValidUTF8(text[:min(len(text), reportBytes)], "")
}

// ------------------------------------------------------------- privacy

const removed = "<removed>"

var (
	webLink   = regexp.MustCompile(`(?i)\b(https?|wss?|ftp)://[^\s"'<>)]+`)
	drivePath = regexp.MustCompile(`(?i)(\b[a-z]:[\\/]|\\\\[^\\/\s]+[\\/]|file://)[^"'<>|*?\n]*`)
	unixPath  = regexp.MustCompile(`/(home|Users|root|mnt|media|tmp|var|opt|usr|lib|lib64)/[^"'<>()\n]*`)
	userPath  = regexp.MustCompile(`user://[^"'<>\n]*`)
	email     = regexp.MustCompile(`[^\s"'<>()@]+@[^\s"'<>()@]+\.\w+`)
	jwt       = regexp.MustCompile(`\beyJ[\w-]+(\.[\w-]*)*`)
	longWord  = regexp.MustCompile(`[A-Za-z0-9_+=-]{32,}`)
	ip4       = regexp.MustCompile(`\b\d{1,3}(\.\d{1,3}){3}\b(:\d+)?`)
	maybeIP6  = regexp.MustCompile(`[0-9A-Fa-f]*:[0-9A-Fa-f:.]*:[0-9A-Fa-f.]*`)
	hostPort  = regexp.MustCompile(`(?i)\b[a-z0-9-]+(\.[a-z0-9-]+)*\.([a-z]{2,}):\d+\b`)
	// Which key a script looked up can be a player's name.
	keyName = regexp.MustCompile(`(?i)((?:key|property|index|member)(?: or key)?:? )(['"]).*?['"]( .*\bDictionary\b)`)
	sources = map[string]bool{"gd": true, "cpp": true, "hpp": true, "tscn": true, "tres": true, "gdshader": true, "inc": true, "glsl": true}
)

// scrubber returns the function that takes out what could say who or where the
// player is: anything shaped like it, and what this launcher knows by heart.
func (a *App) scrubber() func(string) string {
	a.mu.Lock()
	code := a.betaCode
	a.mu.Unlock()
	a.accounts.mu.Lock()
	secret := []string{code, a.accounts.DevCode, a.accounts.Refresh, a.accounts.token, a.accounts.Player.ID, a.accounts.Player.Name}
	a.accounts.mu.Unlock()
	return newScrubber(append(secret, pcNames()...))
}

// pcNames are the names Windows knows this player and PC by.
func pcNames() []string {
	names := []string{os.Getenv("USERNAME"), os.Getenv("COMPUTERNAME")}
	if home, err := os.UserHomeDir(); err == nil {
		names = append(names, filepath.Base(home))
	}
	if u, err := user.Current(); err == nil {
		names = append(names, u.Name)
		names = append(names, strings.Fields(u.Name)...)
	}
	return names
}

func newScrubber(private []string) func(string) string {
	// Longest first, so a name inside another one doesn't leave the rest.
	slices.SortFunc(private, func(a, b string) int { return len(b) - len(a) })
	var words []*regexp.Regexp
	for _, w := range private {
		if w = strings.TrimSpace(w); len([]rune(w)) >= 2 {
			// Whole words only, so a player called "Main" doesn't eat "Domain".
			words = append(words, regexp.MustCompile(`(?i)(^|[^\pL\pN])`+regexp.QuoteMeta(w)+`($|[^\pL\pN])`))
		}
	}
	return func(s string) string { return scrubText(s, words) }
}

func scrubText(s string, private []*regexp.Regexp) string {
	s = webLink.ReplaceAllString(s, "<link>")
	s = userPath.ReplaceAllString(s, "user://<path>")
	s = drivePath.ReplaceAllString(s, "<path>")
	s = unixPath.ReplaceAllString(s, "<path>")
	s = email.ReplaceAllString(s, removed)
	s = keyName.ReplaceAllString(s, "${1}"+removed+"${3}")
	for _, w := range private {
		// Twice, because two hits that share one space can't both match at once.
		s = w.ReplaceAllString(w.ReplaceAllString(s, "${1}"+removed+"${2}"), "${1}"+removed+"${2}")
	}
	s = jwt.ReplaceAllString(s, removed)
	s = longWord.ReplaceAllStringFunc(s, func(w string) string {
		// Tokens and ids mix letters and digits. A long function name with a
		// digit goes too, which is no great loss.
		if strings.ContainsAny(w, "0123456789") && strings.ContainsAny(strings.ToLower(w), "abcdefghijklmnopqrstuvwxyz") {
			return removed
		}
		return w
	})
	s = ip4.ReplaceAllString(s, "<address>")
	s = maybeIP6.ReplaceAllStringFunc(s, func(w string) string {
		if _, err := netip.ParseAddr(strings.TrimRight(w, ".:")); err == nil && strings.ContainsAny(w, "0123456789") {
			return "<address>"
		}
		return w
	})
	return hostPort.ReplaceAllStringFunc(s, func(w string) string {
		if sources[strings.ToLower(hostPort.FindStringSubmatch(w)[2])] {
			return w // file.gd:12
		}
		return "<address>"
	})
}

// pcFacts is the little a report says about the PC.
type pcFacts struct{ windows, graphics, memory string }
