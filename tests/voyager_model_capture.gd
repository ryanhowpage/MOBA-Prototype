extends Node3D
## Renders any Voyager's model for review, outside a match (Payload and Drogue
## were reviewed with it). Needs a window (not --headless), e.g. under xvfb:
##   godot --path . res://tests/voyager_model_capture.tscn -- id=payload out=/tmp/payload
## Writes turnaround.png (front, three-quarter, side and back, close up),
## clips.png (a frame from each clip: idle, walk, attack, Q, W, E, R held
## and late, and death) and
## game_view.png (the same clips at the game's camera angle), then quits.

const DT := 1.0 / 60.0
var _out := "user://voyager_capture"
var _id := "payload"
var _cam: Camera3D
var _data: ChampionData


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4)
		elif arg.begins_with("id="):
			_id = arg.substr(3)
	DirAccess.make_dir_recursive_absolute(_out)
	_data = load("res://data/%s.tres" % _id)
	_stage()
	_run.call_deferred()


func _stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	sun.light_color = Color(0.82, 0.86, 1.0)
	sun.light_energy = 0.9
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 150, 0)
	rim.light_color = DarkRelay.NEBULA.lightened(0.3)
	rim.light_energy = 0.6
	add_child(rim)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = DarkRelay.VOID
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.85)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(80, 80)
	floor_mi.mesh = pm
	floor_mi.material_override = DarkRelay.hull_mat()
	add_child(floor_mi)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam.current = true


func _spawn(pos: Vector3, yaw: float, team := Color(0.3, 0.55, 1.0)) -> ChampionModel:
	var m := ChampionModel.create(_data, team)
	add_child(m)
	m.position = pos
	m.rotation_degrees.y = yaw
	return m


func _label(text: String, pos: Vector3) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = DarkRelay.SIGNAL
	l.position = pos
	add_child(l)


func _clear() -> void:
	for c in get_children():
		if c is ChampionModel or c is Label3D:
			c.queue_free()
	await get_tree().process_frame


func _snap(file: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
	print("wrote ", _out.path_join(file))


## Steps `m` for `secs` at `speed` m/s.
func _run_for(m: ChampionModel, secs: float, speed := 0.0) -> void:
	for i in int(secs / DT):
		m.update_state(DT, speed, 3.75, false, false)


## Clip name -> poses model `m` at a telling frame of that clip.
func _pose_clip(m: ChampionModel, clip: String) -> void:
	match clip:
		"idle":
			_run_for(m, 5.4)   # mid watch check
		"walk":
			_run_for(m, 1.37, 3.75)
		"attack":
			_run_for(m, 0.3)
			for i in 6:
				m.update_state(DT, 0.0, 3.75, true, false)
			m.on_attack()
			_run_for(m, 0.05)
		"Q", "W", "E", "R":
			_run_for(m, 0.3)
			m.cast_key = clip
			m.on_cast("")
			_run_for(m, {"Q": 0.12, "W": 0.12, "E": 0.12, "R": 0.15}[clip])
		"R late":
			_run_for(m, 0.3)
			m.cast_key = "R"
			m.on_cast("")
			_run_for(m, 0.32)
		"death":
			_run_for(m, 0.3)
			m.on_death()
			_run_for(m, 0.55)


func _run() -> void:
	get_window().size = Vector2i(1600, 900)
	await get_tree().process_frame
	# 1. Turnaround.
	var yaws := [0.0, 35.0, 90.0, 180.0]
	for i in yaws.size():
		var m := _spawn(Vector3(-3.3 + i * 2.2, 0, 0), yaws[i], Color(0.3, 0.55, 1.0) if i % 2 == 0 else Color(1.0, 0.32, 0.28))
		_run_for(m, 0.4)
	_cam.position = Vector3(0, 1.5, 7.2)
	_cam.look_at(Vector3(0, 1.15, 0))
	await _snap("turnaround.png")
	await _clear()

	# 2. Clips, close three-quarter view, two rows.
	var clips := ["idle", "walk", "attack", "Q", "W", "E", "R", "R late", "death"]
	var models := []
	for i in clips.size():
		var col := i % 5
		var row := i / 5
		var p := Vector3(-4.4 + col * 2.2 + row * 1.1, 0, -row * 3.4)
		var m := _spawn(p, 30.0)
		_pose_clip(m, clips[i])
		_label(clips[i], p + Vector3(0, 2.75, 0))
		models.append(m)
	_cam.position = Vector3(0, 4.2, 9.6)
	_cam.look_at(Vector3(0, 0.9, -1.7))
	await _snap("clips.png")

	# 3. The same clips from the game's camera (offset 0, 17, 11).
	_cam.fov = 30.0
	_cam.position = Vector3(0, 0.9, -1.3) + Vector3(0, 17, 11) * 0.62
	_cam.look_at(Vector3(0, 0.9, -1.3))
	await _snap("game_view.png")
	get_tree().quit()
