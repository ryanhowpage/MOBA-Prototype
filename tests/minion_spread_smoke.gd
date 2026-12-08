extends Node
## Headless test that minions have unit collision and don't stack on top of
## each other. Run from the project folder:
##   godot --headless --path . res://tests/minion_spread_smoke.tscn
## 1. Drops six minions on the same spot: within a second and a half they must have
##    pushed apart until none overlaps another.
## 2. Walks the player's Voyager through a wall of minions: it must get
##    through (not be walled in) without standing inside any of them.
## 3. Plays a 5v5 bot match on the three-lane map and samples every pair of
##    minions, and every Voyager-minion pair: almost no pair may stand
##    closer than half their combined size.
## Prints PASS/FAIL lines; exits 1 on any failure.

const SPEED := 6.0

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
	var world: Node = get_tree().current_scene

	# 1. Pile-up: six minions dropped on one spot, told to stand still.
	var spot := Vector3(0.0, 0.0, -30.0)
	if Game.lanes.size() > 0:
		spot = Game.lanes[1 if Game.lanes.size() > 1 else 0].point_at(Game.lanes[1 if Game.lanes.size() > 1 else 0].length() * 0.5)
	var pile := []
	for i in 6:
		var m := Minion.new()
		m.configure(["melee", "caster", "cannon"][i % 3], Game.TEAM_BLUE)
		m.acquire_range = 0.0
		world.add_child(m)
		m.global_position = spot
		pile.append(m)
	# Keep them from walking off (no lane, no target): no move order.
	var waited := 0.0
	while waited < 1.5:
		waited += get_process_delta_time()
		for m in pile:
			m.move_target = null
			m.attack_target = null
		await get_tree().process_frame
	var worst := 0.0
	for i in pile.size():
		for j in range(i + 1, pile.size()):
			var a = pile[i]
			var b = pile[j]
			var touch: float = (a.radius + b.radius) * 0.9
			var d := Game.flat_dist(a.global_position, b.global_position)
			worst = maxf(worst, 1.0 - d / touch)
	_check(worst < 0.25, "six minions dropped on one spot push apart (worst overlap %.0f%% of contact distance)" % (worst * 100.0))
	for m in pile:
		m.queue_free()
	await get_tree().process_frame

	# 2. Wall: five minions stand across the player's path; it walks through.
	var player = Game.player
	player.max_hp = 1.0e6
	player.hp = player.max_hp
	var lane_dir := Vector3(1.0, 0.0, 0.0)
	var side := Vector3(0.0, 0.0, 1.0)
	var start: Vector3 = Game.push_out_of_rocks(spot - lane_dir * 4.0, player.radius)
	player.teleport_to(start)
	var wall := []
	for i in 5:
		var m := Minion.new()
		m.configure("melee", player.team)  # allied: they won't fight the player
		m.acquire_range = 0.0
		world.add_child(m)
		m.global_position = spot + side * (float(i) - 2.0) * 0.8
		m.apply_stun(30.0)  # stands still (stunned units are still pushed)
		wall.append(m)
	var goal: Vector3 = start + lane_dir * 8.0
	var closest := INF
	var walked := 0.0
	while walked < 6.0 and Game.flat_dist(player.global_position, goal) > 0.3:
		walked += get_process_delta_time()
		player.move_target = goal
		player.attack_target = null
		for m in wall:
			m.move_target = null
			m.attack_target = null
			if walked > 0.3:
				closest = minf(closest, Game.flat_dist(player.global_position, m.global_position) / ((player.radius + m.radius) * 0.9))
		await get_tree().process_frame
	_check(Game.flat_dist(player.global_position, goal) <= 0.3, "the player's Voyager pushes through a wall of minions (%.1f s, %.1f m left)" % [walked, Game.flat_dist(player.global_position, goal)])
	_check(closest > 0.65, "it never stands inside a minion on the way (closest %.0f%% of contact distance)" % (closest * 100.0))
	for m in wall:
		m.queue_free()
	player.move_target = null
	await get_tree().process_frame

	# 2b. A stealthed Voyager passes an enemy minion untouched (no tell), and a
	# rooted one stays put while an allied minion steps out of it.
	var here: Vector3 = player.global_position
	var foe := Minion.new()
	foe.configure("melee", Game.TEAM_RED if player.team != Game.TEAM_RED else Game.TEAM_BLUE)
	foe.acquire_range = 0.0
	world.add_child(foe)
	foe.global_position = here + Vector3(0.3, 0.0, 0.0)
	foe.apply_stun(30.0)
	player.stealthed = true
	var foe_at: Vector3 = foe.global_position
	await _hold_still(player, 0.5)
	_check(Game.flat_dist(foe.global_position, foe_at) < 0.01 and Game.flat_dist(player.global_position, here) < 0.01, "a stealthed Voyager doesn't bump enemy minions (minion moved %.2f m)" % Game.flat_dist(foe.global_position, foe_at))
	player.stealthed = false
	foe.queue_free()
	await get_tree().process_frame
	var mate := Minion.new()
	mate.configure("melee", player.team)
	mate.acquire_range = 0.0
	world.add_child(mate)
	mate.global_position = here + Vector3(0.3, 0.0, 0.0)
	# The pair sees the same geometry with or without an enemy watching it.
	var center := Vector2(player.global_position.x, player.global_position.z)
	Game.clouds.append(PackedVector2Array([center + Vector2(-0.1, -0.1), center + Vector2(0.1, -0.1),
			center + Vector2(0.1, 0.1), center + Vector2(-0.1, 0.1)]))
	var exposed_before: float = player.cloud_exposed_until
	player.cloud_exposed_until = Game.match_time
	_check(Minion._pair_push(mate, player, 1.0) == Vector2.ZERO and Minion._pair_push(player, mate, 1.0) == Vector2.ZERO, "an unexposed ally in gas passes the minion in both directions")
	player.cloud_exposed_until = Game.match_time + 1.0
	_check(Minion._pair_push(mate, player, 1.0) != Vector2.ZERO, "exposure restores allied collision in the same spot")
	player.cloud_exposed_until = exposed_before
	Game.clouds.pop_back()
	mate.apply_stun(30.0)
	player.apply_root(5.0)
	await _hold_still(player, 0.5)
	var sep: float = Game.flat_dist(player.global_position, mate.global_position) / ((player.radius + mate.radius) * 0.9)
	_check(Game.flat_dist(player.global_position, here) < 0.01 and sep > 0.9, "a rooted Voyager isn't shoved; the minion steps out (Voyager moved %.2f m, gap %.0f%% of contact)" % [Game.flat_dist(player.global_position, here), sep * 100.0])
	mate.queue_free()
	player.root_until = 0.0
	await get_tree().process_frame

	# 3. Bot match: sample how often two minions, or a minion and a Voyager, stand stacked.
	Engine.time_scale = SPEED
	var pairs := 0
	var stacked := 0
	var vpairs := 0
	var vstacked := 0
	var t := 0.0
	while t < 120.0:
		await _wait(0.5)
		t += 0.5
		var ms := _minions()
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
	Engine.time_scale = 1.0
	_check(pairs > 200, "minions stood near each other to watch (%d close pairs)" % pairs)
	var share := float(stacked) / maxf(1.0, float(pairs))
	_check(share < 0.02, "in a bot match minions don't stack (%d of %d close pairs overlap by half, %.1f%%)" % [stacked, pairs, share * 100.0])
	_check(vpairs > 100, "Voyagers stood near minions to watch (%d close pairs)" % vpairs)
	var vshare := float(vstacked) / maxf(1.0, float(vpairs))
	_check(vshare < 0.02, "in a bot match Voyagers don't stand inside minions (%d of %d close pairs overlap by half, %.1f%%)" % [vstacked, vpairs, vshare * 100.0])


## Waits `seconds` of game time with `u` given no orders.
func _hold_still(u, seconds: float) -> void:
	var waited := 0.0
	while waited < seconds:
		waited += get_process_delta_time()
		u.move_target = null
		u.attack_target = null
		await get_tree().process_frame


func _minions() -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Minion:
			out.append(u)
	return out
