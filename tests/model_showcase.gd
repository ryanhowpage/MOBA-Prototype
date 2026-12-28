extends Node3D
## Renders champion models for review, outside a match. Needs a window
## (not --headless), e.g. under xvfb:
##   godot --path . res://tests/model_showcase.tscn -- out=/tmp/models names=beepis,regolith,lumen
## Writes lineup.png (each champion on both teams, idle, close camera) and
## poses.png (idle, move, wind-up, attack, cast at the game's camera angle),
## then quits. Champions without a model script are skipped.

var _out := "user://"
var _names: PackedStringArray = []
var _cam: Camera3D


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4)
		elif arg.begins_with("names="):
			_names = arg.substr(6).split(",")
	if _names.is_empty():
		for f in DirAccess.get_files_at("res://entities/models/"):
			if f.ends_with(".gd") and ResourceLoader.exists("res://data/%s.tres" % f.get_basename()):
				_names.append(f.get_basename())
	DirAccess.make_dir_recursive_absolute(_out)
	_build_stage()
	_run.call_deferred()


func _build_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.shadow_enabled = true
	sun.light_color = Color(0.78, 0.84, 1.0)
	sun.light_energy = 0.85
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = DarkRelay.VOID
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.85)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	floor_mi.mesh = pm
	floor_mi.material_override = DarkRelay.hull_mat()
	add_child(floor_mi)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	add_child(_cam)
	_cam.current = true


func _clear_models() -> void:
	for c in get_children():
		if c is ChampionModel or c is Label3D:
			c.queue_free()


func _spawn(n: String, team_col: Color, pos: Vector3, yaw_deg: float) -> ChampionModel:
	var data: ChampionData = load("res://data/%s.tres" % n)
	var m := ChampionModel.create(data, team_col)
	if m == null:
		return null
	add_child(m)
	m.position = pos
	m.rotation_degrees.y = yaw_deg
	return m


func _label(text: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 48
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = DarkRelay.SIGNAL
	l.position = pos
	add_child(l)


func _snap(file: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
	print("wrote ", _out.path_join(file))


func _run() -> void:
	var blue := Color(0.3, 0.55, 1.0)
	var red := Color(1.0, 0.32, 0.28)

	# 1. Lineup: each champion blue and red, three-quarter view, close camera.
	var gap := 3.2
	var x0 := -(_names.size() - 1) * gap * 0.5
	for i in _names.size():
		var x := x0 + i * gap
		_spawn(_names[i], blue, Vector3(x - 0.75, 0, 0), 25)
		_spawn(_names[i], red, Vector3(x + 0.75, 0, 0), -25)
		_label((load("res://data/%s.tres" % _names[i]) as ChampionData).display_name, Vector3(x, 2.7, 0))
	_cam.position = Vector3(0, 3.6, 7.5 + _names.size() * 0.9)
	_cam.look_at(Vector3(0, 1.0, 0))
	await _tick_all(0.5, 0.0, false)
	await _snap("lineup.png")
	_clear_models()
	await get_tree().process_frame

	# 2. Poses at the game's camera angle (offset 0, 17, 11 from the focus).
	var poses := ["idle", "move", "wind-up", "attack", "cast"]
	var col := 2.6
	var row := 2.6
	var px0 := -(poses.size() - 1) * col * 0.5
	var pz0 := -(_names.size() - 1) * row * 0.5
	var grid := []
	for r in _names.size():
		for c in poses.size():
			var m := _spawn(_names[r], blue if r % 2 == 0 else red, Vector3(px0 + c * col, 0, pz0 + r * row), 35)
			grid.append([m, poses[c]])
	for c in poses.size():
		_label(poses[c], Vector3(px0 + c * col, 0.1, pz0 + (_names.size() - 0.4) * row))
	var focus := Vector3(0, 0, 0.6)
	_cam.position = focus + Vector3(0, 17, 11) * maxf(0.6, _names.size() * 0.17)
	_cam.look_at(focus)
	# Run the clock so moving legs are mid-stride, then fire the attack and
	# cast a few frames before the picture so their pulses show.
	for i in 16:
		if i == 12:
			for g in grid:
				if g[1] == "attack":
					g[0].on_attack()
				elif g[1] == "cast":
					g[0].on_cast("dash")
		for g in grid:
			var m: ChampionModel = g[0]
			var p: String = g[1]
			m.update_state(1.0 / 60.0, 4.0 if p == "move" else 0.0, 4.0, p == "wind-up", false)
		await get_tree().process_frame
	await _snap("poses.png")
	get_tree().quit()


func _tick_all(seconds: float, speed: float, winding: bool) -> void:
	var steps := int(seconds * 60.0)
	for i in steps:
		for c in get_children():
			if c is ChampionModel:
				c.update_state(1.0 / 60.0, speed, 4.0, winding, false)
		await get_tree().process_frame
