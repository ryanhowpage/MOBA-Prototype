extends Node
## Headless test for the 5v5 map's terrain (map/terrain.gd). Run from the
## project folder:
##   godot --headless --path . res://tests/terrain_smoke.tscn
## Rocks (when the map has any): checks they are mirrored into all four jungle quadrants and keep clear
## of lanes, the river, camps and pits; that a champion sent straight through
## each rock walks around it and arrives; that a move order into a rock stops
## at its edge; that a blink into a rock lands outside it; and that in a
## 5v5 bot match nobody ends up inside a rock or stuck against one.
## Jungle blocks and lane walls: mirrored, clear of lanes, camps, pits and
## rocks, corridors 2.5 m or wider, two jungle entries on every jungle side of
## every lane, every camp and pit reachable from the fountain, a champion sent
## across any block goes round it without walking into it, and bots and
## minions never stand inside a block or wall or get stuck against one.
## Prints PASS/FAIL lines; exits 1 on any failure.

const SPEED := 8.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds / Engine.time_scale, true, false, true).timeout


func _inside_rock(p: Vector3, radius: float) -> bool:
	for o in Game.obstacles:
		if Vector2(p.x - o.x, p.z - o.y).length() < o.z + radius - 0.05:
			return true
	return false


func _inside_tower(p: Vector3, radius: float) -> bool:
	for unit in Game.units:
		if unit is Tower and unit.alive and Game.flat_dist(p, unit.global_position) < unit.radius + radius - 0.05:
			return true
	return false


func _inside_wall(p: Vector3, radius: float) -> bool:
	if Game.walls == null:
		return false
	if Game.walls.block_at(Vector2(p.x, p.z)) >= 0:
		return true
	for w in Game.walls.segments:
		var q := Vector2(p.x, p.z)
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(w.x, w.y), Vector2(w.z, w.w))) < Game.walls.half + radius - 0.05:
			return true
	return false


func _dist_to_walls(q: Vector2) -> float:
	var best := INF
	for w in Game.walls.segments:
		best = minf(best, q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(w.x, w.y), Vector2(w.z, w.w))))
	return best


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame

	print("\n== Layout")
	_check(Game.map_info.has("layout") and Game.player != null, "the 5v5 map loaded")
	if not Game.map_info.has("layout") or Game.player == null:
		return
	var layout: MapLayout = Game.map_info["layout"]
	var me: Champion = Game.player
	# Keep bots out of the way: only the player moves in this part.
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = SPEED
	_keep_cores()
	if layout.rocks.is_empty():
		print("  (this map has no rocks)")
	else:
		await _rocks(layout, me)
	await _walls(layout, me)
	# Cross an allied tower head-on with the same movement routine used by bots.
	for unit in Game.units:
		if unit is Tower and unit.team == me.team:
			var center: Vector3 = unit.global_position
			var goal := center + Vector3(3, 0, 0)
			me.global_position = center - Vector3(3, 0, 0)
			var closest := INF
			for tick in 300:
				me._move_toward(goal, 1.0 / 60.0)
				closest = minf(closest, Game.flat_dist(me.global_position, center))
			_check(closest >= unit.radius + me.radius - 0.01, "walking never crosses the tower footprint")
			_check(Game.flat_dist(me.global_position, goal) < 0.2, "the bot movement path reaches the far side of a tower")
			break

	print("\n== Bot match on the terrain")
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_INHERIT
	var ai := BotAI.new()
	ai.champ = me
	ai.lane = Game.lanes[0]
	Game.world.add_child(ai)
	me.global_position = Game.map_info[Game.TEAM_BLUE]["fountain"]
	me._last_pos = me.global_position
	var inside := 0
	var stuck := {}
	var last := {}
	var still := {}
	for step in 120:
		for k in 4:
			await _wait(0.5)
			_keep_cores()
		for u in Game.units:
			if not is_instance_valid(u) or not u.alive or u.is_structure or u.move_speed <= 0.0:
				continue
			# Mid-dash, mid-jump or knocked back, a unit may pass over terrain by
			# design; it steps back out when it lands (Unit._process).
			var airborne: bool = u.knocked or u.get("dashing") == true or float(u.get("jump_time") if u.get("jump_time") != null else 0.0) > 0.0
			if not airborne and (_inside_rock(u.global_position, u.radius) or _inside_wall(u.global_position, u.radius) or _inside_tower(u.global_position, u.radius)):
				inside += 1
				if inside <= 3:
					print("  %s inside at %s" % [u.unit_name, u.global_position])
			if not u.is_champion:
				continue
			var id: int = u.get_instance_id()
			# Stuck: pressed against a rock and not moving for 10 s while not fighting.
			var near := _inside_rock(u.global_position, u.radius + 0.15) or _inside_wall(u.global_position, u.radius + 0.15) or _inside_tower(u.global_position, u.radius + 0.15)
			if last.has(id) and Game.flat_dist(last[id], u.global_position) < 0.2 and near and u.attack_target == null and u.move_target != null:
				still[id] = still.get(id, 0) + 1
				if still[id] >= 5:
					stuck[u.unit_name] = u.global_position
			else:
				still[id] = 0
			last[id] = u.global_position
	_check(inside == 0, "no unit stood inside a rock or wall during 4 minutes of bot play (%d samples inside)" % inside)
	_check(stuck.is_empty(), "no Voyager got stuck against a rock or wall %s" % ("" if stuck.is_empty() else str(stuck)))


