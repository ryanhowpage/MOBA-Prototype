//go:build !windows

package stream

import (
	"errors"
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

// Not a product: enough to run the app against an OBS on a build machine.
// RELAY_OBS_PORT and RELAY_OBS_PASSWORD name that OBS.
func obsRemote() remote {
	port, _ := strconv.Atoi(os.Getenv("RELAY_OBS_PORT"))
	return remote{enabled: port > 0, port: port, password: os.Getenv("RELAY_OBS_PASSWORD")}
}

func obsRunning() bool                   { return obsRemote().enabled }
func startOBS() error                    { return errNoOBS }
func openTarget(string) error            { return errors.New("only on Windows") }
func shapeWindow(string, int, int) error { return errors.New("only on Windows") }
func watchHotkey(func()) bool            { return false }

func protect(s string) (string, error)   { return s, nil }
func unprotect(s string) (string, error) { return s, nil }

func programRunning(name string) bool {
	found, _ := filepath.Glob("/proc/[0-9]*/comm")
	for _, f := range found {
		if raw, err := os.ReadFile(f); err == nil && strings.TrimSpace(string(raw)) == name {
			return true
		}
	}
	return false
}
