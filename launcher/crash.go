package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"maps"
	"net/netip"
	"os"
	"os/user"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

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
	SubmissionID string `json:"submission_id,omitempty"`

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
	return fmt.Sprintf("Report ID: %s\nGame: %s, build %s\nLauncher: %s\nWindows: %s\nGraphics: %s\nMemory: %s\nExit code: %s\n\n%s",
		r.SubmissionID, updater.Label(r.Channel), r.Build, r.Launcher, r.Windows, r.Graphics, r.Memory, r.Exit, log)
}

const (
	logTail     = 512 << 10 // how much of the end of the log is read
	reportLines = 160
	reportBytes = 24 << 10
	noteRunes   = 500
)

// gameRun is the game of one version that this launcher started last. It is kept
// on disk while the game runs, so a launcher that was closed meanwhile can still look for a
// crash the next time it opens.
type gameRun struct {
	Channel string    `json:"channel"`
	Build   string    `json:"build"`
	Started time.Time `json:"started"`
}

// Main and DEV can run at the same time, so each version has its own record.
func (a *App) runPath(channel string) string {
	return filepath.Join(a.dir, "games", "last-run-"+channel+".json")
}

func (a *App) gameStarted(c *updater.Channel) {
	b, _ := json.Marshal(gameRun{c.ID, c.State().Version, time.Now()})
	os.WriteFile(a.runPath(c.ID), b, 0o644)
}

// gameClosed looks at how a game this launcher started ended.
func (a *App) gameClosed(c *updater.Channel, code int) {
	run, ok := a.takeRun(c.ID)
	if !ok {
		return
	}
	name, bad := exitName(code)
	if bad {
		a.askAboutCrash(run, name, time.Now())
	}
}

// checkLastRuns looks for crashes in games that ended while no launcher was
// watching them. Their exit codes are gone, so only the engine's own crash text
// counts. A game that still runs is left for later.
func (a *App) checkLastRuns() {
	for _, id := range a.channelIDs {
		if _, ok := a.readRun(id); !ok || a.channels[id].Running() {
			continue
		}
		run, ok := a.takeRun(id)
		if !ok {
			continue
		}
		if log, at := readLog(run); strings.Contains(log, crashMark) {
			a.askAboutCrash(run, "unknown", at)
		}
	}
}

func (a *App) readRun(channel string) (run gameRun, ok bool) {
	b, err := os.ReadFile(a.runPath(channel))
	ok = err == nil && json.Unmarshal(b, &run) == nil && run.Channel == channel
	return run, ok
}

// takeRun reads the record and removes it, so each game is asked about once.
func (a *App) takeRun(channel string) (gameRun, bool) {
	a.runMu.Lock()
	defer a.runMu.Unlock()
	run, ok := a.readRun(channel)
	os.Remove(a.runPath(channel))
	return run, ok
}

type pendingCrash struct {
	report crashReport
	view   *CrashView
}

func (a *App) askAboutCrash(run gameRun, exit string, at time.Time) {
	a.mu.Lock()
	off := a.noCrashReports
	a.mu.Unlock()
	if off {
		return
	}
	raw, _ := readLog(run)
	scrub := a.scrubber()
	pc := pcInfo(scrub(graphicsCard(raw)))
	report := crashReport{SubmissionID: randomText(16), Channel: run.Channel, Build: run.Build, Launcher: strings.TrimSpace(appFlavor() + " " + appVersion()), Exit: exit,
		Windows: pc.windows, Graphics: pc.graphics, Memory: pc.memory, Log: errorLines(raw, scrub)}
	view := &CrashView{ID: report.SubmissionID, Title: "The Game Crashed", Text: report.text()}
	did := "stopped working"
	if !strings.Contains(raw, crashMark) && !strings.HasPrefix(exit, "0x") {
		view.Title, did = "The Game Closed Unexpectedly", "closed without being asked to"
	}
	view.When = fmt.Sprintf("%s %s %s.", updater.Label(run.Channel), did, clock(at, time.Now()))
	a.update(func(v *View) {
		if a.noCrashReports {
			return
		}
		if v.Crash != nil {
			a.crashQueue = append(a.crashQueue, pendingCrash{report, view})
			return
		}
		a.crash, v.Crash = report, view
	})
}

// nextCrash is called with mu held after the active question is answered.
func (a *App) nextCrash(v *View) {
	a.crash, v.Crash = crashReport{}, nil
	if a.noCrashReports || len(a.crashQueue) == 0 {
		a.crashQueue = nil
		return
	}
	next := a.crashQueue[0]
	a.crashQueue[0] = pendingCrash{}
	a.crashQueue = a.crashQueue[1:]
	a.crash, v.Crash = next.report, next.view
}

