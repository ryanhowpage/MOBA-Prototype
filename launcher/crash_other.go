//go:build !windows

package main

import "runtime"

func pcInfo(card string) pcFacts {
	return pcFacts{runtime.GOOS, orText(card, "unknown"), "unknown"}
}
