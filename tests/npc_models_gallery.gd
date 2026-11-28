extends Node3D
## Gallery of the creep, jungle and objective models, for review screenshots
## (needs a display, not --headless):
##   godot --path . res://tests/npc_models_gallery.tscn -- /tmp/shots
## (add `fx` after the folder to render only the death bursts)
## Lays every model out at its in-game size under the match lighting, then
## saves one screenshot per group into the folder given and quits.
## Also checks every builder returns a model with a "Body" node, and exits
## with code 1 if any is missing.

const BLUE := Color(0.3, 0.55, 1.0)
const RED := Color(1.0, 0.32, 0.28)

var _dir := "user://"
var _cam: Camera3D
var _failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	get_window().size = Vector2i(1600, 900)
	_build_environment()
	_build_gallery()
	_run.call_deferred()


func _run() -> void:
	await _frames(10)
	if OS.get_cmdline_user_args().has("fx"):
		get_window().size = Vector2i(1200, 1200)
		for n in get_tree().get_nodes_in_group("model"):
			n.visible = false
		await _death_shots()
		get_tree().quit(0)
		return
	# Match camera angle (steep), then low three-quarter close-ups.
	await _shot("creeps_game.png", Vector3(0, 0, -1.5), 9.0, 57.0)
	await _shot("jungle_game.png", Vector3(-1, 0, 13.5), 12.0, 57.0)
	await _shot("objectives_game.png", Vector3(2, 0, 34), 20.0, 57.0)
	await _shot("ruins_game.png", Vector3(0, 0, 46), 9.0, 57.0)
	await _shot("creeps.png", Vector3(0, 0, -1.5), 5.0, 26.0, "creeps")
	await _shot("jungle_minor.png", Vector3(-4, 0, 13.5), 6.0, 26.0, "minor")
	await _shot("jungle_major.png", Vector3(7, 0, 14), 3.6, 22.0, "major")
	await _shot("salvage.png", Vector3(-6, 0, 29.5), 4.8, 24.0, "salvage")
	await _shot("relay_gate.png", Vector3(7, 0, 26), 6.0, 16.0, "gate", 2.5)
	await _shot("relay_beast.png", Vector3(16, 0, 38), 5.5, 32.0, "beast", 2.5)
	await _shot("ruins.png", Vector3(0, 0, 46), 5.0, 26.0, "ruins")
	await _portraits()
	await _death_shots()
	print("gallery done, %d failures" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Looks down at `target` from `pitch` degrees above the ground, `dist` away.
## With a `solo` group, only that group's models show, without labels.
func _shot(file: String, target: Vector3, dist: float, pitch: float, solo := "", look_y := 0.8) -> void:
	for n in get_tree().get_nodes_in_group("model"):
		n.visible = solo == "" or n.is_in_group(solo)
	for n in get_tree().get_nodes_in_group("label"):
		n.visible = solo == ""
	var p := deg_to_rad(pitch)
	_cam.global_position = target + Vector3(0, sin(p), cos(p)) * dist * 1.6
	_cam.look_at(target + Vector3(0, look_y, 0))
	await _frames(8)
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)


