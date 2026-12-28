extends Node
## In-game comparison for sculpted Voyager meshes: starts a real bot match
## (Relay Prime, 5v5) with the given Voyagers on blue, gathers them in the
## mid lane by the minion wave, freezes time and takes the same frame twice:
## with their sculpted meshes, then drawn from their old parts. Shots are
## taken at the default zoom and the closest zoom, HUD hidden.
##   godot --path . res://tools/voyager_meshes/ingame.tscn -- ids=astronaut,keel,chorus out=/tmp/vm_ingame

var _out := "/tmp/vm_ingame"
var _ids: Array = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4)
		elif arg.begins_with("ids="):
			_ids = Array(arg.substr(4).split(","))
	DirAccess.make_dir_recursive_absolute(_out)
	_start.call_deferred()


func _start() -> void:
	get_window().size = Vector2i(1920, 1080)
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var blue: Array = []
	for id in _ids:
		blue.append(load("res://data/%s.tres" % id))
	for c in setup.blue_team:
		if blue.size() >= 5:
			break
		if not blue.has(c):
			blue.append(c)
	setup.blue_team = blue
	Game.picked_champion = blue[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(30)
	Engine.time_scale = 6.0
	await get_tree().create_timer(40.0 / 6.0, true, false, true).timeout
	Engine.time_scale = 1.0
	var mid: Lane = Game.lanes[1]
	var focus := Vector3.ZERO
	for u in Game.units:
		if is_instance_valid(u) and u is Minion and u.team == Game.TEAM_BLUE and u.lane == mid:
			focus = u.global_position
			break
	var pilots := []
	for u in Game.units:
		if is_instance_valid(u) and u is Champion:
			print("champ ", u.team, " ", u.model.voyager_id if u.model != null else "-", " alive=", u.alive)
	for u in Game.units:
		if is_instance_valid(u) and u is Champion and u.team == Game.TEAM_BLUE and u.model != null and u.model.voyager_id in _ids:
			pilots.append(u)
	for i in pilots.size():
		var p = pilots[i]
		var spot: Vector3 = focus + Vector3(-1.6 + 1.6 * i, 0, 1.2 + 0.4 * (i % 2))
		p.global_position = spot
		p.set("_last_pos", spot)
	await _frames(2)
	Engine.time_scale = 0.0
	await _frames(5)
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var cam: Camera3D = get_viewport().get_camera_3d()
	for z in [1.0, 0.6]:
		if cam != null and "zoom" in cam:
			cam.zoom = z
			cam.call("look_at_point", focus + Vector3(0, 0, 1.2))
		await _frames(3)
		await _shot("ingame_new_z%s.png" % str(z))
		_show_parts(pilots, true)
		await _frames(3)
		await _shot("ingame_old_z%s.png" % str(z))
		_show_parts(pilots, false)
	get_tree().quit()


## Draws the pilots from their old parts (or back to their sculpted mesh).
func _show_parts(pilots: Array, parts: bool) -> void:
	for p in pilots:
		var sb: SculptedBody = p.model.sculpted
		if sb == null:
			continue
		sb.body.visible = not parts
		for mi in sb.hidden_parts:
			if parts:
				SculptedBody.show_part(mi)
			else:
				mi.layers = 0


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
	print("saved ", file)
