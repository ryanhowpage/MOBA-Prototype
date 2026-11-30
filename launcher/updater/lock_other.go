//go:build !windows

package updater

// fileLocked: Unix lets a running program's file be replaced, so only the
// game this launcher started counts as running there.
func fileLocked(string) bool { return false }
