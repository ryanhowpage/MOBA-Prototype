extends Node
## Headless test for Roche's and Lodestar's bot decisions (core/bot_ai.gd).
## Run from the project folder:
##   godot --headless --path . res://tests/bot_roche_lodestar_smoke.tscn
## 1. Turn the Tide (W) goes to the hurt ally under fire, not a healthy one,
##    and to nobody when nobody needs it (BotAI._roche_tide_pick).
## 2. Tidebind (E) tethers a shielded enemy Voyager in range; nobody out of
##    range (BotAI._roche_tether_pick).
## 3. Roche Limit (R) with two enemy Voyagers in it; not on one healthy enemy
##    with no ally around (BotAI._roche_limit_worth).
## 4. North Star (R) needs an ally in rally range; an ally in trouble gets the
##    star on its far side from the enemies; a stunned enemy gets it on top
##    when the fight is even (BotAI._north_star_spot).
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


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var d := func(id): return load("res://data/%s.tres" % id)
	setup.blue_team = [d.call("glass"), d.call("roche"), d.call("lodestar"), d.call("kite")]
	setup.red_team = [d.call("ballast"), d.call("vesper"), d.call("coil"), d.call("rime")]
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 4
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red

	var brains := {}
	var champs := {}
	for b in get_tree().root.find_children("*", "BotAI", true, false):
		b.set_physics_process(false)
		b.set_process(false)
		brains[b.champ.data.resource_path.get_file().get_basename()] = b
	for u in Game.units:
		if u.is_champion:
			champs[u.data.resource_path.get_file().get_basename()] = u
	_check(brains.has("roche") and brains.has("lodestar"), "Roche and Lodestar bots are in the match")
	if not (brains.has("roche") and brains.has("lodestar")):
		return
	var roche_bot: BotAI = brains["roche"]
	var star_bot: BotAI = brains["lodestar"]
	var roche = roche_bot.champ
	var star = star_bot.champ
	var glass = champs["glass"]
	var kite = champs["kite"]
	var vesper = champs["vesper"]
	var coil = champs["coil"]
	# Park everyone far apart in the open middle of the map, then bring the
	# ones each case needs together.
	var base := Vector3(0, 0, 0)
	var park := func():
		var i := 0
		for id in champs:
			_put(champs[id], base + Vector3(-60 + 12 * i, 0, 40))
			champs[id].hp = champs[id].max_hp
			champs[id].shield = 0.0
			champs[id].assist_marks.clear()
			champs[id].attack_target = null
			i += 1
	# Roche W
	park.call()
	_put(roche, base)
	_put(glass, base + Vector3(3, 0, 0))
	_put(kite, base + Vector3(-3, 0, 0))
	_put(vesper, base + Vector3(6, 0, 0))
	await _frames(3)
	var w: AbilityData = roche.abilities.W
	_check(roche_bot._roche_tide_pick(w) == null, "Turn the Tide: no target while everyone is healthy and safe")
	glass.hp = glass.max_hp * 0.5
	glass.assist_marks[vesper] = Game.match_time
	_check(roche_bot._roche_tide_pick(w) == glass, "Turn the Tide: the hurt ally under fire")
	kite.hp = kite.max_hp * 0.25
	kite.assist_marks[vesper] = Game.match_time
	kite.enter_stasis(3.0)
	_check(roche_bot._roche_tide_pick(w) == glass, "Turn the Tide: skips an ally in Stasis")
	# Roche E
	var e: AbilityData = roche.abilities.E
	vesper.shield = 120.0
	_check(roche_bot._roche_tether_pick(e, 1.0) == vesper, "Tidebind: the shielded enemy Voyager in range")
	_check(roche_bot._roche_tether_pick(e, 0.2) == null, "Tidebind: not while Roche is low")
	_put(vesper, base + Vector3(e.cast_range + 4.0, 0, 0))
	await _frames(2)
	_check(roche_bot._roche_tether_pick(e, 1.0) == null, "Tidebind: nobody out of range")
	park.call()
	_put(roche, base)
	_put(vesper, base + Vector3(5.5, 0, 0))
	_put(coil, base + Vector3(7, 0, 0))
	Game.vision.rebuild()
	_check(roche_bot._roche_tether_pick(e, 1.0) == null, "Tidebind: proximity alone cannot qualify a target when outnumbered")
	# Roche R
	park.call()
	_put(roche, base)
	_put(vesper, base + Vector3(3, 0, 0))
	await _frames(3)
	var r: AbilityData = roche.abilities.R
	_check(not roche_bot._roche_limit_worth(r), "Roche Limit: not on one healthy enemy with no ally near")
	_put(coil, base + Vector3(-3, 0, 1))
	await _frames(3)
	_check(roche_bot._roche_limit_worth(r), "Roche Limit: two enemy Voyagers inside")
	# Lodestar R
	park.call()
	_put(star, base)
	_put(vesper, base + Vector3(8, 0, 0))
	await _frames(3)
	var ns: AbilityData = star.abilities.R
	star._recast_point = base + Vector3.LEFT * 3
	var aim := base + Vector3.RIGHT * 4
	AbilityRunner.recast(star, ns, aim)
	var planted = Game.world.get_child(-1)
	_check(planted is Construct and planted.kind == "star" and planted.global_position.is_equal_approx(aim), "Second Star follows the new cursor")
	planted.queue_free()
	_check(star_bot._north_star_spot(ns, 1.0) == null, "North Star: not with no ally in rally range")
	_put(glass, base + Vector3(5, 0, 0))
	glass.hp = glass.max_hp * 0.3
	glass.assist_marks[vesper] = Game.match_time
	await _frames(3)
	var spot = star_bot._north_star_spot(ns, 1.0)
	_check(spot is Vector3 and Game.flat_dist(spot, vesper.global_position) > Game.flat_dist(glass.global_position, vesper.global_position),
		"North Star: planted on the far side of a hurt ally (%s)" % [spot])
	glass.hp = glass.max_hp
	glass.assist_marks.clear()
	vesper.apply_stun(2.0)
	star_bot.enemy = vesper
	spot = star_bot._north_star_spot(ns, 1.0)
	_check(spot is Vector3 and Game.flat_dist(spot, vesper.global_position) < 0.5, "North Star: on a stunned enemy Voyager (%s)" % [spot])
