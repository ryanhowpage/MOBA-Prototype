extends Node3D
## Review screenshots of the Jammer model in its four states (needs a display,
## not --headless):
##   godot --path . res://tests/jammer_model_gallery.tscn -- /tmp/shots
## Left to right: inactive (before 8:30), active, being captured by red with
## 60% progress, contested at 35%, and captured (powered down). Saves
## jammer_states.png (match camera) and jammer_close.png, then quits.

const BLUE := Color(0.3, 0.55, 1.0)
const RED := Color(1.0, 0.32, 0.28)

var _dir := "user://"
var _cam: Camera3D
var _models: Array[JammerModel] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	get_window().size = Vector2i(1800, 800)
	_build_environment()
	for i in 5:
		var m := JammerModel.build(BLUE, 6.0)
		m.position = Vector3((i - 2) * 13.5, 0, 0)
		add_child(m)
		_models.append(m)
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	_models[0].set_state(false, 0.0, RED, false)
	_models[1].set_state(true, 0.0, RED, false)
	_models[2].set_state(true, 0.6, RED, false)
	_models[3].set_state(true, 0.35, RED, true)
	_models[4].set_state(true, 1.0, RED, false)
	_models[4].play_captured()
	await _frames(150)
	await _shot("jammer_states.png", Vector3(0, 0, 0), 30.0, 57.0)
	await _shot("jammer_close.png", _models[2].position, 7.0, 24.0, 1.8)
	await _shot("jammer_captured_close.png", _models[4].position, 7.0, 24.0, 1.8)
	await _shot("jammer_game_view.png", _models[3].position, 11.0, 57.0)
	get_tree().quit(0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String, target: Vector3, dist: float, pitch: float, look_y := 0.6) -> void:
	var p := deg_to_rad(pitch)
	_cam.global_position = target + Vector3(0, sin(p), cos(p)) * dist * 1.6
	_cam.look_at(target + Vector3(0, look_y, 0))
	await _frames(8)
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("saved ", file)


func _build_environment() -> void:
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
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	ground.mesh = pm
	ground.material_override = DarkRelay.hull_mat(DarkRelay.LIGHT_DECK)
	add_child(ground)
	_cam = Camera3D.new()
	_cam.fov = 40
	add_child(_cam)
	_cam.current = true
