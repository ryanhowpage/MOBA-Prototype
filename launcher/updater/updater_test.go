package updater

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"reflect"
	"slices"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

// bucket is a fake update server: objects by hash plus one manifest per channel.
type bucket struct {
	objects   map[string][]byte
	manifests map[string]*Manifest
	gets      atomic.Int64
	corrupt   string // serve this object damaged
}

func newBucket() *bucket {
	return &bucket{objects: map[string][]byte{}, manifests: map[string]*Manifest{}}
}

func (b *bucket) publish(channel, version string, files map[string]string) {
	m := &Manifest{Format: 1, Channel: channel, Version: version, Exe: "Game.exe",
		Notes: []Note{{Title: "Notes " + version}}}
	for p, content := range files {
		sum := sha256.Sum256([]byte(content))
		h := hex.EncodeToString(sum[:])
		b.objects[h] = []byte(content)
		m.Files = append(m.Files, File{Path: p, Size: int64(len(content)), SHA256: h})
	}
	b.manifests[channel] = m
}

func (b *bucket) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	p := strings.TrimPrefix(r.URL.Path, "/")
	if strings.HasPrefix(p, "channels/") && strings.HasSuffix(p, "/manifest.json") {
		ch := strings.Split(p, "/")[1]
		if m := b.manifests[ch]; m != nil {
			json.NewEncoder(w).Encode(m)
			return
		}
		http.NotFound(w, r)
		return
	}
	if strings.HasPrefix(p, "objects/") {
		parts := strings.Split(p, "/")
		data, ok := b.objects[parts[len(parts)-1]]
		if !ok {
			http.NotFound(w, r)
			return
		}
		b.gets.Add(1)
		if parts[len(parts)-1] == b.corrupt {
			data = append([]byte("X"), data[1:]...)
		}
		w.Write(data)
		return
	}
	http.NotFound(w, r)
}

func setup(t *testing.T) (*bucket, *Channel) {
	b := newBucket()
	srv := httptest.NewServer(b)
	t.Cleanup(srv.Close)
	return b, &Channel{ID: "beta", BaseURL: srv.URL + "/", InstallDir: filepath.Join(t.TempDir(), "beta")}
}

func read(t *testing.T, c *Channel, p string) string {
	b, err := os.ReadFile(filepath.Join(c.InstallDir, p))
	if err != nil {
		t.Fatalf("read %s: %v", p, err)
	}
	return string(b)
}

func mustUpdate(t *testing.T, c *Channel) {
	t.Helper()
	if err := c.Check(); err != nil {
		t.Fatal(err)
	}
	if err := c.Update(nil); err != nil {
		t.Fatal(err)
	}
}

func TestWrongChannel(t *testing.T) {
	b, c := setup(t)
	b.publish("vtest", "preview", map[string]string{"Game.exe": "preview"})
	b.manifests["beta"] = b.manifests["vtest"]
	if err := c.Check(); err == nil || c.Manifest != nil || c.UpdateNeeded() {
		t.Fatal("wrong channel became installable")
	}
}

