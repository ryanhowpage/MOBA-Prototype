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
	var base := _open_spot(brains["glass"])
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


## A spot with no tower within reach of it or 10 m along X, so tower
## penalties stay out of the scores.
func _open_spot(brain) -> Vector3:
	for x in range(-40, 41, 5):
		for z in [0, 8, -8, 16, -16]:
			var p := Vector3(x, 0, z)
			# On the deck: The Spire's walls push anyone off it back on.
			var clear := Game.flat_dist(Game.clamp_to_map(p), p) < 0.01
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
