package main

import "sync/atomic"

// flavor picks which app this code is built as: "" is The Relay Launcher and
// "spectator" is The Relay Spectator, which installs the same game files in its
// own folder and opens them straight to live matches and replays
// (core/spectator_app.gd). build.sh sets it with -ldflags "-X main.flavor=...".
var flavor string

// spectator is flavor read once at the start. Atomic, because tests switch it
// while an earlier test's app is still closing.
var spectator atomic.Bool

func init() { spectator.Store(flavor == "spectator") }

// SpectatorVersion is the Spectator app's own version. Changing it publishes
// nothing for now: Ryan holds the new app back from casters
// (.github/workflows/publish-launcher-app.yml).
const SpectatorVersion = "0.1.1"

// spectatorFeature is in the manifest of every build that has the spectator
// screens (tools/launcher_publish.py).
const spectatorFeature = "spectator"

const notReadyText = "This version can't open in the Spectator app yet. Pick another version on the left."

// testCopy is set (-X main.testCopy=1) on a build made for trying out: it says
// so in its title and never replaces itself with the published app.
var testCopy string

func isSpectator() bool { return spectator.Load() }

// appFlavor names the app in crash reports: "" or "spectator".
func appFlavor() string {
	if isSpectator() {
		return "spectator"
	}
	return ""
}

// appTitle is the window's title and the name in its messages.
func appTitle() string {
	if isSpectator() {
		return "The Relay Spectator"
	}
	return "The Relay Launcher"
}

func appVersion() string {
	if testCopy != "" {
		return "Test Copy"
	}
	if isSpectator() {
		return SpectatorVersion
	}
	return Version
}

// releaseFolder is where this app's newest exe is published.
func releaseFolder() string {
	if isSpectator() {
		return "spectator"
	}
	return "launcher"
}

// dataFolder keeps the two apps' browser data apart, so both can be open.
func dataFolder() string {
	if isSpectator() {
		return "RelaySpectator"
	}
	return "RyansRelayLauncher"
}

// appChannels are the versions this app offers. Voyager Test is offline only,
// so there is nothing to spectate on it.
func appChannels() []string {
	if isSpectator() {
		return []string{"main", "beta"}
	}
	return []string{"main", "beta", "vtest"}
}

// gameArgs are added to the ones the build asks for when a game starts.
func gameArgs() []string {
	if isSpectator() {
		return []string{"--spectator"}
	}
	return nil
}

// openWord is what the button that starts the game says on the page.
func openWord() string {
	if isSpectator() {
		return "Open Spectator"
	}
	return "Play"
}
