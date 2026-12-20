extends Node
## Headless test for how bots play Drogue's Drop (core/bot_ai.gd _drop_worth).
## Run from the project folder:
##   godot --headless --path . res://tests/drogue_bot_smoke.tscn
## Drop lands up to 18 m away, so the bot judges the fight where it lands:
## 1. A healthy Drogue drops on a low, lone enemy Voyager.
## 2. Not when two other enemies stand by the target and no ally is near it.
## 3. Yes again once an ally stands by the target to follow him in.
## 4. Not while Drogue himself is at half health or less.
## 5. Not on a healthy target the Drop can't come close to killing, nor on
##    one whose shield or Kinetic Resist keeps it out of reach.
## 6. Ripcord dives onto or behind a target only when healthy and not
##    outnumbered there.
## 7. Pod Spike's reach doubles with High Orbit ready (Drop never), and an
##    airborne Drogue gives no orders (lane or jungle), and Ripcord's gap close
##    judges the dive where it lands.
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
	setup.blue_team = [setup.blue_team[0], d.call("drogue"), d.call("vesper"), d.call("monolith"), d.call("cadence")]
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
	_check(brains.has("drogue"), "a Drogue bot is in the match")
	for need in ["kite_foe", "ballast_foe", "coil_foe", "vesper"]:
		_check(units.has(need), "%s is in the match" % need)
	if _failures > 0:
		return
	var bot: BotAI = brains["drogue"]
	var drogue: Champion = bot.champ
	var kite: Champion = units["kite_foe"]
	var ballast: Champion = units["ballast_foe"]
	var coil: Champion = units["coil_foe"]
	var vesper: Champion = units["vesper"]
	for u in Game.units:
		if u.is_champion:
			for k in u.abilities:
				u.ranks[k] = 1
			u.mana = u.max_mana
	var base := _open_spot(bot)
	var far := base + Vector3(0, 0, 60)
	for u in Game.units:
		if u.is_champion:
			_put(u, far + Vector3(randf() * 4.0, 0, randf() * 4.0) if u.team == Game.player.team else far + Vector3(0, 0, 40))
			u.attack_target = null
	_put(drogue, base)
	var spot := base + Vector3(12.0, 0, 0)
	_put(kite, spot)
	await _frames(2)
	var drop: AbilityData = drogue.abilities["R"]
	bot.enemy = kite
	var dist := Game.flat_dist(drogue.global_position, kite.global_position)

	kite.hp = kite.max_hp * 0.25
	_check(bot._drop_worth(drop, dist, 1.0), "drops on a low, lone enemy Voyager 12 m away")
	_put(ballast, spot + Vector3(-1.5, 0, 1.5))  # inside Drogue's sight, so the bot counts it
	_put(coil, spot + Vector3(-2.0, 0, -1.0))
	await _frames(1)
	_check(not bot._drop_worth(drop, dist, 1.0), "not into two enemies guarding the target with no ally near it")
	_put(vesper, spot + Vector3(-6.0, 0, 3.0))
	_put(units["monolith"], spot + Vector3(-7.0, 0, -3.0))
	await _frames(1)
	_check(bot._drop_worth(drop, dist, 1.0), "yes once allies stand near the target to follow in")
	_check(not bot._drop_worth(drop, dist, 0.45), "not while Drogue is at 45% health")
	_put(ballast, far + Vector3(0, 0, 40))
	_put(coil, far + Vector3(0, 0, 44))
	kite.hp = kite.max_hp
	await _frames(1)
	_check(not bot._drop_worth(drop, dist, 1.0), "not on a full-health target the Drop can't come close to killing")
	# Just above 35%: killable by raw damage only if resists and shields are ignored.
	var raw := AbilityRunner.damage_against(AbilityRunner.scaled_damage(drogue, drop), kite, drop)
	kite.hp = minf(kite.max_hp * 0.36, raw * 1.2)
	kite.max_hp = maxf(kite.max_hp, kite.hp / 0.36)
	var old_armor := kite.armor
	kite.armor = 0.0
	_check(kite.hp >= kite.max_hp * 0.35 and bot._drop_worth(drop, dist, 1.0), "drops when the Drop kills through no armor or shield")
	kite.armor = 150.0
	_check(not bot._drop_worth(drop, dist, 1.0), "not when 150 Kinetic Resist keeps the Drop short")
	kite.armor = 0.0
	kite.shield = raw
	_check(not bot._drop_worth(drop, dist, 1.0), "not when a shield keeps the Drop short")
	kite.shield = 0.0
	kite.armor = old_armor

	print("\n== Ripcord")
	_check(bot._ripcord_dive_ok(spot, 1.0), "Ripcord dives with allies around the target")
	_check(not bot._ripcord_dive_ok(spot, 0.45), "not at 45% health")
	_put(vesper, far + Vector3(1, 0, 1))
	_put(units["monolith"], far + Vector3(2, 0, 2))
	_put(ballast, spot + Vector3(-1.5, 0, 1.5))  # inside Drogue's sight, so the bot counts it
	_put(coil, spot + Vector3(-2.0, 0, -1.0))
	await _frames(1)
	_check(not bot._ripcord_dive_ok(spot, 1.0), "not into two guards with no ally near")

	print("\n== High Orbit and the air")
	var spike: AbilityData = drogue.abilities["Q"]
	drogue.drogue_combat_at = Game.match_time
	_check(is_equal_approx(bot._cast_reach("Q", spike), spike.cast_range), "Pod Spike reaches its normal range in combat")
	drogue.drogue_combat_at = -1000.0
	_check(is_equal_approx(bot._cast_reach("Q", spike), spike.cast_range * drogue.data.passive.range_mult), "and High Orbit's longer range once it is ready")
	_check(is_equal_approx(bot._cast_reach("R", drogue.abilities["R"]), drogue.abilities["R"].cast_range), "Drop is never boosted")
	drogue.stop()
	drogue.jump_time = 1.0
	var acted: bool = bot._think_common()
	_check(acted and bot.note == "cast" and drogue.move_target == null, "an airborne Drogue gives no orders until he lands")
	drogue.jump_time = 0.0
	# The jungle bot's low-health walk-out runs before the shared checks, so
	# the air check sits in the tick itself.
	var jungle := JungleAI.new()
	jungle.champ = drogue
	add_child(jungle)
	jungle.set_physics_process(false)
	drogue.hp = drogue.max_hp * 0.1
	jungle._last_hp = drogue.hp
	jungle._hurt_at = Game.match_time
	drogue.cancel_recall()
	drogue.stop()
	drogue.jump_time = 1.0
	jungle._decide = 0.0
	jungle._physics_process(0.2)
	var air_ok: bool = drogue.move_target == null and not drogue.dashing and jungle.note == "cast"
	drogue.jump_time = 0.0
	drogue.cancel_recall()
	jungle._hurt_at = Game.match_time
	jungle._decide = 0.0
	jungle._physics_process(0.2)
	var walked: bool = drogue.move_target != null or drogue.dashing
	_check(air_ok and walked, "a low, hurt jungle Drogue gets out on landing but gives no orders in the air (air %s, after %s)" % [air_ok, walked])
	drogue.jump_time = 0.0
	drogue.hp = drogue.max_hp
	jungle.queue_free()

	print("\n== Ripcord landing")
	var cord: AbilityData = drogue.abilities["E"]
	drogue.drogue_combat_at = Game.match_time
	var tower = null
	for u in Game.units:
		if u is Tower and u.team != drogue.team and u.alive:
			tower = u
			break
	_check(tower != null, "an enemy tower is on the map")
	if tower != null:
		var tr: float = tower.attack_range + tower.radius
		var reach: float = bot._cast_reach("E", cord)
		var dir := Vector3(1, 0, 0) if tower.global_position.x < 0.0 else Vector3(-1, 0, 0)
		# Lands 1 m inside the tower's reach; the target stands 0.3 m outside it.
		var landing_want: Vector3 = tower.global_position + dir * (tr - 1.0)
		var target: Vector3 = tower.global_position + dir * (tr + 0.3)
		_put(drogue, landing_want - dir * reach)
		for u in Game.units:
			if u.is_champion and u != drogue:
				_put(u, far + Vector3(0, 0, 40) if u.team != drogue.team else far)
		await _frames(1)
		var landing: Vector3 = bot._ripcord_landing("E", cord, target)
		_check(absf(Game.flat_dist(drogue.global_position, landing) - reach) < 0.05, "Ripcord at a target beyond its range lands at its range (%.1f of %.1f m)" % [Game.flat_dist(drogue.global_position, landing), reach])
		_check(bot._ripcord_dive_ok(target, 1.0) and not bot._ripcord_dive_ok(landing, 1.0), "a target just past the tower is safe, but Ripcord's landing short of it is not")
	drogue.drogue_combat_at = -1000.0


func _open_spot(brain) -> Vector3:
	for x in range(-80, 81, 5):
		for z in [0, 8, -8, 16, -16]:
			var p := Vector3(x, 0, z)
			var clear := Game.flat_dist(Game.clamp_to_map(p), p) < 0.01 and Game.flat_dist(Game.inside_bounds(p, 16.0), p) < 0.01 and absf(p.x) < Game.map_half.x - 16.0
			for dx in [-10.0, 0.0, 10.0, 20.0]:
				if brain._in_enemy_tower_range(p + Vector3(dx, 0, 0), 3.0):
					clear = false
			if clear:
				return p
	return Vector3.ZERO


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()
