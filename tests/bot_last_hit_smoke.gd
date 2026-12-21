extends Node
## godot --headless --path . res://tests/bot_last_hit_smoke.tscn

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
	Game.picked_team_size = 1
	Game.picked_champion = load("res://data/glass.tres")
	get_tree().change_scene_to_file("res://main.tscn")
	for frame in 5:
		await get_tree().process_frame
	for brain in get_tree().root.find_children("*", "BotAI", true, false):
		brain.set_physics_process(false)
	var c: Champion = Game.player
	c.stop()
	c.global_position = Vector3.ZERO
	var foe: Champion
	for unit in Game.units:
		if unit.is_champion and unit.team != c.team:
			foe = unit
	var bot: BotAI = Game.world._new_bot(c, 0)
	bot.tune = bot.tune.duplicate()
	bot.tune.ability_last_hits = false
	bot.tune.fall_back_range = 0.0
	bot.tune.trade_odds = 0.0
	bot.miss_last_hit_chance = 0.0
	bot.set_physics_process(false)
	Game.world.add_child(bot)
	var m := _minion("caster", Game.TEAM_RED, 1.0)
	var other := _minion("melee", Game.TEAM_RED, -1.0)
	var ally := _minion("melee", c.team, 1.5)
	for frame in 4:
		await get_tree().process_frame
	c.stop()
	c.attack_damage = 60.0
	c.attack_speed = 1.0
	c.windup_fraction = 0.2
	c.projectile_speed = 0.0
	bot._ability_delay = 10.0
	bot.enemy = null
	ally.attack_target = m
	# A target order can be a chase. Only a swing in reach can beat our hit.
	m.hp = 1.0
	c._attack_cooldown = 0.2
	ally._attack_cooldown = 0.0
	ally.global_position = m.global_position + Vector3.RIGHT * 4.0
	check(not ally.in_attack_range(m) and bot._last_hit_target() == m, "secure the caster before the allied melee minion walks up")
	ally.global_position = Vector3.RIGHT * 1.5
	check(ally.in_attack_range(m) and bot._hp_after_allied_hits(m, bot._attack_lands_in(m)) <= 0.0, "count the same ally once in reach")
	ally._windup_left = 0.5
	m.hp = bot._own_hit_damage(m) + 5.0
	c._attack_cooldown = 1.0
	bot._think_lane(1.0)
	check(c.attack_target == null and bot.note == "last_hit_wait", "wait on cooldown instead of issuing an early attack or push")
	c._attack_cooldown = 0.2
	m.hp = 30.0
	bot._think_lane(1.0)
	check(c.attack_target == m and bot.note == "last_hit", "commit when cooldown enters the window")
	m.hp = 1.0
	other.hp = 1.0
	ally._windup_left = 0.01
	c._windup_left = 0.1
	check(bot._last_hit_target() == m, "preserve a wind-up on a doomed minion")
	c._windup_left = -1.0
	var shot := Projectile.new()
	shot.setup(c, m, c.attack_damage, 10.0, Color.WHITE)
	Game.world.add_child(shot)
	check(bot._last_hit_target() == m, "keep the target of an attack already in flight")
	shot.free()
	bot._think_lane(1.0)
	check(c.attack_target == other, "switch off the doomed target before winding up")
	c.stop()
	ally.attack_target = null
	check(bot._last_hit_target() == other, "prefer melee over caster")
	other.kind = "caster"
	ally.attack_target = m
	ally._windup_left = 0.65
	check(bot._last_hit_target() == m, "prefer the earlier allied kill at equal gold")
	other.kind = "cannon"
	check(bot._last_hit_target() == other, "prefer cannon over caster")
	other.kind = "melee"
	other.hp = other.max_hp
	c._attack_cooldown = 0.0
	m.hp = bot._own_hit_damage(m) + 5.0
	c.order_attack(other)
	foe.global_position = Vector3.FORWARD
	foe.hp = foe.max_hp
	bot.enemy = foe
	bot._think_lane(1.0)
	check(not bot._can_finish() and bot.note == "last_hit_wait" and c.attack_target == null, "cancel a different minion auto and hold a routine trade")
	c.order_attack(m)
	bot._think_lane(1.0)
	c._tick_combat(0.01)
	check(bot.note == "last_hit_wait" and c.attack_target == null and not c.is_winding_up(), "stop a shove on the pending minion before the next auto starts")
	c.stop()
	c._attack_cooldown = 0.0
	var stale := Minion.new()
	c.attack_target = stale
	stale.free()
	bot._think_lane(1.0)
	check(bot.note == "last_hit_wait", "a freed previous target cannot break the wait")
	c.stop()
	bot.tune.last_hit_hold_trades = false
	bot._think_lane(1.0)
	check(c.attack_target == foe and bot.note == "trade", "trade switch allows the same trade")
	bot.tune.last_hit_hold_trades = true
	c.stop()
	foe.hp = 1.0
	bot._think_lane(1.0)
	check(c.attack_target == foe and bot.note in ["all_in", "trade"], "a finishable enemy still takes priority over waiting")
	c.stop()
	bot.enemy = null
	foe.global_position = Vector3.FORWARD * 40.0
	ally.attack_target = null
	m.hp = 1.0
	m.global_position = Vector3.RIGHT * (c.attack_range + c.radius + m.radius + 2.0)
	bot._think_lane(1.0)
	check(bot.note == "last_hit_wait" and c.attack_target == null and c.move_target != null, "walk up without an early attack order")
	m.global_position = Vector3.RIGHT
	c.stop()
	var tower := Tower.new()
	tower.configure(c.team)
	Game.world.add_child(tower)
	tower.process_mode = Node.PROCESS_MODE_DISABLED
	tower.global_position = Vector3(2, 0, 0)
	tower.attack_target = m
	tower._windup_left = 0.6
	m.hp = m.max_hp
	check(is_equal_approx(bot._hp_after_allied_hits(m, 0.9), m.max_hp * 0.3), "tower takes 70 percent of caster health")
	check(bot._last_hit_target() == m, "prep a full-health caster before the tower shot")
	bot.tune.last_hit_tower_prep = false
	check(bot._last_hit_target() == null, "tower prep can be disabled")
	bot.tune.last_hit_tower_prep = true
	foe.team = c.team
	foe.attack_target = m
	check(bot._last_hit_target() == null, "do not prep over an allied Voyager")
	foe.attack_target = null
	foe.team = Game.TEAM_RED
	c.order_attack(m)
	m.hp -= bot._own_hit_damage(m)
	tower._windup_left = 0.6
	bot._think_lane(1.0)
	c._tick_combat(0.01)
	check(bot.note == "last_hit_wait" and c.attack_target == null and not c.is_winding_up(), "do not repeat a prep hit before the tower fires")
	c.stop()
	c._attack_cooldown = 0.0
	tower._windup_left = 0.02
	check(bot._last_hit_target() == m, "finish after the prep hit and imminent tower shot")
	var team_plan := BotTeamPlan.for_team(c.team)
	team_plan._next_update = INF
	team_plan.split_structure = tower
	team_plan.split_answerers = [c]
	team_plan.minion_siege = true
	bot.tune.split_answer = true
	m.hp = m.max_hp
	tower._windup_left = 0.6
	check(bot._try_answer_split(1.0) and bot.note == "answer_siege_last_hit" and c.attack_target == m, "siege answer preps the tower caster")
	m.hp -= bot._own_hit_damage(m)
	check(bot._try_answer_split(1.0) and bot.note == "answer_siege_last_hit_wait" and c.attack_target == null, "siege waits after prep")
	tower._windup_left = 0.02
	check(bot._try_answer_split(1.0) and bot.note == "answer_siege_last_hit" and c.attack_target == m, "siege finishes the prepped caster")
	c.stop()
	m.hp = 1.0
	check(bot._try_answer_split(1.0) and c.attack_target == other, "siege skips the caster the tower will kill")
	c.stop()
	tower.attack_target = null
	m.hp = m.max_hp
	check(bot._try_answer_split(1.0) and bot.note == "answer_siege_minions" and c.attack_target == other, "under tower prefer the healthiest minion in reach")
	c.stop()
	check(bot._shove_target() == other and bot._push_target() == other, "shove and push prefer the healthier minion")
	check(bot._shove_target({other: true}) == m and bot._push_target({other: true}) == m, "shove and push honor skips")
	m.hp = bot._own_hit_damage(m) + 5.0
	bot.tune.last_hit_window = 0.1
	ally.attack_target = m
	ally._windup_left = 0.9
	bot.tune.shove_when_free = true
	c.order_attack(other)
	check(bot._pending_last_hit() == null and bot._pushing(1.0), "outside normal wait but free to shove")
	bot._think_lane(1.0)
	check(bot.note == "last_hit_wait" and c.attack_target == null, "reserve the attack for a last hit inside one period")
	ally.attack_target = null
	bot.tune.last_hit_window = 1.6
	m.hp = bot._own_hit_damage(m) + 5.0
	c.bonus_next_attack = 10.0
	check(bot._attack_can_secure(m) and bot._last_hit_target() == m, "an empowered basic attack counts for both checks")
	c.bonus_next_attack = 0.0
	m.hp = 1.0
	bot.miss_last_hit_chance = 1.0
	var plan := BotAI.LastHitPlan.new()
	check(bot._last_hit_target(plan) == null and plan.skip.is_empty(), "a miss only costs this decision")
	var state := bot._rng.state
	bot.miss_last_hit_chance = 0.0
	check(bot._last_hit_target() == m and bot._rng.state != state, "roll again on the next decision")
	c.order_attack(m)
	state = bot._rng.state
	bot.miss_last_hit_chance = 1.0
	check(bot._last_hit_target() == m and bot._rng.state == state, "do not roll again for the current order")
	print("Bot last hits: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)
