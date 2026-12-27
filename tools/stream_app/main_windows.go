package main

import (
	"errors"
	"fmt"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"time"

	webview "github.com/jchv/go-webview2"
	"golang.org/x/sys/windows"
)

const appName = "Relay Stream"

func message(s string, style uint32) int32 {
	title, _ := windows.UTF16PtrFromString(appName)
	msg, _ := windows.UTF16PtrFromString(s)
	v, _ := windows.MessageBox(0, msg, title, style)
	return v
}

func main() {
	if err := run(); err != nil {
		message(err.Error(), windows.MB_ICONERROR)
	}
}

func run() error {
	name, _ := windows.UTF16PtrFromString(`Local\RelayStream`)
	lock, err := windows.CreateMutex(nil, false, name)
	if lock != 0 {
		defer windows.CloseHandle(lock)
	}
	if err == windows.ERROR_ALREADY_EXISTS {
		return errors.New("Relay Stream is already open")
	}
	if err != nil {
		return err
	}
	base, err := os.UserCacheDir()
	if err != nil {
		return err
	}
	dir := filepath.Join(base, "RelayStream")
	host := fmt.Sprintf("127.0.0.1:%d", appPort)
	listener, err := net.Listen("tcp4", host)
	if err != nil {
		return fmt.Errorf("Another program is using port %d, which Relay Stream needs: %w", appPort, err)
	}
	defer listener.Close()
	e := newEngine(filepath.Join(dir, "settings.json"), "http://"+host)
	// The Stream Deck plugin opens the app from here.
	if exe, err := os.Executable(); err == nil {
		os.MkdirAll(dir, 0o700)
		os.WriteFile(filepath.Join(dir, "app-path.txt"), []byte(exe), 0o600)
	}
	feed, err := listenFeed(e.onPacket)
	if err != nil {
		message("The game's live info can't come in, because another program is using its port. Everything else works.", windows.MB_ICONWARNING)
	} else {
		defer feed.Close()
	}
	server := http.Server{ReadHeaderTimeout: 5 * time.Second, Handler: e.handler(host)}
	go server.Serve(listener)
	defer server.Close()
	e.hotkey = watchHotkey(func() {
		if err := e.hide(); err != nil {
			message("The screen is NOT hidden: "+err.Error(), windows.MB_ICONERROR|windows.MB_SYSTEMMODAL)
		}
	})
	go e.run()
	go e.runCards(cardsURL)

	os.Setenv("WEBVIEW2_DEFAULT_BACKGROUND_COLOR", "FF0B0F1A")
	w := webview.NewWithOptions(webview.WebViewOptions{DataPath: filepath.Join(dir, "webview"), AutoFocus: true, WindowOptions: webview.WindowOptions{Title: appName, Width: 1240, Height: 880, IconId: 1, Center: true}})
	if w == nil {
		if message("Relay Stream needs Microsoft Edge WebView2. Open Microsoft's download page?", windows.MB_YESNO|windows.MB_ICONWARNING) == 6 {
			openTarget("https://go.microsoft.com/fwlink/p/?LinkId=2124703")
		}
		return nil
	}
	defer w.Destroy()
	w.Navigate("http://" + host)
	w.Run()
	return nil
}
