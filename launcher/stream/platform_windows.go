package stream

import (
	"encoding/base64"
	"errors"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"syscall"
	"unsafe"

	"golang.org/x/sys/windows"
	"golang.org/x/sys/windows/registry"
)

var (
	user32          = windows.NewLazySystemDLL("user32.dll")
	registerHotKey  = user32.NewProc("RegisterHotKey")
	getMessage      = user32.NewProc("GetMessageW")
	getWindowText   = user32.NewProc("GetWindowTextW")
	setWindowPos    = user32.NewProc("SetWindowPos")
	showWindow      = user32.NewProc("ShowWindow")
	monitorFromWin  = user32.NewProc("MonitorFromWindow")
	getMonitorInfo  = user32.NewProc("GetMonitorInfoW")
	isWindowVisible = user32.NewProc("IsWindowVisible")
)

func appData() string { return os.Getenv("APPDATA") }

func obsRemote() remote { return readRemote(remoteFile(appData())) }

// processes calls each running program's id and file name until f says stop.
func processes(f func(id uint32, exe string) bool) {
	snap, err := windows.CreateToolhelp32Snapshot(windows.TH32CS_SNAPPROCESS, 0)
	if err != nil {
		return
	}
	defer windows.CloseHandle(snap)
	e := windows.ProcessEntry32{Size: uint32(unsafe.Sizeof(windows.ProcessEntry32{}))}
	for err = windows.Process32First(snap, &e); err == nil; err = windows.Process32Next(snap, &e) {
		if !f(e.ProcessID, windows.UTF16ToString(e.ExeFile[:])) {
			return
		}
	}
}

func obsRunning() bool { return programRunning("obs64.exe") }

func programRunning(name string) bool {
	found := false
	processes(func(_ uint32, exe string) bool {
		found = strings.EqualFold(exe, name)
		return !found
	})
	return found
}

func findOBS() string {
	var roots []string
	for _, k := range []string{`SOFTWARE\OBS Studio`, `SOFTWARE\WOW6432Node\OBS Studio`} {
		if key, err := registry.OpenKey(registry.LOCAL_MACHINE, k, registry.QUERY_VALUE); err == nil {
			if v, _, err := key.GetStringValue(""); err == nil {
				roots = append(roots, v)
			}
			key.Close()
		}
	}
	for _, env := range []string{"ProgramFiles", "ProgramW6432"} {
		roots = append(roots, filepath.Join(os.Getenv(env), "obs-studio"))
	}
	roots = append(roots, filepath.Join(os.Getenv("ProgramFiles(x86)"), "Steam", "steamapps", "common", "OBS Studio"))
	for _, r := range roots {
		exe := filepath.Join(r, "bin", "64bit", "obs64.exe")
		if _, err := os.Stat(exe); err == nil {
			return exe
		}
	}
	return ""
}

func startOBS() error {
	exe := findOBS()
	if exe == "" {
		return errNoOBS
	}
	if err := enableRemote(remoteFile(appData())); err != nil {
		return err
	}
	return shell(exe, filepath.Dir(exe))
}

func shell(target, dir string) error {
	verb, _ := windows.UTF16PtrFromString("open")
	t, err := windows.UTF16PtrFromString(target)
	if err != nil {
		return err
	}
	var d *uint16
	if dir != "" {
		d, _ = windows.UTF16PtrFromString(dir)
	}
	return windows.ShellExecute(0, verb, t, nil, d, windows.SW_SHOWNORMAL)
}

func openTarget(target string) error { return shell(target, "") }

type rect struct{ left, top, right, bottom int32 }

