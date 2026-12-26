extends Node
## Headless test that nobody walks into a tower, gate or core. Run from the
## project folder, one map at a time:
##   godot --headless --path . res://tests/structure_path_smoke.tscn -- prime
## (or delta, spire; all three when no map is named).
## Lane minions walk from their spawn to the middle of every lane past their
## own towers and gates, and a Voyager is sent straight past every structure.
## Units are stepped by hand, one at a time, so the result never depends on
## frame rate. Nobody may press into a structure, stop dead, or turn sharply.
## Prints PASS/FAIL lines; exits 1 on any failure.

const STEP := 1.0 / 30.0
## Touching a structure for longer than this (seconds) counts as running into it.
const TOUCH_ALLOWED := 0.1
## Sharpest turn allowed in one step while rounding a structure, in degrees.
const TURN_ALLOWED := 60.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var args := OS.get_cmdline_user_args()
	for map in ["prime", "delta", "spire"]:
		if args.is_empty() or map in args:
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
	_minions(map)
	_voyager(map)


func _circles() -> PackedVector3Array:
	Game._refresh_walk_circles()
	return Game._walk_circles


## Walks `u` with `step` until `done` or `limit` seconds. Returns
## {touch, turn, time, stuck, where}.
func _walk(u, step: Callable, done: Callable, limit: float) -> Dictionary:
	var out := {"touch": 0.0, "turn": 0.0, "time": 0.0, "stalled": 0.0, "arrived": false, "where": Vector3.ZERO}
	var heading := Vector2.ZERO
	while out.time < limit:
		if done.call():
			out.arrived = true
			break
		var from: Vector3 = u.global_position
		step.call()
		out.time += STEP
		var to: Vector3 = u.global_position
		var move := Vector2(to.x - from.x, to.z - from.z)
		if move.length() < u.move_speed * STEP * 0.5:
			out.stalled += STEP
		for c in _circles():
			var gap: float = Vector2(to.x - c.x, to.z - c.y).length() - c.z - u.radius
			if gap < 0.02:
				out.touch += STEP
				out.where = to
				break
			if gap < 2.0 and move.length() > 0.001 and heading != Vector2.ZERO:
				out.turn = maxf(out.turn, absf(rad_to_deg(heading.angle_to(move))))
		if move.length() > 0.001:
			heading = move
	return out


func _minions(map: String) -> void:
	var main := get_tree().current_scene
	var bad := 0
	var runs := 0
	var worst := {"touch": 0.0, "turn": 0.0, "stalled": 0.0}
	var note := ""
	for li in Game.lanes.size():
		var lane: Lane = Game.lanes[li]
		for team in [lane.team_a, lane.team_b]:
			for kind in ["melee", "caster", "cannon"]:
				for z in [-1.2, -0.6, -0.1, 0.0, 0.1, 0.6, 1.2]:
					var m := Minion.new()
					m.configure(kind, team)
					m.lane_z = z
					m.set_lane(lane)
					m.acquire_range = 0.0
					main.add_child(m)
					var spawn: Vector3 = Game.map_info[team]["minion_spawns"][li]
					m.global_position = spawn + lane.normal_at(lane.progress(spawn)) * z
					var r := _walk(m, func():
						m._think(STEP)
						m._move_toward(m.move_target, STEP),
						func(): return lane.team_progress(team, m.global_position) >= lane.length() * 0.5, 60.0)
					runs += 1
					if not r.arrived or r.touch > TOUCH_ALLOWED or r.turn > TURN_ALLOWED:
						bad += 1
						if r.touch >= worst.touch:
							note = "%s team %d lane %d z %.1f at (%.1f, %.1f) arrived=%s" % [kind, team, li, z, r.where.x, r.where.z, r.arrived]
					for k in worst:
						worst[k] = maxf(worst[k], r[k])
					m.free()
	_check(bad == 0, "%s: %d of %d minion walks run into a structure (longest touch %.1f s, sharpest turn %.0f deg, slowed %.1f s; %s)" % [map, bad, runs, worst.touch, worst.turn, worst.stalled, note])


func _voyager(map: String) -> void:
	var c = Game.player
	var bad := 0
	var runs := 0
	var worst := {"touch": 0.0, "turn": 0.0, "stalled": 0.0}
	var detour := 0.0
	var note := ""
	for s in Game.units.duplicate():
		if not is_instance_valid(s) or not Game.is_walk_structure(s):
			continue
		var at: Vector3 = s.global_position
		for i in 8:
			var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0)
			for off in [0.0, 0.5, -1.0]:
				var side: Vector3 = dir.rotated(Vector3.UP, PI * 0.5) * off
				var from: Vector3 = at - dir * 6.0 + side
				var goal: Vector3 = at + dir * 6.0 + side
				if not Game.spot_clear(from, c.radius + 0.1) or not Game.spot_clear(goal, c.radius + 0.1):
					continue
				if Game.walls != null and Game.walls.crosses(Vector2(from.x, from.z), Vector2(goal.x, goal.z), c.radius):
					continue
				c.global_position = from
				c._route_goal = Vector3.INF
				c._route_point = null
				var r := _walk(c, func(): c._move_toward(goal, STEP),
					func(): return Game.flat_dist(c.global_position, goal) < 0.15, 12.0)
				runs += 1
				var extra: float = r.time * c.current_move_speed() / 12.0
				detour = maxf(detour, extra)
				if not r.arrived or r.touch > TOUCH_ALLOWED or r.turn > TURN_ALLOWED or extra > 1.25:
					bad += 1
					note = "%s at (%.1f, %.1f) dir %d off %.1f arrived=%s touch %.1f turn %.0f" % [s.unit_name, at.x, at.z, i, off, r.arrived, r.touch, r.turn]
				for k in worst:
					worst[k] = maxf(worst[k], r[k])
	_check(bad == 0, "%s: %d of %d Voyager walks past a structure are not clean (longest touch %.1f s, sharpest turn %.0f deg, slowed %.1f s, longest path x%.2f; last: %s)" % [map, bad, runs, worst.touch, worst.turn, worst.stalled, detour, note])
