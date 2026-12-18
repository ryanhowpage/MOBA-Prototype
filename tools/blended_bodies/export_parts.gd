extends Node
## Step 1 of the blended-body bake (see README.md): writes each Voyager's
## parts in its rest pose (right after setup) to JSON: primitive, size,
## model-space transform, paint color, glow, and the part's child-index path
## so the game can find the same node again.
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
	for id in ids:
		var data: ChampionData = load("res://data/%s.tres" % id)
		var m := ChampionModel.create(data, Color(0.3, 0.55, 1.0))
		add_child(m)
		var parts := []
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			if not mi.is_visible_in_tree():
				continue
			parts.append(_describe(m, mi))
		var f := FileAccess.open(out.path_join(id + ".json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"id": id, "parts": parts}))
		print("parts ", id, " ", parts.size())
		m.free()
	get_tree().quit()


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