func TestFreshInstallThenIncrementalUpdate(t *testing.T) {
	b, c := setup(t)
	b.publish("beta", "v1", map[string]string{"Game.exe": "exe-v1", "data/a.pck": "aaaa", "data/b.txt": "bbbb", "old.txt": "gone soon"})
	mustUpdate(t, c)
	if c.State().Version != "v1" || read(t, c, "data/a.pck") != "aaaa" || read(t, c, "old.txt") != "gone soon" {
		t.Fatal("v1 not installed right")
	}
	if _, err := os.Stat(filepath.Join(c.InstallDir, Staging)); !os.IsNotExist(err) {
		t.Fatal("staging folder left behind")
	}
	// A file the game made (settings) must survive updates.
	os.WriteFile(filepath.Join(c.InstallDir, "settings.cfg"), []byte("mine"), 0o644)

	b.publish("beta", "v2", map[string]string{"Game.exe": "exe-v2", "data/a.pck": "aaaa", "data/b.txt": "bbbb", "new.txt": "hi"})
	b.gets.Store(0)
	if err := c.Check(); err != nil {
		t.Fatal(err)
	}
	if len(c.Needed) != 2 {
		t.Fatalf("want 2 changed files (Game.exe, new.txt), got %v", c.Needed)
	}
	if err := c.Update(nil); err != nil {
		t.Fatal(err)
	}
	if b.gets.Load() != 2 {
		t.Fatalf("downloaded %d objects, want 2", b.gets.Load())
	}
	if read(t, c, "Game.exe") != "exe-v2" || read(t, c, "new.txt") != "hi" || read(t, c, "settings.cfg") != "mine" {
		t.Fatal("v2 not installed right")
	}
	if _, err := os.Stat(filepath.Join(c.InstallDir, "old.txt")); !os.IsNotExist(err) {
		t.Fatal("file dropped from the build was not removed")
	}
	if err := c.Check(); err != nil || c.UpdateNeeded() {
		t.Fatalf("should be up to date: %v %v", err, c.Needed)
	}
}

// blockedUpdate updates from v1 to v2 with something in the way of the last
// file, and checks that the whole of v1 is back and that v2 installs later
// without downloading again.
func blockedUpdate(t *testing.T, block func(c *Channel) (free func())) {
	b, c := setup(t)
	b.publish("beta", "v1", map[string]string{"Game.exe": "exe", "Game.pck": "code-v1", "packs/models.pck": "models-v1", "gone.txt": "old"})
	mustUpdate(t, c)
	free := block(c)
	b.publish("beta", "v2", map[string]string{"Game.exe": "exe", "Game.pck": "code-v2", "copy.pck": "code-v2", "new.txt": "new", "packs/models.pck": "models-v2", "zz/last.pck": "last"})
	files := b.manifests["beta"].Files
	slices.SortFunc(files, func(x, y File) int { return strings.Compare(x.Path, y.Path) })
	if err := c.Check(); err != nil {
		t.Fatal(err)
	}
	if err := c.Update(nil); err == nil {
		t.Fatal("the update should have failed")
	}
	if c.State().Version != "v1" || read(t, c, "Game.pck") != "code-v1" || read(t, c, "gone.txt") != "old" {
		t.Fatal("v1 is not back")
	}
	for _, p := range []string{"copy.pck", "new.txt"} {
		if _, err := os.Stat(filepath.Join(c.InstallDir, p)); !os.IsNotExist(err) {
			t.Fatalf("%s of v2 was left behind", p)
		}
	}
	free()
	if read(t, c, "packs/models.pck") != "models-v1" {
		t.Fatal("the pack of v1 is not back")
	}
	b.gets.Store(0)
	mustUpdate(t, c)
	if b.gets.Load() != 0 {
		t.Fatalf("downloaded %d files again", b.gets.Load())
	}
	if read(t, c, "Game.pck") != "code-v2" || read(t, c, "copy.pck") != "code-v2" || read(t, c, "packs/models.pck") != "models-v2" || read(t, c, "zz/last.pck") != "last" {
		t.Fatal("v2 not installed right")
	}
	if _, err := os.Stat(filepath.Join(c.InstallDir, Staging)); !os.IsNotExist(err) {
		t.Fatal("staging folder left behind")
	}
}

func TestFailedUpdateKeepsTheOldBuild(t *testing.T) {
	blockedUpdate(t, func(c *Channel) func() {
		// A file where the new build needs a folder.
		stray := filepath.Join(c.InstallDir, "zz")
		os.WriteFile(stray, nil, 0o644)
		return func() { os.Remove(stray) }
	})
}