// SendCrash sends the report the window is showing, with the player's note.
func (a *App) SendCrash(id, note string, never bool) {
	var report crashReport
	if !a.changeCrash(id, func(c *CrashView) {
		report = a.crash
		c.Sending, c.Message = true, ""
	}) {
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
			a.nextCrash(v)
		}
		if !v.Busy {
			v.Status, v.Bad = "Crash report sent. Thank you!", false
		}
	})
}

// SkipCrash closes the question. The report is dropped, not kept for later.
func (a *App) SkipCrash(id string, never bool) {
	var channel string
	a.update(func(v *View) {
		if v.Crash == nil || v.Crash.ID != id || v.Crash.Sending {
			return
		}
		if never {
			a.noCrashReports = true
			channel = v.Channel
		}
		a.nextCrash(v)
	})
	if channel != "" {
		a.savePrefs(channel)
	}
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
	a.crashQueue = nil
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
	// Two games writing one log leave runs of zero bytes behind.
	text := strings.NewReplacer("\r\n", "\n", "\x00", "").Replace(string(b))
	return strings.ToValidUTF8(text, "?"), info.ModTime()
}

var (
	// The lines Godot writes for an error, and the indented ones under it.
	errorStart = regexp.MustCompile(`^(USER )?(SCRIPT |SHADER )?(ERROR|WARNING): `)
	errorMore  = regexp.MustCompile(`^\s+(at: |GDScript backtrace|\[\d+\] )`)
	// The lines its crash handler writes.
	crashLine = regexp.MustCompile(`^(\w+: Program crashed|Engine version: |\[\d+\] |-- END OF |GDScript backtrace)`)
	// The line the renderer writes at startup, not one that quotes it.
	usedCard = regexp.MustCompile(`(?m)^(?:Vulkan|D3D12|OpenGL|Metal) .* - Using Device(?: #\d+)?: (.{1,120})`)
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
	done := map[string]string{} // scrubbing is slow, and errors repeat
	clean := func(line string) string {
		s, ok := done[line]
		if !ok {
			s = scrub(line)
			done[line] = s
		}
		return s
	}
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
				crash = append(crash, clean(line))
			}
		case errorStart.MatchString(line):
			flush()
			block = []string{clean(line)}
		case len(block) > 0 && errorMore.MatchString(line):
			block = append(block, clean(line))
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
	webLink = regexp.MustCompile(`(?i)\b(https?|wss?|ftp)://[^\s"<>]+`)
	// Paths run to the end of the line or to a character that no Windows path
	// can hold: folder names have spaces, apostrophes and brackets in them.
	localPath = regexp.MustCompile(`(?i)(\b[a-z]:[\\/]|file://|[^\s"'<>|*?(]*\\|\.\.?/)[^"<>|*?\n]*`)
	unixPath  = regexp.MustCompile(`/(home|Users|root|mnt|media|tmp|var|opt|usr|lib|lib64)/[^"<>\n]*`)
	userPath  = regexp.MustCompile(`user://[^"<>\n]*`)
	email     = regexp.MustCompile(`[^\s"'<>()@]+@[^\s"'<>()@]+\.\w+`)
	jwt       = regexp.MustCompile(`\beyJ[\w-]+(\.[\w-]*)*`)
	longWord  = regexp.MustCompile(`[A-Za-z0-9_+=-]{32,}`)
	discordID = regexp.MustCompile(`\b\d{15,20}\b`)
	ip4       = regexp.MustCompile(`\b\d{1,3}(\.\d{1,3}){3}\b(:\d+)?`)
	maybeIP6  = regexp.MustCompile(`[0-9A-Fa-f]*:[0-9A-Fa-f:.]*:[0-9A-Fa-f.]*`)
	hostName  = regexp.MustCompile(`(?i)\b[a-z0-9-]+(?:\.[a-z0-9-]+)*\.([a-z]{2,})\b(:\d+)?`)
	lastWord  = regexp.MustCompile(`(\w+)\W*$`)
	// Dotted words that aren't web addresses: file names, and Godot's version.
	notHosts = map[string]bool{"gd": true, "cpp": true, "hpp": true, "mm": true, "tscn": true, "scn": true, "tres": true, "res": true,
		"gdshader": true, "gdshaderinc": true, "inc": true, "glsl": true, "exe": true, "dll": true, "pck": true, "stable": true, "official": true,
		"import": true, "ctex": true, "png": true, "jpg": true, "webp": true, "svg": true, "glb": true, "ogg": true, "wav": true, "json": true, "cfg": true}
	// Quoted text is kept only after one of these words, where it is code.
	// Anywhere else it can be a player's name: Node not found: "Seats/Bob".
	codeAfter = map[string]bool{"condition": true, "parameter": true, "function": true, "method": true, "type": true, "base": true,
		"signal": true, "class": true, "operator": true, "operands": true, "constructor": true, "shader": true, "failed": true}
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
	names := map[string]bool{}
	for _, w := range private {
		names[strings.TrimSpace(w)] = true
		names[strings.Join(strings.Fields(w), "")] = true // "Sky Pilot" as SkyPilot
	}
	// Longest first, so a name inside another one doesn't leave the rest.
	list := slices.SortedFunc(maps.Keys(names), func(a, b string) int { return len(b) - len(a) })
	var words []*regexp.Regexp
	for _, w := range list {
		exact := regexp.QuoteMeta(w)
		switch n := len([]rune(w)); {
		case n >= 5:
			words = append(words, regexp.MustCompile(`(?i)()`+exact+`()`))
		case n >= 2:
			// Short names only as whole words, so "Main" doesn't eat "Domain".
			words = append(words, regexp.MustCompile(`(?i)(^|[^\pL\pN])`+exact+`($|[^\pL\pN])`))
		}
	}
	return func(s string) string { return scrubText(s, words) }
}

