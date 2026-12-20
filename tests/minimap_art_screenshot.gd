extends Node
## Screenshots the painted minimap and the Tab scoreboard mid-match on one map
## (needs a display, not --headless):
##   godot --path . --resolution 1600x900 res://tests/minimap_art_screenshot.tscn -- /tmp/shots prime
## Map: prime, spire or delta. Saves minimap_<map>.png (whole screen, minimap
## bottom right) and scoreboard_<map>.png into the folder given.

var _dir := "user://"
var _map := MatchSetup.MAP_PRIME


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	if args.size() > 1:
		_map = args[1]
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_map = _map
	setup.mode = MatchSetup.Mode.THREE_TEAMS if _map == MatchSetup.MAP_DELTA else MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 3 if _map != MatchSetup.MAP_PRIME else 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	Engine.time_scale = 8.0
	await get_tree().create_timer(90.0 / 8.0, true, false, true).timeout
	Engine.time_scale = 1.0
	await _frames(10)
	await _shot("minimap_%s.png" % _map)
	# A dead Voyager, to see the grayed portrait and its countdown.
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == Game.TEAM_RED:
			u.take_damage(999999, null)
			break
	Input.action_press("scoreboard")
	await _frames(10)
	await _shot("scoreboard_%s.png" % _map)
	Input.action_release("scoreboard")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("saved ", file)
