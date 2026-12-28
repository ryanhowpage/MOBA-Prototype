extends Node
## Opens one replay in an old build and closes the game when it ends. The
## Relay Replays app (launcher/replays) puts this file and an override.cfg that
## autoloads it next to the build's exe, so builds published long before the app
## need no changes. It may use only what every archived build has:
## ReplayPlayer.play(tree, path), which returns "" or why it can't.

const PLAYER := "res://net/replay_player.gd"

var _opened := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	var tree := get_tree()
	if _opened:
		# ReplayPlayer is gone once the viewer leaves the replay.
		if not tree.root.has_node("ReplayPlayer"):
			tree.quit()
		return
	# The menu has to be up first: playing a replay replaces it.
	if tree.current_scene == null or not tree.current_scene.is_node_ready():
		return
	var path := OS.get_environment("RELAY_REPLAY")
	if path == "":
		set_process(false)
		return
	var why: String = load(PLAYER).play(tree, path)
	if why != "":
		set_process(false)
		OS.alert(why, "The Relay Replays")
		tree.quit(1)
		return
	_opened = true
