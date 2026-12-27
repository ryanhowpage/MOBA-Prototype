package main

import (
	"embed"
	"encoding/json"
	"fmt"
	"html/template"
	"io/fs"
	"mime"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"time"

	webview "github.com/jchv/go-webview2"
	"golang.org/x/sys/windows"
)

//go:embed seed
var embedded embed.FS

//go:embed shell.html
var shell string

//go:embed logo.svg
var logo string

// group is the sidebar heading a tab sits under; icon is its line drawing (SVG shapes).
type tab struct{ path, label, group, icon string }

// tabs.json is shared with the iPad web shell (gen/build_pages.py reads it too).
//
//go:embed tabs.json
var tabsJSON []byte

var tabs = func() []tab {
	var rows []struct{ Path, Label, Group, Icon string }
	if err := json.Unmarshal(tabsJSON, &rows); err != nil {
		panic("tabs.json: " + err.Error())
	}
	out := make([]tab, 0, len(rows))
	for _, r := range rows {
		out = append(out, tab{r.Path, r.Label, r.Group, r.Icon})
	}
	return out
}()

// shellData fills shell.html. First marks the tab that opens a new group.
func shellData() map[string]any {
	tools := make([]map[string]any, 0, len(tabs))
	for i, t := range tabs {
		tools = append(tools, map[string]any{"Path": t.path, "Label": t.label, "Group": t.group,
			"Icon": template.HTML(t.icon), "First": i == 0 || tabs[i-1].group != t.group})
	}
	return map[string]any{"Tools": tools, "Logo": template.HTML(logo)}
}

func message(s string, style uint32) int32 {
	title, _ := windows.UTF16PtrFromString("Relay Design Tools")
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
	name, _ := windows.UTF16PtrFromString(`Local\RelayDesignTools`)
	lock, err := windows.CreateMutex(nil, false, name)
	if lock != 0 {
		defer windows.CloseHandle(lock)
	}
	if err == windows.ERROR_ALREADY_EXISTS {
		return fmt.Errorf("Relay Design Tools is already running")
	}
	if err != nil {
		return err
	}
	base, err := os.UserCacheDir()
	if err != nil {
		return err
	}
	dir := filepath.Join(base, "RelayDesignTools")
	c := cache{root: filepath.Join(dir, "pages"), source: cdn, client: &http.Client{Timeout: 30 * time.Second}}
	seed, err := fs.Sub(embedded, "seed")
	if err != nil {
		return err
	}
	if err = c.start(seed); err != nil {
		return err
	}
	var listener net.Listener
	for p := 47821; p <= 47830; p++ {
		listener, err = net.Listen("tcp4", fmt.Sprintf("127.0.0.1:%d", p))
		if err == nil {
			break
		}
	}
	if err != nil {
		return err
	}
	defer listener.Close()
	host := listener.Addr().String()
	origin := "http://" + host
	os.Setenv("WEBVIEW2_DEFAULT_BACKGROUND_COLOR", "FF0B0F1A")
	w := webview.NewWithOptions(webview.WebViewOptions{DataPath: filepath.Join(dir, "webview"), AutoFocus: true, WindowOptions: webview.WindowOptions{Title: "Relay Design Tools", Width: 1400, Height: 900, IconId: 1, Center: true}})
	if w == nil {
		if message("Relay Design Tools needs Microsoft Edge WebView2. Open Microsoft’s download page?", windows.MB_YESNO|windows.MB_ICONWARNING) == 6 {
			verb, _ := windows.UTF16PtrFromString("open")
			site, _ := windows.UTF16PtrFromString("https://go.microsoft.com/fwlink/p/?LinkId=2124703")
			windows.ShellExecute(0, verb, site, nil, nil, windows.SW_SHOWNORMAL)
		}
		return nil
	}
	defer w.Destroy()
	// A PC's registry can name these types wrongly, and browsers refuse a mislabeled stylesheet.
	mime.AddExtensionType(".css", "text/css; charset=utf-8")
	mime.AddExtensionType(".woff2", "font/woff2")
	mux := http.NewServeMux()
	ui := template.Must(template.New("shell").Parse(shell))
	labels := shellData()
	mux.HandleFunc("GET /{$}", func(rw http.ResponseWriter, r *http.Request) {
		rw.Header().Set("Content-Type", "text/html; charset=utf-8")
		ui.Execute(rw, labels)
	})
	mux.Handle("GET /pages/", http.StripPrefix("/pages", http.HandlerFunc(c.serve)))
	mux.HandleFunc("POST /api/sync", func(rw http.ResponseWriter, r *http.Request) {
		changed, err := c.syncPages()
		c.mu.RLock()
		s := c.current
		c.mu.RUnlock()
		copy := fmt.Sprintf("%s at %s", s.Commit[:min(8, len(s.Commit))], s.At.Local().Format("Jan 2, 3:04 PM"))
		status := "Synced to DEV " + copy
		if err != nil {
			status = "Offline: showing copy from " + copy + ". " + err.Error()
		}
		json.NewEncoder(rw).Encode(map[string]any{"ok": err == nil, "changed": changed, "status": status})
	})
	bridge := relay{root: dir}
	mux.HandleFunc("GET /api/bridge", func(rw http.ResponseWriter, r *http.Request) {
		_, err := bridge.mailbox()
		rw.Header().Set("Content-Type", "application/json")
		json.NewEncoder(rw).Encode(map[string]bool{"send_to_claude": err == nil})
	})
	mux.HandleFunc("POST /api/send-to-claude", bridge.send)
	server := http.Server{ReadHeaderTimeout: 5 * time.Second, Handler: http.HandlerFunc(func(rw http.ResponseWriter, r *http.Request) {
		if r.Host != host || (r.Method == "POST" && r.Header.Get("Origin") != origin) {
			http.Error(rw, "Invalid origin", http.StatusForbidden)
			return
		}
		rw.Header().Set("Cache-Control", "no-store")
		rw.Header().Set("X-Frame-Options", "SAMEORIGIN")
		mux.ServeHTTP(rw, r)
	})}
	go server.Serve(listener)
	defer server.Close()
	w.Navigate(origin)
	w.Run()
	return nil
}
