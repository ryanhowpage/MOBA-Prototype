extends Node3D
## Renders sculpted Voyager meshes for review: for each id a portrait of the
## old parts and the new mesh side by side (front three-quarter and back),
## a strip of poses (walk, attack, Q, W, E, R, death) and the pair at the
## game camera's height and angle.
##   godot --path . res://tools/voyager_meshes/stage.tscn -- ids=astronaut,keel out=/tmp/vm_renders
## (needs a display: run under xvfb-run with a Vulkan driver such as lavapipe)

const AnyModel := preload("res://tools/voyager_meshes/any_model.gd")
const DT := 1.0 / 60.0
var _out := "/tmp/vm_renders"
var _ids: Array = []
var _cam: Camera3D


func _ready() -> void:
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


func _make(id: String, sculpted: bool, team := Game.TEAM_BLUE) -> ChampionModel:
	SculptedBody.enabled = sculpted
	var m := AnyModel.create(id, Game.team_color(team))
	SculptedBody.enabled = true
	add_child(m)
	var ring := ArtDirection.team_ring(team, Game.team_color(team), 0.62)
	ring.name = "TeamRing"
	m.add_child(ring)
	return m


func _shot(name: String) -> void:
	for f in 3:
		await RenderingServer.frame_post_draw
	var path := _out.path_join(name + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("wrote ", path)


func _look(center: Vector3, height: float, dir: Vector3, fov := 30.0) -> void:
	_cam.fov = fov
	var d := height * 0.5 / tan(deg_to_rad(fov * 0.5)) * 1.25
	_cam.position = center + dir.normalized() * d
	_cam.look_at(center)


func _settle(ms: Array, frames := 30, speed := 0.0) -> void:
	for t in frames:
		for m in ms:
			m.update_state(DT, speed, 3.75, false, false)


func _run() -> void:
	get_window().size = Vector2i(1000, 700)
	_stage()
	await get_tree().process_frame
	for id in _ids:
		var old := _make(id, false)
		var new := _make(id, true)
		old.position.x = -0.75
		new.position.x = 0.75
		for m in [old, new]:
			m.rotation_degrees.y = 28.0
		_settle([old, new])
		_look(Vector3(0, 1.05, 0), 2.6, Vector3(0, 0.3, 1))
		await _shot(id + "_front")
		# Close-ups of the top half, old and new.
		var top_y: float = new.head.global_position.y if new.head != null else 1.5
		for pair in [[old, "old"], [new, "new"]]:
			_look(Vector3(pair[0].position.x, top_y - 0.15, 0), 1.0, Vector3(0.0, 0.15, 1))
			await _shot("%s_close_%s" % [id, pair[1]])
		for m in [old, new]:
			m.rotation_degrees.y = 180.0 + 28.0
		_settle([old, new], 2)
		_look(Vector3(0, 1.05, 0), 2.6, Vector3(0, 0.3, 1))
		await _shot(id + "_back")
		# Game camera: CameraRig.BASE_OFFSET (0, 17, 11) at zoom 1, fov 50.
		for m in [old, new]:
			m.rotation_degrees.y = 20.0
		_settle([old, new], 2)
		# At 1920x1080, then cropped round the pair (what a player sees at
		# the closest zoom, 0.6, and the default zoom, 1.0).
		get_window().size = Vector2i(1920, 1080)
		_cam.fov = 50.0
		for z in [0.6, 1.0]:
			_cam.position = Vector3(0, 17, 11) * z
			_cam.look_at(Vector3.ZERO)
			for f in 3:
				await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var w := int(480 * 0.6 / z)
			var h := int(300 * 0.6 / z)
			img = img.get_region(Rect2i(960 - w / 2, 540 - h / 2 - int(40 * 0.6 / z), w, h))
			img.save_png(_out.path_join("%s_game_z%s.png" % [id, str(z)]))
		get_window().size = Vector2i(1000, 700)
		old.queue_free()
		await get_tree().process_frame
		# Pose strip on the new mesh.
		new.position = Vector3.ZERO
		new.rotation_degrees.y = 35.0
		var poses := [["idle", "", 20, 0.0, false], ["walk", "", 13, 3.8, false], ["windup", "", 8, 0.0, true],
			["attack", "attack", 4, 0.0, false], ["Q", "Q", 7, 0.0, false], ["W", "W", 7, 0.0, false],
			["E", "E", 7, 0.0, false], ["R", "R", 12, 0.0, false], ["death", "death", 50, 0.0, false]]
		for p in poses:
			if p[1] == "death":
				new.on_death()
			elif p[1] == "attack":
				new.on_attack()
			elif p[1] != "":
				new.cast_key = p[1]
				new.on_cast("area")
			for t in p[2]:
				new.update_state(DT, p[3], 3.75, p[4], false)
			_look(Vector3(0, 1.0, 0), 2.5, Vector3(0, 0.25, 1))
			await _shot("%s_pose_%s" % [id, p[0]])
			if p[1] == "death":
				new.on_revive()
			# Let the cast finish before the next one.
			for t in 60:
				new.update_state(DT, 0.0, 3.75, false, false)
		new.queue_free()
		await get_tree().process_frame
	get_tree().quit()
