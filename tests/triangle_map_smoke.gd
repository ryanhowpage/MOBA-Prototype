extends Node
## Headless test for the 3v3v3 triangle map (step 2). Run from the project folder:
##   godot --headless --path . res://tests/triangle_map_smoke.tscn
## Builds the map from data/map/triangle.tres on its own and checks it matches
## the settled layout: a base at each corner, one lane per edge joining the
## two bases at its ends, two towers and a gate per team on each of its lanes,
## core towers and a core per base, one jungle zone per team (three minor camps
## and a major camp) nearer its own base, the Relay gate at the center, and a
## drone pocket between each pair of jungles. Prints PASS/FAIL; exits 1 on failure.

const LAYOUT: TriangleLayout = preload("res://data/map/triangle.tres")

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	Game.reset()
	Game.team_count = 3
	var world := Node3D.new()
	get_tree().root.add_child(world)
	Game.world = world
	var info := TriangleMap.build(world, LAYOUT)
	await get_tree().process_frame
	_run(info)
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func _near(a: float, b: float, tol := 0.2) -> bool:
	return absf(a - b) <= tol


## True if `p` is inside the convex outline `c` (on the ground plane), at
## least `margin` meters from its edges.
func _inside(p: Vector3, c: PackedVector3Array, margin := 1.0) -> bool:
	var sign0 := 0.0
	for i in c.size():
		var a := _flat(c[i])
		var b := _flat(c[(i + 1) % c.size()])
		var d := (b - a).normalized().cross(_flat(p) - a)
		if sign0 == 0.0:
			sign0 = signf(d)
		if signf(d) != sign0 or absf(d) < margin:
			return false
	return true


