package main

import (
	"os"
	"path/filepath"
	"testing"
	"testing/fstest"
)

func TestStartRepairsSavedPages(t *testing.T) {
	seed := fstest.MapFS{
		"manifest.json":    {Data: []byte(`{"commit":"built-in"}`)},
		"board/index.html": {Data: []byte("board")},
	}
	for _, state := range []string{"broken", `{"Dir":"copy-missing"}`, `{"Dir":"../other"}`} {
		c := cache{root: t.TempDir()}
		if err := os.WriteFile(filepath.Join(c.root, "current.json"), []byte(state), 0600); err != nil {
			t.Fatal(err)
		}
		if err := c.start(seed); err != nil {
			t.Fatal(err)
		}
		reopened := cache{root: c.root}
		if err := reopened.start(nil); err != nil || reopened.current.Commit != "built-in" {
			t.Fatalf("reopen: %+v %v", reopened.current, err)
		}
	}
}

func TestOfflineSameFiles(t *testing.T) {
	c := cache{root: t.TempDir()}
	for _, year := range []string{"2025", "2027", "2026"} {
		seed := fstest.MapFS{
			"manifest.json":    {Data: []byte(`{"commit":"` + year + `","built_at":"` + year + `-01-01T00:00:00Z"}`)},
			"board/index.html": {Data: []byte(year)},
		}
		if err := c.start(seed); err != nil {
			t.Fatal(err)
		}
	}
	got, err := os.ReadFile(filepath.Join(c.root, c.current.Dir, "board/index.html"))
	if err != nil || string(got) != "2027" || c.current.Commit != "2027" {
		t.Fatal(string(got), c.current, err)
	}
}