// shapeWindow gives a window the shape of the Claude opening on the overlay,
// so it fills the opening with no empty bars.
func shapeWindow(value string, w, h int) error {
	title, class, exe := windowParts(value)
	ids := map[uint32]bool{}
	processes(func(id uint32, name string) bool {
		if strings.EqualFold(name, exe) {
			ids[id] = true
		}
		return true
	})
	var best windows.HWND
	bestScore := 0
	cb := syscall.NewCallback(func(hwnd windows.HWND, _ uintptr) uintptr {
		var id uint32
		windows.GetWindowThreadProcessId(hwnd, &id)
		if v, _, _ := isWindowVisible.Call(uintptr(hwnd)); v == 0 || !ids[id] {
			return 1
		}
		buf := make([]uint16, 512)
		n, _ := windows.GetClassName(hwnd, &buf[0], int32(len(buf)))
		score := 1
		if windows.UTF16ToString(buf[:n]) != class {
			return 1
		}
		getWindowText.Call(uintptr(hwnd), uintptr(unsafe.Pointer(&buf[0])), uintptr(len(buf)))
		if windows.UTF16ToString(buf) == title {
			score = 2
		}
		if score > bestScore {
			best, bestScore = hwnd, score
		}
		return 1
	})
	windows.EnumWindows(cb, nil)
	if best == 0 {
		return errors.New("That window is not open")
	}
	info := struct {
		size          uint32
		monitor, work rect
		flags         uint32
	}{}
	info.size = uint32(unsafe.Sizeof(info))
	m, _, _ := monitorFromWin.Call(uintptr(best), 2)
	if ok, _, _ := getMonitorInfo.Call(m, uintptr(unsafe.Pointer(&info))); ok == 0 {
		return errors.New("Windows did not say how big the screen is")
	}
	height := info.work.bottom - info.work.top
	width := height * int32(w) / int32(h)
	showWindow.Call(uintptr(best), windows.SW_RESTORE)
	const noOrder, noActivate = 0x4, 0x10
	ok, _, err := setWindowPos.Call(uintptr(best), 0, uintptr(info.work.left), uintptr(info.work.top), uintptr(width), uintptr(height), noOrder|noActivate)
	if ok == 0 {
		return err
	}
	return nil
}

// watchHotkey runs f whenever Ctrl+Alt+H is pressed anywhere in Windows.
// It reports whether Windows gave the app that shortcut.
func watchHotkey(f func()) bool {
	ok := make(chan bool)
	go func() {
		runtime.LockOSThread()
		const alt, ctrl, noRepeat = 0x1, 0x2, 0x4000
		r, _, _ := registerHotKey.Call(0, 1, alt|ctrl|noRepeat, 'H')
		ok <- r != 0
		if r == 0 {
			return
		}
		var msg struct {
			hwnd    uintptr
			message uint32
			wParam  uintptr
			lParam  uintptr
			time    uint32
			x, y    int32
		}
		for {
			n, _, _ := getMessage.Call(uintptr(unsafe.Pointer(&msg)), 0, 0, 0)
			if int32(n) <= 0 {
				return
			}
			if msg.message == 0x312 {
				go f()
			}
		}
	}()
	return <-ok
}

// protect locks a secret to this Windows account before it goes to disk.
func protect(s string) (string, error) {
	in := []byte(s)
	var out windows.DataBlob
	if err := windows.CryptProtectData(&windows.DataBlob{Size: uint32(len(in)), Data: &in[0]}, nil, nil, 0, nil, windows.CRYPTPROTECT_UI_FORBIDDEN, &out); err != nil {
		return "", err
	}
	defer windows.LocalFree(windows.Handle(unsafe.Pointer(out.Data)))
	return base64.StdEncoding.EncodeToString(unsafe.Slice(out.Data, out.Size)), nil
}

func unprotect(s string) (string, error) {
	in, err := base64.StdEncoding.DecodeString(s)
	if err != nil || len(in) == 0 {
		return "", errors.New("the saved secret can't be read")
	}
	var out windows.DataBlob
	if err = windows.CryptUnprotectData(&windows.DataBlob{Size: uint32(len(in)), Data: &in[0]}, nil, nil, 0, nil, windows.CRYPTPROTECT_UI_FORBIDDEN, &out); err != nil {
		return "", err
	}
	defer windows.LocalFree(windows.Handle(unsafe.Pointer(out.Data)))
	return string(unsafe.Slice(out.Data, out.Size)), nil
}
