//go:build windows

package updater

import (
	"path/filepath"
	"syscall"
	"testing"
)

// Another program (antivirus, a backup) can hold one pack open.
func TestLockedPackKeepsTheOldBuild(t *testing.T) {
	blockedUpdate(t, func(c *Channel) func() {
		name, err := syscall.UTF16PtrFromString(filepath.Join(c.InstallDir, "packs", "models.pck"))
		if err != nil {
			t.Fatal(err)
		}
		h, err := syscall.CreateFile(name, syscall.GENERIC_READ, syscall.FILE_SHARE_READ, nil, syscall.OPEN_EXISTING, 0, 0)
		if err != nil {
			t.Fatal(err)
		}
		return func() { syscall.CloseHandle(h) }
	})
}
