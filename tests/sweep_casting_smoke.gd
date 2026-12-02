extends Node
## Headless regression test for the 2026-12-02 casting sweep fixes. Run:
##   godot --headless --path . res://tests/sweep_casting_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	await _run()
	_finish()


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _secs(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _ready_champ(c) -> void:
	for i in 40:
		c.gain_xp(c.xp_to_next())
	for k in c.ability_order:
		c.order_level_ability(k)


func _place(c, at: Vector3) -> void:
	c.global_position = at
	c._last_pos = at
	c.stop()


func _start_match(blue: Array, red: Array) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	setup.blue_team = blue
	setup.red_team = red
	Game.picked_champion = blue[0]
	Game.picked_team_size = blue.size()
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			_ready_champ(u)


func _run() -> void:
	await _start_match([load("res://data/shear.tres")], [load("res://data/glass.tres")])
	await _check_kill_reset_proc()
	await _start_match([load("res://data/meridian.tres")], [load("res://data/glass.tres")])
	await _check_grounded_recast()
	await _start_match([load("res://data/summit.tres"), load("res://data/bloom.tres")], [load("res://data/glass.tres"), load("res://data/coil.tres")])
	await _check_axe_drop_follows()


## N22: a kill landed by Molten Edge, procced by Molten Breach's own hit,
## still refreshes Molten Breach.
func _check_kill_reset_proc() -> void:
	print("\n== Molten Breach resets on a Molten Edge kill")
	var shear = _champ(Game.TEAM_BLUE, "shear.tres")
	var glass = _champ(Game.TEAM_RED, "glass.tres")
	_check(shear != null and glass != null, "Voyagers spawned")
	if shear == null or glass == null:
		return
	var spot := Vector3(-4, 0, 9)
	_place(shear, spot)
	_place(glass, spot + Vector3(2, 0, 0))
	var r: AbilityData = shear.abilities["R"].duplicate()
	r.damage = 0.5
	r.ad_ratio = 0.0
	r.ap_ratio = 0.0
	r.missing_hp_ratio = 0.0
	r.stun_duration = 0.0
	r.slow_pct = 0.0
	shear.cooldowns["R"] = 30.0
	glass.shield = 0.0
	glass.hp = 3.0
	AbilityRunner.hit(shear, glass, 0.5, r)
	_check(not glass.alive, "Molten Edge's proc finishes Glass")
	_check(shear.cooldowns["R"] == 0.0, "Molten Breach's cooldown is refreshed (%.1f s left)" % shear.cooldowns["R"])
	if not glass.alive:
		glass.revive_now()


## N29: Grounded blocks moving recasts without spending them, and a Grounded
## Waypoint recast leaves the Waypoint standing.
func _check_grounded_recast() -> void:
	print("\n== Grounded blocks moving recasts")
	var mer = _champ(Game.TEAM_BLUE, "meridian.tres")
	_check(mer != null, "Meridian spawned")
	if mer == null:
		return
	var spot := Vector3(-4, 0, 9)
	_place(mer, spot)
	mer.mana = mer.max_mana
	mer.cooldowns["W"] = 0.0
	_check(mer.cast("W", spot + Vector3(3, 0, 0)), "Waypoint placed")
	await _frames()
	var wp = mer._waypoint
	_check(wp != null and is_instance_valid(wp), "the Waypoint exists")
	_place(mer, spot + Vector3(0, 0, 6))
	mer.apply_grounded(1.0)
	_check(not mer.cast("W", spot), "a Grounded Meridian can't recast Waypoint")
	await _frames()
	_check(is_instance_valid(wp) and not wp.is_queued_for_deletion() and mer._waypoint == wp, "the Waypoint is still there")
	_check(mer._recast_until.get("W", 0.0) > Game.match_time, "the recast window stays open")
	_check(Game.flat_dist(mer.global_position, spot + Vector3(0, 0, 6)) < 0.5, "Meridian did not move")
	mer.grounded_time = 0.0
	_check(mer.cast("W", spot), "the recast works once Grounded ends")
	await _frames()
	_check(Game.flat_dist(mer.global_position, wp.global_position if is_instance_valid(wp) else spot + Vector3(3, 0, 0)) < 1.0, "Meridian jumps to the Waypoint")
	for kind in ["engage_dash", "reform", "pet_heel"]:
		var a: AbilityData = mer.abilities["Q"].duplicate()
		a.kind = kind
		var real: AbilityData = mer.abilities["Q"]
		mer.abilities["Q"] = a
		mer._recast_until["Q"] = Game.match_time + 3.0
		mer.apply_grounded(1.0)
		_check(not mer.can_cast("Q"), "Grounded blocks a %s recast" % kind)
		mer.grounded_time = 0.0
		_check(mer.can_cast("Q"), "the %s recast is ready again after Grounded" % kind)
		mer._recast_until.erase("Q")
		mer.abilities["Q"] = real



## N44: Axe Drop strikes where Summit stands when the wind-up ends, not
## where it started.
func _check_axe_drop_follows() -> void:
	print("\n== Axe Drop strikes where Summit is")
	var summit = _champ(Game.TEAM_BLUE, "summit.tres")
	var glass = _champ(Game.TEAM_RED, "glass.tres")
	var coil = _champ(Game.TEAM_RED, "coil.tres")
	_check(summit != null and glass != null and coil != null, "Voyagers spawned")
	if summit == null or glass == null or coil == null:
		return
	var spot := Vector3(-4, 0, 9)
	var moved := spot + Vector3(0, 0, 5)
	_place(summit, spot)
	_place(coil, spot + Vector3(1.5, 0, 0))
	_place(glass, moved + Vector3(1.5, 0, 0))
	for c in [glass, coil]:
		c.hp = c.max_hp
		c.shield = 0.0
	summit.mana = summit.max_mana
	summit.cooldowns["W"] = 0.0
	_check(summit.cast("W", spot + Vector3(5, 0, 0)), "Axe Drop cast")
	await _frames(1)
	_place(summit, moved)
	await _secs(0.5)
	_check(glass.hp < glass.max_hp, "the enemy in front of Summit's new spot is hit")
	_check(is_equal_approx(coil.hp, coil.max_hp), "the enemy at the old spot is not hit")
