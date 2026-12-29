extends Node
## Headless test for The Spire's ground beside the lane: the cover blocks and
## each team's two home camps (map/lane_map.gd cover_blocks, HOME_CAMPS,
## data/map/spire_camp.tres).
## Run from the project folder:
##   godot --headless --path . res://tests/spire_flanks_smoke.tscn
## 1. Ten cover blocks, the same for both teams turned half way round: clear
##    of the lane, the brush, the Beacon's ring, the camps and the rim; they
##    block walking and sight, and units path round them.
## 2. Two home camps a team, much nearer their own fountain, spawning on time.
## 3. At 3v3 and up one bot a team farms them; at 2v2 nobody does.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _load_match(3)
	_blocks()
	_camps()
	_check(_jungle_bots(Game.TEAM_BLUE) == 1 and _jungle_bots(Game.TEAM_RED) == 1, "at 3v3 one bot a team farms the camps")
	await _load_match(2)
	_check(_jungle_bots(Game.TEAM_BLUE) == 0 and _jungle_bots(Game.TEAM_RED) == 0, "at 2v2 every bot plays the lane")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _load_match(size: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)


func _jungle_bots(team: int) -> int:
	var n := 0
	for b in get_tree().root.find_children("*", "", true, false):
		if b is JungleAI and b.champ != null and b.champ.team == team:
			n += 1
	return n


## Shortest distance from `p` to polygon `poly`'s edges (0 if inside).
func _dist_to_poly(p: Vector2, poly: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 0.0
	var best := INF
	for i in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
		best = minf(best, p.distance_to(q))
	return best


func _blocks() -> void:
	print("\n== Cover blocks")
	_check(Game.map_id == MatchSetup.MAP_SPIRE, "a 3v3 plays The Spire")
	var blocks: Array = Game.walls.blocks
	var twins := blocks.all(func(poly): return blocks.any(func(other):
		return Array(poly).all(func(v): return Array(other).any(func(w): return w.is_equal_approx(-v)))))
	_check(blocks.size() == 10 and twins, "%d cover blocks, every one with its twin across the map" % blocks.size())
	var clear := true
	var why := ""
	var half: Vector2 = Game.map_half
	for poly in blocks:
		for v in poly:
			if Game.lanes[0].distance_to(Vector3(v.x, 0, v.y)) < 3.5 + 1.0:
				clear = false
				why = "too close to the lane at %s" % v
			# As close as a brush strip fills, or 2 m to walk through.
			if absf(v.y) > half.y - 2.0:
				clear = false
				why = "too close to the rim at %s" % v
			if Vector2(v.x, v.y).length() < Game.reactor().rules.radius + 1.0:
				clear = false
				why = "inside the Beacon's ring at %s" % v
		for c in Game.map_info["camps"]:
			var cp := Vector2(c.global_position.x, c.global_position.z)
			if _dist_to_poly(cp, poly) < 3.5:
				clear = false
				why = "too close to a camp at %s" % cp
		# The strips behind the yards' long blocks meet them on purpose.
		for cloud in Game.clouds.filter(func(c: PackedVector2Array) -> bool: return absf(c[0].x) > 9.5 or c[0].x * c[0].y < 0.0):
			for v in cloud:
				if _dist_to_poly(v, poly) < 2.0:
					clear = false
					why = "too close to the brush at %s" % v
	_check(clear, "they stay clear of the lane, rim, Beacon, camps and brush " + why)
	var mid := Vector2.ZERO
	for v in blocks[0]:
		mid += v
	mid /= blocks[0].size()
	var inside := Vector3(mid.x, 0, mid.y)
	var out := Game.push_out_of_rocks(inside, 0.5)
	_check(Game.walls.block_at(Vector2(out.x, out.z)) < 0 and Game.flat_dist(out, inside) > 0.5, "a unit inside one is pushed out")
	# From the yard across the wedge to the lane.
	var a := Vector2(mid.x, mid.y - 6.0)
	var b := Vector2(mid.x, mid.y + 8.0)
	_check(SightBlockers.current().blocked(a, b), "it blocks sight across it")
	var from := Vector3(a.x, 0, a.y)
	var to := Vector3(b.x, 0, b.y)
	var wp: Vector3 = Game.walls.aim(from, to)
	_check(Game.walls.crosses(a, b) and not Game.walls.crosses(a, Vector2(wp.x, wp.z)), "units walk round it (waypoint %s)" % wp)


func _camps() -> void:
	print("\n== Home camps")
	var camps: Array = Game.map_info.get("camps", [])
	_check(camps.size() == 4, "four home camps (%d)" % camps.size())
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var mine := camps.filter(func(c): return c.side == t)
		_check(mine.size() == 2, "two of them are %s's" % Game.team_name(t))
		for c in mine:
			var own := Game.flat_dist(c.global_position, Game.map_info[t]["fountain"])
			var enemy := Game.flat_dist(c.global_position, Game.map_info[1 - t]["fountain"])
			_check(own + 25.0 < enemy, "the camp at %s is far nearer home (%.0f m, enemy %.0f m)" % [c.global_position, own, enemy])
			_check(c.data == LaneMap.CAMP_DATA and not c.is_major, "it uses the Spire camp data")
			_check(camps.any(func(o): return o.side != t and o.global_position.is_equal_approx(-c.global_position)), "the other team has its twin")
	_check(not camps[0].is_alive() and absf(camps[0].time_to_spawn() - LaneMap.CAMP_DATA.first_spawn_seconds) < 6.0,
		"they first spawn at %.0f s (%.0f s left)" % [LaneMap.CAMP_DATA.first_spawn_seconds, camps[0].time_to_spawn()])
