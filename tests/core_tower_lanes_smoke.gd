extends Node
## Headless test that the two core towers guard every lane on the three-lane
## map. Run from the project folder:
##   godot --headless --path . res://tests/core_tower_lanes_smoke.tscn
## Minions that come out of the top and bottom lanes used to walk straight to
## the core about 10 m from both core towers, so neither side ever fought
## (Ryan, 12/8). For each team and each lane this test checks that the line
## minions walk from the gate to the core passes inside a core tower's reach,
## then sends an enemy minion through the open gate and checks that a core
## tower shoots it or it attacks a core tower before it reaches the core.
## Last, with the core tower nearest a side lane already down, a minion from
## that lane must walk over to the other core tower and attack it (the core
## can't be hit until both fall), not idle beside the core.
## Prints PASS/FAIL lines; exits 1 on any failure.

const SPEED := 4.0
## Seconds a minion gets to walk from the gate to the core towers.
const WALK_TIME := 20.0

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


func _tn(t: int) -> String:
	return ["blue", "red", "green"][t]


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame
	_check(Game.lanes.size() == 3, "three lanes (%d)" % Game.lanes.size())

	# 1. Geometry: the walk line from each gate to the core passes within a
	# minion's pick-up range of a core tower (so the minion turns on it) and
	# inside that tower's reach (so the tower shoots).
	var probe := Minion.new()
	var acquire: float = probe.acquire_range
	probe.free()
	for t in Game.teams():
		var info: Dictionary = Game.map_info[t]
		var cts: Array = info["core_towers"]
		var core = info["core"]
		for lane in Game.lanes:
			var gate_d: float = Game.flat_dist(lane.team_point(t, 0.0), info["gates"][Game.lanes.find(lane)].global_position)
			var pts: Array = []
			var d := gate_d
			while d > 0.0:
				pts.append(lane.team_point(t, d))
				d -= 0.5
			var end: Vector3 = lane.team_point(t, 0.0)
			for k in 11:
				pts.append(end.lerp(core.global_position, k / 10.0))
			var best := INF
			for p in pts:
				for ct in cts:
					best = minf(best, Game.flat_dist(p, ct.global_position))
			var reach: float = cts[0].attack_range + cts[0].radius
			# Minions walk up to 1.2 m off the lane line (Main._spawn_minion).
			var pick: float = acquire + cts[0].radius - 1.2
			_check(best <= minf(reach, pick), "%s %s lane: minions walk %.1f m from a core tower (within %.1f m)" % [_tn(t), lane.name, best, minf(reach, pick)])

	# 2. Behavior: an enemy minion sent through each open gate gets into a
	# fight with a core tower before it reaches the core. Bots and the regular
	# waves are kept out of the way so only the test minion and the towers act.
	Engine.time_scale = SPEED
	for t in Game.teams():
		var info: Dictionary = Game.map_info[t]
		var cts: Array = info["core_towers"]
		var core = info["core"]
		for li in Game.lanes.size():
			var lane = Game.lanes[li]
			var gate = info["gates"][li]
			var gate_d: float = Game.flat_dist(lane.team_point(t, 0.0), gate.global_position)
			if is_instance_valid(gate) and gate.alive:
				gate.take_damage(1e9, null, Unit.DMG_TRUE)
			await get_tree().process_frame
			var enemy: int = lane.enemy_of(t)
			var m := Minion.new()
			m.configure("melee", enemy)
			m.set_lane(lane)
			get_tree().current_scene.add_child(m)
			m.global_position = lane.team_point(t, gate_d - 1.0)
			var engaged := false
			var closest := INF
			var w := 0.0
			while w < WALK_TIME and not engaged:
				await _wait(0.1)
				w += 0.1
				if not is_instance_valid(m) or not m.alive:
					break
				m.hp = m.max_hp
				_clear_others(m)
				closest = minf(closest, Game.flat_dist(m.global_position, core.global_position))
				for ct in cts:
					if is_instance_valid(ct) and (ct.attack_target == m or m.attack_target == ct):
						engaged = true
			if not engaged and is_instance_valid(m):
				print("  minion at (%.1f, %.1f) target %s alive %s" % [m.global_position.x, m.global_position.z, m.attack_target, m.alive])
			_check(engaged, "%s minion from the %s lane fights a %s core tower (got within %.1f m of the core)" % [_tn(enemy), lane.name, _tn(t), closest])
			if is_instance_valid(m):
				m.queue_free()

	# 3. The near core tower is down: the wave goes after the far one.
	for t in Game.teams():
		var info: Dictionary = Game.map_info[t]
		var core = info["core"]
		var lane = Game.lanes[0]
		var enemy: int = lane.enemy_of(t)
		var end: Vector3 = lane.team_point(t, 0.0)
		var cts: Array = info["core_towers"].duplicate()
		cts.sort_custom(func(a, b): return Game.flat_dist(a.global_position, end) < Game.flat_dist(b.global_position, end))
		var far = cts[1]
		if cts[0].alive:
			cts[0].take_damage(1e9, null, Unit.DMG_TRUE)
		await get_tree().process_frame
		var m := Minion.new()
		m.configure("melee", enemy)
		m.set_lane(lane)
		get_tree().current_scene.add_child(m)
		# Behind the core, out of the far tower's pick-up range: only knowing
		# the core waits on that tower sends the minion over to it.
		var away: Vector3 = (core.global_position - far.global_position)
		away.y = 0.0
		m.global_position = core.global_position + away.normalized() * 3.5
		var hit := false
		var w := 0.0
		while w < WALK_TIME and not hit:
			await _wait(0.1)
			w += 0.1
			if not is_instance_valid(m) or not m.alive:
				break
			m.hp = m.max_hp
			_clear_others(m)
			hit = m.attack_target == far
		_check(not core.targetable, "%s core still protected with one core tower up" % _tn(t))
		_check(hit, "%s minion behind the %s core walks over and attacks the far core tower (%.1f m away at the end)" % [_tn(enemy), _tn(t), Game.flat_dist(m.global_position, far.global_position) if is_instance_valid(m) else -1.0])
		if is_instance_valid(m):
			m.queue_free()


## Removes every other minion and parks every Voyager in its fountain, so
## nothing but the core towers can draw the test minion `m` into a fight.
func _clear_others(m) -> void:
	for u in Game.units.duplicate():
		if not is_instance_valid(u) or u == m:
			continue
		if u is Minion:
			u.queue_free()
		elif u is Champion and u.alive:
			u.global_position = Game.map_info[u.team]["fountain"]
			u.attack_target = null
