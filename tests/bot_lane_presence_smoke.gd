extends Node
## godot --headless --path . res://tests/bot_lane_presence_smoke.tscn

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _minion(kind: String, team: int, x: float) -> Minion:
	var m := Minion.new()
	m.configure(kind, team)
	Game.world.add_child(m)
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.global_position = Vector3.RIGHT * x
	return m


func _run() -> void:
	reparent(get_tree().root)
	Game.picked_team_size = 5
	Game.picked_champion = load("res://data/glass.tres")
	get_tree().change_scene_to_file("res://main.tscn")
	for frame in 6:
		await get_tree().process_frame
	Game.vision = null
	var c: Champion = Game.player
	var bot := BotAI.new()
	bot.champ = c
	bot.lane = Game.lanes[1]
	Game.world.add_child(bot)
	var bots := bot._team_bots()
	var foe: Champion
	for u in Game.units:
		if u.is_champion and u.team != c.team:
			foe = u
			u.global_position = u.spawn_point
	for b in bots:
		b.set_physics_process(false)
		b.champ.global_position = Vector3.LEFT * 30.0
		b.champ.hp = b.champ.max_hp
	c.stop()
	c.global_position = Vector3.ZERO
	c.hp = 0.8 * c.max_hp
	c.attack_damage = 80.0
	bot.tune = bot.tune.duplicate()
	bot.tune.ability_last_hits = false
	bot.miss_last_hit_chance = 0.0
	bot._ability_delay = 10.0
	var plan := BotTeamPlan.for_team(c.team)
	plan._next_update = INF
	plan.objective = "drones"
	plan.squad = [c]
	plan.pos = Vector3.RIGHT * c.current_move_speed() * 20.0
	Game.team_systems.drone_timer = 60.0
	check(not bot._try_objective(0.8), "Stay on lane with 60 seconds before a 20-second walk")
	Game.team_systems.drone_timer = 10.0
	check(bot._try_objective(0.8), "Leave when drones spawn in ten seconds")
	plan.objective = "gate"
	Game.match_time = TeamSystems.GATE_FIRST_SPAWN - 60.0
	check(not bot._try_objective(0.8), "Wait for the gate")
	plan.enemies_there = 1
	check(bot._try_objective(0.8), "Contested gate needs help immediately")
	plan.enemies_there = 0
	plan.objective = "reactor"
	var reactor := CaptureReactor.new()
	Game.team_systems.reactor = reactor
	reactor.opens_at = Game.match_time + 60.0
	check(not bot._try_objective(0.8), "Wait for the reactor")
	reactor.state = "ready"
	check(bot._try_objective(0.8), "Go to the open reactor")
	Game.team_systems.reactor = null
	reactor.free()
	plan.objective = "drones"
	c.stop()
	var wave := []
	for i in 4:
		var m := _minion("melee", Game.TEAM_RED, 1.0 + 0.4 * i)
		m.set_lane(bot.lane)
		wave.append(m)
	wave[0].hp = 1.0
	bot._try_objective(0.8)
	check(c.attack_target == wave[0] and bot.note == "last_hit", "Finish the nearby wave with a last hit")
	Game.match_time += 9.9
	check(bot._try_objective(0.8) and bot._playing_wave, "Wave budget lasts nearly ten seconds")
	Game.match_time += 0.2
	check(bot._try_objective(0.8) and not bot._playing_wave, "Leave when wave budget expires")
	var free_bot: BotAI = bots[0] if bots[0] != bot else bots[1]
	free_bot.champ.global_position = Vector3.LEFT * 16.0
	plan.pos = Vector3.ZERO
	plan.squad.clear()
	bot.tune.squad_late = 1
	plan._select_squad([bot, free_bot], bot.tune)
	check(plan.squad == [free_bot.champ], "Free bot beats the nearer farmer")
	plan.squad.append(c)
	Game.team_systems.drone_timer = 0.0
	plan.pos = free_bot.champ.global_position
	check(not bot._finish_wave(plan, 0.8, 16.0, 0.0), "Join the one waiting teammate when drones are up")

	c.gold = 10000
	c.stop()
	check(bot._try_shop_recall(0.8) and c.attack_target == wave[0], "Last-hit before shopping")
	Game.match_time += 14.9
	check(bot._try_shop_recall(0.8) and bot.note == "last_hit", "Shop waits up to fifteen seconds")
	Game.match_time += 0.2
	check(bot._try_shop_recall(0.8) and bot.note == "recall_shop" and c.move_target != null, "Back off when the shop wait ends")

	bot._shop_since = INF
	check(bot._try_shop_recall(0.49) and bot.note == "recall_shop", "Low health skips the shop delay")

	var sim := preload("res://tests/bot_sim.gd").new()
	Game.match_time = 299.0
	sim._on_unit_died(wave[0], null)
	Game.match_time = 300.0
	wave[0].global_position = Vector3.RIGHT * 50.0
	sim._on_unit_died(wave[0], null)
	check(sim._lane_minions_died[0] == [1, 1] and sim._lane_minions_unattended[0] == [0, 1], "Five-minute buckets count nearby and unattended deaths")
	check(sim._lane_minions_died[1] == [0, 0], "Friendly deaths do not count as farm")
	sim.free()

	Game.match_time = 1500.0
	bot.tune.squad_late = 5
	plan.squad.clear()
	plan.push_lane = Game.lanes[1]
	plan.target_structure = plan._front_structure(plan.push_lane)
	plan._push_since = Game.match_time
	check(plan._pick_push(bot.tune), "Late regular push available")
	plan.objective = "push"
	var side: Lane = Game.lanes[0]
	var p: Vector3 = side.team_point(c.team, side.length() * 0.32)
	wave.append(_minion("caster", Game.TEAM_RED, 0.0))
	for m in wave:
		m.set_lane(side)
		m.global_position = p
	for b in bots:
		b.champ.global_position = p + Vector3.RIGHT * 65.0
	c.global_position = p + Vector3.RIGHT * 30.0
	c.stop()
	foe.global_position = plan.pos + Vector3.LEFT * 19.0
	plan._select_squad(bots, bot.tune)
	check(plan.squad.size() == 5 and plan.wave_covers.is_empty(), "Visible defender keeps the five together")
	foe.global_position = foe.spawn_point
	for i in 2:
		wave[i].global_position = side.team_point(c.team, side.length() * 0.1)
	plan._select_squad(bots, bot.tune)
	check(plan.wave_covers.is_empty(), "Scattered groups of two and three are not a wave")
	for i in 2:
		wave[i].global_position = p
	plan._select_squad(bots, bot.tune)
	check(plan.squad.size() == 4 and plan.wave_covers.has(c), "Nearest bot covers the five-minion side wave")
	c.global_position = p + Vector3.RIGHT
	check(bot._try_objective(0.8) and c.attack_target == wave[0] and bot.lane == Game.lanes[1], "Farm the other lane without losing the home lane")
	Game.team_systems.gate_state = "off"
	for i in range(1, wave.size()):
		wave[i].alive = false
	plan._next_update = 0.0
	plan._next_select = 0.0
	plan.update(bots)
	check(plan.wave_covers.has(c) and not plan.has(c), "Keep farming the last minion across squad reselection")
	Game.match_time += 1.0
	foe.global_position = plan.pos
	plan.update(bots)
	check(plan.enemies_there > 0 and plan.wave_covers.is_empty() and plan.has(c), "Push fight brings the farmer back")
	print("\n%s: %d failure(s)" % ["FAILED" if failures else "ALL PASSED", failures])
	get_tree().quit(1 if failures else 0)
