extends Node
## Headless test for the 5v5 map's terrain (map/terrain.gd). Run from the
## project folder:
##   godot --headless --path . res://tests/terrain_smoke.tscn
## Checks the rocks are mirrored into all four jungle quadrants and keep clear
## of lanes, the river, camps and pits; that a champion sent straight through
## each rock walks around it and arrives; that a move order into a rock stops
## at its edge; that a blink into a rock lands outside it; and that in a
## 5v5 bot match nobody ends up inside a rock or stuck against one.
## Lane walls: mirrored, clear of lanes, camps, pits and rocks, two jungle
## entries on every jungle side of every lane, a champion sent across any wall
## goes round through an entry without walking into it, and bots and minions
## never stand inside a wall or get stuck against one.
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


func _inside_wall(p: Vector3, radius: float) -> bool:
	if Game.walls == null:
		return false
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

	print("\n== Walking around rocks")
	var me: Champion = Game.player
	# Keep bots out of the way: only the player moves in this part.
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	Engine.time_scale = SPEED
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

	await _walls(layout, me)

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
		await _wait(2.0)
		for u in Game.units:
			if not is_instance_valid(u) or not u.alive or u.is_structure or u.move_speed <= 0.0:
				continue
			if _inside_rock(u.global_position, u.radius) or _inside_wall(u.global_position, u.radius):
				inside += 1
				if inside <= 3:
					print("  %s inside at %s" % [u.unit_name, u.global_position])
			if not u.is_champion:
				continue
			var id: int = u.get_instance_id()
			# Stuck: pressed against a rock and not moving for 10 s while not fighting.
			var near := _inside_rock(u.global_position, u.radius + 0.15) or _inside_wall(u.global_position, u.radius + 0.15)
			if last.has(id) and Game.flat_dist(last[id], u.global_position) < 0.2 and near and u.attack_target == null and u.move_target != null:
				still[id] = still.get(id, 0) + 1
				if still[id] >= 5:
					stuck[u.unit_name] = u.global_position
			else:
				still[id] = 0
			last[id] = u.global_position
	_check(inside == 0, "no unit stood inside a rock or wall during 4 minutes of bot play (%d samples inside)" % inside)
	_check(stuck.is_empty(), "no champion got stuck against a rock or wall %s" % ("" if stuck.is_empty() else str(stuck)))


func _walls(layout: MapLayout, me: Champion) -> void:
	print("\n== Lane walls")
	_check(Game.walls != null and not layout.walls.is_empty(), "the map has lane walls (%d segments per quadrant)" % layout.walls.size())
	if Game.walls == null:
		return
	var segs: PackedVector4Array = Game.walls.segments
	_check(segs.size() == layout.walls.size() * 4, "walls mirrored into four quadrants (%d)" % segs.size())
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
				if Game.flat_dist(c.global_position, p) < 3.0:
					clear = false
					print("  wall at %s crowds a camp" % p)
			for key in ["salvage", "relay"]:
				if Game.flat_dist(Game.map_info["pits"][key], p) < Game.map_info["pits"]["radius"] + 1.0:
					clear = false
					print("  wall at %s is in a pit" % p)
	_check(clear, "walls keep clear of lanes, river, camps and pits")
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

	# Across every wall, both ways: the champion goes round through an entry.
	var ok := 0
	var total := 0
	var worst := ""
	var slowest := 0.0
	for w in segs:
		var a := Vector3(w.x, 0, w.y)
		var b := Vector3(w.z, 0, w.w)
		var mid := (a + b) * 0.5
		var dir := (b - a).normalized()
		var n := Vector3(-dir.z, 0, dir.x)
		for side in [1.0, -1.0]:
			var from := Game.push_out_of_rocks(Game.clamp_to_map(mid + n * side * 3.0), me.radius)
			var to := Game.push_out_of_rocks(Game.clamp_to_map(mid - n * side * 3.0), me.radius)
			total += 1
			me.global_position = from
			me._last_pos = from
			me.hp = me.max_hp
			me.order_move(to)
			var limit := (a.distance_to(b) + 30.0) / me.current_move_speed()
			var t := 0.0
			var entered := false
			while t < limit and Game.flat_dist(me.global_position, to) > 0.3:
				await _wait(0.1)
				t += 0.1
				me.hp = me.max_hp
				if _inside_wall(me.global_position, me.radius):
					entered = true
			if Game.flat_dist(me.global_position, to) <= 0.3 and not entered:
				ok += 1
				slowest = maxf(slowest, t)
			elif worst == "":
				worst = "from %s to %s ended at %s%s" % [from, to, me.global_position, " (went inside)" if entered else ""]
	_check(ok == total, "walked across every wall through an entry (%d of %d, slowest %.1f s)%s" % [ok, total, slowest, "" if worst == "" else ": " + worst])

	# A move order onto a wall stops at its face; landing inside one pushes out.
	var w0: Vector4 = segs[1]
	var m0 := Vector3((w0.x + w0.z) * 0.5, 0, (w0.y + w0.w) * 0.5)
	var d0 := Vector3(w0.z - w0.x, 0, w0.w - w0.y).normalized()
	var n0 := Vector3(-d0.z, 0, d0.x)
	me.global_position = m0 + n0 * 3.0
	me._last_pos = me.global_position
	me.order_move(m0)
	await _wait(3.0)
	var dist := absf((me.global_position - m0).dot(n0))
	_check(absf(dist - (half + me.radius)) < 0.15 and (me.global_position - m0).dot(n0) > 0.0, "a move onto a wall stops at its near face (%.2f m from its centre line, expected %.2f)" % [dist, half + me.radius])
	me.global_position = m0 + n0 * 0.1
	me._last_pos = me.global_position
	await _wait(0.2)
	_check(not _inside_wall(me.global_position, me.radius), "landing inside a wall pushes you out")
