// Package stream is the streaming half of The Relay Spectator: it runs OBS
// Studio for a stream of your own matches (Play) or of a match you spectate
// (Cast), and serves the app's page. The window, the game versions and the
// account are the launcher's (../studio_windows.go).
package stream

import (
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"slices"
	"time"
)

type Options struct {
	Dir    string // where the settings go
	OldDir string // the Relay Stream app's folder, which may not exist
	Exe    string // this program
	Engine string // the folder The Relay's own engine is installed in
	Play   bool   // turn Play on for this PC
}

type App struct {
	e      *engine
	host   string
	server http.Server
	closes []io.Closer
}

// New reads the settings, taking over Relay Stream's the first time.
func New(o Options) (*App, error) {
	file := filepath.Join(o.Dir, "stream-settings.json")
	if err := importSettings(file, filepath.Join(o.OldDir, "settings.json")); err != nil {
		return nil, fmt.Errorf("the stream settings can't be read: %w", err)
	}
	host := fmt.Sprintf("127.0.0.1:%d", appPort)
	a := &App{e: newEngine(file, "http://"+host), host: host}
	a.e.engineExe = findEngine(o.Engine, filepath.Dir(o.Exe), filepath.Join(filepath.Dir(o.Exe), "RelayEngine", "bin", "64bit"))
	a.e.preferEngine()
	installed := a.e.engineExe == "" || filepath.Dir(a.e.engineExe) == filepath.Clean(o.Engine)
	if home := filepath.Join(o.Engine, "..", ".."); o.Engine != "" && installed && carriesNewer(o.Exe, home) {
		a.e.carrier, a.e.engineHome = o.Exe, filepath.Dir(home)
	}
	if o.Play && !a.e.set.PlayAllowed {
		a.e.set.PlayAllowed, a.e.set.musicFile = true, placeMusic(o.Dir)
		if err := saveSettings(file, a.e.set); err != nil {
			return nil, err
		}
	}
	// The Stream Deck plugin opens the app from here.
	os.WriteFile(filepath.Join(o.Dir, "app-path.txt"), []byte(o.Exe), 0o600)
	return a, nil
}

// URL is the app's page.
func (a *App) URL() string { return "http://" + a.host }

// ErrOpen says that the app is open already.
var ErrOpen = errors.New("The Relay Spectator is already open")

// Listen takes the app's address. After an update the old copy can still have
// it for a moment.
func (a *App) Listen() error {
	var listener net.Listener
	var err error
	for range 25 {
		if listener, err = net.Listen("tcp4", a.host); err == nil {
			break
		}
		time.Sleep(200 * time.Millisecond)
	}
	if err != nil {
		return whoHas(a.URL())
	}
	a.server = http.Server{ReadHeaderTimeout: 5 * time.Second, Handler: a.e.handler(a.host)}
	go a.server.Serve(listener)
	a.closes = append(a.closes, &a.server)
	return nil
}

// whoHas says which program holds the app's address.
func whoHas(url string) error {
	c := http.Client{Timeout: 2 * time.Second}
	if r, err := c.Get(url + "/api/state"); err == nil {
		defer r.Body.Close()
		var s obj
		if json.NewDecoder(io.LimitReader(r.Body, 1<<20)).Decode(&s) == nil {
			if str(s, "mode") != "" {
				return ErrOpen
			}
			if str(s, "obs") != "" {
				return errors.New("Relay Stream is open. This app does its work now, so close Relay Stream and open this again")
			}
		}
	}
	return fmt.Errorf("Another program is using port %d, which this app needs. Close it and try again", appPort)
}

// Unpacks says whether Run will unpack a newer engine from this exe.
func (a *App) Unpacks() bool { return a.e.carrier != "" }

// Run starts the connection to OBS, the game's live info, the viewer cards and
// the Ctrl+Alt+H shortcut. failed hears about a Hide Screen by shortcut that
// did not work.
func (a *App) Run(failed func(error)) {
	if feed, err := listenFeed(a.e.wantsTips, a.e.onPacket); err == nil {
		a.closes = append(a.closes, feed)
	}
	on := watchHotkey(func() {
		if err := a.e.hide(); err != nil {
			failed(err)
		}
	})
	a.e.mu.Lock()
	a.e.hotkey = on
	a.e.mu.Unlock()
	go a.e.run()
	go a.e.runCards(cardsURL)
}

func (a *App) Close() {
	for _, c := range a.closes {
		c.Close()
	}
}

// OnAir asks OBS itself whether it is live or recording, before Run.
func (a *App) OnAir() bool {
	host := a.e.host()
	if !host.running() {
		return false
	}
	r := host.remote()
	if !r.enabled {
		return false
	}
	c, err := dialOBS(r.port, r.password)
	if err != nil {
		return false
	}
	defer c.close()
	on, _ := busy(c)
	return on
}

// GameArgs go to the game when it opens for casting (core/obs_link.gd).
func (a *App) GameArgs() []string {
	a.e.mu.Lock()
	set, exe := a.e.set, a.e.engineExe
	linked := set.Linked || (a.e.obs != nil && set.Mode == modeCast)
	a.e.mu.Unlock()
	var args []string
	if linked {
		args = append(args, "--link-obs")
	}
	if set.Uses == usesRelay && exe != "" {
		args = append(args, "--obs-remote="+a.e.engineRemote())
	}
	if set.Streamer != "" {
		args = append(args, "--caster="+set.Streamer)
	}
	if set.Caster2 != "" {
		args = append(args, "--caster2="+set.Caster2)
	}
	return slices.Clip(args)
}
