extends Node
## Step 3 of a sculpted Voyager mesh (see README.md): turns the Blender
## build's JSON into res://art/voyager_meshes/<id>.res, an ArrayMesh with one
## skinned surface per material role, distance LODs, and the metadata
## SculptedBody reads (bones with their rest binds, roles, kept parts, and
## the model's signature, taken from the live model so a later change to
## its script shows up as a stale mesh).
##   godot --headless --path . res://tools/voyager_meshes/import_mesh.tscn -- in=/tmp/vmesh ids=astronaut,keel

const AnyModel := preload("res://tools/voyager_meshes/any_model.gd")


func _ready() -> void:
	var ids: Array = []
	var dir := "/tmp/vmesh"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ids="):
			ids = Array(arg.substr(4).split(","))
		elif arg.begins_with("in="):
			dir = arg.substr(3)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SculptedBody.DIR + "skins"))
	SculptedBody.enabled = false
	var failed := false
	for id in ids:
		var src := FileAccess.get_file_as_string(dir.path_join(id + ".json"))
		var d: Dictionary = JSON.parse_string(src)
		var m := AnyModel.create(id, Color(0.3, 0.55, 1.0))
		add_child(m)
		var bones: Array = []
		for b in d["bones"]:
			var x: Array = b["bind"]
			var bone := {"path": str(b["path"]), "kind": str(b.get("kind", "")),
				"bind": Transform3D(Vector3(x[0], x[1], x[2]), Vector3(x[3], x[4], x[5]), Vector3(x[6], x[7], x[8]), Vector3(x[9], x[10], x[11]))}
			var live := BlendedBody.find_by_path(m, bone["path"])
			if not (live is Node3D) or BlendedBody.index_path(m, live) != bone["path"] \
					or not BlendedBody.model_xform(m, live).is_equal_approx(bone["bind"]):
				push_error("%s: bone %s does not match the live model; re-export the rig" % [id, bone["path"]])
				failed = true
				break
			for k in ["at", "foot"]:
				if b.has(k):
					bone[k] = Vector3(b[k][0], b[k][1], b[k][2])
			if b.has("floor"):
				bone["floor"] = float(b["floor"])
			bones.append(bone)
		if bones.size() != d["bones"].size():
			m.free()
			continue
		var im := ImporterMesh.new()
		var roles := PackedStringArray()
		for s in d["surfaces"]:
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = _vec3(s["vertex"])
			arr[Mesh.ARRAY_NORMAL] = _vec3(s["normal"])
			var cols := PackedColorArray()
			var c: Array = s["color"]
			for i in range(0, c.size(), 4):
				cols.append(Color(c[i], c[i + 1], c[i + 2], c[i + 3]))
			arr[Mesh.ARRAY_COLOR] = cols
			arr[Mesh.ARRAY_BONES] = PackedInt32Array(s["bones"])
			arr[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(s["weights"])
			arr[Mesh.ARRAY_INDEX] = PackedInt32Array(s["index"])
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, null, str(s["role"]))
			roles.append(str(s["role"]))
		im.generate_lods(25.0, 60.0, [])
		var mesh := im.get_mesh()
		mesh.set_meta("bones", bones)
		mesh.set_meta("roles", roles)
		mesh.set_meta("keep", PackedStringArray(d.get("keep", [])))
		mesh.set_meta("signature", SculptedBody.signature(m, SculptedBody.followed_paths(bones)))
		var path: String = SculptedBody.DIR + str(id) + ".res"
		var err := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			failed = true
		print("mesh ", id, " -> ", path, " err=", err, " surfaces=", roles.size())
		m.free()
	get_tree().quit(1 if failed else 0)


static func _vec3(a: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0, a.size(), 3):
		out.append(Vector3(a[i], a[i + 1], a[i + 2]))
	return out
