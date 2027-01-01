//go:build windows

package main

import (
	"embed"
	"encoding/base64"
	"encoding/json"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"
	"unsafe"

	webview2 "github.com/jchv/go-webview2"
	"golang.org/x/sys/windows"

	"relaylauncher/internal/instance"
	"relaylauncher/updater"
)

const (
	appTitle              = "The Relay Replays"
	pageWidth, pageHeight = 920, 640
	webview2Download      = "https://go.microsoft.com/fwlink/p/?LinkId=2124703"
)

//go:embed ui.html
var uiHTML string

//go:embed assets/*
var assets embed.FS

func pageHTML() string {
	html := uiHTML
	for name, mime := range map[string]string{"inter.woff2": "font/woff2", "chakra-petch-bold.woff2": "font/woff2", "logo.svg": "image/svg+xml"} {
		b, err := assets.ReadFile("assets/" + name)
		if err != nil {
			panic(err) // embedded, so only a build mistake gets here
		}
		html = strings.ReplaceAll(html, "{{"+name+"}}", "data:"+mime+";base64,"+base64.StdEncoding.EncodeToString(b))
	}
	return html
}

func main() {
	exe, err := os.Executable()
	if err != nil {
		message("Could not find the app's own folder.", windows.MB_OK|windows.MB_ICONERROR)
		os.Exit(1)
	}
	dir := filepath.Dir(exe)
	// The replacement process starts in the exe folder, and the existing
	// window may have started anywhere. Resolve drops in the sender.
	var drop string
	if len(os.Args) > 1 {
		drop, err = filepath.Abs(os.Args[1])
		if err != nil {
			message("Could not locate the replay.", windows.MB_OK|windows.MB_ICONERROR)
			return
		}
		os.Args[1] = drop
	}
	key := instance.Key("replays", dir)
	wait := uint32(3000)
	// SelfUpdate renames the running exe before starting its replacement
	// with the original file argument. Only that handoff needs to wait.
	if _, err := os.Stat(exe + ".old"); drop != "" && os.IsNotExist(err) {
		wait = 0
	}
	release, err := instance.Claim(key, wait)
	if err != nil {
		message("Could not check whether Replays is open.", windows.MB_OK|windows.MB_ICONERROR)
		return
	}
	if release == nil {
		instance.Focus(key)
		if drop != "" && !forwardDrop(key, drop) {
			message("Open this replay from the Replays window once it finishes starting.", windows.MB_OK|windows.MB_ICONINFORMATION)
		}
		return
	}
	defer release()
	app := NewApp(dir)
	updater.CleanOldLauncher()
	// RELAY_NO_SELF_UPDATE keeps this exe, to try one before it is released.
	if os.Getenv("RELAY_NO_SELF_UPDATE") == "" {
		if restarting, _ := updater.SelfUpdate(app.base, "replays", 8*time.Second); restarting {
			return
		}
	}
	w := webview2.NewWithOptions(webview2.WebViewOptions{
		DataPath:  filepath.Join(os.Getenv("LOCALAPPDATA"), "RelayReplays"),
		AutoFocus: true,
		WindowOptions: webview2.WindowOptions{
			Title: appTitle + " " + Version, Width: uint(scaled(pageWidth)), Height: uint(scaled(pageHeight)), IconId: 1, Center: true,
		},
	})
	if w == nil {
		if message("The Relay Replays needs Microsoft Edge WebView2, which is missing on this PC.\n\nOpen Microsoft's download page now?", windows.MB_YESNO|windows.MB_ICONWARNING) == 6 {
			open, _ := windows.UTF16PtrFromString("open")
			page, _ := windows.UTF16PtrFromString(webview2Download)
			windows.ShellExecute(0, open, page, nil, nil, windows.SW_SHOWNORMAL)
		}
		return
	}
	defer w.Destroy()
	app.push = func(v View) {
		b, _ := json.Marshal(v)
		w.Dispatch(func() { w.Eval("window.render && render(" + string(b) + ")") })
	}
	w.Bind("appView", func() View { return app.View() })
	w.Bind("appWatch", func(id string) { go app.Watch(id) })
	w.Bind("appCode", func(code string, attempt int) {
		go func() {
			if app.EnterCode(code) {
				w.Dispatch(func() { w.Eval("window.codeAccepted(" + strconv.Itoa(attempt) + ")") })
			}
		}()
	})
	w.Bind("appRefresh", func() { go app.Refresh() })
	w.Bind("appDelete", func() { go app.DeleteVersions() })
	hwnd := uintptr(w.Window())
	defer instance.Mark(hwnd, key)()
	w.Bind("appOpen", func() {
		if p := chooseReplay(hwnd); p != "" {
			go app.OpenFile(p)
		}
	})
	w.SetHtml(pageHTML())
	ready := make(chan struct{})
	go func() {
		defer close(ready)
		app.Refresh()
		if drop != "" {
			app.OpenFile(drop)
		}
	}()
	go receiveDrops(key, func(path string) {
		<-ready
		app.OpenFile(path)
	})
	w.Run()
}

var user32 = windows.NewLazySystemDLL("user32.dll")

func scaled(n int) int {
	if f := user32.NewProc("GetDpiForSystem"); f.Find() == nil {
		if dpi, _, _ := f.Call(); dpi > 0 {
			return n * int(dpi) / 96
		}
	}
	return n
}

func message(text string, flags uint32) int32 {
	t, _ := windows.UTF16PtrFromString(text)
	c, _ := windows.UTF16PtrFromString(appTitle)
	r, _ := windows.MessageBox(0, t, c, flags)
	return r
}

// openFileName is Win32's OPENFILENAMEW.
type openFileName struct {
	size                      uint32
	owner, instance           uintptr
	filter, customFilter      *uint16
	maxCustom, filterIndex    uint32
	file                      *uint16
	maxFile                   uint32
	fileTitle                 *uint16
	maxFileTitle              uint32
	initialDir, title         *uint16
	flags                     uint32
	fileOffset, fileExtension uint16
	defExt                    *uint16
	custData, hook            uintptr
	templateName              *uint16
	reserved1                 uintptr
	reserved2, flagsEx        uint32
}

// chooseReplay asks for a .rrep file, or returns "".
func chooseReplay(owner uintptr) string {
	const explorer, fileMustExist, noChangeDir = 0x80000, 0x1000, 0x8
	file := make([]uint16, 32768)
	filter := append(windows.StringToUTF16("Relay replays (*.rrep)"), append(windows.StringToUTF16("*.rrep"), 0)...)
	title, _ := windows.UTF16PtrFromString("Open A Replay File")
	o := openFileName{owner: owner, filter: &filter[0], file: &file[0], maxFile: uint32(len(file)), title: title,
		flags: explorer | fileMustExist | noChangeDir}
	o.size = uint32(unsafe.Sizeof(o))
	ok, _, _ := windows.NewLazySystemDLL("comdlg32.dll").NewProc("GetOpenFileNameW").Call(uintptr(unsafe.Pointer(&o)))
	if ok == 0 {
		return ""
	}
	return windows.UTF16ToString(file)
}
