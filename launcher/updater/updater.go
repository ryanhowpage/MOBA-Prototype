// Package updater keeps one channel's install (Main or BETA) in step with the
// update server.
//
// The server is a plain static file host (an object storage bucket):
//
//	channels/<channel>/manifest.json  what the channel's build is made of
//	objects/<ab>/<sha256>             every file, stored once by its hash
//	launcher/latest.json              the newest launcher (self-update)
//	spectator/latest.json             the newest Spectator app (self-update)
//
// tools/launcher_publish.py uploads the objects first and the manifest last,
// so a launcher never sees a manifest whose files are missing.
//
// Each install lives in its own folder with a .relay-install.json recording
// what was installed. An update downloads only files whose hash changed, into
// .staging, checks each one's size and SHA-256, and only then moves them into
// place. Nothing is touched while that channel's game is running. Files the
// launcher never installed (settings, replays, logs) are never deleted.
package updater

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/exec"
	"path"
	"path/filepath"
	"runtime"
	"slices"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"syscall"
	"time"
)

const (
	StateFile = ".relay-install.json"
	Staging   = ".staging"
	parallel  = 3
	retries   = 3

	// One connection can get stuck far below what the player's line can do. A
	// game download below slowSpeed for a whole slowWindow continues on a new
	// one, at most slowSwitches times a file: a slow line gains nothing by it.
	slowSpeed     = 1_000_000 // bytes a second
	slowWindow    = 15 * time.Second
	slowSwitches  = 3
	silentWindows = 4 // with nothing at all: longer, so a short Wi-Fi drop passes
)

// ErrNotPublished means the channel has no manifest on the server yet.
var ErrNotPublished = errors.New("not published yet")

// File is one entry of a manifest.
type File struct {
	Path   string `json:"path"`
	Size   int64  `json:"size"`
	SHA256 string `json:"sha256"`
}

// Note is one patch notes entry shown in the launcher.
type Note struct {
	Title string   `json:"title"`
	Date  string   `json:"date"`
	Notes []string `json:"notes"`
	Patch string   `json:"patch,omitempty"`
}

// News is the build's news page, made from its patch notes when it is
// published (tools/launcher_news.py). Builds published without one still
// have Notes.
type News struct {
	Headline string        `json:"headline"`
	Patch    string        `json:"patch"`
	Date     string        `json:"date"`
	Features []NewsFeature `json:"features"`
	Voyagers []NewsVoyager `json:"voyagers"` // newest Voyagers, newest first
	Hero     []NewsVoyager `json:"hero"`     // Voyagers in the art strip
}

// NewsFeature is one line of the "What's New" column.
type NewsFeature struct {
	Title string `json:"title"`
	Text  string `json:"text"`
}

// NewsVoyager is a Voyager with splash art. Image is the SHA-256 of a
// picture stored under objects/ like any other file.
type NewsVoyager struct {
	Name  string `json:"name"`
	Title string `json:"title,omitempty"`
	Image string `json:"image"`
}

// Manifest describes one published build of a channel.
type Manifest struct {
	Format    int      `json:"format"`
	Channel   string   `json:"channel"`
	Version   string   `json:"version"`
	Published string   `json:"published"`
	Exe       string   `json:"exe"`
	Args      []string `json:"args"`
	Features  []string `json:"features,omitempty"` // what this build can do that older ones can't
	Notes     []Note   `json:"notes"`
	News      *News    `json:"news,omitempty"`
	Files     []File   `json:"files"`
}

type installedFile struct {
	SHA256 string `json:"sha256"`
	Size   int64  `json:"size"`
	MTime  int64  `json:"mtime"`
}

// State is the install record kept in each channel folder.
type State struct {
	Version string                   `json:"version"`
	Exe     string                   `json:"exe"`
	Args    []string                 `json:"args"`
	Channel string                   `json:"channel"`
	Files   map[string]installedFile `json:"files"`
}

// Progress reports download progress: bytes done of total, and a status line.
type Progress func(done, total int64, text string)

