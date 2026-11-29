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
	_check(_flat(pits["relay"]).length() < 0.01, "the Relay gate is at the center")
	var pockets: Array = pits["pockets"]
	_check(pockets.size() == 3, "three drone pockets")
	for i in 3:
		var p: Vector3 = pockets[i]
		var a := (i) % 3
		var b := (i + 1) % 3
		var c := (i + 2) % 3
		_check(_near(p.distance_to(cores[a]), p.distance_to(cores[b])) and p.distance_to(cores[c]) > p.distance_to(cores[a]) + 10.0, "pocket %d lies between %s's and %s's jungles" % [i, Game.team_name(a), Game.team_name(b)])
		var free := camps.all(func(cp): return cp.global_position.distance_to(p) > LAYOUT.pit_radius + 4.0) and Game.lanes.all(func(l): return l.distance_to(p) > LAYOUT.pit_radius + LAYOUT.lane_width * 0.5)
		_check(free, "pocket %d is clear of camps and lanes" % i)
	_check(pockets.all(func(p): return p.distance_to(pits["relay"]) > LAYOUT.pit_radius * 2.0), "pockets don't overlap the gate pit")
