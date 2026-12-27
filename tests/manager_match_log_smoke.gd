extends Node
## Tests for the Manager Night match log (core/manager_match_log.gd), no network:
##   godot --headless --path . res://tests/manager_match_log_smoke.tscn
## Builds a Relay Prime 5v5 the way the server does, freezes it, then moves
## Voyagers around by hand and checks the finished block: gold, kills (alone or
## not), a team fight with its true odds and deaths, who was at an objective,
## structures with their lane and the player rows.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const FAR := Vector3(0, 0, 0)

var _failures := 0
var _log: ManagerMatchLog
var _sides: Array = [[], []]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var sheets := BotSheet.load_match_file("res://tests/fixtures/team_sheets.json")
	BotSheet.set_team(0, sheets["Nova Nine"])
	BotSheet.set_team(1, sheets["Iron Comets"])
	Game.picked_bot_lanes = [sheets["Nova Nine"].lanes(), sheets["Iron Comets"].lanes(), []]
	Game.presentation = false
	var world: Node3D = load("res://net/server_main.gd").new()
	world.set_meta("no_boot", true)
	add_child(world)
	var picks := [["bulkhead", "corvid", "keel", "strafe", "lumen"], ["rivet", "umbra", "photon", "comet", "bloom"]]
	world._start_server_match(5, picks.map(func(row): return row.map(func(id): return load("res://data/%s.tres" % id))), [], MatchSetup.MAP_PRIME)
	_check(world._bots.values().filter(func(ai): return ai is JungleAI).size() == 2, "each team has one jungle bot")
	for champ in world._bots:
		var seat: int = champ.get_meta("bot_slot")
		_check((world._bots[champ] is JungleAI) == (seat == 1) and world._bots[champ].lane == Game.lanes[[0, 1, 1, 2, 2][seat]],
			"%s's bot in seat %d plays the lane on its sheet" % [champ.unit_name, seat])
	# Nothing moves by itself from here on.
	world.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	for u in Game.units:
		if u.is_champion:
			_sides[u.team].append(u)
	for side in _sides:
		side.sort_custom(func(a, b): return a.get_meta("bot_slot") < b.get_meta("bot_slot"))
	_log = ManagerMatchLog.new()
	_log.start()

	_test_gold()
	_test_kills_and_fight()
	_test_objectives()
	_test_structures()
	_test_block()
	BotSheet.clear()
	Game.picked_bot_lanes = [[], [], []]
	world.queue_free()
	await get_tree().process_frame
	Game.reset()
	Game.presentation = true
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _at(seconds: float) -> void:
	Game.match_time = seconds
	_log.tick(seconds)


## Everyone back to their own fountain, alive and out of combat.
func _scatter() -> void:
	for side in _sides:
		for c in side:
			c.alive = true
			c.hp = c.max_hp
			c.assist_marks.clear()
			c.last_hit_by = null
			c.global_position = c.spawn_point


func _hit(a, b) -> void:
	a.assist_marks[b] = Game.match_time
	b.assist_marks[a] = Game.match_time


func _test_gold() -> void:
	_scatter()
	_at(0.0)
	_sides[0][0].stats.gold_earned += 100.0
	_sides[1][2].stats.gold_earned += 40.0
	_at(30.0)
	_check(_log._gold.size() == 2 and _log._gold[0] == [0, 0, 0] and _log._gold[1][0] == 30 and _log._gold[1][1] - _log._gold[1][2] == 60,
		"team gold is noted every 30 s (%s)" % [_log._gold])


