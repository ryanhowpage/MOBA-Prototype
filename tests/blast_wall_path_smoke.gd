extends Node
## Headless test that nobody shakes or gets lost at Truss's Blast Wall. Run
## from the project folder, one map at a time:
##   godot --headless --path . res://tests/blast_wall_path_smoke.tscn -- prime
## (or delta, spire; all three when no map is named).
## A Voyager walks 7-14 m at seeded random spots while a wall stands across
## the way for 4 s, in the open and with its ends against rocks and lane
## walls; then every lane's minions meet one. Units are stepped by hand, so
## the result never depends on frame rate. Nobody may turn back and forth.
## A walker takes the open end of the wall when there is one; when terrain
## plugs both ends it waits without shaking until the wall drops.
## Prints PASS/FAIL lines; exits 1 on any failure.

const STEP := 1.0 / 30.0
const WALKS := 400
const WALL_TIME := 4.0
## A turn sharper than this in one step counts as turning back.
const TURN_BACK := 100.0
## Turning back once (a dead end) is fine; twice is shaking.
const TURNS_ALLOWED := 1
## Slack over the shortest way, for steering clearance.
const DETOUR_ALLOWED := 1.25
const CELL := 0.3
const NEW_ORDERS := 150

var _failures := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var args := OS.get_cmdline_user_args()
	var named := args.has("prime") or args.has("delta") or args.has("spire")
	for map in ["prime", "delta", "spire"]:
		if not named or map in args:
			await _map(map)
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _map(map: String) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS if map == "delta" else MatchSetup.Mode.CLASSIC
	Game.picked_map = MatchSetup.MAP_SPIRE if map == "spire" else ""
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 3 if map == "delta" else (1 if map == "spire" else 5)
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame
	# From here on nothing awaits: no other unit moves while we step ours.
	_rng.seed = 1
	_voyager(map)
	_chase(map)
	_new_orders(map)
	_minions(map)


## Seed 7 chases that used to switch ends four to eight times as the
## runner crossed the wall's midpoint. Long detours may outlast the wall,
## so stop the runner when it drops and check that pursuit resumes.
func _chase(map: String) -> void:
	var cases := {
		"prime": [Vector2(28.61378, -0.853848), Vector2(38.40359, -4.516389),
			Vector2(28.95504, -3.590478), Vector2(31.65699, 0.616594)],
		"delta": [Vector2(-7.534233, 22.7777), Vector2(0.85679, 28.84175),
			Vector2(-3.588533, 22.68873), Vector2(-5.156465, 27.43653)],
		"spire": [Vector2(10.32519, 15.28309), Vector2(18.74618, 9.060195),
			Vector2(11.31619, 11.71515), Vector2(12.37921, 16.60084)],
	}
	var points := PackedVector3Array()
	for p in cases[map]:
		points.append(Vector3(p.x, 0, p.y))
	var wall := _raise((points[2] + points[3]) * 0.5, (points[3] - points[2]) * 0.5)
	var c = Game.player
	c.global_position = points[0]
	c._route_goal = Vector3.INF
	c._route_point = null
	c._bypass_version = -1
	var dir := points[0].direction_to(points[1])
	var side := Vector3(-dir.z, 0, dir.x)
	var runner := {"t": 0.0, "goal": points[1]}
	var step := func():
		c._move_toward(runner.goal, STEP)
		runner.t += STEP
		if runner.t <= WALL_TIME:
			runner.goal = Game.push_out_of_rocks(points[1] + side * 2.5 * sin(2.0 * runner.t), c.radius)
	var result := _walk(c, step, func(): return Game.flat_dist(c.global_position, runner.goal) < 1.0, 12.0, wall)
	wall.free()
	_check(result.turns <= 2 and result.arrived, "%s: chase past Blast Wall, %d reversals, caught %s" % [
		map, result.turns, result.arrived])


