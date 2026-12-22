extends Node3D
## Before/after clips of Voyager motion styles (MotionStyle): the same
## Voyager twice, side by side, fed the same inputs; the left one without
## its style (the old shared motion), the right one with it. Plays an idle
## through the first flourish, a walk, two basic attacks and the four casts.
## Needs a window (xvfb-run plus a Vulkan driver such as lavapipe):
##   xvfb-run -a godot --path . res://tools/voyager_motion/clips.tscn -- out=/tmp/clips ids=astronaut,keel
## Writes <id>/NNNN.jpg frames (30 a second); stitch with ffmpeg:
##   ffmpeg -framerate 30 -i /tmp/clips/keel/%04d.jpg -pix_fmt yuv420p keel.mp4

const FPS := 30.0
const GAP := 1.7

var _out := "/tmp/motion_clips"
var _ids: PackedStringArray = []
var _cam: Camera3D
var _label: Label


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4)
		elif arg.begins_with("ids="):
			_ids = arg.substr(4).split(",")
	get_window().size = Vector2i(960, 540)
	_build_stage()
	_run.call_deferred()


func _build_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.0
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = DarkRelay.VOID
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.85)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 60)
	floor_mi.mesh = pm
	floor_mi.material_override = DarkRelay.hull_mat()
	add_child(floor_mi)
	var stripe_mat := DarkRelay.glow_mat(DarkRelay.SIGNAL, 0.5)
	for i in 121:
		var s := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(6.0, 0.004, 0.03)
		s.mesh = b
		s.material_override = stripe_mat
		s.position = Vector3(0, 0.002, -10.0 + i * 0.5)
		add_child(s)
	_cam = Camera3D.new()
	_cam.fov = 34.0
	add_child(_cam)
	_cam.current = true
	var ui := CanvasLayer.new()
	add_child(ui)
	_label = Label.new()
	_label.position = Vector2(16, 10)
	_label.add_theme_font_size_override("font_size", 22)
	ui.add_child(_label)
	for side in [["Before (shared motion)", 0.27], ["After (own motion)", 0.73]]:
		var l := Label.new()
		l.text = side[0]
		l.add_theme_font_size_override("font_size", 20)
		l.position = Vector2(960 * float(side[1]) - 90, 500)
		ui.add_child(l)


func _run() -> void:
	for id in _ids:
		var data: ChampionData = load("res://data/%s.tres" % id)
		var before := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
		var after := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
		if before == null or after.motion == null:
			print("skipped ", id)
			continue
		before.motion = null
		add_child(before)
		add_child(after)
		var pair: Array[ChampionModel] = [before, after]
		var dir := _out.path_join(id)
		DirAccess.make_dir_recursive_absolute(dir)
		var frame := [0]
		var dt := 1.0 / FPS
		# Skip ahead to just before the first idle flourish.
		var lead := after.motion._first() - 0.6
		for k in int(lead / dt):
			for m in pair:
				m.update_state(dt, 0.0, 3.8, false, false)
		var name_ := data.display_name
		# Idle through the flourish.
		await _play(pair, dir, frame, "%s: idle" % name_, after.motion.fidget_len + 1.0, 0.0, false, "")
		# Walk toward the camera, then stop.
		await _play(pair, dir, frame, "%s: walk" % name_, 2.2, 3.8, false, "")
		await _play(pair, dir, frame, "%s: walk" % name_, 0.4, 0.0, false, "")
		# Two basic attacks.
		for a in 2:
			await _play(pair, dir, frame, "%s: basic attack" % name_, 0.35, 0.0, true, "")
			for m in pair:
				m.on_attack()
			await _play(pair, dir, frame, "%s: basic attack" % name_, 0.45, 0.0, false, "")
		for key in ["Q", "W", "E", "R"]:
			await _play(pair, dir, frame, "%s: %s" % [name_, key], 1.0 if key != "R" else 1.3, 0.0, false, key)
		before.queue_free()
		after.queue_free()
		await get_tree().process_frame
		print("captured ", id, " ", frame[0], " frames")
	get_tree().quit()


## Plays `secs` of the same inputs on both models and saves each frame.
func _play(pair: Array[ChampionModel], dir: String, frame: Array, caption: String, secs: float, speed: float, winding: bool, cast: String) -> void:
	var dt := 1.0 / FPS
	if cast != "":
		for m in pair:
			m.cast_key = cast
			m.on_cast("")
	_label.text = caption
	for i in int(secs * FPS):
		for k in 2:
			for j in pair.size():
				var m := pair[j]
				m.position.z += speed * dt * 0.5
				m.update_state(dt * 0.5, speed, 3.8, winding, false)
		for j in pair.size():
			pair[j].position.x = (j - 0.5) * GAP
			pair[j].rotation_degrees.y = 0.0
		var z := pair[0].position.z
		_cam.position = Vector3(2.4, 2.3, z + 5.2)
		_cam.look_at(Vector3(0, 0.95, z))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("%04d.jpg" % frame[0]), 0.85)
		frame[0] += 1