func _rocks(layout: MapLayout, me: Champion) -> void:
	print("\n== Rocks")
	_check(not layout.rocks.is_empty(), "the map has rocks (%d per quadrant)" % layout.rocks.size())
	_check(Game.obstacles.size() == layout.rocks.size() * 4, "rocks mirrored into four quadrants (%d)" % Game.obstacles.size())
	var clear := true
	for o in Game.obstacles:
		var p := Vector3(o.x, 0, o.y)
		for l in Game.lanes:
			if l.distance_to(p) < l.width * 0.5 + o.z + 1.5:
				clear = false
				print("  rock at %s is on the %s lane" % [p, l.name])
		if absf(o.x - o.y) * 0.7071 < layout.river_width * 0.5 + o.z:
			clear = false
			print("  rock at %s is in the river" % p)
		for c in Game.map_info["camps"]:
			if Game.flat_dist(c.global_position, p) < o.z + 4.5:
				clear = false
				print("  rock at %s crowds a camp" % p)
		for k in ["salvage", "relay"]:
			if Game.flat_dist(Game.map_info["pits"][k], p) < Game.map_info["pits"]["radius"] + o.z + 1.0:
				clear = false
				print("  rock at %s is in a pit" % p)
	_check(clear, "rocks keep clear of lanes, river, camps and pits")

	var arrived := 0
	var total := 0
	var worst := ""
	for o in Game.obstacles:
		for a in [0.0, PI * 0.5, PI, PI * 1.5]:
			var dir := Vector3(cos(a), 0, sin(a))
			var c := Vector3(o.x, 0, o.y)
			var from := Game.clamp_to_map(c - dir * (o.z + 2.5))
			var to := Game.clamp_to_map(c + dir * (o.z + 2.5))
			if _inside_rock(from, me.radius) or _inside_rock(to, me.radius) or _inside_wall(from, me.radius + 0.3) or _inside_wall(to, me.radius + 0.3):
				continue
			total += 1
			me.global_position = from
			me._last_pos = from
			me.hp = me.max_hp
			me.order_move(to)
			var limit := (Game.flat_dist(from, to) * 2.5 + 2.0) / me.current_move_speed()
			var t := 0.0
			var entered := false
			while t < limit and Game.flat_dist(me.global_position, to) > 0.3:
				await _wait(0.1)
				t += 0.1
				if _inside_rock(me.global_position, me.radius):
					entered = true
			if Game.flat_dist(me.global_position, to) <= 0.3 and not entered:
				arrived += 1
			elif worst == "":
				worst = "from %s to %s ended at %s%s" % [from, to, me.global_position, " (went inside)" if entered else ""]
	_check(arrived == total, "walked straight past every rock (%d of %d)%s" % [arrived, total, "" if worst == "" else ": " + worst])

	var o0: Vector3 = Game.obstacles[0]
	var c0 := Vector3(o0.x, 0, o0.y)
	me.global_position = c0 + Vector3(o0.z + 3.0, 0, 0.5)
	me._last_pos = me.global_position
	me.order_move(c0)
	await _wait(4.0)
	var d := Game.flat_dist(me.global_position, c0)
	_check(absf(d - (o0.z + me.radius)) < 0.15, "a move into a rock stops at its edge (%.2f m from center, rock %.1f)" % [d, o0.z])

	me.global_position = c0
	me._last_pos = c0
	await _wait(0.2)
	_check(not _inside_rock(me.global_position, me.radius), "landing inside a rock pushes you out")