## A new move order halfway round the wall counts at once: nobody walks on to
## the old end of the wall first.
func _new_orders(map: String) -> void:
	var c = Game.player
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var runs := 0
	var wrong := 0
	var note := ""
	for attempt in NEW_ORDERS * 100:
		if runs >= NEW_ORDERS:
			break
		var from := Vector3(rng.randf_range(-55, 55), 0, rng.randf_range(-55, 55))
		var dir := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
		var goal: Vector3 = from + dir * rng.randf_range(7, 14)
		if not Game.spot_clear(from, c.radius + 0.1) or not Game.spot_clear(goal, c.radius + 0.1):
			continue
		if Game.walls != null and Game.walls_for(c.team).crosses(Vector2(from.x, from.z), Vector2(goal.x, goal.z), c.radius):
			continue
		var facing := dir.rotated(Vector3.UP, rng.randf_range(-0.6, 0.6))
		var wall := _raise(from + dir * rng.randf_range(1.5, 4.5), Vector3(-facing.z, 0, facing.x) * 2.5)
		c.global_position = from
		c._route_goal = Vector3.INF
		c._route_point = null
		c._bypass_version = -1
		for i in rng.randi_range(5, 40):
			c._move_toward(goal, STEP)
			c._push_out_of_rocks()
		var at: Vector3 = c.global_position
		var spot := at + Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(5, 10)
		# Only orders given during a detour, to a spot with a way there. As in
		# _voyager, no lane wall in between: its waypoints don't know the Blast
		# Wall, so a walker can wait there although a longer way is open.
		var way := INF
		var behind_wall: bool = Game.walls != null and Game.walls_for(c.team).crosses(Vector2(at.x, at.z), Vector2(spot.x, spot.z), c.radius)
		if not c._blast_path.is_empty() and not behind_wall and Game.spot_clear(spot, c.radius + 0.1):
			way = _shortest(at, spot, c.radius)
		if way < INF:
			var r := _walk(c, func(): c._move_toward(spot, STEP),
				func(): return Game.flat_dist(c.global_position, spot) < 0.15, 14.0, wall)
			var plain := _voyager_walk(c, at, spot, null)
			runs += 1
			# Going round, or waiting for the wall to drop, whichever is sooner.
			var allowed: float = minf(way / c.current_move_speed() * DETOUR_ALLOWED, WALL_TIME + plain.time) + 0.5
			if not r.arrived or r.time > allowed:
				wrong += 1
				note = "(%.1f, %.1f) to (%.1f, %.1f): %.1f s, allowed %.1f" % [at.x, at.z, spot.x, spot.z, r.time, allowed]
		c._blast_path.clear()
		wall.free()
	_check(runs == NEW_ORDERS, "%s: %d new orders halfway round a Blast Wall" % [map, runs])
	_check(wrong == 0, "%s: %d of %d new orders are followed late or not at all (last bad: %s)" % [map, wrong, runs, note])


func _raise(at: Vector3, across: Vector3) -> Construct:
	var w := Construct.new()
	w.kind = "blast"
	w.a = at - across
	w.b = at + across
	w.visual_only = true
	w.duration = 99.0
	w.set_process(false)
	Game.world.add_child(w)
	return w


## Steps `u` until `done` or `limit` seconds; the wall drops at WALL_TIME.
func _walk(u, step: Callable, done: Callable, limit: float, wall) -> Dictionary:
	var out := {"arrived": false, "time": 0.0, "turns": 0}
	var heading := Vector2.ZERO
	while out.time < limit:
		if done.call():
			out.arrived = true
			break
		if wall != null and out.time >= WALL_TIME:
			wall._unregister_barrier()
		var from: Vector3 = u.global_position
		step.call()
		u._push_out_of_rocks()
		out.time += STEP
		var move := Vector2(u.global_position.x - from.x, u.global_position.z - from.z)
		if move.length() > 0.001:
			if heading != Vector2.ZERO and absf(rad_to_deg(heading.angle_to(move))) > TURN_BACK:
				out.turns += 1
			heading = move
	return out


func _voyager_walk(c, from: Vector3, goal: Vector3, wall) -> Dictionary:
	c.global_position = from
	c._route_goal = Vector3.INF
	c._route_point = null
	c._bypass_version = -1
	return _walk(c, func(): c._move_toward(goal, STEP),
		func(): return Game.flat_dist(c.global_position, goal) < 0.15, 14.0, wall)