// Channel is one installable version of the game.
type Channel struct {
	ID           string // "main", "beta" or "vtest"
	Path         string // folder under channels/ on the server; "" means ID. BETA lives at beta-<tester code>.
	BaseURL      string // server address, ending in "/"
	InstallDir   string
	ExtraArgs    []string // passed to the game after its own arguments
	Client       *http.Client
	downloadIdle time.Duration // self-update only; no total download limit
	slowWindow   time.Duration // for tests; 0 means the usual slowWindow
	// Started and Exited, when set, are told about every game Launch starts:
	// just before it can end, and with its exit code once it has.
	Started func(c *Channel)
	Exited  func(c *Channel, code int)

	Manifest    *Manifest // set by Check
	Needed      []File    // files Check found missing or changed
	NeededBytes int64

	mu       sync.Mutex
	proc     *os.Process
	switched atomic.Pointer[http.Client] // replaces a client whose connection got stuck
}

// ServerPath is the channel's folder under channels/ on the server.
func (c *Channel) ServerPath() string {
	if c.Path != "" {
		return c.Path
	}
	return c.ID
}

// BetaPath is where the BETA build lives for a tester code. The code keeps
// BETA private: without it the manifest can't be found (the bucket can't be
// listed), and every file is stored under its unguessable hash.
func BetaPath(code string) string { return "beta-" + code }

// VoyagerTestPath is where the Voyager Test build lives for a tester code:
// unreleased Voyagers on top of DEV, unlocked by the same code as DEV.
func VoyagerTestPath(code string) string { return "vtest-" + code }

// ValidCode reports whether a tester code is well formed (letters, digits, dashes).
func ValidCode(code string) bool {
	if len(code) < 6 || len(code) > 40 {
		return false
	}
	for _, r := range code {
		if !(r >= 'a' && r <= 'z' || r >= '0' && r <= '9' || r == '-') {
			return false
		}
	}
	return true
}

// Label is the channel's name for players.
func Label(id string) string {
	if id == "beta" {
		return "DEV BUILD"
	}
	if id == "vtest" {
		return "Voyager Test"
	}
	return "Main"
}

// BuildName names the channel's build in a sentence: "DEV BUILD" already
// says build, so it isn't doubled ("the DEV BUILD build").
func BuildName(id string) string {
	if id == "beta" {
		return "DEV BUILD"
	}
	if id == "vtest" {
		return "Voyager Test build"
	}
	return "Main build"
}

func (c *Channel) client() *http.Client {
	if fresh := c.switched.Load(); fresh != nil {
		return fresh
	}
	if c.Client != nil {
		return c.Client
	}
	return fileAwareClient
}

// recordMu keeps a check that saves new file dates from undoing the record of
// an update that finished meanwhile: they run on separate Channel values.
var recordMu sync.Mutex

// State reads the install record (empty when nothing is installed).
func (c *Channel) State() State {
	recordMu.Lock()
	defer recordMu.Unlock()
	return c.readState()
}

func (c *Channel) readState() State {
	var s State
	b, err := os.ReadFile(filepath.Join(c.InstallDir, StateFile))
	if err == nil {
		_ = json.Unmarshal(b, &s)
	}
	return s
}

// writeState replaces the install record. Call it holding recordMu.
func (c *Channel) writeState(s State) error {
	b, _ := json.MarshalIndent(s, "", "\t")
	tmp := filepath.Join(c.InstallDir, StateFile+".tmp")
	if err := os.WriteFile(tmp, b, 0o644); err != nil {
		return fmt.Errorf("could not write the install record: %v", err)
	}
	if err := os.Rename(tmp, filepath.Join(c.InstallDir, StateFile)); err != nil {
		return fmt.Errorf("could not write the install record: %v", err)
	}
	return nil
}

// saveDates records the new dates of files whose contents are still what was
// installed (a copied or restored folder), so the next Check trusts them. If
// it can't, that Check only reads them again.
func (c *Channel) saveDates(dated map[string]installedFile) {
	if len(dated) == 0 {
		return
	}
	recordMu.Lock()
	defer recordMu.Unlock()
	s := c.readState()
	changed := false
	for p, f := range dated {
		if s.Files[p].SHA256 == f.SHA256 {
			s.Files[p], changed = f, true
		}
	}
	if changed {
		_ = c.writeState(s)
	}
}

