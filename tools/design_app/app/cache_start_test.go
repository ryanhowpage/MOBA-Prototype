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
