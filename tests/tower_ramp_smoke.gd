extends Node
## Headless test for tower ramping shots on Voyagers and the splash at the
## cap (data/tower_rules.tres), on The Spire (3v3). Run from the project folder:
##   godot --headless --path . res://tests/tower_ramp_smoke.tscn
## 1. Shots in a row at Voyagers deal 100%, then +1 stack, up to the cap.
## 2. The ramp carries over when the tower switches to another Voyager.
## 3. It falls off after ramp_reset_shots shots at non-Voyagers, or
##    ramp_reset_time seconds without a Voyager shot.
## 4. A real bolt at the cap is bigger, carries the splash, hits a nearby
##    enemy Voyager and minion for splash_share, and misses one far away.
## 5. A bot standing next to a teammate a capped tower is shooting steps away.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_check_rules()
	await _run(3)
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _check_rules() -> void:
	print("\n== Tower rules")
	var r := TowerRules.get_rules()
	_check(r.resource_path == TowerRules.PATH, "rules load from data/tower_rules.tres")
	_check(is_equal_approx(r.ramp_mult(0), 1.0), "first shot: 100%")
	_check(is_equal_approx(r.ramp_mult(1), 1.0 + r.ramp_per_stack), "second shot: %d%%" % int(100 * r.ramp_mult(1)))
	_check(is_equal_approx(r.ramp_mult(9), r.ramp_mult(r.ramp_max_stage)), "capped at %d%%" % int(100 * r.ramp_mult(r.ramp_max_stage)))


## A shot's damage at `t` after the ramp moves for it (no projectile).
func _shot(tower, t) -> float:
	tower._advance_ramp(t)
	var d: float = tower._attack_damage_against(t)
	tower.shot_stage = -1
	return d