## One framed, square portrait per model, three-quarter front view.
func _portraits() -> void:
	DirAccess.make_dir_recursive_absolute(_dir.path_join("portraits"))
	for n in get_tree().get_nodes_in_group("model"):
		n.visible = false
	for n in get_tree().get_nodes_in_group("label"):
		n.visible = false
	get_window().size = Vector2i(1200, 1200)
	var specs := [
		["creep_melee_blue", NpcModels.lane_creep("melee", BLUE)],
		["creep_caster_blue", NpcModels.lane_creep("caster", BLUE)],
		["creep_cannon_blue", NpcModels.lane_creep("cannon", BLUE)],
		["creep_melee_red", NpcModels.lane_creep("melee", RED)],
		["creep_caster_red", NpcModels.lane_creep("caster", RED)],
		["creep_cannon_red", NpcModels.lane_creep("cannon", RED)],
		["jungle_minor_a_shardback_leader", NpcModels.jungle("minor_a", true)],
		["jungle_minor_a_shardback", NpcModels.jungle("minor_a")],
		["jungle_minor_b_drift_jelly_leader", NpcModels.jungle("minor_b", true)],
		["jungle_minor_b_drift_jelly", NpcModels.jungle("minor_b")],
		["jungle_minor_c_scrap_hound_leader", NpcModels.jungle("minor_c", true)],
		["jungle_minor_c_scrap_hound", NpcModels.jungle("minor_c")],
		["jungle_major_hollow_warden", NpcModels.jungle("major")],
		["salvage_drone", NpcModels.salvage_drone(false)],
		["salvage_drone_last_gold", NpcModels.salvage_drone(true)],
		["relay_gate", NpcModels.relay_gate()],
		["relay_beast", NpcModels.relay_beast()],
		["tower_ruin_destroyed", NpcModels.tower_ruin("destroyed")],
		["tower_ruin_recaptured_blue", NpcModels.tower_ruin("recaptured", BLUE)],
		["tower_ruin_recaptured_red", NpcModels.tower_ruin("recaptured", RED)],
	]
	for spec in specs:
		var m: Node3D = spec[1]
		add_child(m)
		m.position = Vector3(0, 0, -15)
		m.rotation_degrees.y = 35.0
		await get_tree().create_timer(1.5).timeout  # let idle particles fill in
		var box := _bounds(m)
		var r := box.size.length() * 0.5
		var c := box.get_center()
		var p := deg_to_rad(20.0)
		var dist := r / sin(deg_to_rad(_cam.fov * 0.5)) * 0.85
		_cam.global_position = c + Vector3(0, sin(p), cos(p)) * dist
		_cam.look_at(c)
		await _frames(6)
		get_viewport().get_texture().get_image().save_png(_dir.path_join("portraits/%s.png" % spec[0]))
		print("saved portrait ", spec[0])
		m.queue_free()


## One shot per death burst, taken mid-explosion, into fx/ in the folder.
func _death_shots() -> void:
	DirAccess.make_dir_recursive_absolute(_dir.path_join("fx"))
	# Warm-up burst off camera, so shader compiles don't eat the first shot.
	NpcFx.death(self, Vector3(0, 0, 100), "melee", BLUE, 0.5)
	await get_tree().create_timer(1.5).timeout
	var specs := [["melee", BLUE, 0.45], ["caster", RED, 0.4], ["cannon", BLUE, 0.6],
		["minor_a", DarkRelay.NEBULA, 0.6], ["minor_b", DarkRelay.NEBULA, 0.6], ["minor_c", DarkRelay.NEBULA, 0.6],
		["major", DarkRelay.NEBULA, 1.1], ["salvage", DarkRelay.NEBULA.lightened(0.25), 1.0],
		["salvage_last", NpcModels.LOOT, 1.0], ["relay_beast", NpcModels.RELAY, 1.4], ["tower", DarkRelay.SIGNAL, 1.0]]
	for spec in specs:
		var at := Vector3(0, 0, -15)
		NpcFx.death(self, at, spec[0], spec[1], spec[2])
		NpcFx.hit(self, at + Vector3(0.8, 0, 0) * spec[2], spec[1], spec[2])
		var r: float = 1.7 * spec[2] + 0.4
		var p := deg_to_rad(20.0)
		var c := at + Vector3(0, 1.2 * spec[2], 0)
		_cam.global_position = c + Vector3(0, sin(p), cos(p)) * r / sin(deg_to_rad(_cam.fov * 0.5))
		_cam.look_at(c)
		await get_tree().create_timer(0.12).timeout
		get_viewport().get_texture().get_image().save_png(_dir.path_join("fx/death_%s.png" % spec[0]))
		print("saved fx ", spec[0])
		await get_tree().create_timer(2.8).timeout


