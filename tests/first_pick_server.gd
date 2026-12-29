extends "res://net/server_main.gd"
## Single-client quick drafts seat the player in Blue's first slot. Bot bans
## are already disabled by --quick-draft, so picking first guarantees the
## autopilot its requested Voyager without changing the real draft.


func _boot() -> void:
	DedicatedServer.instance(get_tree())._first_team = Game.TEAM_BLUE
	super._boot()
