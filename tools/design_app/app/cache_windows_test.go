package main

import (
	"crypto/sha256"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"testing/fstest"
	"time"
)

func TestSyncDiffAndRollback(t *testing.T) {
	root := t.TempDir()
	files := map[string]entry{}
	contents := map[string]string{}
	for _, tab := range tabs {
		contents[tab.path+"/index.html"] = tab.label
	}
	contents["rework/voyagers.json"] = "new"
	for name, value := range contents {
		files[name] = entry{fmt.Sprintf("%x", sha256.Sum256([]byte(value))), int64(len(value))}
	}
	m := manifest{strings.Repeat("a", 40), files}
	corrupt, drops := true, 0
	var requests []string
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		name := strings.TrimPrefix(r.URL.Path, "/")
		if name == "manifest.json" {
			if r.Header.Get("If-None-Match") == "v2" {
				w.WriteHeader(304)
				return
			}
			w.Header().Set("ETag", "v2")
			json.NewEncoder(w).Encode(m)
			return
		}
		requests = append(requests, name)
		if drops > 0 {
			drops--
			w.WriteHeader(503)
			return
		}
		if corrupt {
			fmt.Fprint(w, "bad")
		} else {
			fmt.Fprint(w, contents[name])
		}
	}))
	defer srv.Close()
	c := cache{root: root, source: srv.URL + "/", client: srv.Client(), current: snapshot{Dir: "copy-initial", ETag: "v1"}}
	old := filepath.Join(root, c.current.Dir)
	for name, value := range contents {
		path := filepath.Join(old, name)
		if err := os.MkdirAll(filepath.Dir(path), 0700); err != nil {
			t.Fatal(err)
		}
		if name == "rework/voyagers.json" {
			value = "old"
		}
		if err := os.WriteFile(path, []byte(value), 0600); err != nil {
			t.Fatal(err)
		}
	}
	if err := os.WriteFile(filepath.Join(old, "obsolete"), nil, 0600); err != nil {
		t.Fatal(err)
	}
	if changed, err := c.syncPages(); changed || err == nil {
		t.Fatal("accepted incorrect hash")
	}
	if c.current.ETag != "v1" {
		t.Fatal("advanced state after failed sync")
	}
	data, err := os.ReadFile(filepath.Join(old, "rework", "voyagers.json"))
	if err != nil || string(data) != "old" {
		t.Fatal("lost original copy")
	}
	corrupt = false
	drops = 3
	if changed, err := c.syncPages(); changed || err == nil || drops != 0 {
		t.Fatal("kept trying a file that never arrives", err)
	}
	drops = 2 // the third try gets the file
	requests = nil
	if ok, err := c.syncPages(); !ok || err != nil {
		t.Fatal(err)
	}
	if len(requests) != 3 || requests[2] != "rework/voyagers.json" {
		t.Fatalf("downloads %v", requests)
	}
	if _, err = os.Stat(filepath.Join(root, c.current.Dir, "obsolete")); !os.IsNotExist(err) {
		t.Fatal("retained obsolete page")
	}
	if ok, err := c.syncPages(); ok || err != nil {
		t.Fatal("304", err)
	}
}

func TestSendToTemporaryMailbox(t *testing.T) {
	root := t.TempDir()
	mailbox := t.TempDir()
	inbox := filepath.Join(mailbox, "agents", "inbox", "claude")
	if err := os.MkdirAll(inbox, 0700); err != nil {
		t.Fatal(err)
	}
	cfg, _ := json.Marshal(config{mailbox})
	if err := os.WriteFile(filepath.Join(root, "config.json"), cfg, 0600); err != nil {
		t.Fatal(err)
	}
	b := relay{root: root}
	for i := 0; i < 2; i++ {
		if i == 1 {
			if err := os.WriteFile(filepath.Join(mailbox, ".relay-local"), []byte(time.Now().String()), 0600); err != nil {
				t.Fatal(err)
			}
		}
		payload := `{"kind":"item-rework","body":"ITEM REWORK\nRelease timing: Two Weeks\nReview this item."}`
		if i == 1 {
			payload = `{"kind":"planned-voyager","subject":"Payload","body":"PLANNED VOYAGER: Payload\nRelease timing: Two Weeks\nQ: Paint."}`
		}
		req := httptest.NewRequest("POST", "/api/send-to-claude", strings.NewReader(payload))
		response := httptest.NewRecorder()
		b.send(response, req)
		expected := "Saved"
		if i == 1 {
			expected = "Sent to Claude"
		}
		if response.Code != 200 || !strings.HasPrefix(response.Body.String(), expected) {
			t.Fatal(response.Body.String())
		}
	}
	entries, err := os.ReadDir(inbox)
	if err != nil || len(entries) != 2 {
		t.Fatal("missing relay deliveries", err)
	}
	for _, e := range entries {
		data, err := os.ReadFile(filepath.Join(inbox, e.Name()))
		if err != nil {
			t.Fatal(err)
		}
		history, err := os.ReadFile(filepath.Join(root, "sent", e.Name()))
		subject := "Item Rework"
		if strings.Contains(e.Name(), "planned-voyager") {
			subject = "Planned Voyager Payload"
		}
		if err != nil || string(history) != string(data) || !strings.Contains(string(data), "subject: Design request (Two Weeks): "+subject+"\n") {
			t.Fatal("invalid relay history")
		}
	}
}