func _run(info: Dictionary) -> void:
	var corners := TriangleMap.deck_outline(LAYOUT)
	var cores := []
	for t in Game.TEAMS:
		cores.append(info[t]["core"].global_position)

	print("\n== Bases")
	var r0: float = _flat(cores[0]).length()
	_check(_near(_flat(cores[1]).length(), r0) and _near(_flat(cores[2]).length(), r0), "every core is the same distance from the center (%.1f)" % r0)
	_check(_near(cores[0].distance_to(cores[1]), cores[1].distance_to(cores[2]), 0.3) and _near(cores[1].distance_to(cores[2]), cores[2].distance_to(cores[0]), 0.3), "the cores form an equilateral triangle")
	_check(cores[0].x < 0 and cores[0].z > 0 and cores[1].x > 0 and cores[1].z > 0 and cores[2].z < 0, "blue bottom-left, red bottom-right, green top")
	for t in Game.TEAMS:
		var f: Vector3 = info[t]["fountain"]
		_check(_flat(f).length() > _flat(cores[t]).length() and _inside(f, corners), "%s fountain sits behind its core, on the deck" % Game.team_name(t))
		_check(info[t]["core_towers"].size() == 2, "%s has two core towers" % Game.team_name(t))

	print("\n== Lanes")
	_check(Game.lanes.size() == 3, "three lanes")
	var pairs := [[0, 1], [1, 2], [2, 0]]
	for i in 3:
		var lane: Lane = Game.lanes[i]
		_check([lane.team_a, lane.team_b] == pairs[i], "lane %s joins %s and %s" % [lane.name, Game.team_name(pairs[i][0]), Game.team_name(pairs[i][1])])
		var start := lane.points[0]
		var end := lane.points[lane.points.size() - 1]
		_check(start.distance_to(cores[lane.team_a]) < 12.0 and end.distance_to(cores[lane.team_b]) < 12.0, "lane %s runs from base to base" % lane.name)
		var third: int = 3 - lane.team_a - lane.team_b
		_check(lane.structures[third].is_empty(), "lane %s has no %s structures" % [lane.name, Game.team_name(third)])

	print("\n== Towers and gates")
	for t in Game.TEAMS:
		var own: Array = info[t]["lanes"]
		_check(own.size() == 2 and Game.lanes[own[0]].team_a == t and Game.lanes[own[1]].team_b == t, "%s plays two lanes, outgoing first (%s)" % [Game.team_name(t), str(own)])
		_check(info[t]["gates"].size() == 2, "%s has a gate on each of its lanes" % Game.team_name(t))
		var spawns: Array = info[t]["minion_spawns"]
		_check(spawns.size() == 3 and spawns.filter(func(s): return s != null).size() == 2, "%s spawns minions on exactly two lanes" % Game.team_name(t))
		for li in own:
			var lane: Lane = Game.lanes[li]
			var st: Array = lane.structures[t]
			_check(st.size() == 3 and st.all(func(u): return u.team == t and lane.distance_to(u.global_position) < 0.5), "%s has two towers and a gate standing on lane %s" % [Game.team_name(t), lane.name])
			var outer_d := lane.team_progress(t, st[0].global_position)
			var inner_d := lane.team_progress(t, st[1].global_position)
			var gate_d := lane.team_progress(t, st[2].global_position)
			_check(outer_d > inner_d and inner_d > gate_d and outer_d < lane.length() * 0.5, "%s's outer, inner and gate are in order on its half of %s" % [Game.team_name(t), lane.name])
	var towers := Game.units.filter(func(u): return u is Tower)
	_check(towers.size() == 3 * (4 + 2), "18 towers in all (%d)" % towers.size())
	_check(Game.units.filter(func(u): return u is LaneGate).size() == 6, "6 gates in all")
	var off := Game.units.filter(func(u): return u.is_structure and not _inside(u.global_position, corners))
	_check(off.is_empty(), "every structure stands on the deck %s" % str(off.map(func(u): return "%s %s %s" % [Game.team_name(u.team), u.unit_name, u.global_position])))

	print("\n== Jungle")
	var camps: Array = info["camps"]
	_check(camps.size() == 12, "12 camps (%d)" % camps.size())
	for t in Game.TEAMS:
		var zone := camps.slice(t * 4, t * 4 + 4)
		_check(zone.filter(func(c): return c.is_major).size() == 1, "%s's zone has one major camp" % Game.team_name(t))
		var nearest_own := zone.all(func(c):
			var d0: float = c.global_position.distance_to(cores[t])
			return d0 < c.global_position.distance_to(cores[(t + 1) % 3]) and d0 < c.global_position.distance_to(cores[(t + 2) % 3]))
		_check(nearest_own, "%s's camps are nearer its own base than either other base" % Game.team_name(t))
	var clear := camps.all(func(c): return Game.lanes.all(func(l): return l.distance_to(c.global_position) > LAYOUT.lane_width * 0.5 + 3.0))
	_check(clear, "no camp sits on a lane")
	var lanes_on_deck := Game.lanes.all(func(l): return Array(l.points).all(func(p): return _inside(p, corners, LAYOUT.lane_width * 0.5)))
	_check(lanes_on_deck, "every lane lies on the deck")

	print("\n== Objectives")
	var pits: Dictionary = info["pits"]
	_check(not pits.has("relay") and _flat(pits["center"]).length() < 0.01 and Game.mode_rules().relay_gate == false, "no Relay gate on The Delta; the center is marked")
	_check(not Game.mode_rules().salvage_drones and not pits.has("pockets") and not pits.has("salvage"), "no Salvage drone pockets on The Delta (drones are off)")

	print("\n== Size")
	var lane_len: float = Game.lanes[0].length()
	_check(lane_len > 95.0, "lanes are 20%% longer than before (%.1f m, was 80.2)" % lane_len)
	var gap: float = lane_len - 2.0 * LAYOUT.lane_tower_distances[0][0]
	_check(gap >= 30.0, "%.1f m of lane between opposing outer towers" % gap)

	print("\n== Deck plating")
	var deck := Game.world.find_child("DeltaDeck", true, false) as MeshInstance3D
	_check(deck != null, "the deck exists")
	if deck != null:
		var dm := deck.material_override as ShaderMaterial
		_check(dm != null and dm.shader != null and dm.shader.code.contains("uniform vec2 green_base"), "the deck uses Relay Prime's plated deck shader, with a green plaza")
		var arr := deck.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var up := true
		for i in range(0, v.size(), 3):
			# Godot's front faces wind clockwise seen from the front, so a deck
			# facing up has (b - a) x (c - a) pointing down.
			if (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).y > 0.0:
				up = false
		_check(up, "every deck triangle faces up (lit from above, not culled)")
		if dm != null:
			for t in Game.TEAMS:
				var key: String = ["blue_base", "red_base", "green_base"][t]
				var b: Vector2 = dm.get_shader_parameter(key)
				var f := LAYOUT.world(LAYOUT.fountain, t)
				_check(b.distance_to(Vector2(f.x, f.z)) < 12.0, "%s's plaza sits on its base" % Game.team_name(t))

	print("\n== Terrain")
	var blocks: Array = Game.walls.blocks if Game.walls != null else []
	_check(blocks.size() == LAYOUT.blocks.size() * 6, "%d jungle blocks, six of each wedge piece" % blocks.size())
	_check(Game.clouds.size() == LAYOUT.clouds.size() * 6 + LAYOUT.axis_clouds.size() * 3, "%d brush clouds" % Game.clouds.size())
	_brush_strips(blocks)
	# Every block's turned and reflected images are blocks too (fair for all three).
	var fair := true
	for b in blocks:
		var c := _centroid(b)
		for im in [c.rotated(-TAU / 3.0), c.rotated(TAU / 3.0), LAYOUT.mirror(c)]:
			if not blocks.any(func(o): return _centroid(o).distance_to(im) < 0.05):
				fair = false
	_check(fair, "the jungle is the same for every team and mirrored inside each zone")
	var spots := []
	for t in Game.TEAMS:
		spots.append(info[t]["fountain"])
	for cp in camps:
		spots.append(cp.global_position)
	spots.append(pits["center"])
	for u in Game.units:
		if u.is_structure:
			spots.append(u.global_position)
	var blocked := spots.filter(func(p): return _block_dist(blocks, _flat(p)) < 3.0)
	_check(blocked.is_empty(), "no block within 3 m of a fountain, camp, structure or the gate (%s)" % str(blocked))
	var on_lane := blocks.filter(func(b): return Game.lanes.any(func(l): return Array(b).any(func(v): return l.distance_to(Vector3(v.x, 0, v.y)) < LAYOUT.lane_width * 0.5 + 1.0)))
	_check(on_lane.is_empty(), "blocks stay off the lanes (%d too close)" % on_lane.size())
	var narrow := 0
	for i in blocks.size():
		for j in range(i + 1, blocks.size()):
			if _poly_gap(blocks[i], blocks[j]) < 2.5:
				narrow += 1
	_check(narrow == 0, "every gap between blocks is 2.5 m or wider (%d narrower)" % narrow)
	var off_deck := blocks.filter(func(b): return not Array(b).all(func(v): return _inside(Vector3(v.x, 0, v.y), corners, 1.0)))
	_check(off_deck.is_empty(), "every block sits on the deck")

	print("\n== Map edge")
	var outside := [Vector3(0, 0, 70), Vector3(-80, 0, 40), Vector3(0, 0, -95), Vector3(60, 0, -30), Vector3(83, 0, 83)]
	var kept := outside.all(func(p): return _inside(Game.clamp_to_map(p), corners, 0.5) and _inside(Game.clamp_near(Vector3.ZERO, p), corners, 0.5))
	_check(kept, "clamp_to_map and clamp_near keep points beyond the edge on the deck")
	var pushed := outside.all(func(p): return _inside(Game.push_out_of_rocks(p, 0.6), corners, 1.0))
	_check(pushed, "a unit off the edge is pushed back onto the deck")
	var inner := Vector3(-10, 0, 30)
	_check(Game.clamp_to_map(inner).distance_to(inner) < 0.01, "points on the deck are left alone")


