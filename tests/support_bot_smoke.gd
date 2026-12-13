extends Node
## Headless test for how bots play the Enchanter and Warden kits that lean on
## teamwork (core/bot_ai.gd, support targeting). Run from the project folder:
##   godot --headless --path . res://tests/support_bot_smoke.tscn
## 1. Cadence starts a Harmony combo with Tempo on the ally fighting, then
##    finishes it with Carrier on the same ally.
## 2. Cordon's Bastion Protocol (a team shield ultimate) waits for two allies
##    under fire, not one poke.
## 3. Mirage's Heat Haze goes to the ally nearest death under fire, so
##    Shimmer can save them, and not to one whose Shimmer was just used.
## 4. A hurt bot walks over an allied heal crate close by; a healthy one
##    leaves it, and nobody walks off for a crate still falling.
## 5. A bot fighting next to an allied route steps onto it (keeping its
##    target in reach), not while rooted; one already on it stays.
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
	setup.blue_team = [setup.blue_team[0], d.call("cadence"), d.call("cordon"), d.call("mirage"), d.call("vesper")]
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
	for need in ["cadence", "cordon", "mirage", "vesper"]:
		_check(brains.has(need), "a %s bot is in the match" % need)
	for need in ["ballast_foe", "coil_foe"]:
		_check(units.has(need), "enemy %s is in the match" % need)
	if _failures > 0:
		return
	var cad: BotAI = brains["cadence"]
	var cor: BotAI = brains["cordon"]
	var mir: BotAI = brains["mirage"]
	var ves_bot: BotAI = brains["vesper"]
	var vesper: Champion = units["vesper"]
	var cordon: Champion = cor.champ
	var mirage: Champion = mir.champ
	var coil: Champion = units["coil_foe"]
	var ballast: Champion = units["ballast_foe"]
	for u in Game.units:
		if u.is_champion:
			for k in u.abilities:
				u.ranks[k] = 1
			u.mana = u.max_mana
			u.hp = u.max_hp
	var base := _open_spot(cad)
	var far := base + Vector3(0, 0, 40)
	for u in Game.units:
		if u.is_champion:
			_put(u, far + Vector3(randf() * 4.0, 0, randf() * 4.0) if u.team == Game.player.team else far + Vector3(0, 0, 30))
			u.attack_target = null
	_put(cad.champ, base)
	_put(vesper, base + Vector3(3.0, 0, 0))
	_put(coil, base + Vector3(3.0 + vesper.attack_range * 0.5, 0, 0))
	await _frames(3)

	print("\n== Harmony")
	vesper.attack_target = coil
	var tempo_key := ""
	var carrier_key := ""
	for k in cad.champ.ability_order:
		var ab: AbilityData = cad.champ.abilities[k]
		if ab.kind == "haste":
			tempo_key = k
		elif ab.kind == "bounce_signal":
			carrier_key = k
	var cast1: bool = cad._try_harmony()
	_check(cast1 and cad.champ.cooldowns.get(tempo_key, 0.0) > 0.0 and cad.champ.cooldowns.get(carrier_key, 0.0) <= 0.0,
		"Cadence opens with Tempo on the ally fighting an enemy Voyager")
	await _frames(2)
	var pend := ComboTracker.pending(cad.champ, vesper, 4.0)
	_check(pend.has(tempo_key), "Tempo touched Vesper (pending %s)" % str(pend))
	var cast2: bool = cad._try_harmony()
	# Carrier flies to Vesper: wait up to 3 s of game time for it to land.
	var until: float = Game.match_time + 3.0
	while vesper.harmony_time <= 0.0 and Game.match_time < until:
		await get_tree().process_frame
	_check(cast2 and cad.champ.cooldowns.get(carrier_key, 0.0) > 0.0, "then follows with Carrier on the same ally")
	_check(vesper.harmony_time > 0.0, "and Vesper gets Harmony")
	vesper.attack_target = null

	print("\n== Team shield ultimate")
	_put(cordon, base + Vector3(0, 0, 2.0))
	_put(mirage, base + Vector3(-1.0, 0, -1.0))
	await _frames(1)
	var bastion: AbilityData = cordon.abilities["R"]
	vesper.hp = vesper.max_hp * 0.8
	vesper.assist_marks.clear()
	coil.attack_target = vesper
	vesper.note_assist(coil)
	var t = cor._ally_shield_pick(bastion)
	_check(t == null, "Bastion Protocol waits with one ally poked (picked %s)" % _name(t))
	ballast.attack_target = cordon
	cordon.note_assist(ballast)
	_put(ballast, base + Vector3(1.5, 0, 3.0))
	await _frames(1)
	t = cor._ally_shield_pick(bastion)
	_check(t != null, "and goes out with two allies under fire (picked %s)" % _name(t))
	vesper.hp = vesper.max_hp * 0.3
	cordon.assist_marks.clear()
	ballast.attack_target = null
	t = cor._ally_shield_pick(bastion)
	_check(t != null, "or one nearly dead ally under fire (picked %s)" % _name(t))
	_put(ballast, far + Vector3(0, 0, 30))

	print("\n== Shimmer")
	var haze: AbilityData = mirage.abilities["Q"]
	vesper.hp = vesper.max_hp * 0.4
	cordon.hp = cordon.max_hp * 0.3
	cordon.assist_marks.clear()
	t = mir._ally_shield_pick(haze)
	_check(t == vesper, "Heat Haze goes to the ally nearest death under fire (picked %s)" % _name(t))
	mirage._shimmer_ready[vesper] = Game.match_time + 30.0
	cordon.note_assist(coil)
	t = mir._ally_shield_pick(haze)
	_check(t == cordon, "skipping one whose Shimmer was just used (picked %s)" % _name(t))
	mirage._shimmer_ready.erase(vesper)
	vesper.assist_marks.clear()
	cordon.assist_marks.clear()
	coil.attack_target = null
	vesper.hp = vesper.max_hp
	cordon.hp = cordon.max_hp

	print("\n== Supply crates")
	_put(coil, far + Vector3(0, 0, 30))
	_put(cad.champ, far + Vector3(-8, 0, 0))
	_put(cordon, far + Vector3(-12, 0, 0))
	_put(mirage, far + Vector3(-16, 0, 0))
	_put(vesper, base)
	await _frames(2)
	var crate := Pickup.new()
	crate.kind = "crate_heal"
	crate.team = vesper.team
	crate.duration = 8.0
	Game.world.add_child(crate)
	crate.global_position = base + Vector3(3.0, 0, 0)
	await _frames(1)
	vesper.hp = vesper.max_hp
	_check(not ves_bot._try_grab_crate(1.0), "a healthy bot leaves a heal crate")
	vesper.hp = vesper.max_hp * 0.5
	var grabbed: bool = ves_bot._try_grab_crate(0.5)
	_check(grabbed and vesper.move_target != null and Game.flat_dist(vesper.move_target, crate.global_position) < 0.5,
		"a hurt bot walks over to it")
	crate.queue_free()
	vesper.stop()
	var falling := Pickup.new()
	falling.kind = "crate_heal"
	falling.team = vesper.team
	falling.delay = 1.0
	falling.duration = 8.0
	Game.world.add_child(falling)
	falling.global_position = base + Vector3(3.0, 0, 0)
	await _frames(1)
	_check(not ves_bot._try_grab_crate(0.5), "but not one still falling (it keeps fighting until it lands)")
	falling.queue_free()

	print("\n== Routes")
	_put(coil, base + Vector3(vesper.attack_range * 0.6, 0, 0))
	await _frames(1)
	var line := LineHazard.new()
	line.caster = cordon
	line.team = vesper.team
	line.a = base + Vector3(-3.0, 0, 1.5)
	line.b = base + Vector3(6.0, 0, 1.5)
	line.width = 1.2
	line.duration = 5.0
	line.ally_damage_cut = 0.1
	Game.world.add_child(line)
	await _frames(1)
	var spot = ves_bot._route_spot(coil)
	_check(spot != null and line.seg_dist(spot) < 0.3, "a bot fighting next to an allied route steps onto it")
	vesper.apply_root(1.0)
	_check(ves_bot._route_spot(coil) == null, "but not while rooted (it keeps attacking)")
	vesper.cleanse(0.0)
	_put(vesper, base + Vector3(0, 0, 1.5))
	await _frames(1)
	_check(ves_bot._route_spot(coil) == null, "and stays put once on it")
	line.ally_damage_cut = 0.0
	line.cross_shield = 50.0
	line._touched.clear()
	_check(ves_bot._route_spot(coil) == null, "also on a Prime Meridian line it hasn't crossed yet (no order to its own spot)")
	line.queue_free()


## A spot with no tower within reach of it or 10 m along X.
func _open_spot(brain) -> Vector3:
	for x in range(-80, 81, 5):
		for z in [0, 8, -8, 16, -16]:
			var p := Vector3(x, 0, z)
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