func _walls(layout: MapLayout, me: Champion) -> void:
	print("\n== Jungle blocks and lane walls")
	_check(Game.walls != null and (not layout.walls.is_empty() or not layout.blocks.is_empty()),
		"the map has lane walls or jungle blocks (%d walls, %d blocks per quadrant)" % [layout.walls.size(), layout.blocks.size()])
	if Game.walls == null:
		return
	var segs: PackedVector4Array = Game.walls.segments
	var blocks: Array = Game.walls.blocks
	_check(blocks.size() == layout.blocks.size() * 4, "blocks mirrored into four quadrants (%d)" % blocks.size())
	var edges := 0
	for poly in layout.blocks:
		edges += poly.size()
	# Plus the two base walls (map/base_walls.gd), which come after them.
	var base_n := BaseWalls.for_layout(layout, Game.lanes, [Game.TEAM_BLUE, Game.TEAM_RED], Terrain.kite(layout.map_half + Terrain.RIM_INSET + 0.4, layout.base_corner_pull)).size()
	_check(base_n > 0 and segs.size() == (layout.walls.size() + edges) * 4 + base_n, "walls and block edges mirrored into four quadrants, plus %d base wall pieces (%d)" % [base_n, segs.size()])
	var half: float = Game.walls.half
	var clear := true
	for w in segs:
		var a := Vector2(w.x, w.y)
		var b := Vector2(w.z, w.w)
		var n := int(ceil(a.distance_to(b) / 0.5))
		for k in n + 1:
			var q := a.lerp(b, float(k) / n)
			var p := Vector3(q.x, 0, q.y)
			for l in Game.lanes:
				if l.distance_to(p) < l.width * 0.5 + half + 0.3:
					clear = false
					print("  wall at %s is on the %s lane" % [p, l.name])
			if absf(q.x - q.y) * 0.7071 < layout.river_width * 0.5 + half:
				clear = false
				print("  wall at %s is in the river" % p)
			for c in Game.map_info["camps"]:
				if Game.flat_dist(c.global_position, p) < 4.5:
					clear = false
					print("  wall at %s crowds a camp" % p)
			for key in ["salvage", "relay"]:
				if Game.flat_dist(Game.map_info["pits"][key], p) < Game.map_info["pits"]["radius"] + 0.5:
					clear = false
					print("  wall at %s is in a pit" % p)
	_check(clear, "walls and blocks keep clear of lanes, river, camps and pits")
	for c in Game.map_info["camps"]:
		var cp: Vector3 = c.global_position
		if Game.walls.block_at(Vector2(cp.x, cp.z)) >= 0:
			clear = false
	_check(clear, "no camp sits inside a block")
	# Corridors: the narrowest gap between two different blocks.
	var narrowest := INF
	for i in blocks.size():
		for j in range(i + 1, blocks.size()):
			narrowest = minf(narrowest, _poly_gap(blocks[i], blocks[j]))
	if not blocks.is_empty():
		_check(narrowest >= 2.5, "every corridor between blocks is 2.5 m or wider (narrowest %.1f m)" % narrowest)
	var gap_ok := true
	for o in Game.obstacles:
		var gap := _dist_to_walls(Vector2(o.x, o.y)) - o.z - half
		if gap < 2.0:
			gap_ok = false
			print("  rock at (%.1f, %.1f) is %.1f m from a wall" % [o.x, o.y, gap])
	_check(gap_ok, "every rock leaves 2 m or more to the walls")

	# Entries: walk each lane and look sideways for openings in the wall
	# (not counting the river mouth or the bases).
	var bases := [Game.map_info[Game.TEAM_BLUE]["fountain"], Game.map_info[Game.TEAM_RED]["fountain"]]
	var entries_ok := true
	for l in Game.lanes:
		var counts := []
		for side in [-1.0, 1.0]:
			var openings := 0
			var run := 0.0
			var s := 0.0
			while s <= l.length():
				var c: Vector3 = l.point_at(s)
				var d: Vector3 = l.dir_at(s)
				var out: Vector3 = Vector3(-d.z, 0, d.x) * side
				var far: Vector3 = c + out * (l.width * 0.5 + 3.0)
				var jungle := absf(far.x) < layout.map_half - 4.0 and absf(far.z) < layout.map_half - 4.0
				jungle = jungle and absf(far.x - far.z) * 0.7071 > layout.river_width * 0.5 + 3.0
				for f in bases:
					jungle = jungle and Game.flat_dist(far, f) > 22.0
				if jungle and not Game.walls.crosses(Vector2(c.x, c.z), Vector2(far.x, far.z)):
					run += 0.5
				else:
					if run >= 3.0:
						openings += 1
					run = 0.0
				s += 0.5
			if run >= 3.0:
				openings += 1
			counts.append(openings)
		print("  %s lane: %s entries on each side" % [l.name, counts])
		# Each jungle side of a lane runs past two quadrants (one per team).
		var jungle_sides := 2 if l.name == "Middle" else 1
		var with_four := 0
		for c in counts:
			if c >= 4:
				with_four += 1
		if with_four < jungle_sides:
			entries_ok = false
	_check(entries_ok, "every jungle quadrant has at least two entries from each lane beside it")

	# From the fountain to every camp and objective pit: the walk arrives and
	# never goes inside a block.
	var fountain: Vector3 = Game.map_info[Game.TEAM_BLUE]["fountain"]
	var goals: Array = [Game.map_info["pits"]["salvage"], Game.map_info["pits"]["relay"]]
	for c in Game.map_info["camps"]:
		goals.append(c.global_position + (fountain - c.global_position).normalized() * 2.0)
	var reached := 0
	var far_worst := ""
	for g in goals:
		var r := _walk(me, fountain, g, 2.2)
		if r >= 0.0:
			reached += 1
		elif far_worst == "":
			far_worst = "to %s ended at %s" % [g, me.global_position]
	_check(reached == goals.size(), "walked from the fountain to every camp and pit (%d of %d)%s" % [reached, goals.size(), "" if far_worst == "" else ": " + far_worst])

	# Across every free-standing wall, both ways: the champion goes round through an entry.
	var ok := 0
	var total := 0
	var worst := ""
	for wi in layout.walls.size() * 4:
		var w: Vector4 = segs[wi]
		var a := Vector3(w.x, 0, w.y)
		var b := Vector3(w.z, 0, w.w)
		var mid := (a + b) * 0.5
		var dir := (b - a).normalized()
		var n := Vector3(-dir.z, 0, dir.x)
		for side in [1.0, -1.0]:
			var from := Game.push_out_of_rocks(Game.clamp_to_map(mid + n * side * 3.0), me.radius)
			var to := Game.push_out_of_rocks(Game.clamp_to_map(mid - n * side * 3.0), me.radius)
			total += 1
			if _walk(me, from, to, (a.distance_to(b) + 30.0) / maxf(from.distance_to(to), 1.0)) >= 0.0:
				ok += 1
			elif worst == "":
				worst = "from %s to %s ended at %s" % [from, to, me.global_position]
	# Through every block, four ways: the champion goes round it.
	for poly in blocks:
		var c := Vector2.ZERO
		for v in poly:
			c += v
		c /= poly.size()
		for ang in [0.0, PI * 0.25, PI * 0.5, PI * 0.75]:
			var d := Vector2(cos(ang), sin(ang))
			var ends := []
			for sgn in [1.0, -1.0]:
				var e := c
				# March out until clear of every wall, then a little further.
				var steps := 0
				while steps < 200 and (_inside_wall(Vector3(e.x, 0, e.y), me.radius + 0.6)):
					e += d * sgn * 0.5
					steps += 1
				e += d * sgn * 1.5
				ends.append(Game.clamp_to_map(Vector3(e.x, 0, e.y)))
			var from: Vector3 = ends[0]
			var to: Vector3 = ends[1]
			if _inside_wall(from, me.radius + 0.3) or _inside_wall(to, me.radius + 0.3):
				continue
			total += 1
			if _walk(me, from, to, 6.0) >= 0.0:
				ok += 1
			elif worst == "":
				worst = "from %s to %s ended at %s" % [from, to, me.global_position]
	_check(ok == total, "walked across every wall and round every block (%d of %d)%s" % [ok, total, "" if worst == "" else ": " + worst])

	# A move order onto a wall or block edge stops at its face; landing inside pushes out.
	_keep_cores()
	var w0: Vector4 = segs[1 if layout.walls.size() > 0 else layout.walls.size() * 4]
	var m0 := Vector3((w0.x + w0.z) * 0.5, 0, (w0.y + w0.w) * 0.5)
	var d0 := Vector3(w0.z - w0.x, 0, w0.w - w0.y).normalized()
	var n0 := Vector3(-d0.z, 0, d0.x)
	if Game.walls.block_at(Vector2(m0.x + n0.x, m0.z + n0.z)) >= 0:
		n0 = -n0
	me.global_position = m0 + n0 * 3.0
	me._last_pos = me.global_position
	me.order_move(m0)
	await _wait(3.0)
	var dist := absf((me.global_position - m0).dot(n0))
	_check(absf(dist - (half + me.radius)) < 0.15 and (me.global_position - m0).dot(n0) > 0.0, "a move onto a wall stops at its near face (%.2f m from its line, expected %.2f)" % [dist, half + me.radius])
	me.global_position = m0 + n0 * 0.1
	me._last_pos = me.global_position
	await _wait(0.2)
	_check(not _inside_wall(me.global_position, me.radius), "landing on a wall pushes you out")
	if not blocks.is_empty():
		# Deep inside the biggest block (a blink or dash that ends there).
		var big: PackedVector2Array = blocks[0]
		for poly in blocks:
			if absf(_area(poly)) > absf(_area(big)):
				big = poly
		var inner := _deep_point(big)
		me.global_position = Vector3(inner.x, 0, inner.y)
		me._last_pos = me.global_position
		await _wait(0.2)
		_check(not _inside_wall(me.global_position, me.radius), "landing deep inside a block pushes you out (from %s to %s)" % [inner, me.global_position])


