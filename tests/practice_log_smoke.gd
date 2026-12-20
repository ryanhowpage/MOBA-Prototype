extends Node
## godot --headless --path . res://tests/practice_log_smoke.tscn

var _failures := 0


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	Game.picked_champion = null
	get_tree().change_scene_to_file("res://practice.tscn")
	for i in 6:
		await get_tree().process_frame
	var r := get_tree().current_scene as PracticeRange
	_check(_test(r), "all meter checks completed")
	print("%s: %d failure(s)" % ["FAILED" if _failures else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures else 0)


func _test(r: PracticeRange) -> bool:
	var m := r.meter
	var p := r.player
	var dummy: TrainingDummy = r.dummies[0]
	var fighter: TrainingDummy = r.dummies[TrainingDummy.Kind.FIGHTER]
	m.reset()
	dummy.take_damage(20.0, p, Unit.DMG_TRUE)
	_check(m.view_split("session")["true"] == 20.0, "real hit reaches the meter")
	AbilityRunner.hit(fighter, p, 40.0, fighter.abilities[TrainingDummy.BOLT.key])
	var taken := m.view_rows("taken")
	_check(not taken.is_empty() and taken[0][0] == fighter.unit_name + " - Training Bolt"
		and taken[0][1].energy > 0.0 and m.view_target("taken") == fighter.unit_name,
		"real Training Bolt records source, type and target")
	_check(m.view_total("session") == 20.0, "incoming damage stays separate")
	m.reset()
	var saved_time := Game.match_time
	# Fractional frame offset exercises floating-point window boundaries.
	var start := 0.001
	Game.match_time = start
	Unit.pending_source = "attack"
	Unit.pending_crit = Crits.ATTACK
	m.note_damage(p, dummy, 30.0, Unit.DMG_KINETIC)
	Unit.pending_crit = Crits.NONE
	Unit.pending_source = null
	Game.match_time = start + 2.0
	m.note_damage(p, fighter, 40.0, Unit.DMG_ENERGY)
	m.note_heal(p, p, 5.0)
	m.note_shield(p, p, 8.0)
	Game.match_time = start + 5.0
	m.note_damage(p, dummy, 15.0, Unit.DMG_TRUE)
	var rows := m.view_rows("session")
	_check(rows.size() == 2 and rows[0][1].damage == 55.0 and rows[0][1].hits == 2
		and rows[0][1].biggest == 40.0 and rows[1][1].crits == 1, "ranked source rows and crit")
	_check(m.view_split("session") == {"kinetic": 30.0, "energy": 40.0, "true": 15.0}
		and m.view_total("combo") == 85.0, "type totals and inclusive three-second gap")
	_check(m.view_target("session") == dummy.unit_name and m.view_heal_shield("combo") == 13.0,
		"top target by cumulative damage and support")
	_check(m.total_damage == 85.0 and m.total_heal == 5.0 and m.total_shield == 8.0
		and m.dps_now() == 17.0 and m.dps_total() == 17.0 and is_equal_approx(m.fight_seconds(), 5.0)
		and m.sorted_rows()[0][0] == PracticeLog.ATTACKS, "original panel API")
	_check(m.view_series("session", 5) == PackedFloat32Array([30, 0, 40, 0, 15]),
		"one-second buckets include both endpoints")
	_check(m.view_series("session", 2) == PackedFloat32Array([28, 6])
		and m.view_dps("session") == 17.0, "bucket DPS scales with duration")
	Game.match_time = start + 9.0
	m.note_heal(p, p, 1.0)
	_check(m.view_total("combo") == 85.0, "idle time preserves the last combo")
	m.note_damage(p, dummy, 9.0, Unit.DMG_TRUE)
	_check(m.view_total("combo") == 9.0 and m.view_seconds("combo") == 1.0
		and m.view_heal_shield("combo") == 0.0, "only damage starts a new combo")
	Game.match_time = start + 10.5
	_check(m.view_total("recent") == 64.0 and m.dps_now() == 1.8, "ten and five second windows")
	Game.match_time = start + 13.0
	_check(m.view_heal_shield("recent") == 1.0, "old heals and shields expire")
	m.reset()
	Game.match_time = start + 14.0
	m.note_heal(p, p, 10.0)
	Game.match_time = start + 26.0
	m.note_shield(p, p, 20.0)
	Game.match_time = start + 34.0
	m.note_damage(p, dummy, 200.0, Unit.DMG_TRUE)
	_check(m.view_dps("session") == m.dps_total() and m.view_seconds("session") == 1.0
		and m.view_heal_shield("session") == 30.0, "pre-hit healing stays outside session DPS")
	_check(m.view_dps("recent") == 200.0 and m.view_heal_shield("recent") == 20.0
		and m.view_series("recent", 2) == PackedFloat32Array([400, 0]), "pre-hit shield does not stretch graph")
	Game.match_time += 2.5
	m.note_heal(p, p, 7.0)
	_check(m.view_dps("combo") == 200.0 and m.view_heal_shield("combo") == 7.0,
		"post-hit healing does not extend combo DPS")
	Game.match_time += 9.0
	var empty := PackedFloat32Array([0, 0, 0, 0, 0])
	_check(m.view_series("recent", 5) == empty and m.view_heal_shield("recent") == 7.0,
		"support-only recent graph has no stale damage")
	Game.match_time += 2.0
	_check(m.view_total("recent") == 0.0 and m.view_series("recent", 5) == empty,
		"expired recent graph stays empty")
	m.reset()
	for i in PracticeLog.MAX_EVENTS + 1:
		m.note_damage(p, dummy, 1.0, Unit.DMG_KINETIC)
	_check(m._events.size() == 4000 and m.view_total("session") == 4001.0
		and m.view_rows("session")[0][1].hits == 4001, "bounded history keeps exact session rows")
	m.reset()
	_check(m.view_total("taken") == 0.0 and m.view_rows("recent").is_empty()
		and m.view_target("combo").is_empty() and m.rows.is_empty(), "reset clears all views")
	Game.match_time = saved_time
	return true
