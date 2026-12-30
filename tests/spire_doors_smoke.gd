extends Node
## Headless test for what helps the losing team on The Spire: the doors only
## their own team walks through (map/team_doors.gd) and the gate that comes
## back (LaneGate.rebuild). The Beacon's part is in spire_beacon_smoke.
## Run from the project folder:
##   godot --headless --path . res://tests/spire_doors_smoke.tscn
## 1. Two doors a team in its base wall. Its own team walks straight through;
##    the enemy is held at the face from either side and finds the long way
##    round; a dash passes over, and nobody is left standing in a door.
## 2. Other maps have no doors.
## 3. A fallen gate stands again after ModeRules.gate_rebuild_seconds: normal
##    waves, the core towers left guarded, no gold the second time, and a
##    timer until then. Never in overtime.
## Prints PASS/FAIL lines; exits 1 on any failure.

const STEP := 1.0 / 30.0

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _load_match(2)
	_doors()
	await _dash()
	await _gate()
	await _load_match(5)
	_check(Game.map_id == MatchSetup.MAP_PRIME and Game.team_doors.is_empty() and Game.walls_for(Game.TEAM_BLUE) == Game.walls, "Relay Prime has no doors")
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
	Game.picked_map = ""
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	await _frames(1)


func _champ(team: int) -> Champion:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.is_champion and u.team == team)[0]


## Walks `u` from `from` to `goal` by hand. Returns meters walked, or INF if it
## didn't arrive within `limit` meters or ever stood in a door closed to it.
func _walk(u, from: Vector3, goal: Vector3, limit: float) -> float:
	if u is Champion:
		u.stop()
	u.global_position = from
	u._route_goal = Vector3.INF
	u._route_point = null
	var walked := 0.0
	for i in 3000:
		var before: Vector3 = u.global_position
		if Game.flat_dist(before, goal) < 0.2:
			return walked
		u._move_toward(goal, STEP)
		if not TeamDoors.clear(u.team, Vector2(u.global_position.x, u.global_position.z), u.radius):
			print("  %s stood in a door at %s" % [u.unit_name, u.global_position])
			return INF
		walked += Game.flat_dist(before, u.global_position)
		if walked > limit:
			return INF
	return INF


func _doors() -> void:
	print("\n== Doors")
	_check(Game.map_id == MatchSetup.MAP_SPIRE, "a 2v2 plays The Spire")
	_check(Game.team_doors.size() == 4, "two doors a team (%d)" % Game.team_doors.size())
	for d in Game.team_doors:
		var mid: Vector2 = (d.a + d.b) * 0.5
		# Straight through the door, from 3 m outside to 3 m inside.
		var out := Vector3(mid.x - signf(mid.x) * 3.0, 0, mid.y)
		var inside := Vector3(mid.x + signf(mid.x) * 3.0, 0, mid.y)
		var own := _champ(d.team)
		var foe := _champ(1 - d.team)
		var name := "%s's door at %s" % [Game.team_name(d.team), mid]
		_check(_walk(own, out, inside, 7.0) < 7.0 and _walk(own, inside, out, 7.0) < 7.0, "%s: its own team walks straight through, both ways" % name)
		var long_in := _walk(foe, out, inside, 200.0)
		var long_out := _walk(foe, inside, out, 200.0)
		_check(long_in > 15.0 and long_in < 200.0 and long_out > 15.0 and long_out < 200.0, "%s: the enemy walks round (%.0f m in, %.0f m out)" % [name, long_in, long_out])
		# Pressed straight at it, without looking for a way round.
		foe.global_position = out
		for i in 60:
			var from := foe.global_position
			foe.global_position += Vector3(signf(mid.x) * 0.2, 0, 0)
			TeamDoors.stop(foe, from)
		var gap := absf(mid.x) - absf(foe.global_position.x)
		_check(absf(gap - (Game.walls.half + foe.radius)) < 0.02, "%s: pressing into it holds the enemy at its face (%.2f m)" % [name, gap])
		# One long step over the whole door still counts.
		foe.global_position = inside
		TeamDoors.stop(foe, out)
		_check(absf(foe.global_position.x) < absf(mid.x), "%s: a long step can't skip it" % name)
		# Sent into the door itself, from all over the map: up to its face.
		var spot := Vector3(mid.x - signf(mid.x) * 0.1, 0, mid.y)
		var sent := 0
		var stuck := PackedStringArray()
		for x in range(-28, 29, 14):
			for z in range(-18, 19, 9):
				var from := Vector3(x, 0, z)
				if not Game.spot_clear(from, foe.radius + 0.1):
					continue
				sent += 1
				foe.global_position = from
				foe._route_goal = Vector3.INF
				foe._route_point = null
				for i in 3000:
					foe._move_toward(spot, STEP)
					if Game.flat_dist(foe.global_position, spot) < Game.walls.half + foe.radius + 0.1:
						break
				if Game.flat_dist(foe.global_position, spot) >= Game.walls.half + foe.radius + 0.1:
					stuck.append(str(from))
		_check(sent > 10 and stuck.is_empty(), "%s: enemies sent into it from %d spots walk up to its face (stuck: %s)" % [name, sent, ", ".join(stuck)])
	_check(SightBlockers.current().can_see_point(Vector2(-31, -13.5), Vector2(-36, -13.5), 0.1), "a door doesn't block sight")
	var m := Minion.new()
	m.configure("melee", Game.TEAM_RED)
	m.set_lane(Game.lanes[0])
	Game.world.add_child(m)
	_check(_walk(m, Vector3(-30.0, 0, -13.5), Vector3(-36.0, 0, -13.5), 200.0) > 15.0, "an enemy minion goes round too")
	m.free()


