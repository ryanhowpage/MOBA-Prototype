//go:build windows && !studio

package main

import (
	"os"
	"path/filepath"
	"unsafe"

	webview2 "github.com/jchv/go-webview2"
	"golang.org/x/sys/windows"
)

// The page is laid out at this size (ui.html) and scaled to the window.
const pageWidth, pageHeight = 1120, 680

func main() {
	exe, err := os.Executable()
	if err != nil {
		fatal("Could not find the launcher's own folder.")
	}
	dir := filepath.Dir(exe)
	key := instanceKey(dir)
	release, err := claimInstance(key, 3000)
	if err != nil {
		fatal("Could not check whether this app is already open.")
	}
	if release == nil {
		focusInstance(key)
		return
	}
	defer release()
	app := NewApp(dir)

	dataPath := filepath.Join(os.Getenv("LOCALAPPDATA"), dataFolder())
	width, height := windowSize()
	w := webview2.NewWithOptions(webview2.WebViewOptions{
		DataPath:  dataPath,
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
	prop, _ := windows.UTF16PtrFromString(key)
	hwnd := uintptr(w.Window())
	user32.NewProc("SetPropW").Call(hwnd, uintptr(unsafe.Pointer(prop)), 1)
	defer user32.NewProc("RemovePropW").Call(hwnd, uintptr(unsafe.Pointer(prop)))
	w.SetSize(width, height, webview2.HintFixed)
	centerWindow(uintptr(w.Window()))

	bind(w, app)
	w.SetHtml(pageHTML())
	// -preview keeps this exe instead of updating to the published launcher,
	// so a new launcher can be tried before it is released.
	preview := len(os.Args) > 1 && os.Args[1] == "-preview"
	go func() {
		if app.Start(!preview) {
			w.Dispatch(func() { w.Terminate() })
		}
	}()
	w.Run()
}

// windowSize is the page's size on this screen: grown by the Windows display
// scale, and shrunk (keeping its shape) when the desktop is too small for it.
func windowSize() (int, int) {
	scale := displayScale()
	fit := scale
	if r, ok := workArea(); ok {
		// Leave room for the window's title bar and borders.
		fit = min(fit, (float64(r.Right-r.Left)-20*scale)/pageWidth, (float64(r.Bottom-r.Top)-48*scale)/pageHeight)
	}
	return int(pageWidth * fit), int(pageHeight * fit)
}
