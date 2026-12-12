extends Node
## Offline regression for structure defense against escorted and unescorted waves.

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func place(unit, point: Vector3) -> void:
	unit.stop()
	unit.global_position = point
	unit._last_pos = point
	unit.set_physics_process(false)


func _run() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var blue := setup.blue_team.duplicate()
	var red := setup.red_team.duplicate()
	setup.blue_team = [load("res://data/glass.tres"), load("res://data/rime.tres")]
	setup.red_team = [load("res://data/roche.tres"), load("res://data/coil.tres")]
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	setup.blue_team = blue
	setup.red_team = red
	var bot: BotAI
	var escort: Champion
	var tower: Tower
	for brain in get_tree().root.find_children("*", "BotAI", true, false):
		brain.set_physics_process(false)
		if brain.champ.team == Game.player.team and brain.champ.data.resource_path == "res://data/rime.tres":
			bot = brain
	for unit in Game.units:
		if unit is Tower and unit.team == Game.player.team and unit.tier == TowerRules.OUTER:
			tower = unit
		if unit is Champion and unit.team != Game.player.team and unit.data.resource_path == "res://data/roche.tres":
			escort = unit
	check(bot != null and escort != null and tower != null, "mage, escort and outer tower are present")
	if failures == 0:
		await exercise(bot, escort, tower)
		exercise_fight_wave(bot, escort)
	print("Siege answer: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)


func exercise(bot: BotAI, escort: Champion, tower: Tower) -> void:
	var me: Champion = bot.champ
	var center := tower.global_position
	var forward := center.direction_to(Game.map_info[escort.team]["fountain"])
	for unit in Game.units:
		if unit is Champion:
			place(unit, center + forward * 70.0)
		elif unit is Minion:
			unit.process_mode = Node.PROCESS_MODE_DISABLED
			unit.global_position = center + forward * 70.0
	place(me, center + forward * 40.0)
	me.hp = me.max_hp
	me.gold = 0
	for i in 5:
		var m := Minion.new()
		m.configure("melee", escort.team)
		Game.world.add_child(m)
		m.global_position = center + forward * 3.0 + Vector3(0, 0, (i - 2) * 0.2)
		m.process_mode = Node.PROCESS_MODE_DISABLED
		# A dangerous wave makes including its damage in the escort odds observable.
		m.attack_damage = 2000.0
	for i in 3:
		await get_tree().process_frame
	var plan := BotTeamPlan.for_team(me.team)
	plan._next_update = -INF
	plan.update(bot._team_bots())
	check(plan.split_structure == tower and plan.split_answerers == [me], "one bot answers the unescorted wave")
	bot._think()
	check(bot.note.begins_with("answer_siege"), "the defender heads to the siege: " + bot.note)
	var threshold := bot.tune.siege_answer_minions
	bot.tune.siege_answer_minions = 0
	plan._next_update = -INF
	plan.update(bot._team_bots())
	check(plan.split_answerers.is_empty(), "zero disables the minion-only call")
	bot.tune.siege_answer_minions = threshold
	# Reassign before the defender arrives so its presence counts as coverage from the answerer.
	plan._next_update = -INF
	plan.update(bot._team_bots())
	place(me, center - forward * 4.0)
	place(escort, center + forward * 4.0)
	for i in 3:
		await get_tree().process_frame
	me.ranks.Q = 1
	me.cooldowns.Q = 0.0
	me.mana = me.max_mana
	bot._ability_delay = 0.0
	var odds := bot.tune.wave_clear_escort_odds
	bot.tune.wave_clear_escort_odds = 0.0
	check(not bot._try_wave_clear(), "disabled escort odds preserve mana")
	bot.tune.wave_clear_escort_odds = odds
	check(bot._try_wave_clear() and me.mana < me.max_mana, "the mage casts on the wave past a weak escort")
	plan._next_update = -INF
	plan.update(bot._team_bots())
	bot._ability_delay = 10.0
	check(bot._try_answer_split(1.0) and bot.note == "answer_split_duel" and bot.enemy == escort, "the defender targets the lone weak escort")


func exercise_fight_wave(bot: BotAI, foe: Champion) -> void:
	var plan := BotTeamPlan.for_team(bot.champ.team)
	var lane = Game.lanes[0]
	var target = plan._front_structure(lane)
	var wave := Minion.new()
	wave.configure("melee", plan.team)
	wave.lane = lane
	Game.world.add_child(wave)
	wave.process_mode = Node.PROCESS_MODE_DISABLED
	var point: Vector3 = lane.team_point(plan.team, lane.team_progress(plan.team, target.global_position) - 5.0)
	wave.global_position = point
	var opponents: Array = []
	for u in Game.units:
		if u is Champion:
			u.assist_marks.clear()
			if u.team == plan.team:
				place(u, point)
				u.hp = u.max_hp
			else:
				place(u, u.spawn_point)
				opponents.append(u)
		elif u is Minion and u != wave:
			u.global_position = Game.map_info[u.team]["fountain"]
	check(not plan._pick_fight_wave(bot.tune), "a wave alone does not signal a won fight")
	bot.champ.assist_marks[foe] = Game.match_time
	check(plan._pick_fight_wave(bot.tune) and plan.push_lane == lane and plan.target_structure == target,
			"allies push the structure in the wave's lane after defenders flee")
	# This 2v2 match runs on The Spire, which has no team systems (no drones),
	# so the drone priority check only applies on Relay Prime and The Delta.
	if Game.team_systems != null:
		Game.team_systems.drone_timer = 1.0
		plan._pick_objective(bot.tune)
		check(plan.objective == "push", "the opening takes priority over gathering for drones")
	wave.alive = false
	check(not plan._pick_fight_wave(bot.tune), "losing the wave closes the opening")
	wave.alive = true
	bot.champ.assist_marks.clear()
	foe.alive = false
	foe.respawn_left = bot.tune.push_min_respawn + 1.0
	check(plan._pick_fight_wave(bot.tune), "a defeated enemy also opens a wave-backed push")
	foe.alive = true
	bot.champ.assist_marks[foe] = Game.match_time
	for defender in opponents:
		place(defender, point)
	# Both opponents are in allied sight at the wave. Rebuild visibility.
	Game.vision.rebuild()
	check(not plan._pick_fight_wave(bot.tune), "equal defenders close the opening")
