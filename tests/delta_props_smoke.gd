extends Node
## Headless test for the props along The Delta's walls (map/looks/delta_props.gd)
## and the distance picture its floor reads (art/map/delta_field.png). Run from
## the project folder:
##   godot --headless --path . res://tests/delta_props_smoke.tscn
## 1. Props are there, merged into a few meshes and not too many triangles.
## 2. Every piece hugs a wall, and pieces that reach farther out stay low, so
##    nothing looks like it blocks walking and no unit is hidden.
## 3. None stands on a lane, a brush, a camp's pad, a drone pocket or in a base.
## 4. The distance picture belongs to today's layout. If not, bake it again:
##    tools/map_look/dump_delta.gd.
## 5. A server builds none of it.
## Prints PASS/FAIL lines; exits 1 on any failure.

const LAYOUT: TriangleLayout = preload("res://data/map/triangle.tres")
const MESHES := 40
const TRIANGLES := 260000

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	var was: bool = Game.presentation
	Game.presentation = true
	var world := _build()
	var group := world.find_child("WallProps", true, false)
	_check(group != null, "props stand along the walls")
	if group != null:
		_props(group)
	_field()
	world.free()
	Game.presentation = false
	world = _build()
	_check(world.find_child("WallProps", true, false) == null, "a server builds none of them")
	world.free()
	Game.presentation = was
	Game.reset()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _build() -> Node3D:
	Game.reset()
	Game.team_count = 3
	Game.map_id = MatchSetup.MAP_DELTA
	var world := Node3D.new()
	add_child(world)
	Game.world = world
	TriangleMap.build(world, LAYOUT)
	return world


## The distance picture: baked from today's layout, and right in all six wedges
## once folded the way DeltaLook.FOLD_GLSL does it.
func _field() -> void:
	var baked: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/map/delta_field.json"))
	_check(baked.get("key", "") == DeltaLook.layout_key(LAYOUT), "the distance picture was baked from today's layout")
	var img := DeltaLook.FIELD.get_image()
	var drawn := Terrain.drawn_blocks(Game.walls.blocks, Game.walls.half)
	var worst := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 600:
		var p := Vector2(rng.randf_range(-40, 40), rng.randf_range(-40, 40))
		var out := Vector2(0, 1)
		for n: Vector2 in [Vector2(0.8660254, -0.5), Vector2(-0.8660254, -0.5)]:
			if p.dot(n) > p.dot(out):
				out = n
		var q := Vector2(absf(p.dot(Vector2(out.y, -out.x))), p.dot(out))
		if q.y > 36.0:
			continue
		var at := Vector2i(q / DeltaLook.FIELD_SIZE * Vector2(img.get_size()))
		var gap := 6.0
		for poly in drawn:
			gap = minf(gap, 0.0 if Geometry2D.is_point_in_polygon(p, poly) else MapLook._edge_dist(poly, p))
		worst = maxf(worst, absf(img.get_pixelv(at).r * 6.0 - gap))
	_check(worst < 0.25, "the picture gives the distance to the nearest block (off by %.2f m at most)" % worst)


func _props(group: Node) -> void:
	var drawn := Terrain.drawn_blocks(Game.walls.blocks, Game.walls.half)
	var triangles := 0
	var points := {}
	var rim := DeltaProps.rim(LAYOUT)
	for mi: MeshInstance3D in group.get_children():
		var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var index: Variant = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		triangles += ((index as PackedInt32Array).size() if index != null else verts.size()) / 3
		for v in verts:
			points[v.snappedf(0.1)] = true
	_check(group.get_child_count() <= MESHES and triangles <= TRIANGLES, "merged into %d meshes, %d triangles" % [group.get_child_count(), triangles])
	var far := 0.0
	var high := 0.0
	var on_way := 0
	for v: Vector3 in points:
		var p := Vector2(v.x, v.z)
		var gap := MapLook._edge_dist(rim, p) if Geometry2D.is_point_in_polygon(p, rim) else 0.0
		for poly in drawn:
			if Geometry2D.is_point_in_polygon(p, poly):
				gap = 0.0
				break
			gap = minf(gap, MapLook._edge_dist(poly, p))
		far = maxf(far, gap)
		if gap > DeltaProps.WALL_DEPTH + 0.15:
			high = maxf(high, v.y)
		if gap > 0.05 and _on_the_way(p):
			on_way += 1
	_check(far <= DeltaProps.FLOOR_DEPTH + 0.1, "no piece reaches more than %.2f m from its wall (%.2f)" % [DeltaProps.FLOOR_DEPTH, far])
	_check(high <= DeltaProps.FLOOR_TALL + 0.1, "pieces away from the wall stay low (%.2f m)" % high)
	_check(on_way == 0, "none on a lane, a brush, a camp, a drone pocket or in a base (%d points)" % on_way)


func _on_the_way(p: Vector2) -> bool:
	for l in Game.lanes:
		if l.distance_to(Vector3(p.x, 0.0, p.y)) < LAYOUT.lane_width * 0.5:
			return true
	for poly in Game.clouds:
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
	for t in Game.TEAMS:
		if p.distance_to(TriangleLayout.turn(LAYOUT.drone_pocket, t)) < LAYOUT.pit_radius:
			return true
		if p.distance_to(TriangleLayout.turn(LAYOUT.base_wall_center, t)) < LAYOUT.base_wall_radius:
			return true
		for c in LAYOUT.minor_camps + LAYOUT.major_camps:
			if p.distance_to(TriangleLayout.turn(c, t)) < 2.4:
				return true
	return p.length() < LAYOUT.pit_radius
