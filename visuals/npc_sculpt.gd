class_name NpcSculpt
extends RefCounted
## Sculpted meshes for everything that is not a Voyager (visual overhaul,
## Dec 2026): lane minions, jungle monsters, the objectives and the team
## structures, modeled as real meshes in Blender (tools/npc_meshes) instead
## of stacks of boxes, cylinders and spheres, the way every Voyager got its
## sculpted body (visuals/sculpted_body.gd).
##
## These models are machines and armored creatures whose pieces move as
## rigid parts (a creep's blades, a hound's jaw and leg segments, a tower's
## orb), so each sculpted piece belongs to one node of the model and is drawn
## by a plain MeshInstance3D under that node. Every animation (Rig idle,
## CreepAnim, MonsterAnim, Hauler and Leviathan moves) keeps moving the same
## nodes and the new pieces move with them; no skeleton, nothing to sync per
## frame. Pieces under the same node merge in StaticBatch like the old parts,
## so a minion still costs a few draw calls.
##
## A mesh set lives in res://art/npc_meshes/<id>.res: a Resource with
## metadata:
##   "pieces":    Array of [node path, role, ArrayMesh]: a mesh in that
##                node's local space, drawn with the material for `role`.
##   "keep":      paths of the model's mesh parts that keep drawing (effects,
##                parts gameplay swaps materials on).
##   "signature": SculptedBody.signature() of the model it was built for; a
##                model script change makes apply() skip the stale set.
## Roles: "paint", "paint2", "trim" (the NpcLook body materials restyle()
## painted, by color), "part:<path or name>" (the material of that part of
## the model, so glow, team light and hit flashes carry over), "rgb:RRGGBB"
## (a matte color, ink outlined; "+plain" leaves the outline off for marks
## lying on another piece); "+metal" adds a metal finish to a painted role.
## Painted surfaces shade by the ambient occlusion baked into their vertex
## colors.
##
## Usage: build the model, NpcLook.restyle() it, then apply(model, id, look)
## once, before the model is cached or batched.

const DIR := "res://art/npc_meshes/"
## Off draws every model from its parts again (comparisons, tests, export).
static var enabled := true
## Sculpted pieces drop to their lighter LODs sooner than default meshes.
## At the game camera the 5-11k triangle sculpts looked the same at 0.35
## (Dec 20 perf pass: about 20% fewer triangles drawn, GPU frame -7% on
## The Spire with all its minions on screen).
const LOD_BIAS := 0.35
static var _sets := {}


static func has_mesh(id: String) -> bool:
	return enabled and id != "" and ResourceLoader.exists(DIR + id + ".res")


static func load_set(id: String) -> Resource:
	if not _sets.has(id):
		_sets[id] = load(DIR + id + ".res")
	return _sets[id]


