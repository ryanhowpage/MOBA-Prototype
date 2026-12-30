package main

import (
	"os"
	"path/filepath"
	"strconv"
	"time"

	"golang.org/x/sys/windows"
)

// One local message per invocation. The mutex owner is the only reader.
// A second copy can arrive while the first is still checking for updates.
func dropPipe(key string) string {
	var session uint32
	if windows.ProcessIdToSessionId(uint32(os.Getpid()), &session) != nil {
		return ""
	}
	return "\\\\.\\pipe\\" + key + "-" + strconv.FormatUint(uint64(session), 10)
}

func forwardDrop(key, path string) bool {
	name := dropPipe(key)
	if name == "" {
		return false
	}
	for range 50 {
		f, err := os.OpenFile(name, os.O_WRONLY, 0)
		if err == nil {
			_, err = f.WriteString(path)
			f.Close()
			return err == nil
		}
		time.Sleep(100 * time.Millisecond)
	}
	return false
}

func receiveDrops(key string, open func(string)) {
	path := dropPipe(key)
	if path == "" {
		return
	}
	name, _ := windows.UTF16PtrFromString(path)
	buf := make([]byte, 128<<10)
	pipe, err := windows.CreateNamedPipe(name, windows.PIPE_ACCESS_INBOUND|windows.FILE_FLAG_FIRST_PIPE_INSTANCE,
		windows.PIPE_TYPE_MESSAGE|windows.PIPE_READMODE_MESSAGE|windows.PIPE_REJECT_REMOTE_CLIENTS, 1, 0, uint32(len(buf)), 0, nil)
	if err != nil {
		return
	}
	defer windows.CloseHandle(pipe)
	queue := make(chan string, 16)
	defer close(queue)
	go func() {
		for path := range queue {
			open(path)
		}
	}()
	for {
		if err := windows.ConnectNamedPipe(pipe, nil); err != nil && err != windows.ERROR_PIPE_CONNECTED && err != windows.ERROR_NO_DATA {
			return
		}
		var n uint32
		err := windows.ReadFile(pipe, buf, &n, nil)
		windows.DisconnectNamedPipe(pipe)
		if err == nil && n > 0 {
			path := string(buf[:n])
			if filepath.IsAbs(path) {
				queue <- path
			}
		}
	}
}
