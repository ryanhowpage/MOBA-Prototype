package stream

import (
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"time"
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

// relayEngine has no window, so the app starts it by itself. It writes its port
// and a new password to file once it answers, and closes when this app is gone
// and nothing is live.
type relayEngine struct {
	exe, file string
	ended     func(why string) // hears why it could not run
}

func (r relayEngine) running() bool  { return programRunning(filepath.Base(r.exe)) }
func (r relayEngine) remote() remote { return readRemote(r.file) }
func (r relayEngine) start() error {
	if r.running() {
		return errors.New("The Relay engine is already open")
	}
	if err := os.MkdirAll(filepath.Dir(r.file), 0o700); err != nil {
		return err
	}
	args := []string{"--remote", r.file, "--parent", strconv.Itoa(os.Getpid())}
	if home, err := os.UserHomeDir(); err == nil {
		args = append(args, "--recordings", filepath.Join(home, "Videos"))
	}
	cmd := exec.Command(r.exe, args...)
	cmd.Dir = filepath.Dir(r.exe)
	var said tail
	cmd.Stdout, cmd.Stderr = &said, &said
	if err := cmd.Start(); err != nil {
		return err
	}
	go func() {
		if cmd.Wait() != nil {
			r.ended(said.last()) // the reason is one sentence, printed last
		}
	}()
	return nil
}

// tail keeps the end of what a program prints.
type tail struct{ raw []byte }

func (t *tail) Write(p []byte) (int, error) {
	t.raw = append(t.raw, p...)
	t.raw = t.raw[max(0, len(t.raw)-4096):]
	return len(p), nil
}

func (t *tail) last() string {
	lines := strings.Split(strings.TrimSpace(string(t.raw)), "\n")
	if s := strings.TrimSpace(lines[len(lines)-1]); s != "" {
		return s
	}
	return "The Relay engine closed by itself"
}

// wakeEngine starts the engine when it is the chosen one and not running, and
// says what keeps it from running.
func (e *engine) wakeEngine(r relayEngine) string {
	e.mu.Lock()
	why, wait := e.engineWhy, time.Since(e.engineAt) < 10*time.Second
	if !wait {
		e.engineAt = time.Now()
	}
	e.mu.Unlock()
	if wait {
		return why
	}
	if err := r.start(); err != nil {
		return err.Error()
	}
	return why
}

// findEngine looks for the engine in its folders, in order.
func findEngine(dirs ...string) string {
	for _, dir := range dirs {
		if dir == "" {
			continue
		}
		p := filepath.Join(dir, engineExe)
		if _, err := os.Stat(p); err == nil {
			return p
		}
	}
	return ""
}

// engineRemote is where the engine writes how to reach it.
func (e *engine) engineRemote() string {
	return filepath.Join(filepath.Dir(e.file), "engine", "remote.json")
}

// host is the program this PC streams with now.
func (e *engine) host() streamer {
	e.mu.Lock()
	uses, exe := e.set.Uses, e.engineExe
	e.mu.Unlock()
	if uses == usesRelay && exe != "" {
		return relayEngine{exe, e.engineRemote(), func(why string) {
			e.mu.Lock()
			e.engineWhy = why
			e.mu.Unlock()
		}}
	}
	return obsStudio{}
}

// setStreamer changes the program that streams.
func (e *engine) setStreamer(uses string) error {
	if uses != usesOBS && uses != usesRelay {
		return errors.New("Unknown streaming program")
	}
	e.mu.Lock()
	exe := e.engineExe
	e.mu.Unlock()
	if uses == usesRelay && exe == "" {
		return errors.New("The Relay engine is not on this PC")
	}
	e.turn.Lock()
	defer e.turn.Unlock()
	if err := e.idle(); err != nil {
		return err
	}
	e.stopBuffer()
	c, was := e.connected(), e.settings().Uses
	e.mu.Lock()
	next := e.set
	next.Uses, next.UsesPicked = uses, true
	err := saveSettings(e.file, next)
	if err == nil {
		e.set = next
	}
	e.mu.Unlock()
	if err != nil || c == nil || uses == was {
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
	if set.Uses != usesRelay {
		return nil
	}
	// An empty key removes the previous key from the running engine.
	var key string
	if set.StreamKey != "" {
		var err error
		key, err = unprotect(set.StreamKey)
		if err != nil {
			return errors.New("The saved stream key can't be read. Enter it again in Setup")
		}
	}
	_, err := c.call("SetStreamServiceSettings", obj{"streamServiceType": "rtmp_common",
		"streamServiceSettings": obj{"service": "Twitch", "server": "auto", "key": key}})
	return err
}
