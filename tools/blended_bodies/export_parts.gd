extends Node
## Step 1 of the blended-body bake (see README.md): writes each Voyager's
## parts in its rest pose (right after setup) to JSON: primitive, size,
## model-space transform, paint color, glow, and the part's child-index path
## so the game can find the same node again. It also plays the model through
## a fixed set of poses (10 s idle, a walk, an attack, Q/W/E/R casts, death)
## and records every part's transform in each, so bake.py can tell real
## joints from spinning props and held weapons and can measure stretch.
##   godot --headless --path . res://tools/blended_bodies/export_parts.tscn -- ids=astronaut,keel out=/tmp/parts


func _ready() -> void:
	var ids: Array = []
	var out := "/tmp/parts"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ids="):
			ids = Array(arg.substr(4).split(","))
		elif arg.begins_with("out="):
			out = arg.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	# Export the plain parts, never an older baked body.
	BlendedBody.enabled = false
	SculptedBody.enabled = false
	for id in ids:
		var data: ChampionData = load("res://data/%s.tres" % id)
		var m := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
		add_child(m)
		var parts := []
		var nodes: Array = []
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree():
				continue
			parts.append(_describe(m, mi))
			nodes.append(mi)
		# A part placed at random (Roche's debris) sits differently in every
		# copy of the model, so it cannot be baked into a fixed body.
		var twin := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
		for i in parts.size():
			var other := BlendedBody.find_by_path(twin, parts[i]["path"])
			parts[i]["random"] = not (other is Node3D) or not BlendedBody.model_xform(twin, other).is_equal_approx(BlendedBody.model_xform(m, nodes[i]))
		twin.free()
		for i in parts.size():
			parts[i]["poses"] = []
			parts[i]["shown"] = []
		for step in pose_script():
			_play(m, step, data)
			for i in parts.size():
				var t := BlendedBody.model_xform(m, nodes[i])
				parts[i]["poses"].append([t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z,
					t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z])
				parts[i]["shown"].append(BlendedBody.shown_in_model(m, nodes[i]))
		var f := FileAccess.open(out.path_join(id + ".json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"id": id, "parts": parts}))
		print("parts ", id, " ", parts.size())
		m.free()
	get_tree().quit()


## The poses: each entry is [event, frames, speed, winding]. Each entry is
## one sample, taken after its frames at 30 fps. Long idle catches props that
## spin; casts and death catch weapons that swing loose or drop.
static func pose_script() -> Array:
	var steps: Array = []
	for i in 30:
		steps.append(["", 10, 0.0, false])
	for i in 8:
		steps.append(["", 4, 3.8, false])
	# CQ..CR: second-form casts (Zerus condensed, Sharkbite's Jarvis).
	for ev in ["attack", "Q", "W", "E", "R", "CQ", "CW", "CE", "CR"]:
		steps.append(["", 6, 0.0, true])
		steps.append([ev, 1, 0.0, false])
		for i in 14:
			steps.append(["", 3, 0.0, false])
	steps.append(["death", 1, 0.0, false])
	for i in 12:
		steps.append(["", 5, 0.0, false])
	return steps


static func _play(m: ChampionModel, step: Array, data: ChampionData) -> void:
	match step[0]:
		"attack": m.on_attack()
		"death": m.on_death()
		"": pass
		_:
			# Cast the way Champion does: the key picks the model's pose, the
			# ability's kind sets how long it plays.
			var key: String = step[0]
			var slot := "QWER".find(key.right(1))
			var a = data.abilities[slot] if slot < data.abilities.size() else null
			m.cast_key = key
			m.on_cast(a.kind if a is AbilityData else "")
	for f in step[1]:
		m.update_state(1.0 / 30.0, step[2], 3.75, step[3], false)


static func _describe(m: ChampionModel, mi: MeshInstance3D) -> Dictionary:
	var t: Transform3D = BlendedBody.model_xform(m, mi)
	var pt: Transform3D = BlendedBody.model_xform(m, mi.get_parent())
	var mat = mi.material_override
	var col := Color.WHITE
	var glow := true
	var opaque := false
	var metal := 0.0
	if mat is StandardMaterial3D:
		metal = mat.metallic
		col = mat.albedo_color
		glow = mat.emission_enabled
		opaque = mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
	var e := {"path": BlendedBody.index_path(m, mi), "glow": glow, "opaque": opaque, "metal": metal,
		"col": [col.r, col.g, col.b],
		"basis": [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z],
		"origin": [t.origin.x, t.origin.y, t.origin.z],
		"pivot": BlendedBody.index_path(m, mi.get_parent()),
		"pivot_origin": [pt.origin.x, pt.origin.y, pt.origin.z]}
	var mesh = mi.mesh
	if mesh is BoxMesh:
		e["kind"] = "box"
		e["size"] = [mesh.size.x, mesh.size.y, mesh.size.z]
	elif mesh is ArrayMesh and mesh.has_meta("box_size"):
		var s: Vector3 = mesh.get_meta("box_size")
		e["kind"] = "box"
		e["size"] = [s.x, s.y, s.z]
	elif mesh is SphereMesh:
		e["kind"] = "sphere"
		e["size"] = [mesh.radius, mesh.height, 0]
	elif mesh is CylinderMesh:
		e["kind"] = "cyl"
		e["size"] = [mesh.top_radius, mesh.bottom_radius, mesh.height]
	elif mesh is TorusMesh:
		e["kind"] = "torus"
		e["size"] = [mesh.inner_radius, mesh.outer_radius, 0]
	else:
		e["kind"] = "other"
		e["size"] = [0, 0, 0]
	return e