func _bounds(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _place(model: Node3D, pos: Vector3, scale_by: float, label: String, yaw := 0.0, group := "") -> void:
	model.add_to_group("model")
	if group != "":
		model.add_to_group(group)
	if model.get_node_or_null("Body") == null:
		_failures += 1
		print("FAIL  %s has no Body node" % label)
	add_child(model)
	model.position = pos
	model.scale = Vector3.ONE * scale_by
	model.rotation_degrees.y = yaw
	if label == "":
		return
	var l := Label3D.new()
	l.add_to_group("label")
	l.text = label
	l.font_size = 40
	l.pixel_size = 0.004
	l.modulate = DarkRelay.SIGNAL
	l.outline_size = 8
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(l)
	l.position = pos + Vector3(0, 0.05, 1.4 * maxf(scale_by, 0.7) + 0.4)


func _build_gallery() -> void:
	# Row 1 (z = 0): lane creeps, blue in front, red behind facing them.
	var kinds := {"melee": 0.45, "caster": 0.4, "cannon": 0.6}
	var x := -2.5
	for k in kinds:
		_place(NpcModels.lane_creep(k, BLUE), Vector3(x, 0, 0), kinds[k], "blue " + k, 20.0, "creeps")
		_place(NpcModels.lane_creep(k, RED), Vector3(x, 0, -3), kinds[k], "red " + k, 160.0, "creeps")
		x += 2.5
	# Row 2 (z = 14): minor camps (leader at 0.625 + two at 0.5) and the major.
	var camps := ["minor_a", "minor_b", "minor_c"]
	for i in camps.size():
		var cx := -9.0 + i * 5.0
		_place(NpcModels.jungle(camps[i], true), Vector3(cx, 0, 14), 0.625, camps[i] + " leader", 15.0, "minor")
		_place(NpcModels.jungle(camps[i]), Vector3(cx - 1.4, 0, 12.8), 0.5, "", 40.0, "minor")
		_place(NpcModels.jungle(camps[i]), Vector3(cx + 1.4, 0, 12.8), 0.5, "", -20.0, "minor")
	_place(NpcModels.jungle("major"), Vector3(7, 0, 14), 1.1, "major", 25.0, "major")
	# Row 3 (z = 30): Salvage drones, then the Relay gate with its beast.
	_place(NpcModels.salvage_drone(false), Vector3(-9, 0, 30), 1.0, "salvage", 20.0, "salvage")
	_place(NpcModels.salvage_drone(false), Vector3(-6, 0, 28), 1.0, "salvage", -15.0, "salvage")
	_place(NpcModels.salvage_drone(true), Vector3(-3, 0, 30.5), 1.0, "salvage (last, gold)", 10.0, "salvage")
	_place(NpcModels.relay_gate(), Vector3(7, 0, 26), 1.0, "relay gate", 20.0, "gate")
	_place(NpcModels.relay_beast(), Vector3(16, 0, 38), 1.4, "relay beast", 30.0, "beast")
	# Row 4 (z = 46): tower ruins; the last has a stand-in tower on top.
	_place(NpcModels.tower_ruin("destroyed"), Vector3(-4.5, 0, 46), 1.0, "ruin destroyed", 0.0, "ruins")
	_place(NpcModels.tower_ruin("recaptured", BLUE), Vector3(0, 0, 46), 1.0, "ruin recaptured", 0.0, "ruins")
	_place(NpcModels.tower_ruin("recaptured", RED), Vector3(4.5, 0, 46), 1.0, "with tower", 0.0, "ruins")
	var t := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.6, 4.2, 1.6)
	t.mesh = b
	var m := DarkRelay.hull_mat()
	DarkRelay.add_rim(m, BLUE, 0.06, 2.0)
	t.material_override = m
	t.position = Vector3(4.5, 2.4, 46)
	t.add_to_group("model")
	t.add_to_group("ruins")
	add_child(t)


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
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var ground := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(400, 400)
	ground.mesh = p
	ground.position = Vector3(0, 0, 22)
	ground.material_override = DarkRelay.hull_mat(DarkRelay.HULL.darkened(0.3))
	add_child(ground)
	_cam = Camera3D.new()
	_cam.fov = 40
	add_child(_cam)
	_cam.current = true
