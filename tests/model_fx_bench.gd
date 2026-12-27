extends Node3D
## What the bodies' own effects cost (ModelFx): ten Voyagers on screen in the
## match's camera, without them and then with them.
##   xvfb-run -a godot --path . --audio-driver Dummy --rendering-driver vulkan \
##     res://tests/model_fx_bench.tscn -- ids=flashpoint,geyser
## Prints draws, triangles, milliseconds a frame, and the script time alone.

const FRAMES := 24

var _ids: PackedStringArray = []
var _models: Array[ChampionModel] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ids="):
			_ids = a.substr(4).split(",")
	get_window().size = Vector2i(1280, 720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Game.reset()
	Game.world = self
	var main: Node = preload("res://core/main.gd").new()
	main._build_environment()
	for n in main.get_children():
		main.remove_child(n)
		add_child(n)
	main.free()
	var deck := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	deck.mesh = plane
	add_child(deck)
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.position = Vector3(0, 13.0, 9.0)
	cam.look_at(Vector3.ZERO)
	cam.make_current()
	Game.camera = cam
	var base := await _run(false)
	var with_fx := await _run(true)
	for k: String in base:
		print("%-12s without %9.2f   with %9.2f   more %+8.2f" % [k, base[k], with_fx[k], with_fx[k] - base[k]])
	get_tree().quit()


func _run(fx: bool) -> Dictionary:
	ModelFx.on = fx
	for i in 10:
		var m := ChampionModel.create(load("res://data/%s.tres" % _ids[i % _ids.size()]), Game.team_color(i % 2))
		add_child(m)
		m.position = Vector3(-6.0 + 3.0 * (i % 5), 0, -1.5 + 3.5 * (i / 5))
		_models.append(m)
	for i in 8:
		_step()
		await RenderingServer.frame_post_draw
	var script_us := 0
	var t0 := Time.get_ticks_usec()
	for i in FRAMES:
		script_us += _step()
		await RenderingServer.frame_post_draw
	var out := {
		"frame ms": (Time.get_ticks_usec() - t0) / 1000.0 / FRAMES,
		"script ms": script_us / 1000.0 / FRAMES,
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"triangles": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
	}
	for m in _models:
		m.queue_free()
	_models.clear()
	await get_tree().process_frame
	return out


func _step() -> int:
	var t := Time.get_ticks_usec()
	for m in _models:
		m.update_state(1.0 / 60.0, 3.0, 3.8, false, false)
	return Time.get_ticks_usec() - t
