extends Node
## Headless test for the 3v3v3 objectives (step 4). Run from the project folder:
##   godot --headless --path . res://tests/three_team_objectives_smoke.tscn
## Starts a 3v3v3 match with bots off and checks: no Salvage drones and no
## Relay gate, base teleport and pool items still open on schedule, lanes and
## camps pay the Delta's higher gold; a destroyed tower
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

	print("\n== No Salvage drones or Relay gate on The Delta")
	_check(not ts.drones_on and ts.drone_timer == INF and not pits.has("pockets"), "drones are off: no pack is scheduled and there are no pockets")
	_check(ts.gate_state == "off" and ts.arena == null and not pits.has("relay"), "The Delta has no Leviathan")
	_check(not pits.has("hauler") and not ts.hauler_unlocked, "The Delta has no Salvage Hauler")
	var pockets := [Vector3.RIGHT, Vector3.LEFT]
	pits["pockets"] = pockets
	ts.drone_packs_spawned = 1
	ts.drone_timer = 5.0
	_check(ts.drone_ward_pit() == pockets[1], "pre-warding selects the upcoming pack's pocket")
	ts.drone_timer = -1.0
	_check(ts.drone_ward_pit() == pockets[0], "active drone warding selects the current pocket")
	ts.drone_packs_spawned = 0
	ts.drone_timer = INF
	pits.erase("pockets")
	var green := _champ(Game.TEAM_GREEN)
	var red := _champ(Game.TEAM_RED)
	green.global_position = Vector3.ZERO
	_check(not ts.near_gate(green), "standing at the center offers no gate")
	var saved_time := Game.match_time
	Game.match_time = ts.second_pack_time() - 1.0
	_check(not ts.teleport_available(), "base teleport is closed just before 11:00")
	Game.match_time = ts.second_pack_time() + 1.0
	ts._tick_relay_gate()
	_check(ts.teleport_available() and ts.gate_state == "off", "base teleport opens at 11:00; the gate stays off")
	_check(absf(ts.pool_unlock_in(Game.TEAM_BLUE) - (Game.mode_rules().pool_unlock_seconds - Game.match_time)) < 1.0, "pool items unlock at %d:00 for every team" % int(Game.mode_rules().pool_unlock_seconds / 60.0))
	Game.match_time = saved_time
	var minion := Minion.new()
	minion.configure("melee", Game.TEAM_RED)
	_check(Game.mode_rules().minion_gold_mult > 1.0, "lane minions pay more on The Delta (x%.2f)" % Game.mode_rules().minion_gold_mult)
	minion.free()
	var camp_gold: int = load("res://data/map/delta_minor_camp.tres").gold
	_check(camp_gold > load("res://data/map/minor_camp.tres").gold, "Delta jungle camps pay more than Relay Prime's (%d a monster)" % camp_gold)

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
	green.global_position = ruins[0].global_position
	ruins[0]._finish_recapture(green)
	_check(ruins[0].holder == Game.TEAM_GREEN, "green can take a ruin on a lane it doesn't play")
	ruins[0].tower.die(blue)
	await _frames(1)
	Game.pool.gold[Game.TEAM_BLUE] = 5000.0
	for r in ruins:
		blue.global_position = r.global_position
		r._finish_recapture(blue)
	_check(ruins.all(func(r): return r.holder == Game.TEAM_BLUE), "blue holds a ruin on each of its lanes")
	_check(ts.teleport_destinations(Game.TEAM_BLUE).is_empty(), "by default neither ruins nor towers are teleport destinations")
	ts.rules.teleport_to_towers = true
	ts.rules.teleport_to_ruins = true
	var dests := ts.teleport_destinations(Game.TEAM_BLUE)
	var reach_both := ruins.all(func(r): return dests.any(func(d): return d.label == "Ruin" and Game.flat_dist(d.pos, r.global_position) < 4.0))
	_check(reach_both, "blue's teleport reaches both ruins (%d destinations)" % dests.size())
	var tower_dests := dests.filter(func(d): return d.label.ends_with("tower"))
	_check(tower_dests.size() == 2, "blue's teleport also reaches a tower on each of its two lanes (%d)" % tower_dests.size())
	ts.rules.teleport_to_towers = false
	ts.rules.teleport_to_ruins = false

	print("\n== Relay cells")
	var camps: Array = Game.map_info["camps"]
	var major: JungleCamp = null
	for c in camps:
		if c.is_major and Game.flat_dist(c.global_position, Game.map_info[Game.TEAM_RED]["core"].global_position) < 60.0:
			major = c
	_check(major != null, "red has a major camp near its core")
	if major == null:
		return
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