// InstalledExe is the full path of the installed game, or "".
func (c *Channel) InstalledExe() string {
	s := c.State()
	if s.Exe == "" {
		return ""
	}
	return filepath.Join(c.InstallDir, filepath.FromSlash(s.Exe))
}

// Running reports whether this channel's game is running: either we started
// it and it hasn't exited, or its exe is locked (Windows refuses to open a
// running exe for writing).
func (c *Channel) Running() bool {
	c.mu.Lock()
	p := c.proc
	c.mu.Unlock()
	if p != nil {
		return true
	}
	exe := c.InstalledExe()
	if exe == "" {
		return false
	}
	return fileLocked(exe)
}

// Check fetches the channel's manifest and works out which files need
// downloading. Files untouched since install are trusted from the record.
func (c *Channel) Check() error { return c.check(nil, true) }

// Verify is Check without trusting the install record: it re-hashes every
// installed file, so damaged or edited files show up in Needed.
func (c *Channel) Verify(progress Progress) error { return c.check(progress, false) }

func (c *Channel) check(progress Progress, trustRecord bool) error {
	c.Manifest, c.Needed, c.NeededBytes = nil, nil, 0
	if c.BaseURL == "" {
		return errors.New("no update server is set up yet")
	}
	var m Manifest
	if err := c.FetchJSON("channels/"+c.ServerPath()+"/manifest.json", &m); err != nil {
		return err
	}
	if m.Channel != c.ID {
		return fmt.Errorf("expected %s manifest, got %q", c.ID, m.Channel)
	}
	return c.compare(&m, progress, trustRecord)
}

// CheckBuild is Check against a build the caller already has the manifest of,
// in place of the one the channel serves now (the Replays app's old builds).
func (c *Channel) CheckBuild(m *Manifest) error {
	c.Manifest, c.Needed, c.NeededBytes = nil, nil, 0
	return c.compare(m, nil, true)
}

// compare works out which of m's files are missing or changed here.
func (c *Channel) compare(m *Manifest, progress Progress, trustRecord bool) error {
	if err := Validate(m); err != nil {
		return fmt.Errorf("the %s on the server is broken (%v)", BuildName(c.ID), err)
	}
	if progress != nil {
		progress(0, 0, "Checking installed files...")
	}
	record := c.State().Files
	dated := map[string]installedFile{}
	for i, f := range m.Files {
		if progress != nil {
			progress(int64(i), int64(len(m.Files)), "Verifying "+f.Path)
		}
		known := record[f.Path]
		found, ok := c.fileMatches(f, known, trustRecord)
		if !ok {
			c.Needed = append(c.Needed, f)
			c.NeededBytes += f.Size
		} else if known.SHA256 == f.SHA256 && known != found {
			dated[f.Path] = found
		}
	}
	c.saveDates(dated)
	c.Manifest = m
	return nil
}

// UpdateNeeded reports whether the last Check found anything to install.
func (c *Channel) UpdateNeeded() bool {
	if c.Manifest == nil {
		return false
	}
	s := c.State()
	return len(c.Needed) > 0 || s.Version != c.Manifest.Version || s.Exe != c.Manifest.Exe
}

// Update downloads, verifies and installs what Check found.
func (c *Channel) Update(progress Progress) error {
	if c.Manifest == nil {
		return errors.New("nothing to install")
	}
	if c.Running() {
		return fmt.Errorf("close the %s game first: files are never swapped while it runs", Label(c.ID))
	}
	staging := filepath.Join(c.InstallDir, Staging)
	if err := os.MkdirAll(staging, 0o755); err != nil {
		return fmt.Errorf("could not create %s: %v", staging, err)
	}
	var done atomic.Int64
	total := c.NeededBytes
	queue := make(chan File, len(c.Needed))
	seen := map[string]bool{}
	for _, f := range c.Needed {
		if !seen[f.SHA256] {
			seen[f.SHA256] = true
			queue <- f
		} else {
			total -= f.Size // the same object serves several paths
		}
	}
	close(queue)
	var wg sync.WaitGroup
	var firstErr error
	var errMu sync.Mutex
	stop := make(chan struct{})
	for i := 0; i < parallel; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for f := range queue {
				errMu.Lock()
				failed := firstErr != nil
				errMu.Unlock()
				if failed {
					return
				}
				if err := c.fetchObject(f, filepath.Join(staging, f.SHA256), &done); err != nil {
					errMu.Lock()
					if firstErr == nil {
						firstErr = err
					}
					errMu.Unlock()
				}
			}
		}()
	}
	go func() { wg.Wait(); close(stop) }()
	tick := time.NewTicker(150 * time.Millisecond)
	defer tick.Stop()
	for running := true; running; {
		select {
		case <-stop:
			running = false
		case <-tick.C:
		}
		if progress != nil {
			progress(done.Load(), total, "Downloading")
		}
	}
	if firstErr != nil {
		return firstErr
	}
	if c.Running() {
		return errors.New("the game was started during the download: close it and press the button again")
	}
	if progress != nil {
		progress(total, total, "Installing")
	}
	return c.apply(staging)
}

