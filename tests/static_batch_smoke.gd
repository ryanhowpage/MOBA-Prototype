extends Node
## Headless test for visuals/static_batch.gd (merging rigid meshes to cut draw
## calls). Run from the project folder:
##   godot --headless --path . res://tests/static_batch_smoke.tscn
## For every lane creep and jungle model it compares the batched model with
## the same model built without batching: no more mesh nodes, the same number
## of triangles in the same place (bounds), the "Body" and "Eye" nodes still
## there, and animated pivots still holding their meshes. It also checks
## named, transparent and scaled-rim meshes are left alone, and that the
## 5v5 map's terrain merges into fewer nodes.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _look(m: Node3D, look: Array, team := Color(0, 0, 0, 0)) -> Node3D:
	NpcLook.restyle(m, look, team)
	return m


## Vertex colors are stored as 8-bit, so compare loosely.
func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	var tc := Color(0.3, 0.55, 1.0)
	# The plain builds get the same Lit Hull restyle (NpcLook) as the
	# cached ones, so only batching differs between the two. Both are the
	# box-part models (sculpted sets off): this checks batching, and
	# tests/npc_sculpt_smoke checks the sculpts.
	NpcSculpt.enabled = false
	NpcModels._models.clear()
	var cases := [
		["melee", NpcModels.lane_creep("melee", tc), _look(NpcModels._bulwark(tc), NpcLook.MINION, tc)],
		["caster", NpcModels.lane_creep("caster", tc), _look(NpcModels._lancet(tc), NpcLook.MINION, tc)],
		["cannon", NpcModels.lane_creep("cannon", tc), _look(NpcModels._siege_crawler(tc), NpcLook.MINION, tc)],
		["minor_a", NpcModels.jungle("minor_a", true), _look(NpcModels._shardback(true), NpcLook.wild("minor_a"))],
		["minor_b", NpcModels.jungle("minor_b"), _look(NpcModels._drift_jelly(false), NpcLook.wild("minor_b"))],
		["minor_c", NpcModels.jungle("minor_c"), _look(NpcModels._scrap_hound(false), NpcLook.wild("minor_c"))],
		["major", NpcModels.jungle("major"), _look(NpcModels._hollow_warden(), NpcLook.wild("major"))],
	]
	NpcSculpt.enabled = true
	NpcModels._models.clear()
	var before_total := 0
	var after_total := 0
	for c in cases:
		var batched: Node3D = c[1]
		var plain: Node3D = c[2]
		add_child(batched)
		add_child(plain)
		var a := _stats(batched)
		var b := _stats(plain)
		before_total += b.meshes
		after_total += a.meshes
		_check(a.meshes <= b.meshes, "%s: %d mesh nodes instead of %d" % [c[0], a.meshes, b.meshes])
		_check(a.tris == b.tris, "%s: same triangles (%d vs %d)" % [c[0], a.tris, b.tris])
		_check(a.box.is_equal_approx(b.box) or (a.box.position.distance_to(b.box.position) < 0.01 and a.box.size.distance_to(b.box.size) < 0.01),
			"%s: same bounds" % c[0])
		_check(batched.find_child("Body", true, false) != null, "%s: still has its Body" % c[0])
		_check((batched.find_child("Eye", true, false) != null) == (plain.find_child("Eye", true, false) != null), "%s: named Eye kept" % c[0])
		var moving_ok := true
		for anim in batched._anims:
			var n: Node3D = anim[0]
			if not is_instance_valid(n):
				moving_ok = false
		_check(moving_ok, "%s: every animated pivot survives" % c[0])
		batched.queue_free()
		plain.queue_free()
	_check(after_total * 10 < before_total * 8, "creep and jungle models: %d mesh nodes instead of %d" % [after_total, before_total])

	# Left alone: named meshes, transparent materials, scaled meshes with a rim.
	var root := Node3D.new()
	var rimmed := DarkRelay.hull_mat()
	DarkRelay.add_rim(rimmed, tc, 0.05, 2.0)
	var glass := DarkRelay.glow_mat(tc)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 3:
		NpcModels._mi(root, NpcModels._box(1, 1, 1), rimmed, Vector3(i, 0, 0))
		NpcModels._mi(root, NpcModels._box(1, 1, 1), rimmed, Vector3(i, 2, 0), Vector3.ZERO, Vector3(2, 1, 1))
		NpcModels._mi(root, NpcModels._box(1, 1, 1), glass, Vector3(i, 4, 0))
	var named := NpcModels._mi(root, NpcModels._box(1, 1, 1), rimmed, Vector3(0, 6, 0))
	named.name = "Core"
	var replaced := StaticBatch.merge(root)
	_check(replaced == 3, "only the 3 unscaled rim boxes merge (%d replaced)" % replaced)
	_check(root.get_node_or_null("Core") != null, "a named mesh is left alone")
	root.free()

	# Vertex colors (baked shading on sculpted pieces) survive a merge.
	var tinted := Node3D.new()
	var vmat := StandardMaterial3D.new()
	vmat.vertex_color_use_as_albedo = true
	vmat.vertex_color_is_srgb = true
	for i in 2:
		var arrays: Array = NpcModels._box(1, 1, 1).get_mesh_arrays()
		var cols := PackedColorArray()
		cols.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		cols.fill(Color(0.5, 0.25, 0.75))
		arrays[Mesh.ARRAY_COLOR] = cols
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		NpcModels._mi(tinted, am, vmat, Vector3(i * 2, 0, 0))
	_check(StaticBatch.merge(tinted) == 2, "two vertex-colored pieces merge")
	var kept_colors := false
	for mi in tinted.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (mi as MeshInstance3D).mesh
		if m != null and m.get_surface_count() > 0:
			var c = m.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			kept_colors = c != null and (c as PackedColorArray).size() > 0 and _near((c as PackedColorArray)[0], Color(0.5, 0.25, 0.75))
	_check(kept_colors, "merged mesh keeps its vertex colors")
	tinted.free()

	# Terrain: build the 5v5 map's terrain and count what is left.
	var layout = load("res://data/map/three_lane.tres") as MapLayout
	if layout != null:
		var holder := Node3D.new()
		add_child(holder)
		Terrain.build(holder, layout)
		var n := holder.find_children("*", "MeshInstance3D", true, false).size()
		_check(n > 0 and n < 300, "5v5 terrain builds with %d mesh nodes (about 330 before batching)" % n)
		holder.queue_free()
	else:
		print("SKIP  no 5v5 map layout resource found for the terrain check")
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _stats(root: Node3D) -> Dictionary:
	var meshes := 0
	var tris := 0
	var box := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = mi.mesh
		if m == null:
			continue
		meshes += 1
		for s in m.get_surface_count():
			var arr: Array = m.surface_get_arrays(s)
			var idx = arr[Mesh.ARRAY_INDEX]
			tris += ((idx as PackedInt32Array).size() if idx != null and (idx as PackedInt32Array).size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			var xf: Transform3D = mi.global_transform
			for v in arr[Mesh.ARRAY_VERTEX]:
				var p: Vector3 = xf * v
				if first:
					box = AABB(p, Vector3.ZERO)
					first = false
				else:
					box = box.expand(p)
	return {"meshes": meshes, "tris": tris, "box": box}
