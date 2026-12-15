extends Node
## godot --headless --path . res://tests/bot_ability_last_hit_smoke.tscn

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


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
	c.level = 6
	c.skill_points = 4
	for key in c.ability_order:
		if c.ranks[key] == 0:
			c.order_level_ability(key)
	c.mana = c.max_mana
	var bot: BotAI = Game.world._new_bot(c, 0)
	check(bot.tune.ability_last_hits and BotTuning.override_team(c.team, "ability_last_hits", "false") and not BotTuning.for_team(c.team).ability_last_hits, "paired sim can disable the feature for one team")
	bot.tune = bot.tune.duplicate()
	bot.set_physics_process(false)
	Game.world.add_child(bot)
	var m := Minion.new()
	m.configure("caster", Game.TEAM_RED)
	Game.world.add_child(m)
	m.process_mode = Node.PROCESS_MODE_DISABLED
	m.global_position = Vector3(5, 0, 0)
	m.hp = 1.0
	for frame in 4:
		await get_tree().process_frame
	check(not c.in_attack_range(m) and c.can_cast("Q") and c.can_cast("R") and Game.can_see(c.team, m), "visible caster outside attack range with Q and R ready")
	bot._ability_delay = 0.0
	var q: AbilityData = c.abilities.Q.duplicate()
	c.abilities.Q = q
	var cd := q.cooldown
	q.cooldown = bot.tune.ability_last_hit_max_cd + 1.0
	check(not bot._try_ability_last_hit(), "long cooldown excluded")
	q.cooldown = cd
	q.charges = 2
	check(not bot._farm_damage_spell(q), "multi-charge spells excluded")
	q.charges = 1
	q.stun_duration = 1.0
	check(not bot._try_ability_last_hit(), "control spell excluded")
	q.stun_duration = 0.0
	bot.tune.ability_last_hits = false
	check(not bot._try_ability_last_hit(), "sim switch disables ability last hits")
	bot.tune.ability_last_hits = true
	c.mana = c.max_mana * bot.tune.ability_last_hit_mana - 1.0
	check(not bot._try_ability_last_hit(), "mana floor respected")
	c.mana = c.max_mana
	var mana_cost := q.mana_cost
	q.mana_cost = c.mana
	check(not bot._try_ability_last_hit(), "enough mana to cast but insufficient reserve for a trade")
	q.mana_cost = mana_cost
	bot._ability_delay = 1.0
	check(not bot._try_ability_last_hit(), "ability delay respected")
	bot._ability_delay = 0.0
	var ally := Minion.new()
	ally.configure("melee", c.team)
	Game.world.add_child(ally)
	ally.process_mode = Node.PROCESS_MODE_DISABLED
	ally.global_position = m.global_position + Vector3.RIGHT
	ally.attack_target = m
	ally._windup_left = 0.01
	check(not bot._try_ability_last_hit(), "do not fire if an allied swing kills the caster before Q arrives")
	ally.attack_target = null
	var caster := Minion.new()
	caster.configure("caster", c.team)
	Game.world.add_child(caster)
	caster.process_mode = Node.PROCESS_MODE_DISABLED
	caster.global_position = m.global_position + Vector3.RIGHT * 0.5
	caster._release_attack(m)
	check(m.incoming_attacks.size() == 1, "a released basic attack is tracked by its target")
	check(not bot._try_ability_last_hit(), "a lethal allied bolt already in flight saves the bot's spell")
	for shot in m.incoming_attacks.duplicate():
		shot.free()
	check(m.incoming_attacks.is_empty(), "removed bolts no longer affect the predicted health")
	m.global_position = Vector3.RIGHT
	c._attack_cooldown = 0.0
	check(not bot._try_ability_last_hit(), "a ready basic attack takes priority")
	m.global_position = Vector3(5, 0, 0)
	# R is an otherwise eligible short-cooldown skillshot in this fixture.
	var ult: AbilityData = q.duplicate()
	ult.key = "R"
	c.abilities.R = ult
	c.cooldowns.Q = cd
	var wave_min := bot.tune.wave_clear_minions
	bot.tune.wave_clear_minions = 1
	check(not bot._try_wave_clear() and not bot._try_brood(), "wave clear and brood logic save R without a Voyager or structure")
	bot.tune.wave_clear_minions = wave_min
	var jungle := JungleAI.new()
	jungle.champ = c
	check(not bot._try_ability_last_hit() and not bot._cast_on_wave(m) and not jungle._cast_on_monster(m), "no farming path spends an ultimate")
	jungle.free()
	check(c.can_cast("R") and c.cast_counts.get("R", 0) == 0, "ultimate remains unused")
	c.cooldowns.Q = 0.0
	# The ally will kill the minion before a walk-up attack, but after Q lands.
	ally.attack_target = m
	ally._windup_left = 0.4
	var cs := c.cs
	bot._think_lane(1.0)
	check(bot.note == "last_hit" and c.cast_counts.get("Q", 0) == 1, "lane decision fires Q at the distant caster")
	c.cooldowns.Q = 0.0
	bot._ability_delay = 0.0
	check(not bot._try_ability_last_hit(), "gap prevents a second cast even with cooldown reset")
	await get_tree().create_timer(0.5).timeout
	check(c.cs == cs + 1 and c.cast_counts.get("R", 0) == 0, "Q earns the last hit without an ultimate")
	print("Ability last hits: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)