func TestTamperedLocalFileIsRepaired(t *testing.T) {
	b, c := setup(t)
	b.publish("beta", "v1", map[string]string{"Game.exe": "exe-v1", "x.dat": "1234"})
	mustUpdate(t, c)
	os.WriteFile(filepath.Join(c.InstallDir, "x.dat"), []byte("9999"), 0o644) // same size
	if err := c.Check(); err != nil || len(c.Needed) != 1 {
		t.Fatalf("damaged file not spotted: %v %v", err, c.Needed)
	}
	if err := c.Update(nil); err != nil || read(t, c, "x.dat") != "1234" {
		t.Fatal("damaged file not repaired")
	}
}

// A copied or restored games folder has new dates on the same files. Reading
// them once is enough, but a changed file is never taken for a restored one.
func TestNewDatesAreSaved(t *testing.T) {
	for name, check := range map[string]func(*Channel) error{
		"Check":  func(c *Channel) error { return c.Check() },
		"Verify": func(c *Channel) error { return c.Verify(nil) },
	} {
		b, c := setup(t)
		b.publish("beta", "v1", map[string]string{"Game.exe": "exe-v1", "x.dat": "1234"})
		mustUpdate(t, c)
		installed := c.State()
		earlier := time.Now().Add(-time.Hour)
		for p := range installed.Files {
			os.Chtimes(filepath.Join(c.InstallDir, p), earlier, earlier)
		}
		os.WriteFile(filepath.Join(c.InstallDir, "x.dat"), []byte("9999"), 0o644) // same size
		if err := check(c); err != nil || len(c.Needed) != 1 || c.Needed[0].Path != "x.dat" {
			t.Fatalf("%s: %v %v", name, err, c.Needed)
		}
		saved := c.State()
		if got, want := saved.Files["Game.exe"].MTime, earlier.UnixNano(); got != want {
			t.Errorf("%s: saved date %d, want %d", name, got, want)
		}
		if saved.Files["x.dat"] != installed.Files["x.dat"] {
			t.Errorf("%s: a damaged file's date was saved", name)
		}
		saved.Files, installed.Files = nil, nil
		if !reflect.DeepEqual(saved, installed) {
			t.Errorf("%s: record changed: %+v -> %+v", name, installed, saved)
		}
	}
}

func TestDamagedDownloadIsRejected(t *testing.T) {
	b, c := setup(t)
	b.publish("beta", "v1", map[string]string{"Game.exe": "exe-v1"})
	b.corrupt = b.manifests["beta"].Files[0].SHA256
	if err := c.Check(); err != nil {
		t.Fatal(err)
	}
	err := c.Update(nil)
	if err == nil || !strings.Contains(err.Error(), "damaged") {
		t.Fatalf("want damaged error, got %v", err)
	}
	if c.State().Version != "" {
		t.Fatal("a failed update must not record an install")
	}
}

func TestNotPublished(t *testing.T) {
	_, c := setup(t)
	c.ID = "main"
	if err := c.Check(); err != ErrNotPublished {
		t.Fatalf("want ErrNotPublished, got %v", err)
	}
}

func TestChannelsInstallSideBySide(t *testing.T) {
	b, beta := setup(t)
	main := &Channel{ID: "main", BaseURL: beta.BaseURL, InstallDir: filepath.Join(filepath.Dir(beta.InstallDir), "main")}
	b.publish("beta", "b1", map[string]string{"Game.exe": "beta"})
	b.publish("main", "m1", map[string]string{"Game.exe": "main"})
	mustUpdate(t, beta)
	mustUpdate(t, main)
	if read(t, beta, "Game.exe") != "beta" || read(t, main, "Game.exe") != "main" {
		t.Fatal("channels overwrote each other")
	}
}

