//go:build linux

package stream

import (
	"fmt"
	"net"
	"os"
	"os/exec"
	"path/filepath"
	"testing"
)

// An engine left running makes way for a newer one, but never while it is live.
func TestCloseEngine(t *testing.T) {
	dir := t.TempDir()
	e := playEngine(t, filepath.Join(dir, "s.json"), "http://127.0.0.1:1")
	if !e.closeEngine() {
		t.Fatal("none is running")
	}
	raw, err := os.ReadFile("/bin/sleep")
	if err != nil {
		t.Skip(err)
	}
	exe := filepath.Join(dir, engineExe)
	os.WriteFile(exe, raw, 0o700)
	old := exec.Command(exe, "30")
	if err := old.Start(); err != nil {
		t.Skip(err)
	}
	defer old.Process.Kill()
	if e.closeEngine() {
		t.Fatal("it can't be reached, so it stays")
	}
	live := true
	c := dialFake(t, func(request string, _ obj) (obj, int) {
		if request != "Shutdown" || live {
			return nil, 500
		}
		old.Process.Kill()
		go old.Wait()
		return nil, 0
	})
	_, port, _ := net.SplitHostPort(c.ws.RemoteAddr().String())
	os.MkdirAll(filepath.Dir(e.engineRemote()), 0o700)
	os.WriteFile(e.engineRemote(), fmt.Appendf(nil, `{"server_enabled": true, "server_port": %s}`, port), 0o600)
	if e.closeEngine() {
		t.Fatal("a live engine stays")
	}
	live = false
	if !e.closeEngine() {
		t.Fatal("an idle one closes")
	}
}
