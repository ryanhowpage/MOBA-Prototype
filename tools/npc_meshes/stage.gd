extends Node3D
## Renders sculpted NPC meshes for review: for each id the old parts and the
## new sculpt side by side (front three-quarter and back), and the pair at
## the game camera's height and angle.
##   xvfb-run -a godot --path . res://tools/npc_meshes/stage.tscn -- ids=minion_melee,tower out=/tmp/npc_renders
## (needs a display: run under xvfb-run with a Vulkan driver such as lavapipe)

const Catalog := preload("res://tools/npc_meshes/catalog.gd")
## How big each model is drawn in game (unit radius), so the pair is framed
## at its real size.
const SCALE := {"minion_melee": 0.45, "minion_caster": 0.4, "minion_cannon": 0.6, "minor_a": 0.55,
	"minor_a_leader": 0.8, "minor_b": 0.55, "minor_b_leader": 0.8, "minor_c": 0.55, "minor_c_leader": 0.8,
	"major": 1.2, "raider": 0.7, "raider_leader": 0.9, "sentinel": 1.1, "scrap_scout": 0.6,
	"scrap_scout_leader": 0.8, "prism_koi": 0.9, "salvage_hauler": 1.4, "salvage_drone": 0.7,
	"salvage_drone_last": 0.8, "relay_beast": 2.5}
var _out := "/tmp/npc_renders"
var _ids: Array = []
var _cam: Camera3D


func _ready() -> void:
	_ids = Catalog.IDS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.substr(4)
		elif arg.begins_with("ids="):
			_ids = Array(arg.substr(4).split(","))
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	sun.light_color = Color(0.86, 0.9, 1.0)
	sun.light_energy = 1.1
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_color = Color(0.6, 0.7, 1.0)
	rim.light_energy = 0.45
	add_child(rim)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("141A2A")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.58, 0.8)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if "TONE_MAPPER_AGX" in Environment else Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	floor_mi.mesh = pm
	floor_mi.material_override = DarkRelay.hull_mat(DarkRelay.LIGHT_DECK.darkened(0.45))
	add_child(floor_mi)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	add_child(_cam)
	_cam.current = true


func _shot(name: String) -> void:
	for f in 4:
		await RenderingServer.frame_post_draw
	var path := _out.path_join(name + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("wrote ", path)


func _bounds(m: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _run() -> void:
	get_window().size = Vector2i(1200, 700)
	_stage()
	await get_tree().process_frame
	for id in _ids:
		var s: float = SCALE.get(id, 1.0)
		var old: Node3D = Catalog.build(id, false)[0]
		var new: Node3D = Catalog.build(id, true)[0]
		add_child(old)
		add_child(new)
		for m in [old, new]:
			m.scale = Vector3.ONE * s
			m.set_process(false)
			m.rotation_degrees.y = 30.0
		await get_tree().process_frame
		var bo := _bounds(new)
		var gap := maxf(bo.size.x, bo.size.z) * 0.62 + 0.2
		old.position.x = -gap
		new.position.x = gap
		await get_tree().process_frame
		var all := _bounds(old).merge(_bounds(new))
		var center := all.get_center()
		var span := maxf(all.size.x * 0.62, all.size.y * 1.05)
		_cam.fov = 30.0
		var d := span * 0.5 / tan(deg_to_rad(15.0)) * 1.2
		_cam.position = center + Vector3(0, 0.35, 1).normalized() * d
		_cam.look_at(center)
		await _shot(id + "_front")
		for m in [old, new]:
			m.rotation_degrees.y = 210.0
		await _shot(id + "_back")
		# Game camera: CameraRig.BASE_OFFSET (0, 17, 11) at zoom 0.6, fov 50,
		# cropped round the pair.
		for m in [old, new]:
			m.rotation_degrees.y = 20.0
		get_window().size = Vector2i(1920, 1080)
		_cam.fov = 50.0
		_cam.position = center * Vector3(1, 0, 1) + Vector3(0, 17, 11) * 0.6
		_cam.look_at(center * Vector3(1, 0, 1))
		for f in 4:
			await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var w := clampi(int(all.size.x * 70.0) + 160, 300, 1900)
		var h := clampi(int(w * 0.6), 200, 1070)
		img = img.get_region(Rect2i(960 - w / 2, 540 - h / 2 - 30, w, h))
		img.save_png(_out.path_join("%s_game.png" % id))
		get_window().size = Vector2i(1200, 700)
		old.queue_free()
		new.queue_free()
		await get_tree().process_frame
	get_tree().quit()