func TestUnsafeManifestsAreRefused(t *testing.T) {
	bad := []string{"../evil.exe", "/etc/x", "C:/x", "a\\b", "a//b", "./a", ".staging/x", ".relay-install.json", "a/../b"}
	for _, p := range bad {
		if SafePath(p) {
			t.Errorf("%q should be unsafe", p)
		}
	}
	for _, p := range []string{"Game.exe", "data/a.pck", "x/y/z.txt"} {
		if !SafePath(p) {
			t.Errorf("%q should be safe", p)
		}
	}
	b, c := setup(t)
	b.publish("beta", "v1", map[string]string{"Game.exe": "x"})
	b.manifests["beta"].Files = append(b.manifests["beta"].Files, File{Path: "../../outside", Size: 1, SHA256: strings.Repeat("a", 64)})
	if err := c.Check(); err == nil || !strings.Contains(err.Error(), "broken") {
		t.Fatalf("unsafe manifest accepted: %v", err)
	}
}

func TestNoUpdateWhileGameRuns(t *testing.T) {
	if _, err := os.Stat("/bin/sleep"); err != nil {
		t.Skip("needs /bin/sleep")
	}
	b, c := setup(t)
	script := "#!/bin/sh\nsleep 5\n"
	b.publish("beta", "v1", map[string]string{"Game.exe": script})
	mustUpdate(t, c)
	os.Chmod(filepath.Join(c.InstallDir, "Game.exe"), 0o755)
	if err := c.Launch(); err != nil {
		t.Fatal(err)
	}
	defer func() { c.proc.Kill() }()
	b.publish("beta", "v2", map[string]string{"Game.exe": script + "# v2\n"})
	if err := c.Check(); err != nil {
		t.Fatal(err)
	}
	if err := c.Update(nil); err == nil || !strings.Contains(err.Error(), "close the") {
		t.Fatalf("update ran while the game was running: %v", err)
	}
	if c.State().Version != "v1" {
		t.Fatal("install changed while running")
	}
}

func TestLauncherDownloadIdle(t *testing.T) {
	for _, mode := range []string{"headers", "body", "slow"} {
		t.Run(mode, func(t *testing.T) {
			srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				for i := range 6 {
					if mode == "headers" || (mode == "body" && i == 1) {
						select {
						case <-r.Context().Done():
						case <-time.After(3 * time.Second):
						}
						return
					}
					w.Write([]byte("x"))
					w.(http.Flusher).Flush()
					time.Sleep(100 * time.Millisecond)
				}
			}))
			defer srv.Close()
			sum := sha256.Sum256([]byte("xxxxxx"))
			c := Channel{BaseURL: srv.URL + "/", downloadIdle: 350 * time.Millisecond}
			start := time.Now()
			err := c.DownloadObject(File{SHA256: hex.EncodeToString(sum[:]), Size: 6}, filepath.Join(t.TempDir(), "update"))
			if (err == nil) != (mode == "slow") || time.Since(start) > 2*time.Second {
				t.Fatalf("%s: %v after %s", mode, err, time.Since(start))
			}
		})
	}
}

func TestCaseOnlyRename(t *testing.T) {
	b, c := setup(t)
	b.publish("beta", "1", map[string]string{"Game.exe": "game", "Data/Map.pck": "old"})
	mustUpdate(t, c)
	b.publish("beta", "2", map[string]string{"Game.exe": "game", "data/map.pck": "new"})
	mustUpdate(t, c)
	if read(t, c, "data/map.pck") != "new" {
		t.Fatal("case-only rename lost new file")
	}
}

func TestFailedLauncherStartRestoresOld(t *testing.T) {
	exe := filepath.Join(t.TempDir(), "app.exe")
	for path, body := range map[string]string{exe: "original", exe + ".new": "invalid executable"} {
		if err := os.WriteFile(path, []byte(body), 0600); err != nil {
			t.Fatal(err)
		}
	}
	if ok, err := replaceLauncher(exe, exe+".new"); ok || err == nil {
		t.Fatal("unexpected start")
	}
	if data, err := os.ReadFile(exe); err != nil || string(data) != "original" {
		t.Fatal("original missing", err)
	}
	if _, err := os.Stat(exe + ".old"); !os.IsNotExist(err) {
		t.Fatal("backup left behind")
	}
}
