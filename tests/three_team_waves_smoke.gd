extends Node
## Headless test for 3v3v3 spawning and waves (step 3). Run from the project folder:
##   godot --headless --path . res://tests/three_team_waves_smoke.tscn
## Starts a 3v3v3 match (match setup mode THREE_TEAMS) with bots off and
## checks: three teams of three spawn at their own fountains on the triangle
## map; each base sends waves down both of its lanes and no other; minions
## walk their lane toward the enemy base and stay on it; each lane only ever
## holds its two teams' minions, and those minions fight each other.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Engine.time_scale = 1.0
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds / Engine.time_scale, true, false, true).timeout


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _minions() -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.alive and u is Minion)


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5  # ignored in 3v3v3
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)

	print("\n== Teams")
	_check(Game.team_count == 3 and Game.lanes.size() == 3 and Game.map_info["layout"] is TriangleLayout, "3v3v3 plays three teams on the triangle map")
	for t in Game.TEAMS:
		var champs := Game.units.filter(func(u): return u.is_champion and u.team == t)
		var home: Vector3 = Game.map_info[t]["fountain"]
		_check(champs.size() == 3, "%s has three champions (%d)" % [Game.team_name(t), champs.size()])
		_check(champs.all(func(c): return Game.flat_dist(c.global_position, home) < 6.0), "%s starts at its own fountain" % Game.team_name(t))
	_check(Game.player != null and Game.player.team == Game.TEAM_BLUE, "you play on blue")
	var names := {}
	for u in Game.units:
		if u.is_champion:
			names[u.data.resource_path + str(u.team)] = true
	_check(names.size() == 9, "nobody is on a team twice")

	print("\n== Waves")
	Engine.time_scale = 4.0
	await _wait(7.0)
	var ms := _minions()
	_check(ms.size() > 0, "the first wave is out (%d minions)" % ms.size())
	var lanes_ok := true
	var seen := {}
	for m in ms:
		if m.lane == null or not m.lane.has_team(m.team):
			lanes_ok = false
		seen["%d:%d" % [m.team, Game.lanes.find(m.lane)]] = true
	_check(lanes_ok, "every minion walks a lane its team plays")
	for t in Game.TEAMS:
		for li in Game.map_info[t]["lanes"]:
			_check(seen.has("%d:%d" % [t, li]), "%s sends a wave down %s" % [Game.team_name(t), Game.lanes[li].name])
	_check(seen.size() == 6, "six waves, two per base (%d)" % seen.size())

	var start := {}
	for m in ms:
		start[m] = m.lane.team_progress(m.team, m.global_position)
	await _wait(6.0)
	var forward := 0
	for m in start:
		if is_instance_valid(m) and m.alive and m.lane.team_progress(m.team, m.global_position) > start[m] + 3.0:
			forward += 1
	_check(forward >= start.size() * 0.8, "minions walk toward the enemy base (%d of %d)" % [forward, start.size()])

	# Watch the lanes through two more waves.
	var strays := 0
	var wrong_lane := 0
	var hurt := {}
	for i in 30:
		await _wait(2.0)
		for m in _minions():
			if m.lane.distance_to(m.global_position) > m.lane.width:
				strays += 1
			var nearest = Game.nearest_lane(m.global_position)
			if nearest != null and Game.lanes[Game.lanes.find(nearest)] != m.lane and m.lane.distance_to(m.global_position) > 2.0:
				wrong_lane += 1
			if m.hp < m.max_hp:
				hurt[Game.lanes.find(m.lane)] = true
	_check(strays == 0, "minions stay on their lane (%d strays)" % strays)
	_check(wrong_lane == 0, "no minion wanders onto another lane (%d)" % wrong_lane)
	for li in 3:
		var lane: Lane = Game.lanes[li]
		var teams := {}
		for m in _minions():
			if lane.distance_to(m.global_position) < lane.width * 0.5:
				teams[m.team] = true
		var only_two := teams.keys().all(func(t): return lane.has_team(t))
		_check(only_two, "%s only holds %s and %s minions (%s)" % [lane.name, Game.team_name(lane.team_a), Game.team_name(lane.team_b), str(teams.keys())])
		_check(hurt.has(li), "the waves on %s meet and fight" % lane.name)