// launchArgs puts extra behind the build's own arguments, after the "--" that
// Godot needs before anything meant for the game.
func launchArgs(own, extra []string) []string {
	args := slices.Clone(own)
	if len(extra) == 0 {
		return args
	}
	if !slices.Contains(args, "--") {
		args = append(args, "--")
	}
	return append(args, extra...)
}

// Launch starts the installed game.
func (c *Channel) Launch(env ...string) error {
	exe := c.InstalledExe()
	if exe == "" {
		return fmt.Errorf("the %s game is not installed", Label(c.ID))
	}
	cmd := exec.Command(exe, launchArgs(c.State().Args, c.ExtraArgs)...)
	cmd.Dir = filepath.Dir(exe)
	cmd.Env = append(os.Environ(), env...)
	if err := cmd.Start(); err != nil {
		return fmt.Errorf("could not start %s: %v", filepath.Base(exe), err)
	}
	c.mu.Lock()
	c.proc = cmd.Process
	c.mu.Unlock()
	if c.Started != nil {
		c.Started(c)
	}
	go func() {
		_ = cmd.Wait()
		if c.Exited != nil {
			c.Exited(c, cmd.ProcessState.ExitCode())
		}
		c.mu.Lock()
		c.proc = nil
		c.mu.Unlock()
	}()
	return nil
}

// FetchJSON GETs BaseURL+rel and decodes it into v. A missing file returns
// ErrNotPublished.
func (c *Channel) FetchJSON(rel string, v any) error {
	url := fmt.Sprintf("%s%s?t=%d", c.BaseURL, rel, time.Now().Unix()) // bust caches
	resp, err := c.client().Get(url)
	if err != nil {
		return errors.New("could not reach the update server")
	}
	defer resp.Body.Close()
	if resp.StatusCode == 404 || resp.StatusCode == 403 {
		return ErrNotPublished
	}
	if resp.StatusCode != 200 {
		return fmt.Errorf("the update server answered %d", resp.StatusCode)
	}
	if err := json.NewDecoder(io.LimitReader(resp.Body, 32<<20)).Decode(v); err != nil {
		return errors.New("the update server sent something unreadable")
	}
	return nil
}

// DownloadObject fetches objects/<sha> to dest and checks size and hash.
func (c *Channel) DownloadObject(f File, dest string) error {
	var done atomic.Int64
	return c.fetchObject(f, dest, &done)
}

