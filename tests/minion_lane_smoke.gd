extends Node
## Headless test that lane minions stay in their lanes. Run from the project folder:
##   godot --headless --path . res://tests/minion_lane_smoke.tscn
## Plays a 5v5 bot match on the three-lane map and watches every minion:
## none may stray far past its lane's edge, and almost no pair of minions,
## or of a Voyager and a minion, may stand closer than half their combined
## size. Then it baits a minion by walking an enemy champion it is attacking
## deep into the jungle (the
## minion must give up and walk back), and knocks a minion off the lane (it
## must walk straight back onto it, not cut through the jungle).
## Prints PASS/FAIL lines; exits 1 on any failure.

const SPEED := 6.0
const BAIT_WALK := 24.0
## How far past a lane's edge a minion may ever be seen, in meters. The
## minion leash allows Minion.leash_margin past the edge for a fight, plus a
## little for the minion's own size and sliding around rocks.
const STRAY_ALLOWANCE := 4.5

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


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame
	Engine.time_scale = SPEED
	_check(Game.lanes.size() == 3, "three lanes (%d)" % Game.lanes.size())

	# 1. Bot match: sample how far any minion strays from its lane and, half
	# as often, how often two minions, or a minion and a Voyager, stand stacked.
	var worst := 0.0
	var worst_what := ""
	var samples := 0
	var pairs := 0
	var stacked := 0
	var vpairs := 0
	var vstacked := 0
	for tick in 600:
		await _wait(0.25)
		var ms := _minions()
		for m in ms:
			var off := _past_edge(m)
			samples += 1
			if off > worst:
				worst = off
				worst_what = "%s %s on %s at (%.0f, %.0f)" % [_tn(m.team), m.unit_name, m.lane.name, m.global_position.x, m.global_position.z]
		if tick % 2 == 0:
			continue
		for i in ms.size():
			for j in range(i + 1, ms.size()):
				var a = ms[i]
				var b = ms[j]
				var d := Game.flat_dist(a.global_position, b.global_position)
				if d > 3.0:
					continue
				pairs += 1
				if d < (a.radius + b.radius) * 0.5:
					stacked += 1
		for c in Game.units:
			if not (is_instance_valid(c) and c is Champion and c.alive and Minion.collides_with_minions(c)):
				continue
			for m in ms:
				var d := Game.flat_dist(c.global_position, m.global_position)
				if d > 3.0:
					continue
				vpairs += 1
				if d < (c.radius + m.radius) * 0.5:
					vstacked += 1
	_check(samples > 500, "minions were on the map to watch (%d samples)" % samples)
	_check(worst <= STRAY_ALLOWANCE, "in a bot match no minion strays more than %.1f m past its lane's edge (worst %.1f m: %s)" % [STRAY_ALLOWANCE, worst, worst_what])
	_check(pairs > 200, "minions stood near each other to watch (%d close pairs)" % pairs)
	var share := float(stacked) / maxf(1.0, float(pairs))
	_check(share < 0.02, "in a bot match minions don't stack (%d of %d close pairs overlap by half, %.1f%%)" % [stacked, pairs, share * 100.0])
	_check(vpairs > 100, "Voyagers stood near minions to watch (%d close pairs)" % vpairs)
	var vshare := float(vstacked) / maxf(1.0, float(vpairs))
	_check(vshare < 0.02, "in a bot match Voyagers don't stand inside minions (%d of %d close pairs overlap by half, %.1f%%)" % [vstacked, vpairs, vshare * 100.0])

	# The checks below measure single paths: run them at normal speed, where a
	# slow frame (a busy machine) can't turn into one long jump.
	Engine.time_scale = 1.0

	# 2. Bait: an enemy champion the minion is attacking walks into the jungle.
	var player = Game.player
	player.max_hp = 1.0e6
	player.hp = player.max_hp
	var bait: Minion
	var start: Vector3
	var side: Vector3
	for m in _minions():
		if m.team != Game.TEAM_RED or _past_edge(m) > 0.0:
			continue
		var lane: Lane = m.lane
		var s := lane.progress(m.global_position)
		if s <= 15.0 or s >= lane.length() - 15.0:
			continue
		for direction in [lane.normal_at(s), -lane.normal_at(s)]:
			start = m.global_position + direction * 2.0
			var end: Vector3 = start + direction * BAIT_WALK
			if not Game.push_out_of_rocks(end, player.radius).is_equal_approx(end):
				continue
			if m._lane_offset(end) <= lane.width * 0.5 + m.leash_margin + m.attack_range + m.radius + player.radius:
				continue
			bait = m
			side = direction
			break
		if bait != null:
			break
	_check(bait != null, "found a red lane minion with an open jungle destination")
	if bait != null:
		player.move_target = null
		player.attack_target = null
		player.global_position = start
		bait.attack_target = player
		var furthest := 0.0
		var walk := 0.0
		while walk < BAIT_WALK and is_instance_valid(bait) and bait.alive:
			await get_tree().process_frame
			if not is_instance_valid(bait):
				break
			var step := 3.0 * get_process_delta_time()
			walk = minf(walk + step, BAIT_WALK)
			# Follow the scripted path even if collisions displaced the Voyager last frame.
			player.global_position = start + side * walk
			bait.hp = bait.max_hp
			player.move_target = null
			player.attack_target = null
			furthest = maxf(furthest, _past_edge(bait))
		# Let the simulation observe the final target position before checking its decision.
		await get_tree().process_frame
		_check(is_instance_valid(bait) and bait.alive, "the baited minion survived the chase")
		if is_instance_valid(bait) and bait.alive:
			_check(bait._lane_offset(player.global_position) > bait.lane.width * 0.5 + bait.leash_margin and not bait.in_attack_range(player), "the Voyager reached the jungle beyond both leash and attack range")
			_check(furthest <= STRAY_ALLOWANCE, "a baited minion stops chasing at the lane's edge (got %.1f m past it)" % furthest)
			_check(bait.attack_target != player, "the baited minion gives up on the Voyager in the jungle")
			# Its lane's fight must not kill it on the way back.
			bait.max_hp = 1.0e6
			bait.hp = bait.max_hp
			await _wait(3.0)
			if is_instance_valid(bait) and bait.alive:
				_check(_past_edge(bait) <= 1.0, "the baited minion walks back into its lane (%.1f m past the edge)" % _past_edge(bait))
		player.global_position = Vector3(-54, 0, 54)

	# 3. Knocked off the lane: walks back onto the lane, not through the jungle.
	# Middle lane: straight, so progress along it is a fair measure of cutting forward.
	# The spot must have a clear way back: behind a lane wall the minion
	# rightly walks along the wall to an entry, which isn't cutting forward.
	# So knock it out beside the lane where a wall entry leaves a straight way
	# back (searching along the lane near the minion).
	var lost = _pick_minion(Game.TEAM_BLUE, 1)
	var spot := Vector3.ZERO
	var s0 := 0.0
	if lost != null:
		var ln = lost.lane
		var here: float = ln.progress(lost.global_position)
		var found := false
		for step in 80:
			var sm: float = here + (step >> 1) * 0.5 * (1.0 if step % 2 == 0 else -1.0)
			if sm < 15.0 or sm > ln.length() - 15.0:
				continue
			var on: Vector3 = ln.point_at(sm)
			for sgn in [1.0, -1.0]:
				var p: Vector3 = Game.push_out_of_rocks(on + ln.normal_at(sm) * sgn * (ln.width * 0.5 + 9.0), lost.radius)
				# Rocks can push the spot back toward the lane: keep only spots
				# still well off it, whatever the map's geometry.
				if ln.distance_to(p) - ln.width * 0.5 <= 6.5:
					continue
				if Game.walls == null or not Game.walls.crosses(Vector2(p.x, p.z), Vector2(on.x, on.z)):
					spot = p
					s0 = ln.team_progress(lost.team, on)
					found = true
					break
			if found:
				break
		if not found:
			lost = null
	_check(lost != null, "found a blue minion in the middle lane to knock aside, beside a gap in the lane wall")
	if lost != null:
		var lane = lost.lane
		lost.attack_target = null
		lost.global_position = spot
		var start_off := _past_edge(lost)
		var back := -1.0
		var time := 0.0
		var crept := 0.0
		var trace := []
		while time < 8.0 and is_instance_valid(lost) and lost.alive:
			await get_tree().process_frame
			time += get_process_delta_time()
			if not is_instance_valid(lost):
				break
			lost.hp = lost.max_hp
			if trace.size() < 400:
				trace.append("t=%.1f past=%.1f at (%.1f, %.1f) target=%s" % [time, _past_edge(lost), lost.global_position.x, lost.global_position.z, lost.attack_target])
			# Back at the edge, or stopped inside its leash to fight something in range.
			var fighting: bool = lost.attack_target != null and is_instance_valid(lost.attack_target) and lost.in_attack_range(lost.attack_target)
			if _past_edge(lost) <= 1.0 or (fighting and _past_edge(lost) <= lost.leash_margin):
				back = time
				crept = lane.team_progress(lost.team, lost.global_position) - s0
				break
		_check(start_off > 6.0, "the minion was put well off its lane (%.1f m past the edge)" % start_off)
		_check(back >= 0.0, "a knocked-off minion is back in its lane within 8 s (%.1f s)" % back)
		if back < 0.0:
			for i in range(0, trace.size(), 10):
				print("      " + trace[i])
		if back >= 0.0:
			_check(absf(crept) < 6.0, "it heads straight back to the lane rather than cutting forward through the jungle (%.1f m along the lane)" % crept)


## Meters past the lane's edge (0 inside the lane). Bases at either end of the
## lane are not counted: minions walk off the lane's end to reach the core.
func _past_edge(m) -> float:
	var lane = m.lane
	var s: float = lane.progress(m.global_position)
	if s <= 0.01 or s >= lane.length() - 0.01:
		return 0.0
	return maxf(0.0, lane.distance_to(m.global_position) - lane.width * 0.5)


## A live minion of `team` well inside a lane (lane `lane_index` if given) (not near either base), or null.
func _pick_minion(team: int, lane_index := -1):
	for m in _minions():
		if m.team != team or (lane_index >= 0 and m.lane != Game.lanes[lane_index]):
			continue
		var s: float = m.lane.progress(m.global_position)
		if s > 15.0 and s < m.lane.length() - 15.0 and _past_edge(m) <= 0.0:
			return m
	return null


func _minions() -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Minion and u.lane != null:
			out.append(u)
	return out


func _tn(t: int) -> String:
	return "blue" if t == Game.TEAM_BLUE else "red"
