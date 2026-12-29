extends Node
## Step 3 of a sculpted NPC mesh set (see README.md): turns the Blender
## build's JSON into res://art/npc_meshes/<id>.res for NpcSculpt. Each
## triangle belongs to the node its first vertex is weighted to (pieces are
## rigid); the triangles of one node and one material role become an
## ArrayMesh in that node's local space, with distance LODs. The signature
## comes from the live model, so a later change to its script shows up as a
## stale set.
##   godot --headless --path . res://tools/npc_meshes/import_mesh.tscn -- in=/tmp/npc_mesh ids=minion_melee,tower

const Catalog := preload("res://tools/npc_meshes/catalog.gd")


func _ready() -> void:
	var ids: Array = []
	var dir := "/tmp/npc_mesh"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ids="):
			ids = Array(arg.substr(4).split(","))
		elif arg.begins_with("in="):
			dir = arg.substr(3)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(NpcSculpt.DIR))
	var failed := false
	for id in ids:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(id + ".json")))
		var built := Catalog.build(id)
		var m: Node3D = built[0]
		add_child(m)
		var paths := PackedStringArray()
		var inv: Array[Transform3D] = []
		for b in d["bones"]:
			var path := str(b["path"])
			var live := BlendedBody.find_by_path(m, path)
			if not (live is Node3D) or BlendedBody.index_path(m, live) != path:
				push_error("%s: node %s is not in the live model; re-export the rig" % [id, path])
				failed = true
				break
			paths.append(path)
			inv.append(BlendedBody.model_xform(m, live).affine_inverse())
		if paths.size() != d["bones"].size():
			m.free()
			continue
		# (bone, role) -> [vertices, normals, colors, indices]
		var groups := {}
		var order := []
		for s in d["surfaces"]:
			var role := str(s["role"])
			var v: Array = s["vertex"]
			var nrm: Array = s["normal"]
			var c: Array = s["color"]
			var bo: Array = s["bones"]
			var idx: Array = s["index"]
			var remap := {}
			for t in range(0, idx.size(), 3):
				var bone := int(bo[int(idx[t]) * 4])
				var key := "%d|%s" % [bone, role]
				if not groups.has(key):
					groups[key] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array(), bone, role, {}]
					order.append(key)
				var g: Array = groups[key]
				var xf: Transform3D = inv[bone]
				var nb := xf.basis.inverse().transposed()
				for k in 3:
					var vi := int(idx[t + k])
					var local_map: Dictionary = g[6]
					if not local_map.has(vi):
						local_map[vi] = g[0].size()
						g[0].append(xf * Vector3(v[vi * 3], v[vi * 3 + 1], v[vi * 3 + 2]))
						g[1].append((nb * Vector3(nrm[vi * 3], nrm[vi * 3 + 1], nrm[vi * 3 + 2])).normalized())
						g[2].append(Color(c[vi * 4], c[vi * 4 + 1], c[vi * 4 + 2], c[vi * 4 + 3]))
					g[3].append(local_map[vi])
		var pieces := []
		var tris := 0
		for key in order:
			var g: Array = groups[key]
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = g[0]
			arr[Mesh.ARRAY_NORMAL] = g[1]
			arr[Mesh.ARRAY_COLOR] = g[2]
			arr[Mesh.ARRAY_INDEX] = g[3]
			var im := ImporterMesh.new()
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
			if g[3].size() > 600:
				im.generate_lods(25.0, 60.0, [])
			pieces.append([paths[g[4]], g[5], im.get_mesh()])
			tris += g[3].size() / 3
		var res := Resource.new()
		res.set_meta("pieces", pieces)
		res.set_meta("keep", PackedStringArray(d.get("keep", [])))
		res.set_meta("signature", SculptedBody.signature(m, NpcSculpt.followed_paths(pieces)))
		var path: String = NpcSculpt.DIR + str(id) + ".res"
		var err := ResourceSaver.save(res, path, ResourceSaver.FLAG_COMPRESS)
		if err != OK:
			failed = true
		print("npc mesh ", id, " -> ", path, " err=", err, " pieces=", pieces.size(), " tris=", tris)
		m.free()
	get_tree().quit(1 if failed else 0)
