extends Node
## Headless test for Relay Prime's art (map/looks/prime.gd). Run from the
## project folder:
##   godot --headless --path . res://tests/prime_look_smoke.tscn
## 1. The baked distance picture belongs to today's layout. If this fails, the
##    layout changed: rebake with tools/map_look/ (see dump_prime.gd).
## 2. The picture lines up with the map: solid in the middle of every block,
##    open on every lane and camp.
## 3. The layout uses no loose rocks or lane walls, which this look doesn't
##    draw (they would block walking unseen).
## 4. Everything on a block top stands inside the block's edge and stays low.
## 5. The river stays off the lanes: no water drawn on them or past the side
##    lanes, and no drip or wake ring reaching over a lane, a bank or a pit.
## 6. A server without presentation builds none of it.
## Prints PASS/FAIL lines; exits 1 on any failure.

const LAYOUT := preload("res://data/map/three_lane.tres")
## Highest any roof or crystal may reach (m), and how far in from the edge a
## part must stand for each meter it rises above the block.
const TOP_LIMIT := 3.6
const SET_BACK := 0.6

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	var baked: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/map/prime_field.json"))
	_check(baked.get("key", "") == PrimeLook.layout_key(LAYOUT), "the distance picture was baked from today's layout")
	_check(LAYOUT.rocks.is_empty() and LAYOUT.walls.is_empty(), "the layout has no loose rocks or lane walls")
	var world := _build()
	_field()
	_tops(world)
	_river(world)
	var used := {}
	for mi: GeometryInstance3D in world.find_children("*", "GeometryInstance3D", true, false):
		used[mi.material_override] = true
	var idle := FogOverlay.tinted.filter(func(m: Material) -> bool: return not used.has(m)).size()
	_check(idle == 0, "the fog tints only paint that is on the map (%d left over)" % idle)
	world.free()
	var shown := Game.presentation
	Game.presentation = false
	world = _build()
	var art: Array = ["Deck", "BlockTops", "LaneStrip0"].filter(func(n: String) -> bool: return world.find_child(n, true, false) != null)
	var river := get_tree().get_nodes_in_group("prime_river").any(func(n: Node) -> bool: return world.is_ancestor_of(n))
	_check(art.is_empty() and not river, "a server without presentation draws no art")
	Game.presentation = shown
	world.free()
	Game.reset()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _build() -> Node3D:
	Game.reset()
	var world := Node3D.new()
	add_child(world)
	Game.world = world
	ThreeLaneMap.build(world, LAYOUT)
	return world


func _field() -> void:
	var img := PrimeLook.FIELD.get_image()
	var solid := 0
	var blocks := Terrain.mirrored_blocks(LAYOUT)
	for poly in blocks:
		var tris := Geometry2D.triangulate_polygon(poly)
		var mid := (poly[tris[0]] + poly[tris[1]] + poly[tris[2]]) / 3.0
		if _at(img, mid).g > 0.0:
			solid += 1
	_check(solid == blocks.size(), "the picture is solid inside every block (%d of %d)" % [solid, blocks.size()])
	var open := 0
	var spots := 0
	for lane in Game.lanes:
		for p in lane.points:
			var c := _at(img, Vector2(p.x, p.z))
			spots += 1
			open += int(c.r > 0.0 and c.g == 0.0)
	_check(open == spots, "and open along every lane (%d of %d points)" % [open, spots])
	var pads := 0
	var camps := 0
	for camp in Game.map_info["camps"]:
		if camp is PrismKoiCamp:
			continue
		camps += 1
		var c := _at(img, Vector2(camp.global_position.x, camp.global_position.z))
		pads += int(c.a < 0.05 and c.g == 0.0)
	_check(pads == camps, "and marks every camp's pad (%d of %d)" % [pads, camps])


func _at(img: Image, p: Vector2) -> Color:
	var uv := p / (PrimeLook.FIELD_HALF * 2.0) + Vector2(0.5, 0.5)
	return img.get_pixelv(Vector2i(uv * Vector2(img.get_size())))


