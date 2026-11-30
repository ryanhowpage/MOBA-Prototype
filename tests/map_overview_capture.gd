extends Node
## Top-down shots of a whole map with the fog of war and HUD off (needs a
## display, not --headless):
##   godot --path . res://tests/map_overview_capture.tscn -- /tmp/shots [prime|delta|spire]
## Saves <map>_overview.png: an orthographic camera straight above the map,
## framing all of it. Also saves <map>_bend.png, a close shot of a lane bend.

const MAPS := ["prime", "delta", "spire"]

var _dir := "user://"
var _maps: Array = ["prime"]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a in MAPS:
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
		for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
			n.visible = false
		for n in get_tree().root.find_children("*", "FogOverlay", true, false):
			n.visible = false
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		var half: Vector2 = Game.map_half
		var vp := get_viewport().get_visible_rect().size
		cam.size = maxf(half.y * 2.0, half.x * 2.0 * vp.y / vp.x) * 1.04
		cam.far = 400.0
		get_tree().current_scene.add_child(cam)
		cam.look_at_from_position(Vector3(0, 120, 0.001), Vector3.ZERO, Vector3(0, 0, -1))
		cam.current = true
		await _frames(10)
		await _shot(map + "_overview.png")
		# A lane bend up close: the corner of the first lane with a turn.
		var bend := Vector3.ZERO
		for lane in Game.lanes:
			if lane.points.size() > 2:
				bend = lane.points[1]
				break
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 50.0
		cam.look_at_from_position(bend + Vector3(0, 26, 17), bend, Vector3.UP)
		await _frames(5)
		await _shot(map + "_bend.png")
		cam.queue_free()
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
