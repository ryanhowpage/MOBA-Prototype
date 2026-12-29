//go:build !windows && studio

// Off Windows the Spectator app's page runs in any browser, without the
// launcher's part. Not a product: it is for trying the page and OBS on a build
// machine (stream/platform_other.go says how to name that OBS).
//
//	go run -tags studio . DIR [-play]
package main

import (
	"fmt"
	"log"
	"os"
	"path/filepath"
	"slices"

	"relaylauncher/stream"
)

func main() {
	exe, _ := os.Executable()
	dir := os.Args[1]
	if err := os.MkdirAll(dir, 0o700); err != nil {
		log.Fatal(err)
	}
	studio, err := stream.New(stream.Options{Dir: dir, OldDir: filepath.Join(dir, "old"), Exe: exe, Play: slices.Contains(os.Args[2:], "-play")})
	if err == nil {
		err = studio.Listen()
	}
	if err != nil {
		log.Fatal(err)
	}
	fmt.Println(studio.URL())
	studio.Run(func(err error) { log.Print(err) })
	select {}
}
