extends Node
## Headless test for the props along The Spire's walls
## (map/looks/spire_props.gd). Run from the project folder:
##   godot --headless --path . res://tests/spire_props_smoke.tscn
## 1. Props are there, merged into a few meshes and not too many triangles.
## 2. Every piece hugs a wall, pieces that reach farther out stay low, and gear
##    on a cover block stays low on it, so nothing looks like it blocks walking
##    and no unit is hidden.
## 3. None stands on the lane, a camp's pad, a brush, a door or the Beacon.
## 4. A server builds none of it.
## Prints PASS/FAIL lines; exits 1 on any failure.

const MESHES := 12
const TRIANGLES := 90000

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	var map := Node3D.new()
	add_child(map)
	LaneMap.build(map)
	var group := map.find_child("SpireProps", true, false)
	_check(group != null, "props stand along the walls")
	if group != null:
		_props(group)
	map.free()
	Game.presentation = false
	map = Node3D.new()
	add_child(map)
	LaneMap.build(map)
	_check(map.find_child("SpireProps", true, false) == null, "a server builds none of them")
	map.free()
	Game.presentation = true
	Game.reset()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _props(group: Node) -> void:
	var drawn := Terrain.drawn_blocks(Game.walls.blocks, Game.walls.half)
	var walls := LaneMap.base_wall_segments()
	var triangles := 0
	var points := {}
	for mi: MeshInstance3D in group.get_children():
		var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		triangles += verts.size() / 3
		for v in verts:
			points[v.snappedf(0.1)] = true
	_check(group.get_child_count() <= MESHES and triangles <= TRIANGLES and triangles > 5000, "merged into %d meshes, %d triangles" % [group.get_child_count(), triangles])
	var far := 0.0
	var high := 0.0
	var top := 0.0
	var on_way := 0
	for v: Vector3 in points:
		var p := Vector2(v.x, v.z)
		var gap := minf(Terrain.rim_bounds(LaneMap.HALF)[2].x - absf(p.x), p.y + LaneMap.HALF.y + Terrain.RIM_INSET)
		for w in walls:
			gap = minf(gap, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(w.x, w.y), Vector2(w.z, w.w))) - BaseWalls.THICKNESS * 0.5)
		for poly in drawn:
			if Geometry2D.is_point_in_polygon(p, poly):
				gap = 0.0
				top = maxf(top, v.y - LaneMap.COVER_HEIGHT)
				break
			gap = minf(gap, MapLook._edge_dist(poly, p))
		far = maxf(far, gap)
		if gap > SpireProps.WALL_DEPTH + 0.15:
			high = maxf(high, v.y)
		# Icicles under a wall's lip hang over whatever is at its foot.
		if gap > 0.15 and _on_the_way(p):
			on_way += 1
	_check(far <= SpireProps.FLOOR_DEPTH + 0.1, "no piece reaches more than %.2f m from its wall (%.2f)" % [SpireProps.FLOOR_DEPTH, far])
	_check(high <= SpireProps.FLOOR_TALL + 0.1, "pieces away from the wall stay low (%.2f m)" % high)
	_check(top <= SpireProps.TOP_TALL + 0.1, "gear on the cover blocks stays low (%.2f m)" % top)
	_check(on_way == 0, "none on the lane, a camp's pad, a brush, a door or the Beacon (%d points)" % on_way)


func _on_the_way(p: Vector2) -> bool:
	for l in Game.lanes:
		if l.distance_to(Vector3(p.x, 0.0, p.y)) < LaneMap.LANE_WIDTH * 0.5 + SpireLook.DRAIN:
			return true
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		if LaneMap.HOME_CAMPS.any(func(c: Vector2) -> bool: return p.distance_to(LaneMap.turned(c, t)) < 2.4):
			return true
	if p.length() < 5.0:
		return true
	if LaneMap.doors().any(func(d: Dictionary) -> bool: return p.distance_to(Geometry2D.get_closest_point_to_segment(p, d.a, d.b)) < 0.8):
		return true
	return Game.clouds.any(func(poly: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, poly))