func _test_kills_and_fight() -> void:
	# Blue's jungler is caught by himself.
	Game.match_time = 100.0
	_scatter()
	var spot := Vector3(20, 0, 20)
	var moth = _sides[0][1]
	moth.global_position = spot
	_sides[1][3].global_position = spot + Vector3(3, 0, 0)
	moth.die(_sides[1][3])
	var kill: Dictionary = _log._kills[0]
	_check(kill == {"t": 100.0, "killer": [1, 3], "victim": [0, 1], "alone": true}, "a lone victim's death is marked alone (%s)" % kill)
	_check(_log._fights.is_empty(), "one Voyager caught out is not a team fight")
	# Two on one with nobody else near is a skirmish, not a team fight.
	_scatter()
	Game.match_time = 150.0
	for c in [_sides[0][0], _sides[1][0], _sides[1][1]]:
		c.global_position = spot
	_hit(_sides[0][0], _sides[1][0])
	_hit(_sides[0][0], _sides[1][1])
	_at(150.0)
	_check(_log._fights.is_empty(), "two against one is not a team fight")
	# Two against three near the gate pit, far enough from any tower.
	_scatter()
	Game.match_time = 200.0
	var blue := [_sides[0][2], _sides[0][3]]
	var red := [_sides[1][0], _sides[1][2], _sides[1][4]]
	for c in blue + red:
		c.global_position = spot + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
	_hit(blue[0], red[0])
	_hit(blue[1], red[1])
	_at(200.0)
	_check(_log._fights.size() == 1, "two against three is a team fight")
	var mine := Vector2.ZERO
	var theirs := Vector2.ZERO
	for c in blue:
		mine += BotAI._power(c)
	for c in red:
		theirs += BotAI._power(c)
	var odds: Array = _log._fights[0].odds
	_check(absf(odds[0] - BotAI.fight_odds_from_power(mine, theirs)) < 0.01 and absf(odds[1] - BotAI.fight_odds_from_power(theirs, mine)) < 0.01 and odds[0] < 1.0,
		"its odds are the true ones, without fog (%s)" % [odds])
	Game.match_time = 201.2
	blue[0].die(red[1])
	_at(201.5)
	Game.match_time = 203.0
	_hit(blue[1], red[1])
	_at(203.0)
	red[0].die(null)
	_check(_log._kills[-1].killer == null and _log._kills[-1].alone == false, "a death nobody gets the kill for has no killer")
	blue[1].die(red[1])
	_check(_log._kills[-1].alone, "the last one standing dies alone")
	# The same place much later is another fight, or none.
	_at(215.0)
	_check(_log._fights.size() == 1 and _log._fights[0].end == 203.0, "the fight ends with its last blow")


func _test_objectives() -> void:
	_scatter()
	var majors: Array = Game.map_info.camps.filter(func(c): return c.is_major)
	var camp: JungleCamp = majors[0]
	Game.match_time = 300.0
	camp._spawn()
	_at(300.0)
	_sides[1][1].global_position = camp.global_position + Vector3(10, 0, 0)
	_at(301.0)
	_sides[1][1].global_position = _sides[1][1].spawn_point
	_sides[0][1].global_position = camp.global_position
	Game.match_time = 310.0
	for m in camp.monsters:
		m.die(_sides[0][1])
	_check(_log._objectives.size() == 1 and _log._objectives[0] == {"t": 310.0, "kind": "major_camp", "winner": 0, "present": [true, true]},
		"a contested major camp names its taker and who came (%s)" % [_log._objectives])
	_at(310.5)
	_check(_log._objectives.size() == 1, "a taken camp is noted once")
	# Its own team never showed up: only the taker was there.
	var koi: JungleCamp = Game.map_info.koi[0]
	_scatter()
	Game.match_time = 320.0
	koi._spawn()
	_at(320.0)
	_sides[1][1].global_position = koi.monsters[0].global_position
	Game.match_time = 325.0
	koi.monsters[0].die(_sides[1][1])
	_check(_log._objectives[-1] == {"t": 325.0, "kind": "koi", "winner": 1, "present": [false, true]}, "an uncontested koi (%s)" % _log._objectives[-1])
	# Drones: taken when the salvage is picked up, or by nobody.
	var ts: TeamSystems = Game.team_systems
	_scatter()
	Game.match_time = 360.0
	ts._spawn_drones()
	_at(360.0)
	_sides[0][0].global_position = ts.drone_pit()
	for d in ts.drones.duplicate():
		d.die(_sides[0][0])
	_at(361.0)
	_check(_log._objectives[-1].kind == "koi", "killing the drones isn't taking the salvage yet")
	Game.match_time = 362.0
	ts._on_drop_picked(_sides[0][0])
	_check(_log._objectives[-1] == {"t": 362.0, "kind": "drones", "winner": 0, "present": [true, false]}, "the team that picks it up takes the pack (%s)" % _log._objectives[-1])
	_scatter()
	Game.match_time = 700.0
	ts._spawn_drones()
	_at(700.0)
	for d in ts.drones.duplicate():
		d.die(null)
	ts._on_drop_expired()
	_at(701.0)
	_check(_log._objectives[-1] == {"t": 701.0, "kind": "drones", "winner": null, "present": [false, false]}, "salvage nobody picks up has no winner (%s)" % _log._objectives[-1])
	# The gate: a timed out fight, then a win.
	Game.match_time = 1080.0
	ts._form_creature()
	_at(1080.0)
	ts.gate_state = "fight"
	ts._end_fight(1)
	_check(_log._objectives[-1].kind == "gate" and _log._objectives[-1].winner == 1, "the gate fight names its winner")
	_at(1081.0)
	_check(_log._objectives.size() == 5, "every objective is noted once (%d)" % _log._objectives.size())


