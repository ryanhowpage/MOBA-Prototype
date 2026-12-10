package main

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"io/fs"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"sync"
	"time"
)

// cdn is where generated DEV pages are downloaded from. The repository is
// private, so CI uploads them to the update bucket under a private path and
// sets this at build time with -ldflags "-X main.cdn=<url ending in />".
// Empty (a local build) means the app only shows its built-in pages.
var cdn = ""

type entry struct {
	SHA256 string
	Size   int64
}
type manifest struct {
	Commit string
	Files  map[string]entry
}
type snapshot struct {
	Dir, Commit, ETag string
	At                time.Time
}
type cache struct {
	root, source string
	client       *http.Client
	update       sync.Mutex
	mu           sync.RWMutex
	current      snapshot
}

func atomicWrite(path string, data []byte) error {
	f, err := os.CreateTemp(filepath.Dir(path), ".write-*")
	if err != nil {
		return err
	}
	defer os.Remove(f.Name())
	if _, err = f.Write(data); err == nil {
		err = f.Sync()
	}
	closeErr := f.Close()
	if err != nil {
		return err
	}
	if closeErr != nil {
		return closeErr
	}
	return os.Rename(f.Name(), path)
}

func (c *cache) activate(dir string, next snapshot) error {
	next.Dir = filepath.Base(dir)
	data, err := json.Marshal(next)
	if err != nil {
		return err
	}
	c.mu.Lock()
	defer c.mu.Unlock()
	if err = atomicWrite(filepath.Join(c.root, "current.json"), data); err != nil {
		return err
	}
	old := c.current.Dir
	c.current = next
	if old != "" && old != next.Dir {
		os.RemoveAll(filepath.Join(c.root, old))
	}
	return nil
}

func (c *cache) start(seed fs.FS) error {
	if err := os.MkdirAll(c.root, 0700); err != nil {
		return err
	}
	state, err := os.ReadFile(filepath.Join(c.root, "current.json"))
	if err == nil {
		if err = json.Unmarshal(state, &c.current); err != nil {
			return err
		}
		if !filepath.IsLocal(c.current.Dir) || filepath.Base(c.current.Dir) != c.current.Dir || !strings.HasPrefix(c.current.Dir, "copy-") {
			return fmt.Errorf("invalid saved page directory")
		}
		_, err = os.Stat(filepath.Join(c.root, c.current.Dir, "board", "index.html"))
		return err
	}
	if !os.IsNotExist(err) {
		return err
	}
	dir, err := os.MkdirTemp(c.root, "copy-")
	if err != nil {
		return err
	}
	defer func() {
		if err != nil {
			os.RemoveAll(dir)
		}
	}()
	if err = os.CopyFS(dir, seed); err != nil {
		return err
	}
	var m struct {
		Commit string
		Built  time.Time `json:"built_at"`
	}
	data, err := fs.ReadFile(seed, "manifest.json")
	if err != nil {
		return err
	}
	if err = json.Unmarshal(data, &m); err != nil {
		return err
	}
	err = c.activate(dir, snapshot{Commit: m.Commit, At: m.Built})
	return err
}

func (c *cache) serve(w http.ResponseWriter, r *http.Request) {
	c.mu.RLock()
	defer c.mu.RUnlock()
	http.FileServer(http.Dir(filepath.Join(c.root, c.current.Dir))).ServeHTTP(w, r)
}
func verified(data []byte, e entry) bool {
	hash := sha256.Sum256(data)
	return int64(len(data)) == e.Size && hex.EncodeToString(hash[:]) == e.SHA256
}
func (c *cache) syncPages() (bool, error) {
	c.update.Lock()
	defer c.update.Unlock()
	if c.source == "" {
		return false, fmt.Errorf("this build has no update address (local build)")
	}
	req, err := http.NewRequest("GET", c.source+"manifest.json", nil)
	if err != nil {
		return false, err
	}
	old := c.current
	if old.ETag != "" {
		req.Header.Set("If-None-Match", old.ETag)
	}
	resp, err := c.client.Do(req)
	if err != nil {
		return false, err
	}
	defer resp.Body.Close()
	if resp.StatusCode == 304 && old.ETag != "" {
		return false, nil
	}
	if resp.StatusCode != 200 {
		return false, fmt.Errorf("manifest: %s", resp.Status)
	}
	var m manifest
	if err = json.NewDecoder(io.LimitReader(resp.Body, 2<<20)).Decode(&m); err != nil {
		return false, err
	}
	if !regexp.MustCompile("^[a-f0-9]{40}$").MatchString(m.Commit) {
		return false, fmt.Errorf("invalid DEV commit")
	}
	for _, tab := range tabs {
		if _, ok := m.Files[tab.path+"/index.html"]; !ok {
			return false, fmt.Errorf("missing %s", tab.label)
		}
	}
	dir, err := os.MkdirTemp(c.root, "copy-")
	if err != nil {
		return false, err
	}
	published := false
	defer func() {
		if !published {
			os.RemoveAll(dir)
		}
	}()
	for name, e := range m.Files {
		local, err := filepath.Localize(name)
		if err != nil || !filepath.IsLocal(local) || name == "." || e.Size < 0 || e.Size > 64<<20 {
			return false, fmt.Errorf("invalid manifest entry %q", name)
		}
		data, err := os.ReadFile(filepath.Join(c.root, old.Dir, local))
		if err != nil || !verified(data, e) {
			u := url.URL{Path: name}
			res, err := c.client.Get(c.source + u.EscapedPath())
			if err != nil {
				return false, err
			}
			data, err = io.ReadAll(io.LimitReader(res.Body, e.Size+1))
			res.Body.Close()
			if res.StatusCode != 200 || err != nil || !verified(data, e) {
				return false, fmt.Errorf("could not verify %s", name)
			}
		}
		dest := filepath.Join(dir, local)
		if err = os.MkdirAll(filepath.Dir(dest), 0700); err != nil {
			return false, err
		}
		if err = os.WriteFile(dest, data, 0600); err != nil {
			return false, err
		}
	}
	err = c.activate(dir, snapshot{Commit: m.Commit, ETag: resp.Header.Get("ETag"), At: time.Now()})
	published = err == nil
	return published, err
}