## The node paths a set's pieces hang on (they feed the signature, so a moved
## pivot marks the set stale).
static func followed_paths(pieces: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for p in pieces:
		if not out.has(str(p[0])):
			out.append(str(p[0]))
	return out


## Swaps the mesh parts of `model` (built for `id`, painted in NpcLook `look`)
## for its sculpted pieces. Returns false, changing nothing, when there is no
## set or the model no longer matches it.
static func apply(model: Node3D, id: String, look: Array = []) -> bool:
	if not has_mesh(id):
		return false
	var res := load_set(id)
	var pieces: Array = res.get_meta("pieces", [])
	if pieces.is_empty():
		return false
	if res.get_meta("signature", "") != SculptedBody.signature(model, followed_paths(pieces)):
		push_warning("NpcSculpt: %s model changed since its meshes were built; rebuild them" % id)
		return false
	# Resolve everything by path before the tree changes.
	var anchors: Array[Node3D] = []
	for p in pieces:
		var n := BlendedBody.find_by_path(model, str(p[0]))
		if not (n is Node3D):
			push_warning("NpcSculpt: %s no longer matches its model; rebuild it" % id)
			return false
		anchors.append(n)
	var keep := {}
	for path in res.get_meta("keep", PackedStringArray()):
		var k := BlendedBody.find_by_path(model, path)
		if k != null:
			keep[k] = true
			k.set_meta("npc_sculpt_keep", true)
	var mats := {}
	for p in pieces:
		var role := str(p[1])
		if not mats.has(role):
			mats[role] = material(model, role, look)
	var old: Array = []
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if not keep.has(mi):
			old.append(mi)
	for i in pieces.size():
		var mi := MeshInstance3D.new()
		mi.mesh = pieces[i][2]
		mi.material_override = mats[str(pieces[i][1])]
		mi.lod_bias = LOD_BIAS
		anchors[i].add_child(mi)
	var referenced := _referenced(model)
	for n in anchors:
		referenced[n] = true
	for mi in old:
		# Nodes something may look up or move (named "Eye"/"Core", posed by
		# an animation, parents of other nodes) stay as empty pivots; the
		# rest go. Outside a Rig any part may sit in a script variable, so
		# every part stays as an empty node.
		if not (model is NpcModels.Rig) or referenced.has(mi) or mi.get_child_count() > 0 or not String(mi.name).begins_with("@"):
			(mi as MeshInstance3D).mesh = null
		else:
			mi.get_parent().remove_child(mi)
			mi.free()
	model.set_meta("npc_sculpt", id)
	return true


## Nodes a Rig animates or lets other scripts pose.
static func _referenced(model: Node3D) -> Dictionary:
	var out := {}
	if model is NpcModels.Rig:
		for a in model._anims:
			out[a[0]] = true
		for k in model.parts:
			out[model.parts[k]] = true
	return out


## The material for surface role `role` on `model` painted in `look`.
static func material(model: Node3D, role: String, look: Array = []) -> Material:
	var bits := role.split("+")
	var base := bits[0]
	var mat: Material = null
	if base.begins_with("part:"):
		var key := base.substr(5)
		var n := BlendedBody.find_by_path(model, key) if key.is_valid_int() or key.contains("/") else model.find_child(key, true, false)
		if n != null and not (n is MeshInstance3D):
			for c in n.find_children("*", "MeshInstance3D", true, false):
				if (c as MeshInstance3D).material_override != null:
					n = c
					break
		if n is MeshInstance3D:
			mat = (n as MeshInstance3D).material_override
		if mat == null:
			push_warning("NpcSculpt: no material for %s" % role)
	elif base in ["paint", "paint2", "trim"]:
		mat = _painted(model, base, look)
	elif base.begins_with("rgb:"):
		var sm := ArtDirection.trim_mat(Color(base.substr(4)))
		sm.metallic = 0.05
		sm.roughness = 0.6
		if not "plain" in bits:
			ArtDirection.add_ink(sm, look[3] if look.size() > 3 else ArtDirection.INK_WIDTH)
		mat = sm
	if not (mat is StandardMaterial3D):
		return mat
	var src: StandardMaterial3D = mat
	# Glowing and see-through materials are shared as they are (team light,
	# flashes and fades drive them). Opaque paint gets a copy that shades by
	# the baked ambient occlusion in the vertex colors.
	if src.emission_enabled or src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return src
	var sm: StandardMaterial3D = src.duplicate()
	if sm.next_pass != null:
		sm.next_pass = sm.next_pass.duplicate()
	sm.vertex_color_use_as_albedo = true
	sm.vertex_color_is_srgb = true
	if "metal" in bits:
		sm.metallic = 0.35
		sm.roughness = 0.4
	return sm


## The body materials restyle() painted (opaque or see-through, unlit, ink
## outlined), lightest first.
static func painted_materials(model: Node3D) -> Array:
	var out := []
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var sm = (mi as MeshInstance3D).material_override
		if sm is StandardMaterial3D and not sm.emission_enabled and sm.next_pass != null and not out.has(sm):
			out.append(sm)
	var lum := func(m: StandardMaterial3D) -> float: return m.albedo_color.get_luminance()
	out.sort_custom(func(a, b): return lum.call(a) > lum.call(b) + 0.0001)
	return out


## Which painted role ("paint", "paint2", "trim") material `mat` of `model`
## is, or "" if it is not a painted body. The lightest is the paint, the
## darkest the trim, the second lightest (with three or more) paint2.
static func painted_role(model: Node3D, mat: Material) -> String:
	var all := painted_materials(model)
	var i := all.find(mat)
	if i < 0:
		return ""
	if i == 0:
		return "paint"
	if i == all.size() - 1:
		return "trim"
	return "paint2" if i == 1 else "part"


## The painted body material for `which` ("paint", "paint2", "trim"), or a
## new matte one in the look's colors if the model has none.
static func _painted(model: Node3D, which: String, look: Array) -> Material:
	var all := painted_materials(model)
	if not all.is_empty():
		match which:
			"paint":
				return all[0]
			"trim":
				return all[all.size() - 1]
			_:
				return all[1] if all.size() >= 3 else all[0]
	var want := Color.GRAY
	if look.size() >= 2:
		want = look[0] if which == "paint" else (look[0].lerp(look[1], 0.3) if which == "paint2" else look[1])
	var sm := ArtDirection.trim_mat(want)
	ArtDirection.add_ink(sm, look[3] if look.size() > 3 else ArtDirection.INK_WIDTH)
	return sm