func TestOfflineUpgrade(t *testing.T) {
	seed := fstest.MapFS{
		"manifest.json":    {Data: []byte(`{"commit":"built","built_at":"2026-12-01T00:00:00Z"}`)},
		"board/index.html": {Data: []byte("built")},
		"new/index.html":   {Data: []byte("added")},
	}
	for _, year := range []int{2025, 2027} {
		c := cache{root: t.TempDir()}
		dir := filepath.Join(c.root, "copy-saved")
		if err := os.MkdirAll(filepath.Join(dir, "board"), 0700); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(filepath.Join(dir, "board/index.html"), []byte("saved"), 0600); err != nil {
			t.Fatal(err)
		}
		if err := c.activate(dir, snapshot{Commit: "saved", ETag: "old", At: time.Date(year, 1, 1, 0, 0, 0, 0, time.UTC)}); err != nil {
			t.Fatal(err)
		}
		if err := c.start(seed); err != nil {
			t.Fatal(err)
		}
		want := "built"
		if year == 2027 {
			want = "saved"
		}
		for name, expected := range map[string]string{"board/index.html": want, "new/index.html": "added"} {
			got, err := os.ReadFile(filepath.Join(c.root, c.current.Dir, name))
			if err != nil || string(got) != expected || c.current.Commit != want || c.current.ETag != "" {
				t.Fatal(year, name, string(got), err, c.current)
			}
		}
		before := c.current.Dir
		if err := c.start(seed); err != nil || c.current.Dir != before {
			t.Fatal("replaced complete copy", err)
		}
	}
}

// DEV can drop a page or picture that this build still holds. Putting it back
// at every start would make every start download and reload the pages.
func TestSyncedCopyStaysAsSynced(t *testing.T) {
	seed := fstest.MapFS{
		"manifest.json":     {Data: []byte(`{"commit":"built","built_at":"2026-12-01T00:00:00Z"}`)},
		"board/index.html":  {Data: []byte("built")},
		"art/retired.webp":  {Data: []byte("old")},
		"review/index.html": {Data: []byte("review")},
	}
	c := cache{root: t.TempDir()}
	if err := c.start(seed); err != nil {
		t.Fatal(err)
	}
	// What a sync leaves behind: a new copy without the retired picture.
	dir := filepath.Join(c.root, "copy-synced")
	for _, name := range []string{"board", "review"} {
		if err := os.MkdirAll(filepath.Join(dir, name), 0700); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(filepath.Join(dir, name, "index.html"), []byte("synced"), 0600); err != nil {
			t.Fatal(err)
		}
	}
	if err := c.activate(dir, snapshot{Commit: "synced", ETag: "v2", At: time.Now(), Seed: c.current.Seed}); err != nil {
		t.Fatal(err)
	}
	again := cache{root: c.root}
	if err := again.start(seed); err != nil || again.current.Dir != "copy-synced" || again.current.ETag != "v2" {
		t.Fatal("a synced copy was changed", again.current, err)
	}
	// A lost tab still comes back.
	os.Remove(filepath.Join(dir, "review", "index.html"))
	if err := again.start(seed); err != nil {
		t.Fatal(err)
	}
	if got, _ := os.ReadFile(filepath.Join(c.root, again.current.Dir, "review", "index.html")); string(got) != "review" {
		t.Fatalf("lost tab: %q", got)
	}
}

func TestFailedRepairStillOpens(t *testing.T) {
	seed := fstest.MapFS{
		"manifest.json":    {Data: []byte(`{"commit":"built","built_at":"2026-12-01T00:00:00Z"}`)},
		"board/index.html": {Data: []byte("built")},
		"new/index.html":   {Data: []byte("added")},
	}
	c := cache{root: t.TempDir()}
	dir := filepath.Join(c.root, "copy-saved")
	// A folder sits where the new page should go.
	for _, name := range []string{"board", "new/index.html"} {
		if err := os.MkdirAll(filepath.Join(dir, name), 0700); err != nil {
			t.Fatal(err)
		}
	}
	if err := os.WriteFile(filepath.Join(dir, "board/index.html"), []byte("saved"), 0600); err != nil {
		t.Fatal(err)
	}
	if err := c.activate(dir, snapshot{Commit: "saved", At: time.Now()}); err != nil {
		t.Fatal(err)
	}
	if err := c.start(seed); err != nil || c.current.Dir != "copy-saved" {
		t.Fatal("a usable copy did not open", c.current, err)
	}
}
