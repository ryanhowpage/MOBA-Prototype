extends Node
## Headless test for how bots play Enchanters (core/bot_ai.gd, "Escorting
## and support casts" in data/bot_tuning.tres). Run from the project folder:
##   godot --headless --path . res://tests/enchanter_bot_smoke.tscn
## 1. Shields go to the ally under fire (the Marksman), not to a more hurt
##    ally nobody is hitting.
## 2. A single heal waits while an ally is only poked, and goes out once
##    that ally is under fire.
## 3. A group heal (Mass Reboot) waits for two hurt allies or one nearly
##    dead ally under fire.
## 4. Tempo goes to the ally fighting an enemy Voyager.
## 5. An Enchanter escorts the Marksman, standing behind it, away from the enemy.
## 6. Heals still go out while the bot is busy with something else (an
##    objective call or a retreat): _think_common casts before those.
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


func _name(u) -> String:
	return u.data.display_name if u != null else "nobody"


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var d := func(id): return load("res://data/%s.tres" % id)
	setup.blue_team = [setup.blue_team[0], d.call("lumen"), d.call("vesper"), d.call("monolith"), d.call("cadence")]
	setup.red_team = [d.call("ballast"), d.call("coil"), d.call("rime"), d.call("glass"), d.call("kite")]
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red

	var brains := {}
	for b in get_tree().root.find_children("*", "BotAI", true, false):
		b.set_physics_process(false)
		brains[b.champ.data.resource_path.get_file().get_basename() + ("" if b.champ.team == Game.player.team else "_foe")] = b
	var units := {}
	for u in Game.units:
		if u.is_champion and u.data != null:
			units[u.data.resource_path.get_file().get_basename() + ("" if u.team == Game.player.team else "_foe")] = u
	for need in ["lumen", "vesper", "monolith", "cadence"]:
		_check(brains.has(need), "a %s bot is in the match" % need)
	for need in ["ballast_foe", "coil_foe"]:
		_check(units.has(need), "enemy %s is in the match" % need)
	if _failures > 0:
		return
	var bot: BotAI = brains["lumen"]
	var lumen: Champion = bot.champ
	var vesper: Champion = units["vesper"]
	var mono: Champion = units["monolith"]
	var coil: Champion = units["coil_foe"]
	var ballast: Champion = units["ballast_foe"]
	for u in Game.units:
		if u.is_champion:
			for k in u.abilities:
				u.ranks[k] = 1
			u.mana = u.max_mana
	var base := _open_spot(bot)
	var far := base + Vector3(0, 0, 40)
	for u in Game.units:
		if u.is_champion:
			_put(u, far + Vector3(randf() * 4.0, 0, randf() * 4.0) if u.team == Game.player.team else far + Vector3(0, 0, 30))
			u.attack_target = null
	_put(lumen, base)
	_put(vesper, base + Vector3(3.0, 0, 0))
	_put(mono, base + Vector3(3.0, 0, 2.0))
	_put(coil, base + Vector3(7.5, 0, 0))
	await _frames(3)

	print("\n== Shields")
	vesper.hp = vesper.max_hp * 0.85
	mono.hp = mono.max_hp * 0.7
	coil.attack_target = vesper
	vesper.note_assist(coil)
	var t = bot._shield_target(7.0)
	_check(t == vesper, "the shield goes to the Marksman under fire, not the more hurt Tank (picked %s)" % _name(t))

	print("\n== Single heals")
	coil.attack_target = null
	vesper.assist_marks.clear()
	vesper.hp = vesper.max_hp * 0.7
	mono.hp = mono.max_hp
	t = bot._support_pick(7.0, bot.tune.heal_below, bot.tune.heal_under_fire_below)
	_check(t == null, "no heal for an ally at 70%% nobody is hitting (picked %s)" % _name(t))
	coil.attack_target = vesper
	vesper.note_assist(coil)
	t = bot._support_pick(7.0, bot.tune.heal_below, bot.tune.heal_under_fire_below)
	_check(t == vesper, "the heal goes out once that ally is under fire (picked %s)" % _name(t))

	print("\n== Group heal")
	var ult: AbilityData = lumen.abilities["R"]
	coil.attack_target = null
	vesper.assist_marks.clear()
	vesper.hp = vesper.max_hp * 0.5
	mono.hp = mono.max_hp
	_check(bot._heal_target(ult) == null, "Mass Reboot waits with only one ally hurt and nobody under fire")
	mono.hp = mono.max_hp * 0.5
	_check(bot._heal_target(ult) == lumen, "Mass Reboot goes out with two allies hurt")
	mono.hp = mono.max_hp
	vesper.hp = vesper.max_hp * 0.2
	coil.attack_target = vesper
	vesper.note_assist(coil)
	_check(bot._heal_target(ult) == lumen, "Mass Reboot saves one nearly dead ally under fire")

	print("\n== Ally haste")
	var cad: BotAI = brains["cadence"]
	_put(cad.champ, base + Vector3(0, 0, -2.0))
	vesper.hp = vesper.max_hp
	vesper.assist_marks.clear()
	coil.attack_target = null
	_put(coil, base + Vector3(3.0 + vesper.attack_range * 0.5, 0, 0))
	vesper.attack_target = coil
	await _frames(1)
	vesper.attack_target = coil
	var tempo: AbilityData = cad.champ.abilities["W"]
	t = cad._haste_target(tempo)
	_check(t == vesper, "Tempo goes to the ally fighting an enemy Voyager (picked %s)" % _name(t))
	vesper.attack_target = null

	print("\n== Escorting")
	_put(coil, base + Vector3(9.0, 0, 0))
	var ea = bot._escort_ally()
	_check(ea == vesper, "Lumen escorts the Marksman (picked %s)" % _name(ea))
	var spot = bot._escort_spot(vesper)
	_check(spot != null and Game.flat_dist(spot, coil.global_position) > Game.flat_dist(vesper.global_position, coil.global_position) + 1.0,
		"and stands behind it, away from the enemy")

	print("\n== Heals come first")
	for k in lumen.cooldowns:
		lumen.cooldowns[k] = 0.0
	lumen.mana = lumen.max_mana
	lumen.hp = lumen.max_hp * 0.3
	_put(coil, base + Vector3(5.0, 0, 0))
	vesper.hp = vesper.max_hp * 0.35
	coil.attack_target = vesper
	vesper.note_assist(coil)
	bot._support_delay = 0.0
	var retreat_at: float = bot._retreat_hp(0.3)
	# (It may have started a base teleport at the fountain before the test took over.)
	lumen.cancel_recall()
	bot._think_common()
	var healed := false
	for k in ["W", "E", "R"]:
		if lumen.cooldowns.get(k, 0.0) > 0.0:
			healed = true
	_check(healed, "a hurt Lumen (30%%, retreat check at %.0f%%) still heals or shields the ally under fire first" % (retreat_at * 100.0))


## A spot with no tower within reach of it or 10 m along X.
func _open_spot(brain) -> Vector3:
	for x in range(-80, 81, 5):
		for z in [0, 8, -8, 16, -16]:
			var p := Vector3(x, 0, z)
			# Well inside the deck, so nothing placed round it is clamped.
			var clear := Game.flat_dist(Game.clamp_to_map(p), p) < 0.01 and Game.flat_dist(Game.inside_bounds(p, 16.0), p) < 0.01 and absf(p.x) < Game.map_half.x - 16.0
			for dx in [-10.0, 0.0, 10.0]:
				if brain._in_enemy_tower_range(p + Vector3(dx, 0, 0), 3.0):
					clear = false
			if clear:
				return p
	return Vector3.ZERO


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()
