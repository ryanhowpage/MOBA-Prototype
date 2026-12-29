//go:build windows && studio

package main

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"time"

	webview2 "github.com/jchv/go-webview2"
	"golang.org/x/sys/windows"

	"relaylauncher/stream"
)

// The Spectator app with its streaming half: one window whose page comes from
// the stream package, with the launcher's part of it bound in.
func main() {
	exe, err := os.Executable()
	if err != nil {
		fatal("Could not find the app's own folder.")
	}
	local := os.Getenv("LOCALAPPDATA")
	dir := filepath.Join(local, dataFolder())
	if err = os.MkdirAll(dir, 0o700); err != nil {
		fatal("Could not make the app's folder: " + err.Error())
	}
	// -preview keeps this exe instead of updating to the published one, and
	// -play turns Play on where Relay Stream was never used.
	preview, play := slices.Contains(os.Args[1:], "-preview"), slices.Contains(os.Args[1:], "-play")
	studio, err := stream.New(stream.Options{Dir: dir, OldDir: filepath.Join(local, "RelayStream"), Exe: exe, Play: play,
		Engine: filepath.Join(local, "RelayEngine", "bin", "64bit")})
	if err != nil {
		fatal(sentence(err.Error()))
	}
	if err = studio.Listen(); errors.Is(err, stream.ErrOpen) {
		message(sentence(err.Error()), windows.MB_OK|windows.MB_ICONINFORMATION)
		return
	} else if err != nil {
		fatal(sentence(err.Error()))
	}
	defer studio.Close()

	app := NewApp(filepath.Dir(exe))
	app.launchArgs = studio.GameArgs
	os.Setenv("WEBVIEW2_DEFAULT_BACKGROUND_COLOR", "FF0B0F1A")
	scale := displayScale()
	width, height := 1240*scale, 880*scale
	if r, ok := workArea(); ok {
		width = min(width, float64(r.Right-r.Left)-20*scale)
		height = min(height, float64(r.Bottom-r.Top)-48*scale)
	}
	w := webview2.NewWithOptions(webview2.WebViewOptions{
		DataPath:  dir,
		AutoFocus: true,
		WindowOptions: webview2.WindowOptions{
			Title:  appTitle() + " " + appVersion(),
			Width:  uint(width),
			Height: uint(height),
			IconId: 1,
			Center: true,
		},
	})
	if w == nil {
		noWebView()
		return
	}
	defer w.Destroy()
	w.SetSize(int(min(900*scale, width)), int(min(600*scale, height)), webview2.HintMin)
	centerWindow(uintptr(w.Window()))
	bind(w, app)
	w.Navigate(studio.URL())
	// A stream goes on in OBS while this window is closed, so an update that
	// restarts the app waits until nothing is live.
	update := !preview && testCopy == "" && !studio.OnAir()
	// Run can unpack the engine from this executable. Only then does it wait
	// until SelfUpdate has decided to keep it: a download can take minutes, and
	// OBS and the Hide Screen shortcut have to work meanwhile. Dispatch keeps
	// Run and Close serialized.
	run := func() {
		studio.Run(func(err error) {
			message("The screen is NOT hidden: "+err.Error(), windows.MB_ICONERROR|windows.MB_SYSTEMMODAL)
		})
	}
	ready := func() { w.Dispatch(run) }
	if !studio.Unpacks() {
		run()
		ready = nil
	}
	go func() {
		if app.start(update, ready) {
			w.Dispatch(func() { w.Terminate() })
		}
	}()
	// The page stops asking for pictures while nobody can see them.
	go func() {
		iconic, was := user32.NewProc("IsIconic"), false
		for range time.Tick(300 * time.Millisecond) {
			n, _, _ := iconic.Call(uintptr(w.Window()))
			if is := n != 0; is != was {
				was = is
				w.Dispatch(func() { w.Eval(fmt.Sprintf("window.minimized = %t", is)) })
			}
		}
	}()
	w.Run()
}