func _run(size: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	print("\n==== %s, %dv%d" % [MatchSetup.map_name(size), size, size])
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)
	var r := TowerRules.get_rules()
	var tower = null
	for u in Game.units:
		if is_instance_valid(u) and u is Tower and u.team == Game.TEAM_RED and u.alive and not u.is_recaptured:
			tower = u
			break
	_check(tower != null, "found a red tower")
	if tower == null:
		return
	# The test fires the tower's shots itself.
	tower.process_mode = Node.PROCESS_MODE_DISABLED
	var blue := []
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == Game.TEAM_BLUE:
			blue.append(u)
	var a = blue[0]
	var b = blue[1]
	var c = blue[2]
	var base: float = tower.attack_damage
	var dummy := Minion.new()
	dummy.configure("melee", Game.TEAM_BLUE)

	print("\n== Ramp")
	_check(is_equal_approx(_shot(tower, a), base), "shot 1 at a Voyager: %d" % int(base))
	_check(is_equal_approx(_shot(tower, a), base * r.ramp_mult(1)), "shot 2: %d" % int(base * r.ramp_mult(1)))
	_check(is_equal_approx(_shot(tower, a), base * r.ramp_mult(2)), "shot 3: %d" % int(base * r.ramp_mult(2)))
	_check(is_equal_approx(_shot(tower, a), base * r.ramp_mult(2)), "shot 4 stays at the cap")
	_check(tower.splash_ready(), "at the cap the next shot splashes")
	_check(is_equal_approx(_shot(tower, b), base * r.ramp_mult(2)), "switching to another Voyager keeps the ramp")

	print("\n== Falling off")
	var minion_dmg: float = _shot(tower, dummy)
	_check(not is_equal_approx(minion_dmg, base * r.ramp_mult(2)), "a minion shot doesn't use the ramp")
	_check(tower.ramp_stage() == r.ramp_max_stage, "one minion shot keeps the ramp")
	_check(is_equal_approx(_shot(tower, a), base * r.ramp_mult(2)), "and the next Voyager shot is still capped")
	for i in r.ramp_reset_shots:
		_shot(tower, dummy)
	_check(tower.ramp_stage() == 0, "%d minion shots in a row drop it" % r.ramp_reset_shots)
	_check(is_equal_approx(_shot(tower, a), base), "next Voyager shot is plain again")
	_shot(tower, a)
	_check(tower.ramp_stage() == 2, "built back up")
	tower._last_voyager_shot_at -= r.ramp_reset_time + 0.1
	_check(tower.ramp_stage() == 0, "%.0f s without a Voyager shot drops it" % r.ramp_reset_time)
	_check(is_equal_approx(_shot(tower, a), base), "next Voyager shot is plain again")
	dummy.free()

	print("\n== Splash bolt")
	# Clear the field around the tower, then line up a at the edge of its
	# range, b and a blue minion beside a, and c out of the splash.
	var dir: Vector3 = Vector3(1, 0, 0)
	var spot: Vector3 = tower.global_position + dir * (tower.attack_range - 1.0)
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			u.global_position = Vector3(0, 0, 0) if u.team == Game.TEAM_RED else u.global_position
	a.global_position = spot
	b.global_position = spot + Vector3(0, 0, r.splash_radius * 0.5)
	c.global_position = spot + Vector3(0, 0, -(r.splash_radius + 3.0))
	var m := Minion.new()
	m.configure("melee", Game.TEAM_BLUE)
	Game.world.add_child(m)
	m.global_position = spot + Vector3(0, 0, -r.splash_radius * 0.5)
	m.process_mode = Node.PROCESS_MODE_DISABLED
	for u in [a, b, c]:
		u.process_mode = Node.PROCESS_MODE_DISABLED
		u.hp = u.max_hp
		u.shield = 0.0
	await _frames(1)
	tower._last_voyager_shot_at = -100.0
	_shot(tower, a)
	_shot(tower, a)
	var hp_a: float = a.hp
	var hp_b: float = b.hp
	var hp_c: float = c.hp
	var hp_m: float = m.hp
	var shot_dmg: float = base * r.ramp_mult(r.ramp_max_stage)
	tower._release_attack(a)
	var bolt = null
	for n in Game.world.get_children():
		if n is Projectile and n.source == tower:
			bolt = n
	_check(bolt != null and bolt.ramp_stage == r.ramp_max_stage, "the bolt carries the cap stage")
	_check(bolt != null and is_equal_approx(bolt.splash_radius, r.splash_radius) and is_equal_approx(bolt.damage, shot_dmg),
		"and the splash (%.1f m) and %d damage" % [r.splash_radius, int(shot_dmg)])
	var until := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < until and is_instance_valid(bolt):
		await get_tree().process_frame
	await _frames(1)
	var want_a: float = tower.damage_after_resist(shot_dmg, a, Unit.DMG_ENERGY)
	var want_b: float = tower.damage_after_resist(shot_dmg * r.splash_share, b, Unit.DMG_ENERGY)
	_check(absf((hp_a - a.hp) - want_a) <= 2.0, "the target took the capped shot (%d, expected %d)" % [int(hp_a - a.hp), int(want_a)])
	_check(absf((hp_b - b.hp) - want_b) <= 2.0, "a Voyager beside it took the splash (%d, expected %d)" % [int(hp_b - b.hp), int(want_b)])
	_check(m.hp < hp_m, "a minion beside it took the splash too (%d)" % int(hp_m - m.hp))
	_check(is_equal_approx(c.hp, hp_c), "a Voyager out of the splash took nothing")
	m.queue_free()

	print("\n== Bots dodge the splash")
	for u in [a, b, c]:
		u.process_mode = Node.PROCESS_MODE_INHERIT
	tower._last_voyager_shot_at = Game.match_time
	tower.ramp_stacks = r.ramp_max_stage
	tower.attack_target = a
	b.global_position = spot + Vector3(0, 0, 1.0)
	var ai := BotAI.new()
	ai.champ = b
	get_tree().current_scene.add_child(ai)
	_check(ai._dodge_tower_splash(), "a bot beside the tower's target steps away")
	var dest = b.move_target
	_check(dest != null and Game.flat_dist(dest, a.global_position) > r.splash_radius, "to outside the splash")
	tower.ramp_stacks = 0
	_check(not ai._dodge_tower_splash(), "below the cap it stays put")
	ai.queue_free()
