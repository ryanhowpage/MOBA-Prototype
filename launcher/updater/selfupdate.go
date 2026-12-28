package updater

import (
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"time"
)

// LauncherRelease is <folder>/latest.json.
type LauncherRelease struct {
	Version string `json:"version"`
	Size    int64  `json:"size"`
	SHA256  string `json:"sha256"`
}

// SelfUpdate replaces the running launcher with the published one when they
// differ (folder is where it is published), starts the new one and reports true; the caller should then exit.
// Windows lets a running exe be renamed but not overwritten, so the old exe
// is renamed to .old (removed by CleanOldLauncher on the next start).
func SelfUpdate(baseURL, folder string, timeout time.Duration, progress Progress) (bool, error) {
	exe, err := os.Executable()
	if err != nil {
		return false, err
	}
	probe := &Channel{BaseURL: baseURL, Client: TimedClient(timeout)}
	var rel LauncherRelease
	if err := probe.FetchJSON(folder+"/latest.json", &rel); err != nil {
		if errors.Is(err, ErrNotPublished) {
			return false, nil
		}
		return false, err
	}
	if err := Validate(&Manifest{Format: 1, Exe: "x", Files: []File{{Path: "x", Size: rel.Size, SHA256: rel.SHA256}}}); err != nil {
		return false, nil
	}
	if mine, _, err := HashFile(exe); err != nil || mine == rel.SHA256 {
		return false, nil
	}
	if progress != nil {
		progress(0, 0, "Updating the launcher...")
	}
	c := &Channel{BaseURL: baseURL, downloadIdle: 15 * time.Second}
	fresh := exe + ".new"
	if err := c.DownloadObject(File{Path: "the launcher", Size: rel.Size, SHA256: rel.SHA256}, fresh); err != nil {
		return false, err
	}
	old := exe + ".old"
	os.Remove(old)
	if err := os.Rename(exe, old); err != nil {
		os.Remove(fresh)
		return false, err
	}
	if err := os.Rename(fresh, exe); err != nil {
		os.Rename(old, exe)
		return false, err
	}
	cmd := exec.Command(exe, os.Args[1:]...)
	cmd.Dir = filepath.Dir(exe)
	if err := cmd.Start(); err != nil {
		return false, err
	}
	return true, nil
}

// CleanOldLauncher removes the exe a previous self-update left behind.
func CleanOldLauncher() {
	if exe, err := os.Executable(); err == nil {
		os.Remove(exe + ".old")
	}
}
