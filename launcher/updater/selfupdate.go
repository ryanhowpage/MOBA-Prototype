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
func SelfUpdate(baseURL, folder string, timeout time.Duration) (bool, error) {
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
	c := &Channel{BaseURL: baseURL, downloadIdle: 15 * time.Second}
	fresh := exe + ".new"
	if err := c.DownloadObject(File{Path: "the launcher", Size: rel.Size, SHA256: rel.SHA256}, fresh); err != nil {
		return false, err
	}
	return replaceLauncher(exe, fresh)
}

func replaceLauncher(exe, fresh string) (bool, error) {
	old := exe + ".old"
	os.Remove(old)
	if err := os.Rename(exe, old); err != nil {
		os.Remove(fresh)
		return false, err
	}
	if err := os.Rename(fresh, exe); err != nil {
		return false, errors.Join(err, os.Rename(old, exe))
	}
	cmd := exec.Command(exe, os.Args[1:]...)
	cmd.Dir = filepath.Dir(exe)
	if err := cmd.Start(); err != nil {
		// Rename replaces the failed binary without first leaving a gap.
		return false, errors.Join(err, os.Rename(old, exe))
	}
	return true, nil
}

// CleanOldLauncher removes the exe a previous self-update left behind.
func CleanOldLauncher() {
	if exe, err := os.Executable(); err == nil {
		os.Remove(exe + ".old")
	}
}
