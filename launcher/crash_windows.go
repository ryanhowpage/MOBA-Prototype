package main

import (
	"fmt"
	"strings"
	"unsafe"

	"golang.org/x/sys/windows"
	"golang.org/x/sys/windows/registry"
)

// pcInfo describes this PC. card is the graphics card the game's log names, or
// "" when the log has none: then every card is listed.
func pcInfo(card string) pcFacts {
	v := windows.RtlGetVersion()
	name := "10"
	if v.BuildNumber >= 22000 { // Windows 11 still calls itself version 10
		name = "11"
	}
	return pcFacts{fmt.Sprintf("%s (build %d)", name, v.BuildNumber), graphics(card), memory()}
}

func graphics(card string) string {
	const displayAdapters = `SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}`
	all := ""
	for i := range 8 {
		k, err := registry.OpenKey(registry.LOCAL_MACHINE, fmt.Sprintf(`%s\%04d`, displayAdapters, i), registry.QUERY_VALUE)
		if err != nil {
			continue
		}
		name, _, _ := k.GetStringValue("DriverDesc")
		driver, _, _ := k.GetStringValue("DriverVersion")
		k.Close()
		if name == "" {
			continue
		}
		line := name + ", driver " + driver
		// The log says "NVIDIA - NVIDIA GeForce RTX 3060".
		if card != "" && strings.Contains(strings.ToLower(card), strings.ToLower(name)) {
			return line
		}
		if all != "" {
			all += "; "
		}
		all += line
	}
	if card != "" {
		return card
	}
	return orText(all, "unknown")
}

func memory() string {
	var m struct {
		length, load                                                    uint32
		total, avail, totalPage, availPage, totalVirt, availVirt, extra uint64
	}
	m.length = uint32(unsafe.Sizeof(m))
	n, _, _ := windows.NewLazySystemDLL("kernel32.dll").NewProc("GlobalMemoryStatusEx").Call(uintptr(unsafe.Pointer(&m)))
	if n == 0 {
		return "unknown"
	}
	return fmt.Sprintf("%.0f GB", float64(m.total)/(1<<30))
}