## The strip across each jungle's mouth to the Reactor is one cloud that ends
## inside the blocks on both sides, and the patch behind each lane's middle is
## clear of the lane.
func _brush_strips(blocks: Array) -> void:
	var walls := Terrain.drawn_blocks(blocks, LAYOUT.wall_thickness * 0.5)
	var in_wall := func(p: Vector2) -> bool:
		return walls.any(func(w: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, w))
	var sb := SightBlockers.current()
	var gaps := 0
	var on_lane := 0
	for t in Game.TEAMS:
		var out := TriangleLayout.turn(LAYOUT.fountain, t).normalized()
		var side := out.orthogonal()
		var home := sb.cloud_at(out * 17.0)
		for depth in [15.8, 16.4, 17.0, 17.6, 18.2]:
			for dir in [-1.0, 1.0]:
				var p: Vector2 = out * depth
				while sb.cloud_at(p) == home and home >= 0:
					p += side * dir * 0.05
				if home < 0 or not in_wall.call(p):
					gaps += 1
					print("  open ground beside the Reactor brush at %s" % p)
		for x in [-5.5, 0.0, 5.5]:
			var q := TriangleLayout.turn(Vector2(x, 47.95), t)
			if sb.cloud_at(q * 1.01) < 0 or Game.lanes.any(func(l: Lane) -> bool: return l.distance_to(Vector3(q.x, 0, q.y)) < l.width * 0.5):
				on_lane += 1
	_check(gaps == 0, "the brush at each jungle's mouth to the Reactor reaches the blocks on both sides")
	_check(on_lane == 0, "a brush patch sits behind each lane's middle, off the lane")


func _centroid(poly) -> Vector2:
	var c := Vector2.ZERO
	for v in poly:
		c += v
	return c / poly.size()


## Shortest distance from `q` to any block's outline (0 inside one).
func _block_dist(blocks: Array, q: Vector2) -> float:
	var best := INF
	for b in blocks:
		if Geometry2D.is_point_in_polygon(q, b):
			return 0.0
		for i in b.size():
			best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, b[i], b[(i + 1) % b.size()])))
	return best


func _poly_gap(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best := INF
	for v in a:
		best = minf(best, _block_dist([b], v))
	for v in b:
		best = minf(best, _block_dist([a], v))
	return best
