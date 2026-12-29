package main

import (
	"path/filepath"
	"relaylauncher/internal/instance"
	"testing"
	"time"
)

func TestForwardReplay(t *testing.T) {
	dir := t.TempDir()
	key := instance.Key("replays", dir)
	paths := make(chan string, 1)
	go receiveDrops(key, func(p string) { paths <- p })
	for _, name := range []string{"a game.rrep", "game 2.rrep"} {
		path := filepath.Join(dir, name)
		if !forwardDrop(key, path) {
			t.Fatal("could not send replay")
		}
		select {
		case got := <-paths:
			if got != path {
				t.Fatal(got)
			}
		case <-time.After(2 * time.Second):
			t.Fatal("replay was lost")
		}
	}
}
