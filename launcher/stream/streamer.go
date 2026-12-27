package stream

import (
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
)

// streamer is the program that mixes the scenes and sends the stream: OBS
// Studio, or The Relay's own engine (tools/stream_engine). Both answer the same
// obs-websocket requests, so only finding and starting them differs.
type streamer interface {
	running() bool
	remote() remote
	start() error
}

const (
	usesOBS   = "obs"
	usesRelay = "relay"
)

type obsStudio struct{}

func (obsStudio) running() bool  { return obsRunning() }
func (obsStudio) remote() remote { return obsRemote() }
func (obsStudio) start() error {
	if obsRunning() {
		return errors.New("OBS is already open")
	}
	return startOBS()
}

const engineExe = "RelayEngine.exe"

// relayEngine has no window. It writes its port and a new password to file at
// every start, and closes by itself when this app is gone and nothing is live.
type relayEngine struct{ exe, dir string }

func (r relayEngine) file() string { return filepath.Join(r.dir, "remote.json") }

func (r relayEngine) running() bool  { return programRunning(filepath.Base(r.exe)) }
func (r relayEngine) remote() remote { return readRemote(r.file()) }
func (r relayEngine) start() error {
	if r.running() {
		return errors.New("The Relay engine is already open")
	}
	if err := os.MkdirAll(r.dir, 0o700); err != nil {
		return err
	}
	args := []string{"--remote", r.file(), "--data", r.dir, "--parent", strconv.Itoa(os.Getpid())}
	if home, err := os.UserHomeDir(); err == nil {
		args = append(args, "--recordings", filepath.Join(home, "Videos"))
	}
	cmd := exec.Command(r.exe, args...)
	cmd.Dir = filepath.Dir(r.exe)
	if err := cmd.Start(); err != nil {
		return err
	}
	go cmd.Wait()
	return nil
}

// findEngine looks for the engine beside the app.
func findEngine(appDir string) string {
	for _, p := range []string{engineExe, filepath.Join("engine", engineExe)} {
		p = filepath.Join(appDir, p)
		if _, err := os.Stat(p); err == nil {
			return p
		}
	}
	return ""
}

// host is the program this PC streams with now.
func (e *engine) host() streamer {
	if e.settings().Uses == usesRelay && e.engineExe != "" {
		return relayEngine{e.engineExe, filepath.Join(filepath.Dir(e.file), "engine")}
	}
	return obsStudio{}
}

// setStreamer changes the program that streams.
func (e *engine) setStreamer(uses string) error {
	if uses != usesOBS && uses != usesRelay {
		return errors.New("Unknown streaming program")
	}
	if uses == usesRelay && e.engineExe == "" {
		return errors.New("The Relay engine is not on this PC")
	}
	e.turn.Lock()
	defer e.turn.Unlock()
	if err := e.idle(); err != nil {
		return err
	}
	e.stopBuffer()
	c, was := e.connected(), e.settings().Uses
	if uses == was {
		return nil
	}
	e.mu.Lock()
	next := e.set
	next.Uses = uses
	err := saveSettings(e.file, next)
	if err == nil {
		e.set = next
	}
	e.mu.Unlock()
	if err != nil || c == nil {
		return err
	}
	if was == usesRelay {
		c.call("Shutdown", nil) // it has no window of its own to close
	}
	c.close() // run connects to the other one
	return nil
}

// sendKey gives the Relay engine the stream key, which it only keeps while it
// runs. OBS has its own.
func (e *engine) sendKey(c *obsClient) error {
	set := e.settings()
	if set.Uses != usesRelay || set.StreamKey == "" {
		return nil
	}
	key, err := unprotect(set.StreamKey)
	if err != nil {
		return errors.New("The saved stream key can't be read. Enter it again in Setup")
	}
	_, err = c.call("SetStreamServiceSettings", obj{"streamServiceType": "rtmp_common",
		"streamServiceSettings": obj{"service": "Twitch", "server": "auto", "key": key}})
	return err
}
