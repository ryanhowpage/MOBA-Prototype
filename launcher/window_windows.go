package main

import (
	"encoding/json"
	"os"
	"unsafe"

	webview2 "github.com/jchv/go-webview2"
	"golang.org/x/sys/windows"
)

// What the launcher's window (main_windows.go) and the Spectator app's
// (studio_windows.go) share.

const webview2Download = "https://go.microsoft.com/fwlink/p/?LinkId=2124703"

// noWebView is for the rare Windows 10/11 without the WebView2 runtime: it
// sends them to Microsoft's installer.
func noWebView() {
	ans := message(appTitle()+" needs Microsoft Edge WebView2, which is missing on this PC.\n\nOpen Microsoft's download page now?", windows.MB_YESNO|windows.MB_ICONWARNING)
	if ans == 6 { // IDYES
		openPath(webview2Download)
	}
}

// bind lets the page call the app, and the app send its view to the page.
func bind(w webview2.WebView, app *App) {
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
}

// displayScale is Windows's display scale, 1 for 100%.
func displayScale() float64 {
	if f := user32.NewProc("GetDpiForSystem"); f.Find() == nil {
		if dpi, _, _ := f.Call(); dpi > 0 {
			return float64(dpi) / 96
		}
	}
	return 1
}

var user32 = windows.NewLazySystemDLL("user32.dll")

type rect struct{ Left, Top, Right, Bottom int32 }

// workArea is the main screen without its taskbar.
func workArea() (r rect, ok bool) {
	const getWorkArea = 0x30 // SPI_GETWORKAREA
	n, _, _ := user32.NewProc("SystemParametersInfoW").Call(getWorkArea, 0, uintptr(unsafe.Pointer(&r)), 0)
	return r, n != 0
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
