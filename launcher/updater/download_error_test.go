package updater

import (
	"io"
	"os"
	"runtime"
	"syscall"
	"testing"
)

func TestDownloadErrors(t *testing.T) {
	if runtime.GOOS == "windows" {
		for _, code := range []syscall.Errno{112, 39} {
			if err := downloadError("game", &os.PathError{Op: "write", Err: code}, nil); err == nil || err.Error() != "your disk is full" {
				t.Fatal(err)
			}
		}
	}
	for _, tc := range []struct {
		copyErr, closeErr error
		want              string
	}{
		{&os.PathError{Op: "write", Err: syscall.ENOSPC}, nil, "your disk is full"},
		{nil, syscall.ENOSPC, "your disk is full"},
		{&os.PathError{Op: "write", Err: os.ErrPermission}, nil, "could not write game"},
		{io.ErrUnexpectedEOF, nil, "download of game was cut off"},
	} {
		if err := downloadError("game", tc.copyErr, tc.closeErr); err == nil || err.Error() != tc.want {
			t.Errorf("got %v, want %s", err, tc.want)
		}
	}
}
