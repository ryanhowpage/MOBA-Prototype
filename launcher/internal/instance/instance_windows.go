package instance

import (
	"crypto/sha256"
	"fmt"
	"golang.org/x/sys/windows"
	"path/filepath"
	"runtime"
	"strings"
	"unsafe"
)

var user32 = windows.NewLazySystemDLL("user32.dll")

func Key(app, dir string) string {
	if resolved, err := filepath.EvalSymlinks(dir); err == nil {
		dir = resolved
	}
	return fmt.Sprintf("Relay-%s-%x", app, sha256.Sum256([]byte(strings.ToLower(filepath.Clean(dir)))))
}

// A replacement exe starts before the old window exits. Wait for ownership
// on one OS thread, since Windows mutex ownership is thread-specific.
func Claim(key string, wait uint32) (func(), error) {
	name, _ := windows.UTF16PtrFromString("Local\\" + key)
	h, err := windows.CreateMutex(nil, false, name)
	if err != nil && err != windows.ERROR_ALREADY_EXISTS {
		return nil, err
	}
	runtime.LockOSThread()
	result, err := windows.WaitForSingleObject(h, wait)
	if result != windows.WAIT_OBJECT_0 && result != windows.WAIT_ABANDONED {
		runtime.UnlockOSThread()
		windows.CloseHandle(h)
		return nil, err
	}
	return func() { windows.ReleaseMutex(h); windows.CloseHandle(h); runtime.UnlockOSThread() }, nil
}

func Focus(key string) {
	prop, _ := windows.UTF16PtrFromString(key)
	windows.EnumWindows(windows.NewCallback(func(hwnd, _ uintptr) uintptr {
		if found, _, _ := user32.NewProc("GetPropW").Call(hwnd, uintptr(unsafe.Pointer(prop))); found == 0 {
			return 1
		}
		if minimized, _, _ := user32.NewProc("IsIconic").Call(hwnd); minimized != 0 {
			user32.NewProc("ShowWindowAsync").Call(hwnd, windows.SW_RESTORE)
		}
		user32.NewProc("SetForegroundWindow").Call(hwnd)
		return 0
	}), nil)
}

// Mark lets a second copy find this window even if its title changes.
func Mark(hwnd uintptr, key string) func() {
	prop, _ := windows.UTF16PtrFromString(key)
	user32.NewProc("SetPropW").Call(hwnd, uintptr(unsafe.Pointer(prop)), 1)
	return func() { user32.NewProc("RemovePropW").Call(hwnd, uintptr(unsafe.Pointer(prop))) }
}
