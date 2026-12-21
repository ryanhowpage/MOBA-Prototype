extends Node
## godot --headless --path . res://tests/bot_delta_fights_smoke.tscn
## Bots on The Delta: enemy teams are counted apart, hurt enemy Voyagers come
## before minions, towers are respected, pushes go at a team that is down a
## Voyager, and none of it (nor the three-team tuning) reaches two-team maps.

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _run() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = load("res://data/glass.tres")
	get_tree().change_scene_to_file("res://main.tscn")
	for frame in 6:
		await get_tree().process_frame
	Game.vision = null
	var c: Champion = Game.player
	var bot := BotAI.new()
	bot.champ = c
	bot.lane = Game.lanes[Game.map_info[c.team]["lanes"][0]]
	Game.world.add_child(bot)
	var teams := [[], [], []]
	for u in Game.units:
		if u.is_champion:
			teams[u.team].append(u)
	for n in Game.world.get_children():
		if n is BotAI:
			n.set_physics_process(false)
	for row in teams:
		for u in row:
			u.process_mode = Node.PROCESS_MODE_DISABLED
			u.global_position = u.spawn_point
	check(Game.team_count == 3 and teams.all(func(row): return row.size() == 3), "The Delta runs 3v3v3")

	# Tuning.
	var base: BotTuning = load(BotTuning.PATH)
	for key in base.three_team_overrides:
		check(key in base and BotTuning.get_rules().get(key) == base.three_team_overrides[key], "override %s is on" % key)
	check(bot.tune == BotTuning.get_rules() and BotTuning.get_rules() == BotTuning.get_rules(), "the merged tuning is built once")
	check(BotTuning.get_rules().hunt_reach == base.hunt_reach, "unlisted values are inherited")

	# Counting: all nine at one spot, then one against two of a team.
	var spot := Vector3.ZERO
	for row in teams:
		for u in row:
			u.global_position = spot
	bot.enemy = teams[1][0]
	check(bot._numbers_advantage_at(spot) == 0, "3v3v3 at one spot is not outnumbered")
	check(not bot._needs_retreat(1.0), "a healthy bot stays in a three-way fight")
	check(bot._numbers_advantage() == 0, "the larger enemy team is what counts next to the target")
	for row in teams:
		for u in row:
			u.global_position = u.spawn_point
	c.global_position = spot
	teams[1][0].global_position = spot + Vector3(3, 0, 0)
	teams[1][1].global_position = spot + Vector3(3, 0, 1)
	check(bot._numbers_advantage_at(spot) == -1, "one against two of a team is outnumbered")
	bot._outnumbered_until = -INF

	# Hunting in the open.
	var foe: Champion = teams[1][0]
	teams[1][1].global_position = teams[1][1].spawn_point
	bot.temperament = 1.0
	bot._ability_delay = 100.0
	c.attack_damage = 120.0
	c.hp = c.max_hp
	foe.hp = foe.max_hp
	check(not bot._try_hunt(1.0), "a full-health enemy is no hunt")
	foe.hp = foe.max_hp * 0.3
	var m := Minion.new()
	m.configure("melee", 1)
	Game.world.add_child(m)
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.global_position = spot + Vector3(-1.5, 0, 0)
	m.hp = 1.0
	c.stop()
	check(bot._think_common() and bot.note == "hunt" and c.attack_target == foe, "a hurt enemy comes before a last hit (%s)" % bot.note)
	bot._careful_until = INF
	check(not bot._try_hunt(1.0), "no hunt while playing safe")
	bot._careful_until = -1.0
	bot._hunt_until = Game.match_time - 1.0
	check(not bot._try_hunt(1.0) and bot._hunt == null, "a hunt that takes too long ends, with a pause")
	bot._hunt_again.clear()

	# Ganks: alone and close, a healthy enemy is no gank, a hurt one is.
	m.alive = false
	var jungler := JungleAI.new()
	jungler.champ = c
	Game.world.add_child(jungler)
	jungler.set_physics_process(false)
	jungler.temperament = 1.0
	jungler._ability_delay = 100.0
	c.level = 6
	foe.hp = foe.max_hp
	c.hp = c.max_hp
	check(not jungler._try_gank(1.0), "a jungler up close doesn't count itself as its own helper")
	foe.hp = foe.max_hp * 0.3
	check(jungler._try_gank(1.0) and jungler.gank_target == foe, "a jungler ganks a hurt enemy alone")
	c.alive = false
	jungler._physics_process(0.01)
	check(jungler.gank_target == null, "dying ends a gank")
	c.alive = true

	# Under their tower.
	var tower: Tower
	for u in Game.units:
		if u is Tower and u.team == 1 and u.targetable:
			tower = u
			break
	foe.global_position = tower.global_position + Vector3(1.5, 0, 0)
	c.global_position = foe.global_position + Vector3(1.5, 0, 0)
	foe.hp = 1.0
	c.hp = c.max_hp
	c.max_hp = 5000.0
	c.hp = 5000.0
	check(bot._hunt_ok(foe, 1.0), "a sure kill under a tower it can take is fine")
	c.hp = 1900.0
	tower.attack_damage = 900.0
	check(not bot._hunt_ok(foe, 0.38), "not when the tower would nearly kill it")

	# Same spot by a tower that can't be attacked yet: it still shoots.
	var behind: Tower
	for u in Game.units:
		if u is Tower and u.team == 1 and not u.targetable:
			behind = u
			break
	foe.global_position = behind.global_position + Vector3(1.5, 0, 0)
	c.global_position = foe.global_position + Vector3(1.5, 0, 0)
	behind.attack_damage = 900.0
	check(not bot._hunt_ok(foe, 0.38), "a protected tower's shots count too")

	# At their fountain.
	var turret: FountainTurret
	for u in Game.units:
		if u is FountainTurret and u.team == 1:
			turret = u
	foe.global_position = turret.global_position + Vector3(2.0, 0, 0)
	c.global_position = foe.global_position + Vector3(1.5, 0, 0)
	c.hp = c.max_hp
	check(not bot._hunt_ok(foe, 1.0), "never into the enemy fountain turret")

	# Pushing.
	var plan := BotTeamPlan.for_team(c.team)
	for row in teams:
		for u in row:
			u.global_position = u.spawn_point
	var reactor := Game.reactor()
	check(not plan._pick_push(bot.tune), "even numbers and no Reactor waves: no push")
	var down: Champion = teams[2][0]
	down.alive = false
	down.respawn_left = 60.0
	check(plan._pick_push(bot.tune) and plan.push_lane.enemy_of(c.team) == 2 and plan.target_structure.team == 2, "pushes the team that is down a Voyager")
	down.alive = true
	plan.push_lane = null
	reactor.waves_left[c.team] = 2
	check(plan._pick_push(bot.tune), "pushes with its Reactor waves on even numbers")
	reactor.waves_left[c.team] = 0
	var green := BotTeamPlan.for_team(2)
	for li in Game.map_info[2]["lanes"]:
		var s = green._front_structure(Game.lanes[li])
		check(s != null and s.team == Game.lanes[li].enemy_of(2), "green's front target on %s is the enemy's" % Game.lanes[li].name)

	# Back to two teams.
	foe.global_position = spot + Vector3(3, 0, 0)
	c.global_position = spot
	Game.team_count = 2
	check(BotTuning.get_rules() == base and BotTuning.for_team(0) == base, "two teams use the plain tuning")
	bot._hunt_again.clear()
	check(not bot._try_hunt(1.0), "no hunts with two teams")
	Game.team_count = 3
	check(BotTuning.override("aggression", "0.7") and is_equal_approx(BotTuning.get_rules().aggression, 0.7), "--tune wins over the three-team value")
	check(BotTuning.override_team(1, "retreat_hp", "0.4") and is_equal_approx(BotTuning.for_team(1).retreat_hp, 0.4) \
			and is_equal_approx(BotTuning.for_team(0).retreat_hp, base.three_team_overrides["retreat_hp"]) \
			and is_equal_approx(BotTuning.for_team(1).aggression, 0.7), "--tune-team wins for its team only")
	check(not BotTuning.override("three_team_overrides", "1.0"), "--tune refuses the override list itself")
	setup.mode = MatchSetup.Mode.CLASSIC
	print("\n%s: %d failure(s)" % ["FAILED" if failures > 0 else "ALL PASSED", failures])
	get_tree().quit(1 if failures > 0 else 0)
