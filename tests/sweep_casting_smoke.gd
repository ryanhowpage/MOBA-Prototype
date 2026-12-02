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
