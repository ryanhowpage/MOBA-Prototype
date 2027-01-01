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

// Where the pages come from. While the repository is private, CI builds the exe
// with the storage address instead: -ldflags "-X main.cdn=..." (tools/server_publish.py).
var cdn = "https://raw.githubusercontent.com/ryanhowpage/MOBA-Prototype/design-app-pages/"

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
	// The build whose embedded pages were last checked against this copy.
	Seed string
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

func isTab(name string) bool {
	for _, tab := range tabs {
		if name == tab.path+"/index.html" {
			return true
		}
	}
	return false
}

func (c *cache) start(seed fs.FS) (err error) {
	defer func() {
		// A usable copy opens even when adding pages to it fails, as on a full disk.
		if err != nil && c.current.Dir != "" {
			err = nil
		}
	}()
	if err = os.MkdirAll(c.root, 0700); err != nil {
		return err
	}
	state, err := os.ReadFile(filepath.Join(c.root, "current.json"))
	var saved snapshot
	if err == nil && json.Unmarshal(state, &saved) == nil &&
		filepath.IsLocal(saved.Dir) && filepath.Base(saved.Dir) == saved.Dir && strings.HasPrefix(saved.Dir, "copy-") {
		if page, err := os.Stat(filepath.Join(c.root, saved.Dir, "board", "index.html")); err == nil && page.Mode().IsRegular() {
			c.current = saved
			if seed == nil {
				return nil
			}
		}
	}
	// A damaged pointer or a cleaned-up copy can be repaired from the embedded pages.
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
	var missing []string
	savedDir := filepath.Join(c.root, c.current.Dir)
	if c.current.Dir != "" {
		// Synced copies have no manifest on disk. Check the embedded pages
		// and their assets, including tabs introduced since the last sync. Once
		// this build's pages are in, only the tabs count: DEV may have dropped
		// a page or picture since, and putting it back would undo every sync.
		checked := m.Commit != "" && c.current.Seed == m.Commit
		err = fs.WalkDir(seed, ".", func(name string, d fs.DirEntry, err error) error {
			if err != nil || d.IsDir() || name == "manifest.json" || (checked && !isTab(name)) {
				return err
			}
			info, err := os.Stat(filepath.Join(savedDir, name))
			if os.IsNotExist(err) {
				missing = append(missing, name)
				return nil
			}
			if err == nil && !info.Mode().IsRegular() {
				return fmt.Errorf("invalid cached file %q", name)
			}
			return err
		})
		if err != nil {
			return err
		}
		if len(missing) == 0 && !c.current.At.Before(m.Built) {
			if !checked {
				next := c.current
				next.Seed = m.Commit
				err = c.activate(savedDir, next)
			}
			return err
		}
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
	if c.current.Dir != "" && !c.current.At.Before(m.Built) {
		// Keep newer content. Stage missing files alongside it before
		// switching, and force the next sync to check the full manifest.
		if err = os.CopyFS(dir, os.DirFS(savedDir)); err != nil {
			return err
		}
		for _, name := range missing {
			var body []byte
			if body, err = fs.ReadFile(seed, name); err != nil {
				return err
			}
			dest := filepath.Join(dir, name)
			if err = os.MkdirAll(filepath.Dir(dest), 0700); err != nil {
				return err
			}
			if err = os.WriteFile(dest, body, 0600); err != nil {
				return err
			}
		}
		next := c.current
		next.ETag, next.Seed = "", m.Commit
		err = c.activate(dir, next)
		return err
	}
	if err = os.CopyFS(dir, seed); err != nil {
		return err
	}
	err = c.activate(dir, snapshot{Commit: m.Commit, At: m.Built, Seed: m.Commit})
	return err
}

// download fetches one file. One dropped download must not undo a whole sync, so it tries up to three times.
func (c *cache) download(name string, limit int64) (data []byte, err error) {
	u := url.URL{Path: name}
	for range 3 {
		var res *http.Response
		if res, err = c.client.Get(c.source + u.EscapedPath()); err != nil {
			continue
		}
		data, err = io.ReadAll(io.LimitReader(res.Body, limit))
		res.Body.Close()
		if res.StatusCode != 200 {
			err = fmt.Errorf("%s: %s", name, res.Status)
			if res.StatusCode < 500 {
				return nil, err
			}
		}
		if err == nil {
			return data, nil
		}
	}
	return nil, err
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
			if data, err = c.download(name, e.Size+1); err != nil {
				return false, err
			}
			if !verified(data, e) {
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
	err = c.activate(dir, snapshot{Commit: m.Commit, ETag: resp.Header.Get("ETag"), At: time.Now(), Seed: old.Seed})
	published = err == nil
	return published, err
}
