//go:build !windows

// Off Windows the app has no window: it opens one replay from the command
// line, which is how it is tested.
package main

import (
	"fmt"
	"os"
	"path/filepath"
	"time"
)

func main() {
	if len(os.Args) != 2 {
		fmt.Fprintln(os.Stderr, "usage: replays FILE.rrep")
		os.Exit(2)
	}
	exe, _ := os.Executable()
	app := NewApp(filepath.Dir(exe))
	app.OpenFile(os.Args[1])
	v := app.View()
	fmt.Println(v.Status)
	if v.Bad {
		os.Exit(1)
	}
	for open := true; open; time.Sleep(200 * time.Millisecond) {
		app.mu.Lock()
		open = app.playing != nil
		app.mu.Unlock()
	}
	fmt.Println(app.View().Status)
}
