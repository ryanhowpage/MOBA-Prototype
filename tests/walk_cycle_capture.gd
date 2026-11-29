extends Node3D
## Renders each Voyager walking across a striped floor, then stopping, so the
## walk cycle can be checked by eye (feet should stay on one spot of floor
## while planted, and the legs should settle when the Voyager stops). Needs a
## window (not --headless), e.g. under xvfb:
##   godot --path . res://tests/walk_cycle_capture.tscn -- out=/tmp/walk names=keel,beepis speed=3.8
## Writes <name>_NNN.png frames (30 per second) into the folder given; stitch
## them into a GIF with any tool. Champions without a model are skipped.

const FPS := 30.0
const WALK_SECONDS := 1.6
const STOP_SECONDS := 0.7

var _out := "user://walk"
var _names: PackedStringArray = []
var _speed := 3.8
var _cam: Camera3D


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4)
		elif arg.begins_with("names="):
			_names = arg.substr(6).split(",")
		elif arg.begins_with("speed="):
			_speed = float(arg.substr(6))
	if _names.is_empty():
		for f in DirAccess.get_files_at("res://entities/models/"):
			if f.ends_with(".gd") and f != "champion_model.gd" and ResourceLoader.exists("res://data/" + f.get_basename() + ".tres"):
				_names.append(f.get_basename())
	DirAccess.make_dir_recursive_absolute(_out)
	_build_stage()
	_run.call_deferred()


func _build_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -20, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.9
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = DarkRelay.VOID
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.85)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 10)
	floor_mi.mesh = pm
	floor_mi.material_override = DarkRelay.hull_mat()
	add_child(floor_mi)
	# Stripes every half meter across the walking direction.
	var stripe_mat := DarkRelay.glow_mat(DarkRelay.SIGNAL, 0.6)
	for i in 61:
		var s := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.03, 0.004, 3.0)
		s.mesh = b
		s.material_override = stripe_mat
		s.position = Vector3(-6.0 + i * 0.5, 0.002, 0)
		add_child(s)
	_cam = Camera3D.new()
	_cam.fov = 36.0
	add_child(_cam)
	_cam.current = true


func _run() -> void:
	for n in _names:
		var data: ChampionData = load("res://data/%s.tres" % n)
		var m := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
		if m == null:
			continue
		add_child(m)
		m.rotation_degrees.y = 90.0 # face +X
		m.position = Vector3(-2.5, 0, 0)
		var dt := 1.0 / FPS
		var frames := int((WALK_SECONDS + STOP_SECONDS) * FPS)
		for i in frames:
			var moving := i < int(WALK_SECONDS * FPS)
			var v := _speed if moving else 0.0
			# Several small model updates per frame, like the game at 60+ fps.
			for k in 2:
				m.position.x += v * dt * 0.5
				m.update_state(dt * 0.5, v, _speed, false, false)
			# Follow from the side: the stripes slide past and a planted foot
			# should slide with them.
			_cam.position = Vector3(m.position.x, 1.4, 4.6)
			_cam.look_at(Vector3(m.position.x, 0.9, 0))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out.path_join("%s_%03d.png" % [n, i]))
		m.queue_free()
		await get_tree().process_frame
		print("captured ", n)
	get_tree().quit()
