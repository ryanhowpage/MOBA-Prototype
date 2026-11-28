extends Node
## Headless soak for bots and the Relay gate. Run from the project folder:
##   godot --headless --path . res://tests/relay_gate_bots.tscn
## Starts a 5v5 with bots, opens the gate with rich pools and checks that
## bots start a fight, go in, and damage the creature. Exits 1 on failure.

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


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	var ts: TeamSystems = Game.team_systems
	# The player stands aside in the fountain; bots play both teams.
	Game.player.global_position = Game.map_info[Game.TEAM_BLUE]["fountain"]
	ts.drone_packs_spawned = 2
	Game.pool.gold = [3000.0, 3000.0]
	Engine.time_scale = 4.0
	var started := false
	var entered := 0
	var damaged := false
	var t := 0.0
	while t < 150.0:
		await get_tree().create_timer(1.0, true, false, true).timeout
		t += Engine.time_scale
		if ts.gate_state == "fight":
			started = true
			var n := 0
			for u in Game.units:
				if u.is_champion and Game.in_arena(u.global_position):
					n += 1
			entered = maxi(entered, n)
			if ts.beast != null and is_instance_valid(ts.beast) and ts.beast.hp < ts.beast.max_hp:
				damaged = true
		if ts.gate_wins[0] + ts.gate_wins[1] > 0:
			break
	_check(started, "bots start a Relay gate fight")
	_check(entered >= 2, "bots go into the arena (%d at once)" % entered)
	_check(damaged or ts.gate_wins[0] + ts.gate_wins[1] > 0, "bots damage the creature")
	print("  wins: blue %d, red %d; relics: %s" % [ts.gate_wins[0], ts.gate_wins[1], ", ".join(Game.units.filter(func(u): return u.is_champion and u.relic != null).map(func(u): return "%s %s" % [u.unit_name, u.relic.display_name]))])
