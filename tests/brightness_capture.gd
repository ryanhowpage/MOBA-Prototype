extends Node
## Takes the same shots of every map so lighting changes can be compared
## before and after (needs a display, not --headless):
##   godot --path . res://tests/brightness_capture.tscn -- /tmp/shots [prime|delta|spire]
## Saves <map>_base.png (the blue fountain at the start) and <map>_lane.png
## (a lane fight about 40 s in) for the map given, or for all three.

const MAPS := ["prime", "delta", "spire"]

var _dir := "user://"
var _maps: Array = MAPS


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	if args.size() > 1:
		_maps = [args[1]]
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	for map in _maps:
		seed(7)
		setup.mode = MatchSetup.Mode.THREE_TEAMS if map == "delta" else MatchSetup.Mode.CLASSIC
		Game.picked_champion = setup.blue_team[0]
		Game.picked_team_size = 3 if map == "spire" else 5
		get_tree().change_scene_to_file("res://main.tscn")
		await _frames(30)
		await _shot(map + "_base.png")
		Engine.time_scale = 6.0
		await get_tree().create_timer(40.0 / 6.0, true, false, true).timeout
		Engine.time_scale = 1.0
		var lane: Lane = Game.lanes[mini(1, Game.lanes.size() - 1)] if map == "prime" else Game.lanes[0]
		Game.player.global_position = lane.point_at(lane.length() * 0.5)
		Game.player._last_pos = Game.player.global_position
		await _frames(20)
		await _shot(map + "_lane.png")
	setup.mode = MatchSetup.Mode.CLASSIC
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
