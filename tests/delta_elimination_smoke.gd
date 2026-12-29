extends Node
## Headless test for last team standing and The Delta's mode rules. Run from
## the project folder:
##   godot --headless --path . res://tests/delta_elimination_smoke.tscn
## Starts a 3v3v3 match (no bots) and checks: ally heals and shields get
## The Delta's 1.2x (data/modes/delta.tres) and self ones don't; 5v5 keeps
## 1.0x; a fallen core knocks its team out without ending the match; the
## destroyers get the elimination gold; the knocked-out team's champions stay
## dead and its buildings and minions leave the map; nobody counts it as an
## enemy; the two lanes toward it join into one side lane through its base, where
## the other two teams' waves meet; and the last team left wins.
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


func _minions() -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.alive and u is Minion)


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
	var red_spot: Vector3 = red_core.global_position
	var red_lane: int = Game.map_info[Game.TEAM_BLUE]["lanes"].filter(func(li): return Game.lanes[li].has_team(Game.TEAM_RED))[0]
	var old_lane: Lane = Game.lanes[red_lane]
	get_tree().current_scene._spawn_minion("melee", Game.TEAM_BLUE, red_lane)
	var walker: Minion = _minions().back()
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
	reds[0].spells = [load("res://data/spells/revive.tres")]
	reds[0].spell_cooldowns[0] = 0.0
	_check(not reds[0].can_use_spell(0), "eliminated players and bots cannot cast Revive")
	reds[0].revive_now()
	_check(not reds[0].alive, "direct Revive cannot bypass elimination")
	_check(_team_units(Game.TEAM_RED, func(u): return u.alive and (u.is_structure or u is Minion)).is_empty(), "red's buildings and minions are off the map")
	_check(Game.enemy_teams(Game.TEAM_BLUE) == [Game.TEAM_GREEN] and Game.alive_teams() == [Game.TEAM_BLUE, Game.TEAM_GREEN], "blue's only enemy team is green")
	_check(Game.enemies_of(Game.TEAM_BLUE).all(func(u): return u.team != Game.TEAM_RED), "nothing red is left to target")

	print("\n== The two lanes toward red become one side lane")
	var side := Game.side_lane()
	_check(side != null and Game.lanes.count(side) == 2 and Game.lanes.size() == 3, "the side lane takes both lanes' places")
	_check(side.has_team(Game.TEAM_BLUE) and side.has_team(Game.TEAM_GREEN) and not side.has_team(Game.TEAM_RED), "it joins blue and green")
	_check(side.distance_to(red_spot) < 6.0 and absf(side.progress(red_spot) - side.length() * 0.5) < 1.0, "it runs through red's base, halfway along")
	for t in [Game.TEAM_BLUE, Game.TEAM_GREEN]:
		var posts: Array = side.structures[t]
		_check(side.team_progress(t, Game.map_info[t]["fountain"]) < 0.1, "%s's end is at its own base" % Game.team_name(t))
		_check(posts.size() == 3 and posts.all(func(s): return is_instance_valid(s) and s.team == t), "%s keeps two towers and a gate on it" % Game.team_name(t))
		_check(posts[2].lane == side, "%s's gate opens the side lane" % Game.team_name(t))
	_check(is_instance_valid(walker) and walker.alive and walker.lane == side, "a blue minion on its way to red stays and walks the side lane")
	_check(Game.live_lane(old_lane) == side, "the old lane resolves to the side lane")
	var towers: Array = Game.team_systems.teleport_destinations(Game.TEAM_BLUE).map(func(d): return d.target)
	_check(towers.all(func(t): return towers.count(t) == 1), "no teleport destination is listed twice")
	# Minions of a wave queued before the knockout (SPAWN_STAGGER timers):
	# none come out for red, and each other team's come out once, at its own end.
	var main := get_tree().current_scene
	var before := _minions().size()
	for li in Game.lanes.size():
		main._spawn_minion("melee", Game.TEAM_RED, li)
	_check(_minions().size() == before, "red's queued minions don't spawn")
	for li in Game.lanes.size():
		if Game.lanes[li] == side:
			main._spawn_minion("melee", Game.TEAM_BLUE, li)
	_check(_minions().size() == before + 1, "blue spawns at its own end only")
	_check(not _minions().back().is_super, "side lane minions are normal ones")
	side.gate_down[Game.TEAM_GREEN] = true
	main._spawn_minion("melee", Game.TEAM_BLUE, red_lane)
	_check(_minions().back().is_super, "super minions once the gate at the far end is down")
	side.gate_down[Game.TEAM_GREEN] = false

	print("\n== Who plays the side lane")
	var bots: Array = blues.slice(1).map(func(c): var ai := BotAI.new(); ai.champ = c; ai.lane = Game.lanes[0]; return ai)
	var plan := BotTeamPlan.for_team(Game.TEAM_BLUE)
	plan._pick_side_laner(bots)
	_check(plan.side_laner != null and plan.side_laner != blues[0], "a blue bot takes the side lane")
	var home_spot: Vector3 = blues[0].global_position
	blues[0].global_position = side.team_point(Game.TEAM_BLUE, 60.0)
	plan._pick_side_laner(bots)
	_check(plan.side_laner == null, "it leaves the lane to a person who walks out there")
	blues[0].global_position = home_spot
	plan._pick_side_laner(bots)
	_check(plan.side_laner != null, "and takes it back once they leave")
	for ai in bots:
		ai.free()

	print("\n== Red stays out, and the waves meet in its base")
	for m in _minions():
		m.queue_free()
		Game.unregister(m)
	var met := {}
	var strays := 0
	Engine.time_scale = 8.0
	for i in 55:
		await get_tree().create_timer(2.0 / Engine.time_scale, true, false, true).timeout
		for m in _minions():
			if m.lane == side:
				if side.distance_to(m.global_position) > side.width:
					strays += 1
				if m.hp < m.max_hp:
					met[m.team] = maxf(met.get(m.team, 0.0), side.team_progress(m.team, m.global_position))
	Engine.time_scale = 1.0
	_check(reds.all(func(c): return not c.alive), "red's Voyagers never respawn (110 s later)")
	_check(_team_units(Game.TEAM_RED, func(u): return u is Minion).is_empty(), "red sends no more waves")
	for t in [Game.TEAM_BLUE, Game.TEAM_GREEN]:
		_check(met.get(t, 0.0) > side.length() * 0.4, "%s's side wave fights near the middle (%.0f of %.0f m)" % [Game.team_name(t), met.get(t, 0.0), side.length()])
	_check(strays == 0, "side lane minions stay on it (%d strays)" % strays)
	_check(_minions().any(func(m): return m.lane != side and m.is_super), "final duel: super minions on the lane blue and green share")
	_check(_minions().all(func(m): return m.lane != side or not m.is_super), "and normal ones on the side lane")

	var gt = Game.lanes.filter(func(l): return l.has_team(Game.TEAM_GREEN) and l.has_team(Game.TEAM_BLUE))[0].structures[Game.TEAM_GREEN][0]
	Game.tower_early_seconds = 0.0
	var hp0: float = gt.hp
	gt.take_damage(100.0, null, Unit.DMG_TRUE)
	_check(is_equal_approx(hp0 - gt.hp, 150.0), "final duel: structures take 1.5x damage (%.0f from 100)" % (hp0 - gt.hp))

	var gcore = Game.map_info[Game.TEAM_GREEN]["core"]
	_check(not gcore.prerequisite_any and gcore.prerequisite is Array and gcore.prerequisite.size() == 2, "final duel: green's core still needs both core towers down")

	print("\n== The last team left wins")
	var blue_core = _team_units(Game.TEAM_BLUE, func(u): return u is CoreStructure)[0]
	var feed: KillFeed = get_tree().root.find_children("*", "KillFeed", true, false)[0]
	var told := [0]
	feed.child_entered_tree.connect(func(n): told[0] += int(n is Label and n.text.begins_with("The Side Lane")))
	blue_core.die(greens[0])
	await _frames(2)
	_check(told[0] == 0, "the feed doesn't announce a side lane when the match ends")
	_check(Game.side_lane() == side, "the side lane stays as it is at the end")
	Game.eliminated = []
	Game.refresh_lanes()
	_check(Game.side_lane() == null and Game.lanes == Game.map_info["lanes"], "a replay that rewinds past the knockout gets the three lanes back")
	Game.set_eliminated_from_server([Game.TEAM_RED])
	_check(Game.side_lane() != null and Game.side_lane().has_team(Game.TEAM_BLUE) and not Game.side_lane().has_team(Game.TEAM_RED), "an online client joins the lanes from the server's list")
	_check(Game.game_over and won[0] == Game.TEAM_GREEN, "green wins once blue's core falls too (winner %d)" % won[0])
