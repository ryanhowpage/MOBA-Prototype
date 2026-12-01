extends Node
## In-game screenshots of the walled bases (needs a display, not --headless;
## run it with --position -10000,-10000 to keep the window off screen).
##   godot --path . --position -10000,-10000 --resolution 1920x1080 res://tests/base_walls_capture.tscn -- <dir>
## Per map: <map>_after.png (whole map, top-down), <map>_base_closeup.png
## (blue base), <map>_join_<lane>.png (each blue lane where its plating meets
## the base opening), <map>_old_base_spot.png (where the old base plaza was)
## and <map>_base_view.png (the blue base from the game camera's angle).

const MAPS := ["prime", "delta", "spire"]
const TITLES := {"prime": "Relay Prime", "delta": "The Delta", "spire": "The Spire"}
## The old base centers (blue), before the bases moved.
const OLD_CENTER := {"prime": Vector3(-60.6, 0, 60.6), "delta": Vector3(-60.3, 0, 34.8), "spire": Vector3(-52.8, 0, 0)}

var _dir := "user://"
var _title: Label = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_dir = a
	_start.call_deferred()


func _start() -> void:
	var tree := get_tree()
	reparent(tree.root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	for map in MAPS:
		seed(7)
		setup.mode = MatchSetup.Mode.THREE_TEAMS if map == "delta" else MatchSetup.Mode.CLASSIC
		Game.picked_champion = setup.blue_team[0]
		Game.picked_team_size = 3 if map == "spire" else 5
		tree.change_scene_to_file("res://main.tscn")
		await _frames(30)
		for n in tree.root.find_children("*", "BotAI", true, false):
			n.process_mode = Node.PROCESS_MODE_DISABLED
		for n in tree.root.find_children("*", "CanvasLayer", true, false):
			n.visible = false
		for n in tree.root.find_children("*", "FogOverlay", true, false):
			n.visible = false
		Game.vision = null
		# Voyagers off the plaza so the floor reads.
		for u in Game.units:
			if u is Champion:
				u.visible = false
		var layer := CanvasLayer.new()
		layer.layer = 100
		tree.current_scene.add_child(layer)
		_title = Label.new()
		_title.position = Vector2(24, 16)
		_title.add_theme_font_size_override("font_size", 32)
		_title.add_theme_color_override("font_outline_color", Color.BLACK)
		_title.add_theme_constant_override("outline_size", 10)
		layer.add_child(_title)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.far = 500.0
		tree.current_scene.add_child(cam)
		var vp := get_viewport().get_visible_rect().size
		var half: Vector2 = Game.map_half
		_top(cam, Vector3.ZERO, maxf(half.y * 2.0, half.x * 2.0 * vp.y / vp.x) * 1.06)
		_title.text = "%s  -  in game: walled bases, larger map" % TITLES[map]
		await _shot("%s_after.png" % map)
		# Blue base.
		var c: Vector3
		var r: float
		if map == "spire":
			c = Vector3(-(LaneMap.INNER_X + Game.map_half.x) * 0.5, 0, 0)
			r = Game.map_half.y + 2.0
		else:
			var layout = Game.map_info["layout"]
			c = layout.world(layout.base_center(), Game.TEAM_BLUE)
			r = layout.base_wall_radius + 6.0
		_top(cam, c, r * 2.0)
		_title.text = "%s  -  blue base close-up" % TITLES[map]
		await _shot("%s_base_closeup.png" % map)
		# Where each blue lane's plating meets its opening.
		for lane in Game.lanes:
			if not lane.has_team(Game.TEAM_BLUE):
				continue
			var st: Array = lane.structures[Game.TEAM_BLUE]
			var p: Vector3 = st[st.size() - 2].global_position
			_top(cam, p, 26.0)
			_title.text = "%s  -  %s lane meets the base opening" % [TITLES[map], lane.name]
			await _shot("%s_join_%s.png" % [map, lane.name.to_lower().replace("-", "_")])
		_top(cam, OLD_CENTER[map], 34.0)
		_title.text = "%s  -  where the old blue base plaza was (%.0f, %.0f)" % [TITLES[map], OLD_CENTER[map].x, OLD_CENTER[map].z]
		await _shot("%s_old_base_spot.png" % map)
		# From the game camera's angle.
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 50.0
		var look := c
		var back := Vector3(0, 30, 24) if map != "spire" else Vector3(8, 26, 20)
		cam.look_at_from_position(look + back, look, Vector3.UP)
		_title.text = "%s  -  blue base from the game camera" % TITLES[map]
		await _shot("%s_base_view.png" % map)
		cam.queue_free()
	setup.mode = MatchSetup.Mode.CLASSIC
	tree.quit()


func _top(cam: Camera3D, c: Vector3, size: float) -> void:
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = size
	cam.look_at_from_position(c + Vector3(0, 200, 0.001), c, Vector3(0, 0, -1))
	cam.current = true


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
