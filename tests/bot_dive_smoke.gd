extends Node
## Headless test for bots diving the back line and peeling for their own.
## Run from the project folder:
##   godot --headless --path . res://tests/bot_dive_smoke.tscn
## 1. An Assassin bot picks the enemy Marksman standing behind a closer Tank.
## 2. A Tank bot, with nobody hitting its back line, picks the closest enemy.
## 3. When an enemy Fighter hits the Tank's own Marksman, the Tank picks that
##    Fighter over the closer enemy Tank, and goes after it (_try_peel).
## Weights live in data/bot_tuning.tres (Diving and peeling).
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var d := func(id): return load("res://data/%s.tres" % id)
	setup.blue_team = [setup.blue_team[0], d.call("glass"), d.call("monolith"), d.call("kite")]
	setup.red_team = [d.call("ballast"), d.call("vesper"), d.call("coil"), d.call("rime")]
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 4
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red

	var brains := {}
	for b in get_tree().root.find_children("*", "BotAI", true, false):
		b.set_physics_process(false)
		brains[b.champ.data.resource_path.get_file().get_basename()] = b
	var units := {}
	for u in Game.units:
		if u.is_champion and u.data != null:
			units[u.data.resource_path.get_file().get_basename() + ("" if u.team == Game.player.team else "_foe")] = u
	for need in ["glass", "monolith", "kite"]:
		_check(brains.has(need), "a %s bot is in the match" % need)
	for need in ["ballast_foe", "vesper_foe", "coil_foe", "rime_foe"]:
		_check(units.has(need), "enemy %s is in the match" % need)
	if _failures > 0:
		return
	# Everyone away from the lanes and each other, the scene on the mid line.
	var radius := 0.0
	for u in units.values():
		radius = maxf(radius, u.radius)
	var base := _open_spot(brains["glass"], radius)
	_check(base.is_finite(), "the test formation fits on walkable ground")
	if not base.is_finite():
		return
	# Parking spot for everyone not in the scene: 30 m along the lane, inside
	# The Spire's walls (enemies parked across the lane from allies).
	var far := Vector3(base.x + 30.0 if base.x < 0.0 else base.x - 30.0, 0, 8)
	for u in Game.units:
		if u.is_champion:
			_put(u, far + Vector3(randf() * 4.0, 0, randf() * 4.0) if u.team == Game.player.team else far + Vector3(0, 0, -16))
			u.attack_target = null

	print("\n== Diving")
	var glass: Champion = brains["glass"].champ
	_put(glass, base)
	_put(units["ballast_foe"], base + Vector3(2.0, 0, 0))
	_put(units["vesper_foe"], base + Vector3(6.5, 0, 0))
	await _frames(3)
	var pick = brains["glass"]._pick_enemy()
	_check(pick == units["vesper_foe"], "the Assassin picks the Marksman behind the Tank (picked %s)" % (pick.data.display_name if pick else "nobody"))
	var mono: Champion = brains["monolith"].champ
	_put(glass, far)
	_put(mono, base)
	await _frames(3)
	pick = brains["monolith"]._pick_enemy()
	_check(pick == units["ballast_foe"], "a Tank with nobody on its back line picks the closest enemy (picked %s)" % (pick.data.display_name if pick else "nobody"))

	print("\n== Peeling")
	var kite: Champion = brains["kite"].champ
	var coil: Champion = units["coil_foe"]
	_put(units["vesper_foe"], far + Vector3(0, 0, -16))
	_put(kite, base + Vector3(-6.0, 0, 0))
	_put(coil, base + Vector3(-7.2, 0, 0))
	coil.attack_target = kite
	await _frames(3)
	coil.attack_target = kite
	pick = brains["monolith"]._pick_enemy()
	_check(pick == coil, "the Tank picks the Fighter hitting its Marksman (picked %s)" % (pick.data.display_name if pick else "nobody"))
	brains["monolith"].enemy = coil
	# Each bot rolls a random temperament; use the average one so the odds
	# check doesn't flip from run to run.
	brains["monolith"].temperament = brains["monolith"].tune.aggression
	var went: bool = brains["monolith"]._try_peel(1.0)
	_check(went and mono.attack_target == coil, "and goes after it")

	print("\n== Combat decisions")
	var bot: BotAI = brains["monolith"]
	var tank: Champion = units["ballast_foe"]
	_put(kite, far)
	_put(tank, base + Vector3(1.0, 0, 0))
	_put(coil, base + Vector3(-1.5, 0, 0))
	coil.attack_target = null
	coil.hp = coil.max_hp * 0.2
	await _frames(3)
	bot.enemy = tank
	_check(bot._pick_enemy() == coil, "a wounded Voyager in reach wins over the closer healthy target")
	tank.hp = 1.0
	coil.hp = 1.0
	for current in [tank, coil]:
		bot.enemy = current
		_check(bot._pick_enemy() == current, "the current target breaks a near tie")
	_check(bot._try_disengage(1.0) and bot.note == "retreat", "two nearby enemies force a solo bot to retreat")
	_put(tank, far)
	_put(coil, far)
	_check(bot._needs_retreat(1.0), "a brief break in contact does not reverse retreat")
	bot._outnumbered_until = Game.match_time - 1.0
	_check(not bot._needs_retreat(1.0), "the bot resumes once numbers stabilize")
	mono.hp = mono.max_hp * 0.25
	mono.carried_cell = self
	_check(not bot._try_disengage(0.25) and not bot._wants_to_shop(), "a clear cell carrier can continue delivery at low health")
	mono.carried_cell = null
	_check(bot._try_disengage(0.25) and mono.is_recalling(), "a low bot recalls once clear")
	coil.hp = coil.max_hp
	_put(coil, base + Vector3(6.0, 0, 0))
	await _frames(3)
	bot._think_common()
	_check(not mono.is_recalling() and bot.note == "retreat", "an approaching Voyager interrupts recall")
	_put(coil, far)
	await _frames(3)
	bot._recall_when_clear()
	_check(mono.is_recalling(), "the bot recalls again once the threat leaves")
	mono.take_damage(1.0, null)
	bot._think_common()
	_check(not mono.is_recalling() and bot.note == "retreat", "damage between decisions interrupts recall and prevents an immediate retry")
	mono.last_hit_taken_at = Game.match_time - 2.0
	bot._recall_when_clear()
	_check(mono.is_recalling(), "the shielded-hit test starts during a recall")
	mono.shield = 10.0
	var hp_before_hit := mono.hp
	mono.take_damage(1.0, coil, Unit.DMG_TRUE)
	bot._think_common()
	_check(mono.hp == hp_before_hit and not mono.is_recalling() and bot.note == "retreat", "a fully shielded hit prevents an immediate recall retry")
	mono.shield = 0.0
	mono.last_hit_taken_at = Game.match_time - 2.0
	bot._recall_when_clear()
	_put(coil, base + Vector3(1.0, 0, 0))
	coil.hp = 1.0
	await _frames(3)
	bot._ability_delay = 10.0
	bot._think_common()
	_check(not mono.is_recalling() and mono.attack_target == coil, "a bot facing a finishable attacker fights back")
	bot._think_common()
	_check(bot.note == "fight" and mono.attack_target == coil, "the next decision preserves the counterattack")
	_check(bot._needs_retreat(0.32), "small heals do not reverse a low-health retreat")
	_check(not bot._needs_retreat(0.5), "recovered health releases the retreat")
	var creep := Minion.new()
	add_child(creep)
	creep.team = coil.team
	creep.global_position = coil.global_position
	bot.enemy = creep
	mono.ability_order = ["R"]
	mono.ranks.R = 1
	mono.cooldowns.R = 0.0
	mono.mana = mono.max_mana
	_check(mono.can_cast("R"), "the ultimate is available for the minion test")
	_check(not bot._try_abilities(1.0) and mono.cooldowns.R <= 0.0, "a minion target cannot consume the ultimate")
	bot.enemy = coil
	_check(bot._try_abilities(1.0), "the same ready ultimate can be cast on a Voyager")
	creep.queue_free()
	var towers := Game.enemies_of(mono.team).filter(func(u): return u is Tower)
	_check(not towers.is_empty(), "the match has an enemy tower for the recall test")
	if not towers.is_empty():
		var tower: Tower = towers[0]
		_put(mono, tower.global_position + Vector3(1.0, 0.0, 0.0))
		bot._recall_when_clear()
		_check(not mono.is_recalling() and bot.note == "retreat", "a bot in enemy tower range walks out before recalling")


## A spot with no tower within reach of it or 10 m along X, so tower
## penalties stay out of the scores.
func _open_spot(brain, radius: float) -> Vector3:
	for x in range(-40, 41, 5):
		for z in [0, 8, -8, 16, -16]:
			var p := Vector3(x, 0, z)
			# On the deck: The Spire's walls push anyone off it back on.
			var clear := true
			# Each staged fighting position must stay put after terrain correction.
			for dx in [-7.2, -6.0, -1.5, 0.0, 1.0, 2.0, 6.0, 6.5]:
				var at := p + Vector3(dx, 0, 0)
				if Game.flat_dist(Game.push_out_of_rocks(at, radius), at) > 0.001:
					clear = false
					break
			for dx in [-10.0, 0.0, 10.0]:
				if brain._in_enemy_tower_range(p + Vector3(dx, 0, 0), 3.0):
					clear = false
			if clear:
				return p
	return Vector3.INF


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()
