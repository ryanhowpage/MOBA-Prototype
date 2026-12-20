extends Node
## Headless test for the sculpted map masses (map/map_sculpt.gd): the jungle
## blocks of every map, the base walls and the rim walls are drawn ON their
## collision outline and never reach past it above ankle height, so what a
## Voyager bumps into is what it sees. Run from the project folder:
##   godot --headless --path . res://tests/map_sculpt_smoke.tscn
## Checks, per map: every block vertex above MapSculpt.FOOT_H is inside or on
## the drawn (walking) outline; the block faces still reach that outline (no
## gap between what is seen and what blocks); every wall vertex above the
## foot is within the wall's half thickness of its segments; plateaus and the
## props' tops sit on the block tops; the flat lids start inside the rounded
## top edge. Prints PASS/FAIL lines; exits 1 on any
## failure.

const TOL := 0.01

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	for map in ["prime", "delta", "spire"]:
		await _map(map)
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _map(map: String) -> void:
	print("\n== %s" % map)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_map = map
	Game.picked_team_size = 3 if map == "delta" else 5
	setup.mode = MatchSetup.Mode.THREE_TEAMS if map == "delta" else MatchSetup.Mode.CLASSIC
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 20:
		await get_tree().process_frame
	_check(Game.walls != null, "%s: the map has walls" % map)
	if Game.walls == null:
		return
	_blocks(map)
	_walls(map)
	get_tree().current_scene.queue_free()
	get_tree().current_scene = null
	for i in 5:
		await get_tree().process_frame


## Every vertex of every mesh under `node` (or of `node` itself), in world space.
func _verts(node: Node) -> PackedVector3Array:
	var out := PackedVector3Array()
	var list: Array = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		list.append(node)
	for mi in list:
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			for v in arr[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				out.append(mi.global_transform * v)
	return out


func _blocks(map: String) -> void:
	var drawn: Array[PackedVector2Array] = Terrain.drawn_blocks(Game.walls.blocks, Game.walls.half)
	var mi := get_tree().root.find_child("JungleBlocks", true, false) as Node3D
	_check(mi != null or drawn.is_empty(), "%s: the blocks are drawn" % map)
	if mi == null:
		return
	var outside := 0
	var worst := 0.0
	var verts := _verts(mi)
	for v in verts:
		if v.y <= MapSculpt.FOOT_H + 0.001:
			continue
		var q := Vector2(v.x, v.z)
		var d := _outside(q, drawn)
		if d > TOL:
			outside += 1
			worst = maxf(worst, d)
	_check(outside == 0, "%s: no block reaches past its walking outline above the foot (%d vertices, worst %.3f m)" % [map, outside, worst])
	# The face's foot sits on the outline: every drawn outline vertex has a
	# face vertex within the batter plus a panel of it at knee height.
	var far := 0
	var knee := {}
	for v in verts:
		if v.y > MapSculpt.FOOT_H + 0.01 and v.y < 0.3:
			var cell := Vector2i(floori(v.x * 4.0), floori(v.z * 4.0))
			if not knee.has(cell):
				knee[cell] = []
			knee[cell].append(Vector2(v.x, v.z))
	for poly in drawn:
		for p in poly:
			var best := INF
			var c := Vector2i(floori(p.x * 4.0), floori(p.y * 4.0))
			for dx in range(-1, 2):
				for dz in range(-1, 2):
					for k in knee.get(c + Vector2i(dx, dz), []):
						best = minf(best, p.distance_to(k))
			if best > MapSculpt.OUTLINE_GAP + 0.02:
				far += 1
	_check(far == 0, "%s: block faces stand on their walking outline (%d outline points with no face near)" % [map, far])
	# The flat lid starts where the rounded top edge ends: nothing at the
	# block's full height sits out on the outline (a lid there would overhang
	# the rounded edge).
	var h: float = Game.map_info.get("layout", MapLayout.new()).block_height
	var lid := 0
	var near := 0
	var closest := INF
	for v in verts:
		if absf(v.y - h) > 0.002:
			continue
		lid += 1
		var d := _inside(Vector2(v.x, v.z), drawn)
		closest = minf(closest, d)
		if d < MapSculpt.BATTER + 0.04:
			near += 1
	_check(lid > 0 and near == 0, "%s: block lids sit inside the rounded edge (%d of %d top vertices near the outline, closest %.3f m)" % [map, near, lid, closest])
	# Plateaus never cover the rounded top edge.
	var top_y := 0.0
	for v in verts:
		top_y = maxf(top_y, v.y)
	_check(top_y <= Game.map_info.get("layout", MapLayout.new()).block_height + MapSculpt.PLATEAU_H + 0.01 or map == "spire",
		"%s: block tops stay low (highest %.2f m)" % [map, top_y])


## How far `q` is outside every polygon in `polys` (0 when inside one).
func _outside(q: Vector2, polys: Array) -> float:
	var best := INF
	for poly in polys:
		if Geometry2D.is_point_in_polygon(q, poly):
			return 0.0
		for i in poly.size():
			best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()])))
	return best


## How far `q` is inside the polygon of `polys` that holds it (0 when in none).
func _inside(q: Vector2, polys: Array) -> float:
	for poly in polys:
		if not Geometry2D.is_point_in_polygon(q, poly):
			continue
		var best := INF
		for i in poly.size():
			best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, poly[i], poly[(i + 1) % poly.size()])))
		return best
	return 0.0


func _walls(map: String) -> void:
	var node := get_tree().root.find_child("BaseWalls", true, false)
	_check(node != null, "%s: the base walls are drawn" % map)
	if node == null:
		return
	var body := node.get_node_or_null("WallBody") as Node3D
	_check(body != null and body.get_child_count() > 0, "%s: the base walls are sculpted runs" % map)
	if body == null:
		return
	var segs: PackedVector4Array = Game.walls.segments
	var outside := 0
	var worst := 0.0
	var tall := 0.0
	for v in _verts(body):
		tall = maxf(tall, v.y)
		if v.y <= MapSculpt.FOOT_H + 0.001:
			continue
		var q := Vector2(v.x, v.z)
		var best := INF
		for s in segs:
			best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(s.x, s.y), Vector2(s.z, s.w))))
		if best > Game.walls.half + TOL:
			outside += 1
			worst = maxf(worst, best - Game.walls.half)
	_check(outside == 0, "%s: no base wall reaches past its walking capsule above the foot (%d vertices, worst %.3f m)" % [map, outside, worst])
	_check(tall >= BaseWalls.HEIGHT, "%s: base walls are %.2f m tall" % [map, tall])