func _test_structures() -> void:
	Game.match_time = 1200.0
	var lane: Lane = Game.lanes[2]
	lane.structures[0][0].die(_sides[1][0])
	Game.lanes[0].structures[1][-1].die(_sides[0][0])
	Game.map_info[1].core_towers[0].die(_sides[0][0])
	_check(_log._structures == [{"t": 1200.0, "owner": 0, "kind": "tower", "lane": "bottom"}, {"t": 1200.0, "owner": 1, "kind": "gate", "lane": "top"},
		{"t": 1200.0, "owner": 1, "kind": "tower", "lane": ""}], "structures name the side that lost them (%s)" % [_log._structures])
	Game.map_info[1].core.die(_sides[0][0])
	_check(_log._structures[-1].kind == "core" and Game.game_over, "the core is noted before the match is over")


func _test_block() -> void:
	_sides[0][1].cs = 80
	_sides[0][1].stats.monsters = 51
	_sides[0][1].stats.wards_placed = 6
	Game.match_time = 1234.4
	var block: Dictionary = JSON.parse_string(JSON.stringify(_log.finish(1234.4)))
	_check(block.has_all(["version", "gold", "kills", "fights", "objectives", "structures", "players"]) and block.size() == 7 and int(block.version) == 1, "the block has the agreed keys")
	_check(int(block.gold[-1][0]) == 1234, "gold ends with the final whistle (%s)" % [block.gold[-1]])
	var fight: Dictionary = block.fights[0]
	_check(fight.teams == [[2.0, 3.0], [0.0, 2.0, 4.0]] and fight.deaths == [2.0, 1.0] and fight.start == 200.0 and fight.end == 203.0, "the fight lists its seats and deaths (%s)" % fight)
	_check(block.players[0].size() == 5 and block.players[1].size() == 5, "every seat has a row")
	var moth: Dictionary = block.players[0][1]
	_check(moth.name == "Zz Moth" and moth.voyager == "corvid" and moth.lane == "jungle" and moth.from_pool, "a row names the player, Voyager and lane (%s)" % moth)
	var trade := {"deaths": [0, 0], "joined": [{0: true, 1: true}, {0: true, 1: true, 2: true}]}
	_check(not ManagerMatchLog._mattered(trade), "a small trade where nobody dies is left out")
	trade.joined[0][2] = true
	_check(ManagerMatchLog._mattered(trade), "three a side counts without a death")
	_check(moth.cs == 131.0 and moth.wards == 6.0 and moth.deaths_alone == 1.0 and moth.fights == 0.0, "farm counts minions and monsters")
	var pilot: Dictionary = block.players[0][2]
	_check(not pilot.from_pool and pilot.fights == 1.0 and pilot.fights_behind == 1.0 and pilot.fights_behind_lost == 1.0, "a lost fight joined at bad odds (%s)" % pilot)
	var red: Dictionary = block.players[1][0]
	_check(red.fights == 1.0 and red.fights_behind == 0.0 and not red.from_pool, "the other side was ahead in it")
	var text := JSON.stringify(block)
	for word in ["skills", "style", "plan", "fight_sense", "\"pool\"", "bans"]:
		_check(not word in text, "no setting is written: " + word)
	var before: int = _log._kills.size()
	_sides[0][0].alive = true
	_sides[0][0].die(_sides[1][0])
	_check(_log._kills.size() == before, "nothing is added after the end")