func (c *Channel) fetchObject(f File, dest string, done *atomic.Int64) error {
	// A finished download from an earlier, interrupted update still counts.
	if sum, size, err := HashFile(dest); err == nil && sum == f.SHA256 && size == f.Size {
		done.Add(f.Size)
		return nil
	}
	url := fmt.Sprintf("%sobjects/%s/%s", c.BaseURL, f.SHA256[:2], f.SHA256)
	name := f.Path
	if name == "" {
		name = "a file"
	}
	out, err := os.Create(dest)
	if err != nil {
		return writeFailure(name, err)
	}
	h := sha256.New()
	var got int64   // bytes of the file in out and h, kept when a try is cut off
	var etag string // the server's version of them; "" when the next try must start over
	var last error
	switches := 0
	var furthest int64
	for attempt := 0; attempt < retries; attempt++ {
		time.Sleep(time.Duration(attempt) * 500 * time.Millisecond)
		var stalled, resumed bool
		var slow atomic.Int32
		last = func() error {
			req, err := http.NewRequest("GET", url, nil)
			if err != nil {
				return fmt.Errorf("could not download %s (network error)", name)
			}
			ctx, cancel := context.WithCancel(req.Context())
			defer cancel()
			req = req.WithContext(ctx)
			var idle *time.Timer
			if c.downloadIdle > 0 {
				idle = time.AfterFunc(c.downloadIdle, cancel)
				defer func() { idle.Stop(); stalled = ctx.Err() != nil }()
			}
			resume := etag != "" && got > 0 && got < f.Size
			if resume {
				req.Header.Set("Range", fmt.Sprintf("bytes=%d-", got))
				req.Header.Set("If-Range", etag)
			}
			resp, err := c.client().Do(req)
			if err != nil {
				return fmt.Errorf("could not download %s (network error)", name)
			}
			defer resp.Body.Close()
			switch {
			case resume && resp.StatusCode == 206 && strings.HasPrefix(resp.Header.Get("Content-Range"), fmt.Sprintf("bytes %d-", got)):
				resumed = true
			case resp.StatusCode == 200: // the whole file
				done.Add(-got)
				got = 0
				h.Reset()
				if _, err := out.Seek(0, io.SeekStart); err != nil {
					return writeFailure(name, err)
				}
				if err := out.Truncate(0); err != nil {
					return writeFailure(name, err)
				}
				// If-Range takes only a strong ETag.
				if etag = resp.Header.Get("ETag"); strings.HasPrefix(etag, "W/") {
					etag = ""
				}
			default:
				if resp.StatusCode < 500 {
					etag = "" // it won't continue this file
				}
				return fmt.Errorf("could not download %s (HTTP %d)", name, resp.StatusCode)
			}
			var arrived atomic.Int64
			// Silence must time out even when the server cannot resume.
			if c.downloadIdle == 0 && req.URL.Scheme != "file" {
				go c.watchSpeed(ctx, cancel, &arrived, &slow, etag != "" && switches < slowSwitches)
			}
			w := io.MultiWriter(out, h, counter{done, &got, &arrived, idle, c.downloadIdle})
			_, err = io.Copy(w, io.LimitReader(resp.Body, f.Size-got+1))
			if err := downloadError(name, err, nil); err != nil {
				return err
			}
			if got != f.Size || hex.EncodeToString(h.Sum(nil)) != f.SHA256 {
				etag = ""
				return fmt.Errorf("%s came down damaged", name)
			}
			return nil
		}()
		var failure *diskError
		if last == nil || stalled || errors.As(last, &failure) {
			break
		}
		if why := slow.Load(); why != 0 {
			// The old connection is shared and stays open, so leave it behind.
			c.switched.Store(newClient())
			// Restarting at zero is not progress, even if a server
			// advertises an ETag but ignores the Range request.
			if etag != "" && got > furthest && (furthest == 0 || resumed) {
				furthest = got
				attempt = -1 // the file moved on: this was no failed try
			}
			if why == tooSlow {
				switches++
			}
		}
	}
	if err := out.Close(); last == nil {
		last = downloadError(name, nil, err)
	}
	if last != nil {
		done.Add(-got)
		os.Remove(dest)
	}
	return last
}

const (
	tooSlow = 1 + iota
	silent
)

// watchSpeed ends a download that sent too little in one slowWindow, or nothing
// in silentWindows of them, and says why in slow. With maySwitch false only
// silence counts.
func (c *Channel) watchSpeed(ctx context.Context, cancel func(), arrived *atomic.Int64, slow *atomic.Int32, maySwitch bool) {
	window := c.slowWindow
	if window == 0 {
		window = slowWindow
	}
	// Looks three times a window: a line that just dropped has a third with
	// nothing in it, and only one that kept crawling through all three counts.
	tick := time.NewTicker(window / 3)
	defer tick.Stop()
	quiet, moving := 0, 0
	var sum int64
	for {
		select {
		case <-ctx.Done():
			return
		case <-tick.C:
		}
		n := arrived.Swap(0)
		if n == 0 {
			moving, sum = 0, 0
			if quiet++; quiet < 3*silentWindows {
				continue
			}
			slow.Store(silent)
			cancel()
			return
		}
		quiet = 0
		sum += n
		if moving++; moving < 3 {
			continue
		}
		if maySwitch && float64(sum) < slowSpeed*window.Seconds() {
			slow.Store(tooSlow)
			cancel()
			return
		}
		moving, sum = 0, 0
	}
}

