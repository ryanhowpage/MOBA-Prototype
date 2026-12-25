class_name SpectatorApp
extends RefCounted
## The Relay Spectator: the game started with "--spectator" after "--", as the
## Spectator app does (launcher/flavor.go). It is the same build players have,
## but opens on ui/spectator_home.gd (live matches and replays) in place of the
## main menu, and leaves the player's friends, invites and queues alone.

const FLAG := "--spectator"
const HOME_SCENE := "res://ui/spectator_home.tscn"
const TITLE := "The Relay Spectator"

## Tests set this in place of the command line.
static var forced := false


static func on() -> bool:
	return forced or FLAG in OS.get_cmdline_user_args()
