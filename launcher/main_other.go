//go:build !windows && !studio

// Off Windows the launcher has no window: it runs the same update logic from
// the command line, which is how the tests drive it.
//
//	relaylauncher [-dir DIR] [-channel beta] [-check] [-no-launch]
package main

import (
	"flag"
	"fmt"
	"os"
	"path/filepath"
)

func main() {
	exe, _ := os.Executable()
	dir := flag.String("dir", filepath.Dir(exe), "launcher folder (games go in DIR/games)")
	channel := flag.String("channel", "beta", "main or beta")
	check := flag.Bool("check", false, "only report what would download")
	noLaunch := flag.Bool("no-launch", false, "update but don't start the game")
	flag.Parse()
	app := NewApp(*dir)
	c := app.channels[*channel]
	if c == nil {
		fmt.Fprintln(os.Stderr, "unknown channel", *channel)
		os.Exit(2)
	}
	if err := c.Check(nil); err != nil {
		fmt.Fprintln(os.Stderr, "check:", err)
		os.Exit(1)
	}
	fmt.Printf("%s: installed %q, server %q, %d files / %d bytes to download\n",
		*channel, c.State().Version, c.Manifest.Version, len(c.Needed), c.NeededBytes)
	if *check {
		return
	}
	if c.UpdateNeeded() {
		if err := c.Update(nil); err != nil {
			fmt.Fprintln(os.Stderr, "update:", err)
			os.Exit(1)
		}
		fmt.Println("updated to", c.State().Version)
	}
	if !*noLaunch {
		if err := c.Launch(); err != nil {
			fmt.Fprintln(os.Stderr, "launch:", err)
			os.Exit(1)
		}
	}
}