type diskError struct{ error }

func writeFailure(name string, err error) error {
	// Win32 ERROR_DISK_FULL and ERROR_HANDLE_DISK_FULL.
	if errors.Is(err, syscall.ENOSPC) || runtime.GOOS == "windows" && (errors.Is(err, syscall.Errno(112)) || errors.Is(err, syscall.Errno(39))) {
		return &diskError{errors.New("your disk is full")}
	}
	return &diskError{fmt.Errorf("could not write %s", name)}
}

func downloadError(name string, err, cerr error) error {
	if cerr != nil {
		return writeFailure(name, cerr)
	}
	// os.File wraps destination failures in a PathError. The source
	// (including file://) can also return a PathError, with Op "read".
	var pe *os.PathError
	if errors.As(err, &pe) && pe.Op == "write" || errors.Is(err, io.ErrShortWrite) {
		return writeFailure(name, err)
	}
	if err != nil {
		return fmt.Errorf("download of %s was cut off", name)
	}
	return nil
}

type counter struct {
	total   *atomic.Int64
	mine    *int64
	arrived *atomic.Int64 // since watchSpeed last looked
	idle    *time.Timer
	timeout time.Duration
}

func (w counter) Write(p []byte) (int, error) {
	if w.idle != nil && len(p) > 0 {
		w.idle.Reset(w.timeout)
	}
	w.total.Add(int64(len(p)))
	*w.mine += int64(len(p))
	w.arrived.Add(int64(len(p)))
	return len(p), nil
}

// HashFile returns a file's SHA-256 (hex) and size.
func HashFile(p string) (string, int64, error) {
	f, err := os.Open(p)
	if err != nil {
		return "", -1, err
	}
	defer f.Close()
	h := sha256.New()
	n, err := io.Copy(h, f)
	if err != nil {
		return "", -1, err
	}
	return hex.EncodeToString(h.Sum(nil)), n, nil
}

// Validate checks a manifest is safe to install.
func Validate(m *Manifest) error {
	if m.Format != 1 {
		return errors.New("unknown format")
	}
	if len(m.Files) == 0 {
		return errors.New("no files")
	}
	if !SafePath(m.Exe) {
		return errors.New("bad exe")
	}
	hasExe := false
	for _, f := range m.Files {
		if !SafePath(f.Path) {
			return fmt.Errorf("bad file path %q", f.Path)
		}
		if b, err := hex.DecodeString(f.SHA256); err != nil || len(b) != 32 || strings.ToLower(f.SHA256) != f.SHA256 {
			return errors.New("bad hash")
		}
		if f.Size < 0 {
			return errors.New("bad size")
		}
		if f.Path == m.Exe {
			hasExe = true
		}
	}
	if !hasExe {
		return errors.New("exe not in files")
	}
	return nil
}

// SafePath reports whether a manifest path stays inside the install folder.
func SafePath(p string) bool {
	if p == "" || strings.ContainsAny(p, "\\:\x00") || strings.HasPrefix(p, "/") {
		return false
	}
	for _, part := range strings.Split(p, "/") {
		if part == "" || part == "." || part == ".." {
			return false
		}
	}
	first := strings.ToLower(strings.Split(p, "/")[0])
	return first != strings.ToLower(Staging) && first != strings.ToLower(StateFile) && path.Clean(p) == p
}

// fileMatches reports whether the installed file is f, and what the record
// should say about it.
func (c *Channel) fileMatches(f File, known installedFile, trustRecord bool) (installedFile, bool) {
	full := filepath.Join(c.InstallDir, filepath.FromSlash(f.Path))
	info, err := os.Stat(full)
	if err != nil || info.IsDir() || info.Size() != f.Size {
		return installedFile{}, false
	}
	found := installedFile{SHA256: f.SHA256, Size: f.Size, MTime: info.ModTime().UnixNano()}
	// Trust the record when the file is untouched since we installed it.
	if trustRecord && known == found {
		return found, true
	}
	sum, _, err := HashFile(full)
	return found, err == nil && sum == f.SHA256
}

