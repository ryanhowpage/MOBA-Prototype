extends Node
## Step 3 of the blended-body bake (see README.md): turns body JSON from
## bake.py into res://art/bodies/<id>.res, the skinned mesh BlendedBody loads.
##   godot --headless --path . res://tools/blended_bodies/import_body.tscn -- in=/tmp/bodies ids=astronaut,keel
## Add `relod` (and no `in=`) to give already saved bodies distance LODs.


func _ready() -> void:
	SculptedBody.enabled = false
	var src := "/tmp/bodies"
	var ids: Array = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("in="):
			src = arg.substr(3)
		elif arg.begins_with("ids="):
			ids = Array(arg.substr(4).split(","))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BlendedBody.DIR))
	if "relod" in OS.get_cmdline_user_args():
		_relod(ids)
		get_tree().quit()
		return
	for id in ids:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src.path_join(id + ".json")))
		var mesh := build(d)
		var path: String = BlendedBody.DIR + id + ".res"
		var err := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("saved ", path, " err=", err, " verts=", (d["v"] as Array).size() / 3)
	get_tree().quit()


## Rebuilds saved bodies with distance LODs, keeping their data (bodies
## baked before LODs were added). `ids` empty: every body.
static func _relod(ids: Array) -> void:
	if ids.is_empty():
		for f in DirAccess.get_files_at(BlendedBody.DIR):
			if f.ends_with(".res"):
				ids.append(f.get_basename())
	for id in ids:
		var path: String = BlendedBody.DIR + id + ".res"
		var old: ArrayMesh = load(path)
		var mesh := ArtDirection.lod_mesh(old.surface_get_arrays(0), true)
		for key in old.get_meta_list():
			mesh.set_meta(key, old.get_meta(key))
		var err := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
		print("relod ", path, " err=", err)


static func build(d: Dictionary) -> ArrayMesh:
	var fv: Array = d["v"]
	var fn: Array = d["n"]
	var fc: Array = d["c"]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for i in range(0, fv.size(), 3):
		v.append(Vector3(fv[i], fv[i + 1], fv[i + 2]))
		n.append(Vector3(fn[i], fn[i + 1], fn[i + 2]))
		c.append(Color(fc[i], fc[i + 1], fc[i + 2]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_BONES] = PackedInt32Array(d["bi"])
	arr[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(d["bw"])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array(d["i"])
	var mesh := ArtDirection.lod_mesh(arr, true)
	var binds: Array = []
	for b in d["binds"]:
		binds.append(Transform3D(Basis(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5]), Vector3(b[6], b[7], b[8])), Vector3(b[9], b[10], b[11])))
	mesh.set_meta("parts", PackedStringArray(d["parts"]))
	mesh.set_meta("binds", binds)
	# The parts' colors at bake time; BlendedBody recolors from the live parts
	# when these change.
	var cols := PackedColorArray()
	for col in d.get("cols", []):
		cols.append(Color(col[0], col[1], col[2]))
	mesh.set_meta("cols", cols)
	# Fingerprint of the model as it is now (see BlendedBody.signature).
	BlendedBody.enabled = false
	var plain := ChampionModel.create(load("res://data/%s.tres" % d["id"]), Color(0.3, 0.55, 1.0))
	BlendedBody.enabled = true
	mesh.set_meta("signature", BlendedBody.signature(plain, PackedStringArray(d["parts"])))
	plain.free()
	return mesh
