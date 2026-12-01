//go:build windows

package updater

import (
	"os"
	"syscall"
)

// fileLocked reports whether another process holds the file open in a way
// that blocks writing, which Windows always does for a running exe.
func fileLocked(p string) bool {
	if _, err := os.Stat(p); err != nil {
		return false
	}
	name, err := syscall.UTF16PtrFromString(p)
	if err != nil {
		return false
	}
	h, err := syscall.CreateFile(name, syscall.GENERIC_WRITE, 0, nil, syscall.OPEN_EXISTING, syscall.FILE_ATTRIBUTE_NORMAL, 0)
	if err != nil {
		// ERROR_SHARING_VIOLATION (32) or ERROR_ACCESS_DENIED (5) on a running exe.
		return err == syscall.Errno(32) || err == syscall.ERROR_ACCESS_DENIED
	}
	syscall.CloseHandle(h)
	return false
}
