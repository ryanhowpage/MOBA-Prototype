extends Node
## Headless test for the props along Relay Prime's walls
## (map/looks/prime_props.gd) and the painted surfaces every map shares
## (map/map_paint.gd). Run from the project folder:
##   godot --headless --path . res://tests/prime_props_smoke.tscn
## 1. Props are there, merged into a few meshes and not too many triangles.
## 2. Every piece hugs a wall, and pieces that reach farther out stay low, so
##    nothing looks like it blocks walking and no unit is hidden.
## 3. None stands on a lane, in the river or on a camp's pad.
## 4. The painted surfaces are loaded, six layers of them.
## Prints PASS/FAIL lines; exits 1 on any failure.

const LAYOUT := preload("res://data/map/three_lane.tres")
const MESHES := 45
const TRIANGLES := 260000

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	Game.reset()
	var world := Node3D.new()
	add_child(world)
	Game.world = world
	ThreeLaneMap.build(world, LAYOUT)
	var group := world.find_child("WallProps", true, false)
	_check(group != null, "props stand along the walls")
	if group != null:
		_props(group)
	if group != null:
		MapPaint.show_detail(false)
		_check(not (group as Node3D).visible, "Settings > Map Detail off hides them")
		MapPaint.show_detail(true)
		_check((group as Node3D).visible, "and on shows them")
	_check(MapPaint.SURFACES.get_layers() == 6, "the painted surfaces have six layers (%d)" % MapPaint.SURFACES.get_layers())
	world.free()
	Game.reset()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _props(group: Node) -> void:
	var drawn := Terrain.drawn_blocks(Game.walls.blocks, Game.walls.half)
	var triangles := 0
	var points := {}
	for mi: MeshInstance3D in group.get_children():
		var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var index: Variant = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		triangles += ((index as PackedInt32Array).size() if index != null else verts.size()) / 3
		for v in verts:
			points[v.snappedf(0.2)] = true
	_check(group.get_child_count() <= MESHES and triangles <= TRIANGLES, "merged into %d meshes, %d triangles" % [group.get_child_count(), triangles])
	var areas: Array[Rect2] = []
	for poly in drawn:
		var area := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			area = area.expand(p)
		areas.append(area.grow(2.0))
	var far := 0.0
	var high := 0.0
	var on_way := 0
	for v: Vector3 in points:
		var p := Vector2(v.x, v.z)
		var gap := INF
		for i in drawn.size():
			if not areas[i].has_point(p):
				continue
			var poly := drawn[i]
			if Geometry2D.is_point_in_polygon(p, poly):
				gap = 0.0
				break
			gap = minf(gap, MapLook._edge_dist(poly, p))
		far = maxf(far, gap)
		if gap > PrimeProps.WALL_DEPTH + 0.15:
			high = maxf(high, v.y)
		if gap > 0.05 and _on_the_way(p):
			on_way += 1
	_check(far <= PrimeProps.FLOOR_DEPTH + 0.1, "no piece reaches more than %.2f m from its wall (%.2f)" % [PrimeProps.FLOOR_DEPTH, far])
	_check(high <= PrimeProps.FLOOR_TALL + 0.1, "pieces away from the wall stay low (%.2f m)" % high)
	_check(on_way == 0, "none on a lane, in the river, in a brush or on a camp's pad (%d points)" % on_way)


func _on_the_way(p: Vector2) -> bool:
	for l in Game.lanes:
		if l.distance_to(Vector3(p.x, 0.0, p.y)) < LAYOUT.lane_width * 0.5:
			return true
	if absf(p.x - p.y) * 0.70710678 < LAYOUT.river_width * 0.5:
		return true
	for c in LAYOUT.minor_camps + LAYOUT.major_camps + LAYOUT.extra_camps:
		if p.distance_to(c) < 2.4:
			return true
	for poly in Game.clouds:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	return false