// apply moves staged files into place, writes the install record and removes
// files the old build had and the new one doesn't. The files it replaces wait
// in the staging folder: if one of them can't be replaced, all go back, so
// Play still starts the old build.
func (c *Channel) apply(staging string) (err error) {
	m := c.Manifest
	old := c.State().Files
	aside := filepath.Join(staging, "old")
	os.RemoveAll(aside) // left by an update that was cut off
	if err := os.MkdirAll(aside, 0o755); err != nil {
		return fmt.Errorf("could not create %s: %v", aside, err)
	}
	var undo []func()
	defer func() {
		if err != nil {
			for _, step := range slices.Backward(undo) {
				step()
			}
		}
	}()
	// Count how many paths use each object, so the last one can move it.
	uses := map[string]int{}
	for _, f := range c.Needed {
		uses[f.SHA256]++
	}
	for i, f := range c.Needed {
		dest := filepath.Join(c.InstallDir, filepath.FromSlash(f.Path))
		if err := os.MkdirAll(filepath.Dir(dest), 0o755); err != nil {
			return fmt.Errorf("could not create the folder for %s: %v", f.Path, err)
		}
		kept := filepath.Join(aside, strconv.Itoa(i))
		if err := os.Rename(dest, kept); err == nil {
			undo = append(undo, func() { os.Rename(kept, dest) })
		} else if !os.IsNotExist(err) {
			return fmt.Errorf("could not replace %s: is the game still open?", f.Path)
		}
		src := filepath.Join(staging, f.SHA256)
		uses[f.SHA256]--
		if uses[f.SHA256] == 0 {
			err = os.Rename(src, dest)
			undo = append(undo, func() { os.Rename(dest, src) })
		} else {
			err = copyFile(src, dest)
			undo = append(undo, func() { os.Remove(dest) })
		}
		if err != nil {
			return fmt.Errorf("could not write %s: %v", f.Path, err)
		}
	}
	files := map[string]installedFile{}
	for _, f := range m.Files {
		info, err := os.Stat(filepath.Join(c.InstallDir, filepath.FromSlash(f.Path)))
		if err != nil {
			return fmt.Errorf("%s is missing after the update", f.Path)
		}
		files[f.Path] = installedFile{SHA256: f.SHA256, Size: f.Size, MTime: info.ModTime().UnixNano()}
	}
	// Windows ignores this; elsewhere the game needs its exec bit.
	os.Chmod(filepath.Join(c.InstallDir, filepath.FromSlash(m.Exe)), 0o755)
	s := State{Version: m.Version, Exe: m.Exe, Args: m.Args, Channel: c.ID, Files: files}
	recordMu.Lock()
	err = c.writeState(s)
	recordMu.Unlock()
	if err != nil {
		return err
	}
	// On Windows the old spelling can still point to the newly installed file.
	var names map[string]bool
	if runtime.GOOS == "windows" {
		names = make(map[string]bool, len(files))
		for p := range files {
			names[strings.ToUpper(p)] = true
		}
	}
	for p := range old {
		if _, keep := files[p]; !keep && SafePath(p) && (names == nil || !names[strings.ToUpper(p)]) {
			os.Remove(filepath.Join(c.InstallDir, filepath.FromSlash(p)))
		}
	}
	os.RemoveAll(staging)
	c.Needed, c.NeededBytes = nil, 0
	return nil
}

func copyFile(src, dest string) error {
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()
	out, err := os.Create(dest)
	if err != nil {
		return err
	}
	if _, err := io.Copy(out, in); err != nil {
		out.Close()
		return err
	}
	return out.Close()
}

// SizeText formats a byte count for players.
func SizeText(n int64) string {
	switch {
	case n >= 1<<30:
		return fmt.Sprintf("%.1f GB", float64(n)/float64(1<<30))
	case n >= 1<<20:
		return fmt.Sprintf("%.0f MB", float64(n)/float64(1<<20))
	default:
		return fmt.Sprintf("%d KB", max(1, n>>10))
	}
}
