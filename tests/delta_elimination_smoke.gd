extends Node
## Headless test for last team standing and The Delta's mode rules. Run from
## the project folder:
##   godot --headless --path . res://tests/delta_elimination_smoke.tscn
## Starts a 3v3v3 match (no bots) and checks: ally heals and shields get
## The Delta's 1.2x (data/modes/delta.tres) and self ones don't; 5v5 keeps
## 1.0x; a fallen core knocks its team out without ending the match; the
## destroyers get the elimination gold; the knocked-out team's champions stay
## dead and its buildings and minions leave the map; nobody counts it as an
## enemy; no waves go toward it; and the last team left wins.
## Prints PASS/FAIL lines; exits 1 on any failure.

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


func _team_units(t: int, pred: Callable) -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.team == t and pred.call(u))


func _run() -> void:
	print("\n== 5v5 keeps the default rules")
	Game.team_count = 2
	_check(is_equal_approx(Game.mode_rules().ally_heal_shield_mult, 1.0) and Game.mode_rules().elimination_gold == 0, "two teams: 1.0x ally heals and shields, no elimination gold")

	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)
	_check(Game.team_count == 3, "the match has three teams")

	print("\n== The Delta's mode rules")
	var rules := Game.mode_rules()
	_check(is_equal_approx(rules.ally_heal_shield_mult, 1.2) and rules.elimination_gold == 250, "1.2x ally heals and shields, 250 elimination gold")
	var blues := _team_units(Game.TEAM_BLUE, func(u): return u.is_champion)
	var a: Champion = blues[0]
	var b: Champion = blues[1]
	a.heal_shield_power = 0.0
	_check(is_equal_approx(AbilityRunner.ally_amount(a, b, 100.0), 120.0), "an ally heal of 100 gives 120 (%.1f)" % AbilityRunner.ally_amount(a, b, 100.0))
	_check(is_equal_approx(AbilityRunner.ally_amount(a, a, 100.0), 100.0), "a heal on yourself stays 100")
	a.heal_shield_power = 0.1
	_check(is_equal_approx(AbilityRunner.ally_amount(a, b, 100.0), 132.0), "heal and shield power stacks with it: 100 -> 132 (%.1f)" % AbilityRunner.ally_amount(a, b, 100.0))
	a.heal_shield_power = 0.0

	print("\n== A fallen core knocks its team out")
	var won := [-99]
	Game.match_ended.connect(func(t): won[0] = t)
	var out := [-99, -99]
	Game.team_eliminated.connect(func(t, by): out[0] = t; out[1] = by)
	var greens := _team_units(Game.TEAM_GREEN, func(u): return u.is_champion)
	var reds := _team_units(Game.TEAM_RED, func(u): return u.is_champion)
	var gold_before := {}
	for c in greens + blues:
		gold_before[c] = c.gold
	var red_core = _team_units(Game.TEAM_RED, func(u): return u is CoreStructure)[0]
	var summons := [TrussBuild.new(), Pet.new(), Decoy.new(), ShelterDome.new()]
	for summon in summons:
		summon.team = Game.TEAM_RED
		Game.register(summon)
	red_core.die(greens[0])
	for summon in summons:
		_check(not Game.units.has(summon) and summon.is_queued_for_deletion(), "Removed eliminated team's summon")
	await _frames(2)
	_check(not Game.game_over, "the match goes on")
	var original_player = Game.player
	Game.player = reds[0]
	_check(Game.viewer_team() == -1, "an eliminated player watches all remaining teams")
	Game.player = original_player
	_check(Game.is_eliminated(Game.TEAM_RED) and out == [Game.TEAM_RED, Game.TEAM_GREEN], "red is out, credited to green")
	_check(greens.all(func(c): return c.gold - gold_before[c] >= 250), "every green Voyager got 250 gold")
	_check(blues.all(func(c): return c.gold == gold_before[c]), "blue got nothing")
	_check(reds.all(func(c): return not c.alive), "red's Voyagers are down")
	_check(_team_units(Game.TEAM_RED, func(u): return u.alive and (u.is_structure or u is Minion)).is_empty(), "red's buildings and minions are off the map")
	_check(Game.enemy_teams(Game.TEAM_BLUE) == [Game.TEAM_GREEN] and Game.alive_teams() == [Game.TEAM_BLUE, Game.TEAM_GREEN], "blue's only enemy team is green")
	_check(Game.enemies_of(Game.TEAM_BLUE).all(func(u): return u.team != Game.TEAM_RED), "nothing red is left to target")
	# Minions of a wave queued before the knockout (SPAWN_STAGGER timers)
	# must not come out for red or toward red.
	var main := get_tree().current_scene
	var before := Game.units.filter(func(u): return is_instance_valid(u) and u is Minion).size()
	for li in Game.lanes.size():
		if Game.lanes[li].has_team(Game.TEAM_RED):
			main._spawn_minion("melee", Game.TEAM_RED, li)
			main._spawn_minion("melee", Game.lanes[li].enemy_of(Game.TEAM_RED), li)
	await _frames(1)
	var after := Game.units.filter(func(u): return is_instance_valid(u) and u is Minion).size()
	_check(after == before, "queued wave minions for or toward red don't spawn (%d new)" % (after - before))

	print("\n== Red stays out")
	Engine.time_scale = 8.0
	await get_tree().create_timer(80.0 / Engine.time_scale, true, false, true).timeout
	Engine.time_scale = 1.0
	_check(reds.all(func(c): return not c.alive), "red's Voyagers never respawn (80 s later)")
	_check(_team_units(Game.TEAM_RED, func(u): return u is Minion).is_empty(), "red sends no more waves")
	var toward_red := Game.units.filter(func(u): return is_instance_valid(u) and u is Minion and u.lane != null and u.lane.has_team(Game.TEAM_RED))
	_check(toward_red.is_empty(), "no waves go down the lanes toward red (%d minions)" % toward_red.size())
	var blue_minions := Game.units.filter(func(u): return is_instance_valid(u) and u is Minion and u.team == Game.TEAM_BLUE)
	_check(not blue_minions.is_empty(), "blue and green still send waves at each other")
	_check(blue_minions.any(func(m): return m.is_super), "final duel: new waves come out as super minions")

	var gt = Game.lanes.filter(func(l): return l.has_team(Game.TEAM_GREEN) and l.has_team(Game.TEAM_BLUE))[0].structures[Game.TEAM_GREEN][0]
	Game.tower_early_seconds = 0.0
	var hp0: float = gt.hp
	gt.take_damage(100.0, null, Unit.DMG_TRUE)
	_check(is_equal_approx(hp0 - gt.hp, 150.0), "final duel: structures take 1.5x damage (%.0f from 100)" % (hp0 - gt.hp))

	var gcore = Game.map_info[Game.TEAM_GREEN]["core"]
	_check(not gcore.prerequisite_any and gcore.prerequisite is Array and gcore.prerequisite.size() == 2, "final duel: green's core still needs both core towers down")

	print("\n== The last team left wins")
	var blue_core = _team_units(Game.TEAM_BLUE, func(u): return u is CoreStructure)[0]
	blue_core.die(greens[0])
	await _frames(2)
	_check(Game.game_over and won[0] == Game.TEAM_GREEN, "green wins once blue's core falls too (winner %d)" % won[0])