func _tops(world: Node3D) -> void:
	var drawn := Terrain.drawn_blocks(Game.walls.blocks, Game.walls.half)
	var tops := world.find_child("BlockTops", true, false)
	_check(tops != null and tops.get_child_count() > drawn.size() / 2, "most blocks carry rock or machinery")
	if tops == null:
		return
	var high := 0.0
	var close := 0
	var worst := 0.0
	for mi: MeshInstance3D in tops.get_children():
		var poly := drawn[int(String(mi.name).trim_prefix("Top"))]
		var seen := {}
		for v in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			if seen.has(v):
				continue
			seen[v] = true
			high = maxf(high, v.y)
			var p := Vector2(v.x, v.z)
			var inside := MapLook._edge_dist(poly, p) if Geometry2D.is_point_in_polygon(p, poly) else -1.0
			var need := maxf(v.y - LAYOUT.block_height, 0.0) * SET_BACK
			if inside < need:
				close += 1
				worst = maxf(worst, need - inside)
	_check(high <= TOP_LIMIT, "block tops stay under %.1f m (highest %.2f m)" % [TOP_LIMIT, high])
	_check(close == 0, "nothing on a block top rises near its edge, where it could hide a unit (%d points, worst %.2f m)" % [close, worst])


func _river(world: Node3D) -> void:
	var river := get_tree().get_first_node_in_group("prime_river") as MeshInstance3D
	var paths: Array[PackedVector2Array] = []
	for lane in Game.lanes:
		paths.append(LaneRibbon.centerline(lane.points, lane.width, 0.0))
	# Round the map by the top lane and back by the bottom one.
	var loop := paths[2].duplicate()
	loop.reverse()
	loop = paths[0] + loop
	var half: float = LAYOUT.lane_width * 0.5
	var spots := 0
	var leaks := 0
	var past := 0
	var verts := river.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	for i in range(0, verts.size(), 3):
		for a in 9:
			for b in 9 - a:
				var v := verts[i] + (verts[i + 1] - verts[i]) * a / 8.0 + (verts[i + 2] - verts[i]) * b / 8.0
				var p := Vector2(v.x, v.z)
				spots += 1
				leaks += int(_lane_gap(paths, p) < half - ThreeLaneMap.LANE_TUCK - 0.05)
				past += int(not Geometry2D.is_point_in_polygon(p, loop))
	_check(spots > 0 and leaks == 0, "no river is drawn on a lane (%d of %d spots)" % [leaks, spots])
	_check(past == 0, "or past the side lanes, by the rim wall (%d spots)" % past)

	var wanted := Display.map_atmosphere
	Display.map_atmosphere = true
	MapAtmosphere.force = true
	Game.map_id = MatchSetup.MAP_PRIME
	var air := MapAtmosphere.attach(world, MatchSetup.MAP_PRIME, Game.map_info, LAYOUT.river_width * 0.5)
	MapAtmosphere.force = false
	Display.map_atmosphere = wanted
	var pits: Dictionary = Game.map_info["pits"]
	var rings := 0
	var over := 0
	var starts: Array[Vector3] = []
	# Drips anywhere, and wakes on a grid of spots around the river.
	for i in 1500:
		starts.append(air._random_water_point(Vector3.INF))
	for x in range(-80, 81):
		for d in range(-9, 10):
			starts.append(Vector3(x + d * 0.5, 0.0, x - d * 0.5))
	for at in starts:
		var p := Vector2(at.x, at.z)
		var r := air._ring_size(p, 2.6) * 0.5
		if r <= 0.0:
			continue
		rings += 1
		var ok := _lane_gap(paths, p) >= half + r - 0.05
		ok = ok and absf(p.x - p.y) * 0.70710678 + r <= LAYOUT.river_width * 0.5 + 0.01
		for key in ["salvage", "relay"]:
			ok = ok and p.distance_to(Vector2(pits[key].x, pits[key].z)) >= pits.radius + r - 0.05
		over += int(not ok)
	_check(rings > 1500 and over == 0, "drips and wakes stay on open water (%d of %d rings reach out)" % [over, rings])


## Meters from `p` to the middle of the nearest lane.
func _lane_gap(paths: Array[PackedVector2Array], p: Vector2) -> float:
	var best := INF
	for path in paths:
		for i in path.size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, path[i], path[i + 1])))
	return best
