extends Node
## Headless placement and live settings checks in the real Practice Range.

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
	Game.picked_champion = null
	get_tree().change_scene_to_file("res://practice.tscn")
	await _frames(6)
	var r := get_tree().current_scene as PracticeRange
	_check(r.dummies.size() == 5 and r.dummies[1].walks, "first visit has the original row")
	_check(is_equal_approx(r.dummies[1].move_speed, 2.6)
		and is_equal_approx(PracticeRange.dummy_defaults.move_speed, 2.6), "original strafe speed on row and placements")
	var at := Vector3(13, 0, 3)
	var config := {"kind": TrainingDummy.Kind.FIGHTER, "level": 9, "hp": 4100.0,
		"k_res": 70.0, "e_res": 45.0}
	var d := r.place_dummy(config, at)
	_check(d.team == Game.TEAM_RED and d.kind == TrainingDummy.Kind.FIGHTER and d.level == 9
		and d.max_hp == 4100 and d.armor == 70 and d.energy_resist == 45
		and d.home == at and d.global_position == at, "placed level 9 fighter has independent stats")
	d.gain_xp(100000.0)
	_check(d.level == 9, "nearby combat cannot change the configured level")
	var kinetic := d.take_damage(300.0, null, Unit.DMG_KINETIC)
	var energy := d.take_damage(300.0, null, Unit.DMG_ENERGY)
	_check(is_equal_approx(kinetic, Unit.mitigate(300, 70))
		and is_equal_approx(energy, Unit.mitigate(300, 45)), "both resists mitigate real damage")
	r.refill_dummy(d)
	_check(d.hp == 4100 and d.global_position == at, "refill leaves the target in place")
	var neighbor := r.place_dummy({}, at + Vector3.RIGHT)
	_check(r.dummy_near(at + Vector3.RIGHT * 0.8) == neighbor
		and r.dummy_near(at + Vector3.RIGHT * 0.8, 0.1) == null, "selection uses nearest and radius")
	r.remove_dummy(neighbor)
	_check(not Game.units.has(neighbor) and r.dummy_near(at) == d, "removal updates targeting immediately")
	var ally := r.place_dummy({"team": Game.TEAM_BLUE}, r.player.global_position + Vector3(2, 0, 1))
	var recipient = AbilityRunner.ally_target(r.player, ally.global_position, 10.0)
	ally.hp -= 400
	recipient.heal(100.0, r.player)
	recipient.grant_shield(120.0, 10.0, r.player)
	_check(recipient == ally and ally.hp > ally.max_hp - 400 and ally.shield > 0, "friendly heal and shield")
	r.set_dummy_settings(ally, {"kind": TrainingDummy.Kind.MOVING, "team": Game.TEAM_RED,
		"hp": 2250.0, "casts": true, "move_speed": 3.0})
	_check(ally.hp == 2250 and ally.walks and ally.move_speed == 3.0 and ally.casts and ally.team == Game.TEAM_RED
		and ally.overhead_name() == "Dummy: Moving", "live edit refills and switches team and kind")
	var start := ally.global_position
	await get_tree().create_timer(0.5).timeout
	_check(ally.global_position.distance_to(start) > 0.1 and ally.cooldowns[TrainingDummy.BOLT.key] > 0,
		"individual walking and casting")
	r.remove_all_dummies()
	await _frames()
	_check(r.dummies.is_empty() and r._dummy_hud.enemy == null, "empty range keeps HUD safe")
	r.restart()
	await _frames(8)
	r = get_tree().current_scene as PracticeRange
	_check(r.dummies.is_empty() and r._dummy_hud.enemy == null, "empty layout survives restart")
	PracticeRange.dummy_defaults.team = Game.TEAM_BLUE
	ally = r.place_dummy({}, Vector3(-9, 0, 0))
	d = r.place_dummy(config.merged({"team": Game.TEAM_RED}), at)
	r.copy_settings_to_all(r.dummy_settings(d))
	_check(ally.kind == TrainingDummy.Kind.STATIONARY and ally.team == Game.TEAM_BLUE
		and ally.level == 9 and ally.armor == 70 and ally.max_hp == 4100, "copy preserves kind and team")
	var saved := r.dummy_settings(d)
	# A fighter immediately walks back home, so check displacement on the stationary ally.
	ally.global_position += Vector3.RIGHT
	r.restart()
	await _frames(8)
	r = get_tree().current_scene as PracticeRange
	d = r.dummy_near(at)
	ally = r.dummy_near(Vector3(-8, 0, 0))
	_check(r.dummies.size() == 2 and d != null and d.home == at and ally != null
		and ally.home == Vector3(-9, 0, 0) and ally.global_position == Vector3(-8, 0, 0)
		and r.dummy_settings(d) == saved and r.dummies[0].team == Game.TEAM_BLUE, "restart keeps settings, home and position")
	r.set_dummy_toughness(50, 10.0)
	_check(d.max_hp == 20000 and d.armor == 50 and d.energy_resist == 50, "legacy controls respect settings limits")
	var edge := r.place_dummy({"hp": 1, "e_res": 999}, Vector3(500, 0, 0))
	_check(edge.home.x < 500 and edge.max_hp == 100 and edge.energy_resist == 300, "placement and stats clamp")
	for i in 13:
		r.place_dummy({}, Vector3(i, 0, -5))
	_check(r.dummies.size() == 16 and r.place_dummy({}, at) == null, "cap at 16")
	r.restore_default_row()
	_check(r.dummies.size() == 5 and r._dummy_hud.enemy == r.dummies[0], "restore the original row")
	r._reset_dummies_to_default()
	_check(PracticeRange.dummy_defaults == PracticeRange.DUMMY_BASE and r.dummies.size() == 5, "reset defaults")