func scrubText(s string, private []*regexp.Regexp) string {
	for _, w := range private {
		// Twice, because two hits that share one space can't both match at once.
		s = w.ReplaceAllString(w.ReplaceAllString(s, "${1}"+removed+"${2}"), "${1}"+removed+"${2}")
	}
	s = webLink.ReplaceAllString(s, "<link>")
	s = wholePaths(s)
	s = maskQuotes(s)
	s = email.ReplaceAllString(s, removed)
	s = jwt.ReplaceAllString(s, removed)
	s = longWord.ReplaceAllStringFunc(s, func(w string) string {
		// Tokens and ids mix letters and digits. A long function name with a
		// digit goes too, which is no great loss.
		if strings.ContainsAny(w, "0123456789") && strings.ContainsAny(strings.ToLower(w), "abcdefghijklmnopqrstuvwxyz") {
			return removed
		}
		return w
	})
	s = discordID.ReplaceAllString(s, removed)
	s = ip4.ReplaceAllString(s, "<address>")
	s = maybeIP6.ReplaceAllStringFunc(s, func(w string) string {
		if _, err := netip.ParseAddr(strings.TrimRight(w, ".:")); err == nil && strings.ContainsAny(w, "0123456789") {
			return "<address>"
		}
		return w
	})
	return hostName.ReplaceAllStringFunc(s, func(w string) string {
		if notHosts[strings.ToLower(hostName.FindStringSubmatch(w)[1])] {
			return w
		}
		return "<address>"
	})
}

// wholePaths replaces paths on this PC. A name already taken out of a path left
// "<removed>" in it, which would end the path early, so it is put aside first.
func wholePaths(s string) string {
	const mark = "\x01"
	s = strings.ReplaceAll(s, removed, mark)
	s = userPath.ReplaceAllString(s, "user://<path>")
	s = localPath.ReplaceAllString(s, "<path>")
	s = unixPath.ReplaceAllString(s, "<path>")
	return strings.ReplaceAll(s, mark, removed)
}

// maskQuotes takes out quoted text unless it is code or a file of the game.
func maskQuotes(s string) string {
	inWord := func(i int) bool { // is the character at i part of a word?
		r, _ := utf8.DecodeRuneInString(s[i:])
		return unicode.IsLetter(r) || unicode.IsDigit(r)
	}
	var out strings.Builder
	for i := 0; i < len(s); i++ {
		q := s[i]
		before, _ := utf8.DecodeLastRuneInString(s[:i])
		if (q != '"' && q != '\'') || unicode.IsLetter(before) || unicode.IsDigit(before) {
			out.WriteByte(q) // not a quote, or an apostrophe
			continue
		}
		end := i + 1
		for end < len(s) && (s[end] != q || (end+1 < len(s) && inWord(end+1))) {
			end++
		}
		text := s[i+1 : end]
		word := ""
		if m := lastWord.FindStringSubmatch(s[:i]); m != nil {
			word = strings.ToLower(m[1])
		}
		if !codeAfter[word] && !strings.HasPrefix(text, "res://") {
			text = removed
		}
		out.WriteByte(q)
		out.WriteString(text)
		if end < len(s) {
			out.WriteByte(q)
		}
		i = end
	}
	return out.String()
}

// pcFacts is the little a report says about the PC.
type pcFacts struct{ windows, graphics, memory string }
