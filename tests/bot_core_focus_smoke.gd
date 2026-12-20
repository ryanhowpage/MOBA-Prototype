extends Node
## Headless test for how bots read fights and play for the core.
## Run from the project folder:
##   godot --headless --path . res://tests/bot_core_focus_smoke.tscn
## 1. A bot alone against three enemy Voyagers knows it is outmatched; with
##    its team beside it against one enemy it does not.
## 2. It goes after an enemy who recalls in the open, and after a hurt enemy
##    walking away, but not after a healthy one out of reach.
## 3. It knows when the enemy next to it dies to its next few hits.
## 4. In the open it wants more distance from an enemy before recalling.
## 5. The sim's --tune switch can turn the true/false tuning values off.
## Numbers live in data/bot_tuning.gd (Lane pressure, Pushing).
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
			# Compare the same base fight odds with and without a recall.
			# Recommended pages change the health and DPS used by _wants_fight.
			u.reactor_page = {}
			u.recalculate_stats()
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

	var brain = brains["glass"]
	brain.temperament = brain.tune.aggression
	var glass: Champion = brain.champ
	var ballast: Champion = units["ballast_foe"]
	var vesper: Champion = units["vesper_foe"]
	var coil: Champion = units["coil_foe"]

	print("\n== Reading a fight")
	_put(glass, base)
	_put(ballast, base + Vector3(5.0, 0, 0))
	_put(vesper, base + Vector3(6.0, 0, 2.0))
	_put(coil, base + Vector3(6.0, 0, -2.0))
	await _frames(3)
	brain.enemy = brain._pick_enemy()
	_check(brain._outmatched_here(), "alone against three enemy Voyagers it knows the fight is lost")
	_put(vesper, far + Vector3(0, 0, -16))
	_put(coil, far + Vector3(2, 0, -16))
	_put(brains["monolith"].champ, base + Vector3(-1.5, 0, 1.5))
	_put(brains["kite"].champ, base + Vector3(-1.5, 0, -1.5))
	await _frames(3)
	brain.enemy = brain._pick_enemy()
	_check(not brain._outmatched_here(), "with its team beside it against one enemy it stays")

	print("\n== Pressing")
	_put(brains["monolith"].champ, far)
	_put(brains["kite"].champ, far + Vector3(2, 0, 0))
	_put(ballast, far + Vector3(4, 0, -16))
	_put(vesper, base + Vector3(9.0, 0, 0))
	await _frames(3)
	brain.enemy = vesper
	glass.attack_target = null
	_check(not brain._try_press(1.0), "it leaves a healthy enemy 9 m away alone")
	vesper.start_recall()
	_check(vesper.is_recalling(), "the enemy starts a recall")
	glass.attack_target = null
	var went: bool = brain._try_press(1.0)
	_check(went, "it goes after an enemy recalling in the open")
	vesper.cancel_recall()
	vesper.hp = vesper.max_hp * 0.3
	glass.attack_target = null
	_check(brain._try_press(1.0), "it goes after a hurt enemy walking away")

	print("\n== Finishing")
	_put(vesper, base + Vector3(2.0, 0, 0))
	vesper.hp = 5.0
	vesper.shield = 0.0
	await _frames(2)
	brain.enemy = vesper
	_check(brain._can_finish(), "it knows an enemy at 5 health next to it dies to its next hits")
	vesper.hp = vesper.max_hp
	_check(not brain._can_finish(), "and that a full-health one does not")

	print("\n== Recalling")
	_check(brain._recall_clear_dist() >= brain.tune.recall_safe_dist, "in the open it wants %.0f m from an enemy before recalling" % brain.tune.recall_safe_dist)

	print("\n== Tuning switches")
	var was: bool = brain.tune.shove_when_free
	_check(BotTuning.override("shove_when_free", "0") and not brain.tune.shove_when_free, "--tune=shove_when_free=0 turns wave shoving off")
	_check(BotTuning.override("shove_when_free", "1") and brain.tune.shove_when_free, "--tune=shove_when_free=1 turns it on")
	brain.tune.shove_when_free = was


## A spot with no tower of either team near it, so towers stay out of the
## odds and the recall check.
func _open_spot(brain) -> Vector3:
	for x in range(-40, 41, 5):
		for z in [0, 8, -8, 16, -16]:
			var p := Vector3(x, 0, z)
			# On the deck: The Spire's walls push anyone off it back on.
			var clear := Game.flat_dist(Game.clamp_to_map(p), p) < 0.01
			for dx in [-10.0, 0.0, 10.0]:
				if brain._in_enemy_tower_range(p + Vector3(dx, 0, 0), 3.0):
					clear = false
			# Its own towers too: they count in the odds and cover a recall.
			for u in Game.units:
				if u is Tower and Game.flat_dist(u.global_position, p) <= u.attack_range + u.radius + 14.0:
					clear = false
			if clear:
				return p
	return Vector3.ZERO


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()