## Minion waves keep pushing all through this test (the bots stand still
## for the walking checks); on a slow machine they can take a core and end
## the match, which freezes every unit. Late in the match one volley can take
## a full core, so the cores are held in stasis (no damage) as well.
func _keep_cores() -> void:
	for u in Game.units:
		if u is CoreStructure and u.alive:
			u.stasis_time = maxf(u.stasis_time, 600.0)
			u.hp = u.max_hp


## Walks `me` from `from` to `to`. Returns how long it took over the
## straight-line time, or -1 if it didn't arrive within `slack` times that
## (plus 3 s) or went inside a wall or block on the way. Steps only `me`, so
## the walks don't wait on the match.
func _walk(me: Champion, from: Vector3, to: Vector3, slack: float) -> float:
	me.global_position = from
	me._last_pos = from
	me.hp = me.max_hp
	me.order_move(to)
	var straight := Game.flat_dist(from, to) / me.current_move_speed()
	var limit := straight * slack + 3.0
	var t := 0.0
	var entered := false
	while t < limit and Game.flat_dist(me.global_position, to) > 0.3:
		me._process(1.0 / 60.0)
		t += 1.0 / 60.0
		if _inside_wall(me.global_position, me.radius):
			entered = true
	if Game.flat_dist(me.global_position, to) <= 0.3 and not entered:
		return t / maxf(straight, 0.01)
	return -1.0


func _poly_gap(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var best := INF
	for p in a:
		for i in b.size():
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, b[i], b[(i + 1) % b.size()])))
	for p in b:
		for i in a.size():
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a[i], a[(i + 1) % a.size()])))
	return best


func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	for i in poly.size():
		s += poly[i].cross(poly[(i + 1) % poly.size()])
	return s * 0.5


## A point inside `poly` far from its edges (best of a coarse grid).
func _deep_point(poly: PackedVector2Array) -> Vector2:
	var box := Rect2(poly[0], Vector2.ZERO)
	for v in poly:
		box = box.expand(v)
	var best := poly[0]
	var best_d := -1.0
	for ix in 20:
		for iy in 20:
			var p := box.position + box.size * Vector2((ix + 0.5) / 20.0, (iy + 0.5) / 20.0)
			if not Geometry2D.is_point_in_polygon(p, poly):
				continue
			var d := INF
			for i in poly.size():
				d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
			if d > best_d:
				best_d = d
				best = p
	return best
