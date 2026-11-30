extends Node
## Before/after shots for map smoothing (needs a display, not --headless):
##   godot --path . res://tests/map_smoothness_capture.tscn -- /tmp/shots [aa=0-3] [prime|delta|spire]
## For each map, moves your Voyager to the middle of a lane, zooms the camera
## all the way out, hides the HUD and saves <map>_far.png, then zooms in to
## the default and saves <map>_near.png. aa= picks Settings > Antialiasing
## (default: the saved setting).

const MAPS := ["prime", "delta", "spire"]

var _dir := "user://"
var _maps: Array = MAPS


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("aa="):
			if Display.has_method("set_antialiasing"):
				Display.call("set_antialiasing", int(a.substr(3)))
		elif a in MAPS:
			_maps = [a]
		else:
			_dir = a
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
		var lane: Lane = Game.lanes[mini(2, Game.lanes.size() - 1)] if map == "prime" else Game.lanes[0]
		Game.player.global_position = lane.point_at(lane.length() * 0.3)
		Game.player._last_pos = Game.player.global_position
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
			n.visible = false
		var cam = get_viewport().get_camera_3d()
		cam.zoom = 1.5
		await _frames(20)
		await _shot(map + "_far.png")
		cam.zoom = 1.0
		await _frames(10)
		await _shot(map + "_near.png")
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
