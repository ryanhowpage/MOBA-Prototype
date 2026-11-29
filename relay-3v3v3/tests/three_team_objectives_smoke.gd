extends Node
## Headless test for the 3v3v3 objectives (step 4). Run from the project folder:
##   godot --headless --path . res://tests/three_team_objectives_smoke.tscn
## Starts a 3v3v3 match with bots off and checks: drone packs visit the three
## pockets in turn; the Relay gate sits at the center, every team leaves it on
## its own side and arrives in the arena at its own spot; a destroyed tower
## leaves a ruin any team can take; a team's base teleport reaches ruins it
## holds on both of its lanes; a team's one major camp drops a Power Cell and
## a Signal Cell in turn. Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _champ(team: int) -> Champion:
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team:
			return u
	return null


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI:
			n.queue_free()
	await _frames(1)
	var ts: TeamSystems = Game.team_systems
	var pits: Dictionary = Game.map_info["pits"]
	_check(ts != null and Game.pool != null, "3v3v3 has team systems and a team pool")

	print("\n== Salvage drones rotate")
	var pockets: Array = pits["pockets"]
	var visited := []
	for i in 4:
		ts._spawn_drones()
		await _frames(1)
		var center := Vector3.ZERO
		for d in ts.drones:
			center += d.home
		center /= ts.drones.size()
		var at := -1
		for k in pockets.size():
			if Game.flat_dist(center, pockets[k]) < 0.5:
				at = k
		visited.append(at)
		for d in ts.drones:
			d.queue_free()
		ts.drones.clear()
		await _frames(1)
	_check(visited.slice(0, 3).duplicate().all(func(k): return k >= 0) and visited[0] != visited[1] and visited[1] != visited[2] and visited[0] != visited[2] and visited[3] == visited[0], "packs 1-4 visit all three pockets, then start over (%s)" % str(visited))
	var clockwise := true
	for k in 3:
		var a: Vector3 = pockets[visited[k]]
		var b: Vector3 = pockets[visited[k + 1]]
		# Screen y is -z, so a positive angle in (x, z) is clockwise on screen.
		clockwise = clockwise and Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z)) > 0.0
	_check(clockwise, "each new pack moves to the next pocket clockwise on screen")

	print("\n== Relay gate")
	var relay: Vector3 = pits["relay"]
	_check(Game.flat_dist(relay, Vector3.ZERO) < 0.01, "the gate is at the center")
	var exits := []
	var arena_spots := []
	for t in Game.TEAMS:
		var e := ts.gate_exit_point(t)
		exits.append(e)
		var home: Vector3 = Game.map_info[t]["fountain"]
		var nearest_own := Game.enemy_teams(t).all(func(o): return Game.flat_dist(e, home) < Game.flat_dist(e, Game.map_info[o]["fountain"]))
		_check(nearest_own, "%s comes out of the gate on its own side" % Game.team_name(t))
		var a := ts.arena.spawn_point(t)
		arena_spots.append(a)
		_check(Game.arena_rect.has_point(Vector2(a.x, a.z)), "%s arrives inside the arena" % Game.team_name(t))
	_check(arena_spots[0].distance_to(arena_spots[1]) > 5.0 and arena_spots[1].distance_to(arena_spots[2]) > 5.0 and arena_spots[2].distance_to(arena_spots[0]) > 5.0, "each team has its own arena spot")
	ts.drone_packs_spawned = 2
	ts._tick_relay_gate()
	_check(ts.gate_state == "ready", "the gate opens once the second pack has spawned")
	var green := _champ(Game.TEAM_GREEN)
	Game.pool.gold[Game.TEAM_GREEN] = 2000.0
	ts._finish_enter(green)
	_check(ts.gate_state == "fight" and ts.gate_starting_team == Game.TEAM_GREEN and Game.in_arena(green.global_position), "green starts a gate fight")
	_check(ts.gate_status_text().contains("other teams"), "the gate says either other team can follow")
	var red := _champ(Game.TEAM_RED)
	Game.pool.gold[Game.TEAM_RED] = 2000.0
	ts._finish_enter(red)
	_check(Game.in_arena(red.global_position) and ts.gate_entered[Game.TEAM_RED].has(red), "red follows into the fight")
	ts._end_fight(Game.TEAM_GREEN)
	await _frames(1)
	_check(ts.gate_wins[Game.TEAM_GREEN] == 1 and not Game.in_arena(green.global_position) and not Game.in_arena(red.global_position), "green wins the fight; everyone comes back out")

	print("\n== Ruins and base teleport")
	var blue := _champ(Game.TEAM_BLUE)
	var own: Array = Game.map_info[Game.TEAM_BLUE]["lanes"]
	var ruins := []
	for li in own:
		var lane: Lane = Game.lanes[li]
		var enemy := lane.enemy_of(Game.TEAM_BLUE)
		var tower = lane.structures[enemy][0]
		var spot: Vector3 = tower.global_position
		tower.die(blue)
		await _frames(1)
		var ruin: TowerRuin = ts.nearest_ruin(spot, 0.5)
		_check(ruin != null, "blue destroys %s's outer tower on %s: a ruin" % [Game.team_name(enemy), lane.name])
		ruins.append(ruin)
	# Green can take a ruin on a lane it doesn't play.
	Game.pool.gold[Game.TEAM_GREEN] = 2000.0
	ruins[0]._finish_recapture(green)
	_check(ruins[0].holder == Game.TEAM_GREEN, "green can take a ruin on a lane it doesn't play")
	ruins[0].tower.die(blue)
	await _frames(1)
	Game.pool.gold[Game.TEAM_BLUE] = 5000.0
	for r in ruins:
		r._finish_recapture(blue)
	_check(ruins.all(func(r): return r.holder == Game.TEAM_BLUE), "blue holds a ruin on each of its lanes")
	var dests := ts.teleport_destinations(Game.TEAM_BLUE)
	var reach_both := ruins.all(func(r): return dests.any(func(d): return d.label == "Ruin" and Game.flat_dist(d.pos, r.global_position) < 4.0))
	_check(reach_both, "blue's teleport reaches both ruins (%d destinations)" % dests.size())
	var tower_dests := dests.filter(func(d): return d.label.ends_with("tower"))
	_check(tower_dests.size() == 2, "blue's teleport also reaches a tower on each of its two lanes (%d)" % tower_dests.size())

	print("\n== Relay cells")
	var camps: Array = Game.map_info["camps"]
	var major: JungleCamp = null
	for c in camps:
		if c.is_major and Game.flat_dist(c.global_position, Game.map_info[Game.TEAM_RED]["core"].global_position) < 40.0:
			major = c
	var kinds := []
	for i in 2:
		major._spawn()
		await _frames(1)
		var before := get_tree().root.find_children("*", "RelayCell", true, false).size()
		for m in major.monsters.duplicate():
			if is_instance_valid(m) and m.alive:
				m.die(red)
		await _frames(1)
		var cells := get_tree().root.find_children("*", "", true, false).filter(func(n): return n is RelayCell)
		kinds.append(cells[cells.size() - 1].kind if cells.size() > 0 else "")
	_check(kinds == ["power", "signal"], "red's major camp drops a Power Cell, then a Signal Cell (%s)" % str(kinds))
