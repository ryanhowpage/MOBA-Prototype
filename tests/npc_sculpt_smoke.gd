extends Node
## Headless test: every sculpted NPC mesh set (art/npc_meshes/<id>.res,
## built in Blender by tools/npc_meshes) still fits its model. Checks that the
## set applies in place of the old parts, every piece has a material, painted
## pieces shade by their baked occlusion, only kept parts still draw beside
## the pieces, named and posed nodes survive for gameplay and animations,
## the game's cached and batched copies draw the sculpt, and a change to the
## model's builder marks the set stale.
##   godot --headless --path . res://tests/npc_sculpt_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

const Catalog := preload("res://tools/npc_meshes/catalog.gd")
var _failures := 0


func _ready() -> void:
	var ids: Array = []
	for f in DirAccess.get_files_at(NpcSculpt.DIR):
		if f.ends_with(".res"):
			ids.append(f.get_basename())
	_check(not ids.is_empty(), "found %d sculpted NPC mesh sets" % ids.size())
	for id in ids:
		_check(id in Catalog.IDS, "%s is in the catalog" % id)
		if not id in Catalog.IDS:
			continue
		_one(id)
	_stale()
	_game_copies()
	_walls()
	print("npc_sculpt_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _one(id: String) -> void:
	var old: Node3D = Catalog.build(id, false)[0]
	add_child(old)
	var named := {}
	for n in old.find_children("*", "Node3D", true, false):
		if not String(n.name).begins_with("@"):
			named[BlendedBody.index_path(old, n)] = String(n.name)
	var posed := []
	if old is NpcModels.Rig:
		for k in old.parts:
			posed.append(k)
	old.free()
	var built := Catalog.build(id, true)
	var m: Node3D = built[0]
	add_child(m)
	_check(m.get_meta("npc_sculpt", "") == id, "%s: the sculpted set applies" % id)
	var res := NpcSculpt.load_set(id)
	var meshes := {}
	for p in res.get_meta("pieces"):
		meshes[p[2]] = str(p[1])
	var pieces := 0
	var no_mat := 0
	var stray := 0
	var flat_paint := 0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		var mat = (mi as MeshInstance3D).material_override
		if meshes.has(mesh):
			pieces += 1
			if mat == null:
				no_mat += 1
			elif mat is StandardMaterial3D and not mat.emission_enabled and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not mat.vertex_color_use_as_albedo:
				flat_paint += 1
			continue
		if mi.has_meta("npc_sculpt_keep"):
			continue
		# Particles' draw meshes and unit cues added after the model are not
		# model parts; anything else drawing is a part the sculpt missed.
		if mi.get_parent() is GPUParticles3D or mi.get_parent() is CPUParticles3D:
			continue
		stray += 1
		push_warning("%s: stray part %s (%s)" % [id, BlendedBody.index_path(m, mi), mesh.get_class()])
	_check(pieces > 0, "%s: %d sculpted pieces draw" % [id, pieces])
	_check(no_mat == 0, "%s: every piece has a material (%d without)" % [id, no_mat])
	_check(flat_paint == 0, "%s: painted pieces shade by their baked occlusion (%d flat)" % [id, flat_paint])
	_check(stray == 0, "%s: only kept parts draw beside the sculpt (%d stray)" % [id, stray])
	var lost := 0
	for path in named:
		var n := m.find_child(named[path], true, false)
		if n == null:
			lost += 1
			push_warning("%s: named node %s is gone" % [id, named[path]])
	_check(lost == 0, "%s: named nodes survive (%d lost)" % [id, lost])
	if m is NpcModels.Rig:
		var dead := 0
		for k in posed:
			if not m.parts.has(k) or not is_instance_valid(m.parts[k]):
				dead += 1
		_check(dead == 0, "%s: posed parts survive (%d lost)" % [id, dead])
	m.free()


## A model whose builder changed (a part added) keeps its old parts.
func _stale() -> void:
	var m: Node3D = Catalog.build("minion_melee", false)[0]
	add_child(m)
	var extra := MeshInstance3D.new()
	extra.mesh = BoxMesh.new()
	extra.material_override = StandardMaterial3D.new()
	m.get_node("Body").add_child(extra)
	NpcSculpt.enabled = true
	var ok := NpcSculpt.apply(m, "minion_melee", NpcLook.MINION)
	_check(not ok and not m.has_meta("npc_sculpt"), "a changed model skips its stale set")
	m.free()
	# A Jammer with a different capture radius still gets its sculpt.
	if NpcSculpt.has_mesh("jammer"):
		var j := JammerModel.build(Color(0.3, 0.55, 1.0), 7.0)
		add_child(j)
		_check(j.has_meta("npc_sculpt") and j.get_node_or_null("CaptureRing") != null,
			"jammer: a wider capture ring keeps the sculpt")
		j.free()


## Walls and the Dry Dock are drawn from repeated pieces: whatever the length,
## the copies end where the wall ends and stay cheap.
func _walls() -> void:
	NpcSculpt.enabled = true
	for id in WallMarkerModels.IDS:
		_check(id in Catalog.IDS and NpcSculpt.has_mesh(id), "%s has a sculpted set" % id)
	for w in [["scaffold_bay", WallMarkerModels.SCAFFOLD_BAY, 5.0], ["scaffold_bay", WallMarkerModels.SCAFFOLD_BAY, 8.0],
			["survey_bay", WallMarkerModels.SURVEY_BAY, 4.0], ["survey_bay", WallMarkerModels.SURVEY_BAY, 6.0]]:
		var at := WallMarkerModels.bay_places(w[1], w[2])
		var box := _copies_bounds(w[0], at)
		_check(absf(box.position.x + w[2] * 0.5) < 0.2 and absf(box.end.x - w[2] * 0.5) < 0.2,
			"%s: %d bays span a %.0f m wall (%.2f to %.2f)" % [w[0], at.size(), w[2], box.position.x, box.end.x])
	for sill in [false, true]:
		var size := _copies_bounds("dock_sill" if sill else "dock_post", WallMarkerModels.dock_places(5.0, sill)).size
		_check(minf(size.x, size.z) > 9.8 and maxf(size.x, size.z) < 11.0, "the Dry Dock fits its 5 m circle (%s)" % size)
	var root := Node3D.new()
	add_child(root)
	WallMarkerModels.add_wall(root, "scaffold_bay", "scaffold_post", WallMarkerModels.SCAFFOLD_BAY, 8.0, Color.YELLOW, Color.WHITE, Color.BLUE)
	_check(root.get_child_count() > 0 and root.get_child_count() <= 12, "an 8 m wall takes %d draws" % root.get_child_count())
	root.free()


## What copies of a wall piece cover. (A headless run keeps no MultiMesh
## transforms, so this measures from the places themselves.)
func _copies_bounds(id: String, at: Array[Transform3D]) -> AABB:
	var out := AABB()
	var first := true
	for part in WallMarkerModels._parts(id, Color.YELLOW, Color.WHITE, Color.BLUE):
		var corners: PackedVector3Array = part[0].get_faces()
		for t in at:
			for p in t * part[2] * corners:
				out = AABB(p, Vector3.ZERO) if first else out.expand(p)
				first = false
	return out


## The game's own copies (cached, instanced, batched) draw the sculpt, in
## about as many draw nodes as the old parts did.
func _game_copies() -> void:
	for kind in ["melee", "caster", "cannon"]:
		if not NpcSculpt.has_mesh("minion_" + kind):
			continue
		NpcModels._models.clear()
		NpcSculpt.enabled = false
		var old := NpcModels.lane_creep(kind, Color(1.0, 0.32, 0.28))
		NpcSculpt.enabled = true
		NpcModels._models.clear()
		var a := NpcModels.lane_creep(kind, Color(1.0, 0.32, 0.28))
		var b := NpcModels.lane_creep(kind, Color(1.0, 0.32, 0.28))
		add_child(old)
		add_child(a)
		add_child(b)
		var drawn := _drawn(b)
		var was := _drawn(old)
		_check(b.has_meta("npc_sculpt") and drawn > 0 and drawn <= was + 6,
			"%s minion copy draws its sculpt in %d draw nodes (old parts: %d)" % [kind, drawn, was])
		_check(b.get_node_or_null("Body") != null and b.find_child("Eye", true, false) != null,
			"%s minion copy keeps Body and Eye" % kind)
		old.free()
		a.free()
		b.free()
	NpcModels._models.clear()


func _drawn(m: Node) -> int:
	var n := 0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh != null:
			n += 1
	return n


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1
