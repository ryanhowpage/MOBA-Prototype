//go:build windows

package main

import (
	_ "embed"
	"encoding/json"
	"os"
	"path/filepath"

	webview2 "github.com/jchv/go-webview2"
	"golang.org/x/sys/windows"
)

//go:embed ui.html
var uiHTML string

const webview2Download = "https://go.microsoft.com/fwlink/p/?LinkId=2124703"

func main() {
	exe, err := os.Executable()
	if err != nil {
		fatal("Could not find the launcher's own folder.")
	}
	dir := filepath.Dir(exe)
	app := NewApp(dir)

	dataPath := filepath.Join(os.Getenv("LOCALAPPDATA"), "RyansRelayLauncher")
	w := webview2.NewWithOptions(webview2.WebViewOptions{
		DataPath:  dataPath,
		AutoFocus: true,
		WindowOptions: webview2.WindowOptions{
			Title:  "Ryan's Relay Launcher " + Version,
			Width:  900,
			Height: 580,
			IconId: 1,
			Center: true,
		},
	})
	if w == nil {
		// No WebView2 runtime (rare on Windows 10/11): send them to Microsoft's installer.
		ans := message("Ryan's Relay Launcher needs Microsoft Edge WebView2, which is missing on this PC.\n\nOpen Microsoft's download page now?", windows.MB_YESNO|windows.MB_ICONWARNING)
		if ans == 6 { // IDYES
			openPath(webview2Download)
		}
		return
	}
	defer w.Destroy()
	w.SetSize(900, 580, webview2.HintFixed)

	app.push = func(v View) {
		b, _ := json.Marshal(v)
		w.Dispatch(func() { w.Eval("window.render && render(" + string(b) + ")") })
	}
	w.Bind("launcherSignIn", func() { go app.signIn(openPath) })
	w.Bind("launcherCancelSignIn", app.cancelSignIn)
	w.Bind("launcherSignOut", func() { go app.signOut() })
	w.Bind("launcherProfile", func() { go app.profile(false, "") })
	w.Bind("launcherRename", func(name string) { go app.profile(true, name) })
	w.Bind("launcherView", func() View { return app.View() })
	w.Bind("launcherPick", func(id string) { go app.Pick(id) })
	w.Bind("launcherPress", func() { go app.Press() })
	w.Bind("launcherVerify", func() { go app.Verify() })
	w.Bind("launcherCode", func(code string) { go app.EnterCode(code) })
	w.Bind("launcherOpenFolder", func() { openPath(app.InstallDir()) })
	w.SetHtml(uiHTML)
	go func() {
		if app.Start(true) {
			w.Dispatch(func() { w.Terminate() })
		}
	}()
	w.Run()
}

func message(text string, flags uint32) int32 {
	t, _ := windows.UTF16PtrFromString(text)
	c, _ := windows.UTF16PtrFromString("Ryan's Relay Launcher")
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
