extends Node
## Swaps the vertex colors of Voyager meshes for each skin in
## data/voyager_skins.json (see visuals/voyager_skins.gd) and saves them as
## art/voyager_skins/<skin id>.res.
##   godot --headless --path . res://tools/voyager_skins/bake.tscn
## Add `-- only=keel_dress_whites,null_negative` to bake just those.


func _ready() -> void:
	var only := PackedStringArray()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.substr(5).split(",", false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(VoyagerSkins.DIR))
	var count := 0
	for skin in VoyagerSkins.catalog():
		# Higher tiers have their own meshes, not base-mesh color swaps.
		if int(VoyagerSkins.catalog()[skin].get("tier", 0)) > 0:
			continue
		if only.is_empty() or only.has(skin):
			_bake(skin, str(VoyagerSkins.catalog()[skin]["voyager"]))
			count += 1
	print("baked %d skins" % count)
	get_tree().quit()


func _bake(skin: String, voyager: String) -> void:
	var mesh: ArrayMesh = load(SculptedBody.DIR + voyager + ".res")
	var roles: PackedStringArray = mesh.get_meta("roles")
	var colors := {}
	for s in roles.size():
		if not roles[s].begins_with("rgb:FFFFFF"):
			continue
		var a := mesh.surface_get_arrays(s)
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		colors[s] = _swap(skin, c, _pieces(a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_INDEX]))
	var out := Resource.new()
	out.set_meta("colors", colors)
	out.set_meta("mesh", VoyagerSkins.mesh_key(mesh))
	out.set_meta("swap", VoyagerSkins.swap_key(skin))
	ResourceSaver.save(out, VoyagerSkins.DIR + skin + ".res", ResourceSaver.FLAG_COMPRESS)


## Vertex colors hold paint times baked shade. A piece painted in one color is
## swapped by that color (its brightest vertex) and keeps its shade; a piece
## with a gradient is swapped vertex by vertex.
func _swap(skin: String, c: PackedColorArray, piece: PackedInt32Array) -> PackedByteArray:
	var top := {}
	for i in c.size():
		var p := piece[i]
		if not top.has(p) or c[i].v > top[p].v:
			top[p] = c[i]
	var plain := {}
	for i in c.size():
		var t: Color = top[piece[i]]
		var m := maxf(c[i].v, 0.004)
		var n := maxf(t.v, 0.004)
		if c[i].v > 0.06 and absf(c[i].r / m - t.r / n) + absf(c[i].g / m - t.g / n) + absf(c[i].b / m - t.b / n) > 0.16:
			plain[piece[i]] = false
	var swapped := {}
	var out := PackedByteArray()
	out.resize(c.size() * 4)
	for i in c.size():
		var p := piece[i]
		var to: Color
		if plain.get(p, true):
			if not swapped.has(p):
				swapped[p] = VoyagerSkins.recolor(skin, top[p])
			var shade: float = c[i].v / maxf(top[p].v, 0.004)
			to = Color(swapped[p].r * shade, swapped[p].g * shade, swapped[p].b * shade)
		else:
			to = VoyagerSkins.recolor(skin, c[i])
		out[i * 4] = clampi(roundi(to.r * 255.0), 0, 255)
		out[i * 4 + 1] = clampi(roundi(to.g * 255.0), 0, 255)
		out[i * 4 + 2] = clampi(roundi(to.b * 255.0), 0, 255)
		out[i * 4 + 3] = clampi(roundi(c[i].a * 255.0), 0, 255)
	return out


## Which separate piece of the mesh each vertex belongs to. A corner has one
## vertex per face normal, so vertices in the same place count as one.
func _pieces(at: PackedVector3Array, index: PackedInt32Array) -> PackedInt32Array:
	var count := at.size()
	var up := PackedInt32Array()
	up.resize(count)
	var first := {}
	for i in count:
		var spot := at[i].snappedf(0.0002)
		up[i] = first.get_or_add(spot, i)
	for i in range(0, index.size(), 3):
		var a := _root(up, index[i])
		for k in [1, 2]:
			var b := _root(up, index[i + k])
			if a != b:
				up[b] = a
	for i in count:
		up[i] = _root(up, i)
	return up


func _root(up: PackedInt32Array, i: int) -> int:
	while up[i] != i:
		i = up[i]
	return i