func _dash() -> void:
	var foe := _champ(Game.TEAM_RED)
	var d: Dictionary = Game.team_doors[0]
	var mid: Vector2 = (d.a + d.b) * 0.5
	foe.global_position = Vector3(mid.x + 3.0, 0, mid.y)
	foe.start_dash(Vector3(mid.x - 3.0, 0, mid.y), 30.0)
	await get_tree().create_timer(0.8).timeout
	_check(foe.global_position.x < mid.x - 1.0, "a dash passes over a closed door, like any wall (%s)" % foe.global_position)
	foe.stop()
	foe.global_position = Vector3(mid.x + 0.1, 0, mid.y)
	await _frames(3)
	_check(TeamDoors.clear(foe.team, Vector2(foe.global_position.x, foe.global_position.z), foe.radius), "whoever lands in one is put out (%s)" % foe.global_position)
	foe.global_position = Game.map_info[Game.TEAM_RED]["fountain"]


func _gate() -> void:
	print("\n== The gate comes back")
	Game.world.set_physics_process(false)
	var wait := Game.mode_rules().gate_rebuild_seconds
	_check(is_equal_approx(wait, 180.0), "a gate is down for 3 minutes")
	var lane: Lane = Game.lanes[0]
	var info: Dictionary = Game.map_info[Game.TEAM_BLUE]
	var red := _champ(Game.TEAM_RED)
	for u in [info["outer"], info["inner"], info["gates"][0], info["core_towers"][0]]:
		await _frames(2)
		u.take_damage(1e6, red)
	await _frames(3)
	var left: Tower = info["core_towers"][1]
	_check(lane.gate_down[Game.TEAM_BLUE] and left.prerequisites_cleared(), "with the gate down, waves come out super and the core towers can be hit")
	var timers := ObjectiveTimers.known(Game.TEAM_BLUE).filter(func(e): return e.kind == "lane_gate")
	_check(timers.size() == 1 and timers[0].name == "Your Gate" and ObjectiveTimers.known(Game.TEAM_RED).any(func(e): return e.name == "Enemy Gate"), "both teams see its timer")
	var said := []
	var on_back := func(t): said.append(LaneGate.rebuilt_notice(t))
	Game.gate_rebuilt.connect(on_back)
	Game.match_time += wait - 1.0
	LaneGate.tick_rebuilds(Game.world)
	_check(lane.gate_down[Game.TEAM_BLUE], "still down a second before")
	Game.match_time += 1.5
	LaneGate.tick_rebuilds(Game.world)
	LaneGate.tick_rebuilds(Game.world)
	await _frames(3)
	var gate = info["gates"][0]
	var gates := Game.units.filter(func(u): return is_instance_valid(u) and u is LaneGate and u.team == Game.TEAM_BLUE)
	_check(gates.size() == 1 and gate == gates[0] and gate.alive and gate.targetable, "then one gate stands there again, open to attack")
	_check(gate.global_position.is_equal_approx(Vector3(-LaneMap.GATE_X, 0, 0)) and is_equal_approx(gate.hp, LaneMap.GATE_HP), "in its place, at full health")
	_check(not lane.gate_down[Game.TEAM_BLUE] and not left.prerequisites_cleared(), "waves are normal and the core tower left is guarded")
	_check(said == ["Blue's Gate Stands Again"], "the feed says so (%s)" % [said])
	_check(ObjectiveTimers.known(Game.TEAM_BLUE).all(func(e): return e.kind != "lane_gate"), "its timer is gone")
	var gold: int = red.gold
	gate.take_damage(1e6, red)
	await _frames(3)
	_check(lane.gate_down[Game.TEAM_BLUE] and left.prerequisites_cleared() and red.gold - gold < 20, "it can fall again, for no gold (+%d)" % (red.gold - gold))
	Game.match_time = Game.mode_rules().overtime_seconds + 500.0
	LaneGate.tick_rebuilds(Game.world)
	_check(lane.gate_down[Game.TEAM_BLUE], "in overtime it stays down")
	Game.gate_rebuilt.disconnect(on_back)
