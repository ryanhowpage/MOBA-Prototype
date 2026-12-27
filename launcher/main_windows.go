//go:build windows

package main

import (
	"encoding/json"
	"os"
	"path/filepath"
	"unsafe"

	webview2 "github.com/jchv/go-webview2"
	"golang.org/x/sys/windows"
)

// The page is laid out at this size (ui.html) and scaled to the window.
const pageWidth, pageHeight = 1120, 680

const webview2Download = "https://go.microsoft.com/fwlink/p/?LinkId=2124703"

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
		// No WebView2 runtime (rare on Windows 10/11): send them to Microsoft's installer.
		ans := message(appTitle()+" needs Microsoft Edge WebView2, which is missing on this PC.\n\nOpen Microsoft's download page now?", windows.MB_YESNO|windows.MB_ICONWARNING)
		if ans == 6 { // IDYES
			openPath(webview2Download)
		}
		return
	}
	defer w.Destroy()
	prop, _ := windows.UTF16PtrFromString(key)
	hwnd := uintptr(w.Window())
	user32.NewProc("SetPropW").Call(hwnd, uintptr(unsafe.Pointer(prop)), 1)
	defer user32.NewProc("RemovePropW").Call(hwnd, uintptr(unsafe.Pointer(prop)))
	w.SetSize(width, height, webview2.HintFixed)
	centerWindow(uintptr(w.Window()))

	app.push = func(v View) {
		b, _ := json.Marshal(v)
		w.Dispatch(func() { w.Eval("window.render && render(" + string(b) + ")") })
	}
	w.Bind("launcherSignIn", func() { go app.signIn(openPath) })
	w.Bind("launcherCancelSignIn", func() { go app.cancelSignIn() })
	w.Bind("launcherSignOut", func() { go app.signOut() })
	w.Bind("launcherProfile", func() { go app.profile(false, "") })
	w.Bind("launcherRename", func(name string) { go app.profile(true, name) })
	w.Bind("launcherView", func() View { return app.View() })
	w.Bind("launcherPick", func(id string) { go app.Pick(id) })
	w.Bind("launcherPress", func() { go app.Press() })
	w.Bind("launcherVerify", func() { go app.Verify() })
	w.Bind("launcherCode", func(code string) { go app.EnterCode(code) })
	w.Bind("launcherCrashSend", func(id, note string, never bool) { go app.SendCrash(id, note, never) })
	w.Bind("launcherCrashSkip", func(id string, never bool) { go app.SkipCrash(id, never) })
	w.Bind("launcherOpenFolder", func() { openPath(app.InstallDir()) })
	w.Bind("launcherLink", func(name string) {
		if url := links[name]; url != "" {
			openPath(url)
		}
	})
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

var user32 = windows.NewLazySystemDLL("user32.dll")

type rect struct{ Left, Top, Right, Bottom int32 }

// workArea is the main screen without its taskbar.
func workArea() (r rect, ok bool) {
	const getWorkArea = 0x30 // SPI_GETWORKAREA
	n, _, _ := user32.NewProc("SystemParametersInfoW").Call(getWorkArea, 0, uintptr(unsafe.Pointer(&r)), 0)
	return r, n != 0
}

// windowSize is the page's size on this screen: grown by the Windows display
// scale, and shrunk (keeping its shape) when the desktop is too small for it.
func windowSize() (int, int) {
	scale := 1.0
	if f := user32.NewProc("GetDpiForSystem"); f.Find() == nil {
		if dpi, _, _ := f.Call(); dpi > 0 {
			scale = float64(dpi) / 96
		}
	}
	fit := scale
	if r, ok := workArea(); ok {
		// Leave room for the window's title bar and borders.
		fit = min(fit, (float64(r.Right-r.Left)-20*scale)/pageWidth, (float64(r.Bottom-r.Top)-48*scale)/pageHeight)
	}
	return int(pageWidth * fit), int(pageHeight * fit)
}

// centerWindow puts the window, title bar included, in the middle of the
// desktop, so its bottom row is never behind the taskbar.
func centerWindow(hwnd uintptr) {
	area, ok := workArea()
	var win rect
	if n, _, _ := user32.NewProc("GetWindowRect").Call(hwnd, uintptr(unsafe.Pointer(&win))); !ok || n == 0 {
		return
	}
	x := area.Left + (area.Right-area.Left-(win.Right-win.Left))/2
	y := area.Top + max(0, (area.Bottom-area.Top-(win.Bottom-win.Top))/2)
	const noSizeNoZOrderNoActivate = 0x1 | 0x4 | 0x10
	user32.NewProc("SetWindowPos").Call(hwnd, 0, uintptr(x), uintptr(y), 0, 0, noSizeNoZOrderNoActivate)
}

func message(text string, flags uint32) int32 {
	t, _ := windows.UTF16PtrFromString(text)
	c, _ := windows.UTF16PtrFromString(appTitle())
	r, _ := windows.MessageBox(0, t, c, flags)
	return r
}

func fatal(text string) {
	message(text, windows.MB_OK|windows.MB_ICONERROR)
	os.Exit(1)
}

func openPath(p string) {
	verb, _ := windows.UTF16PtrFromString("open")
	target, _ := windows.UTF16PtrFromString(p)
	windows.ShellExecute(0, verb, target, nil, nil, windows.SW_SHOWNORMAL)
}