func _voyager(map: String) -> void:
	var c = Game.player
	var runs := 0
	var shaking := 0
	var late := 0
	var note := ""
	for attempt in WALKS * 60:
		if runs >= WALKS:
			break
		var from := Vector3(_rng.randf_range(-55, 55), 0, _rng.randf_range(-55, 55))
		var dir := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
		var goal: Vector3 = from + dir * _rng.randf_range(7, 14)
		var at := from + dir * _rng.randf_range(1.5, 4.5)
		var facing := dir.rotated(Vector3.UP, _rng.randf_range(-0.6, 0.6))
		var across := Vector3(-facing.z, 0, facing.x) * 2.5
		if not Game.spot_clear(from, c.radius + 0.1) or not Game.spot_clear(goal, c.radius + 0.1):
			continue
		if Game.walls != null and Game.walls_for(c.team).crosses(Vector2(from.x, from.z), Vector2(goal.x, goal.z), c.radius):
			continue
		var plain := _voyager_walk(c, from, goal, null)
		if not plain.arrived:
			continue
		var wall := _raise(at, across)
		var way := _shortest(from, goal, c.radius)
		var r := _voyager_walk(c, from, goal, wall)
		wall.free()
		runs += 1
		# Going round, or waiting for the wall to drop, whichever is sooner.
		var allowed: float = minf(way / c.current_move_speed() * DETOUR_ALLOWED, WALL_TIME + plain.time) + 0.5
		if r.turns > TURNS_ALLOWED:
			shaking += 1
		if not r.arrived or r.time > allowed:
			late += 1
		if r.turns > TURNS_ALLOWED or not r.arrived or r.time > allowed:
			note = "(%.1f, %.1f) to (%.1f, %.1f), wall (%.1f, %.1f) to (%.1f, %.1f): %d turns back, %.1f s, allowed %.1f" % [
				from.x, from.z, goal.x, goal.z, (at - across).x, (at - across).z, (at + across).x, (at + across).z, r.turns, r.time, allowed]
			if "--list" in OS.get_cmdline_user_args():
				print("      ", note)
	_check(runs == WALKS, "%s: %d Voyager walks past a Blast Wall" % [map, runs])
	_check(shaking == 0, "%s: %d of %d Voyager walks shake back and forth (last bad: %s)" % [map, shaking, runs, note])
	_check(late == 0, "%s: %d of %d Voyager walks take far longer than the open way round (last bad: %s)" % [map, late, runs, note])


## Length of the shortest way for a walker of `radius`, on a grid around the
## two points, or INF when the wall and terrain close it off.
func _shortest(from: Vector3, goal: Vector3, radius: float) -> float:
	var low := Vector2(minf(from.x, goal.x), minf(from.z, goal.z)) - Vector2.ONE * 5.0
	var size := Vector2i(((Vector2(maxf(from.x, goal.x), maxf(from.z, goal.z)) + Vector2.ONE * 5.0 - low) / CELL).ceil())
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.cell_size = Vector2.ONE * CELL
	grid.offset = low
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in size.x:
		for y in size.y:
			var spot := low + Vector2(x, y) * CELL
			# A door closed to the walker (The Spire) is no way round either.
			if not Game.spot_clear(Vector3(spot.x, 0, spot.y), radius + 0.08) or not TeamDoors.clear(Game.player.team, spot, radius + 0.08):
				grid.set_point_solid(Vector2i(x, y))
	var ends: Array[Vector2i] = []
	for p in [from, goal]:
		var cell := Vector2i(((Vector2(p.x, p.z) - low) / CELL).round())
		for ring in 3:
			var free := false
			for dx in range(-ring, ring + 1):
				for dy in range(-ring, ring + 1):
					var near := cell + Vector2i(dx, dy)
					if not free and grid.is_in_boundsv(near) and not grid.is_point_solid(near):
						cell = near
						free = true
			if free:
				break
		if grid.is_point_solid(cell):
			return INF
		ends.append(cell)
	var path := grid.get_point_path(ends[0], ends[1])
	if path.is_empty():
		return INF
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	return length


func _minions(map: String) -> void:
	var runs := 0
	var shaking := 0
	var note := ""
	for li in Game.lanes.size():
		var lane: Lane = Game.lanes[li]
		for team in [lane.team_a, lane.team_b]:
			for part in [0.3, 0.4, 0.5]:
				for shift in [-2.0, 0.0, 2.0]:
					for z in [-1.2, 0.0, 1.2]:
						var m := Minion.new()
						m.configure("melee", team)
						m.lane_z = z
						m.set_lane(lane)
						m.acquire_range = 0.0
						get_tree().current_scene.add_child(m)
						m.global_position = Game.map_info[team]["minion_spawns"][li]
						var step := func():
							m._think(STEP)
							m._move_toward(m.move_target, STEP)
						_walk(m, step, func(): return lane.team_progress(team, m.global_position) >= lane.length() * part - 3.0, 60.0, null)
						var ahead := Vector3(m.move_target.x - m.global_position.x, 0, m.move_target.z - m.global_position.z).normalized()
						var side := Vector3(-ahead.z, 0, ahead.x)
						var at: Vector3 = m.global_position + ahead * 3.0 + side * shift
						var wall := _raise(at, side * 2.5)
						var r := _walk(m, step, func(): return false, WALL_TIME + 1.0, wall)
						wall.free()
						m.free()
						runs += 1
						if r.turns > TURNS_ALLOWED:
							shaking += 1
							note = "team %d lane %d part %.1f z %.1f, wall at (%.1f, %.1f): %d turns back" % [team, li, part, z, at.x, at.z, r.turns]
	_check(shaking == 0, "%s: %d of %d minions shake at a Blast Wall (last: %s)" % [map, shaking, runs, note])
