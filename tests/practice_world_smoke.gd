extends Node
## godot --headless --path . res://tests/practice_world_smoke.tscn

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


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _range() -> PracticeRange:
	return get_tree().current_scene as PracticeRange


func _open() -> PracticeRange:
	get_tree().change_scene_to_file("res://practice.tscn")
	await _frames(6)
	return _range()


func _minions(team: int) -> Array:
	return Game.units.filter(func(u): return u is Minion and u.alive and u.team == team)


func _towers(team: int) -> Array:
	return Game.units.filter(func(u): return u is Tower and u.alive and u.team == team)


func _run() -> void:
	var r := await _open()
	var blue := Game.TEAM_BLUE
	var red := Game.TEAM_RED
	# Isolate the waves from other legal targets until the dive check.
	for d in r.dummies:
		d.set_process(false)
		d.global_position.z = 14.0
	r.player.global_position.z = -10.0
	r.spawn_wave_now()
	_check(_minions(blue).size() == 6 and _minions(red).size() == 6, "Two normal waves")
	var ally: Minion = _minions(blue)[0]
	var enemy: Minion = _minions(red)[0]
	var ax := ally.global_position.x
	var ex := enemy.global_position.x
	await _seconds(0.7)
	_check(ally.global_position.x > ax and enemy.global_position.x < ex, "Waves approach")
	r.set_freeze_minions(true)
	var spot := enemy.global_position
	await _seconds(0.5)
	_check(enemy.global_position == spot, "Freeze stops movement")
	r.set_freeze_minions(false)
	await _seconds(8.0)
	for team in [blue, red]:
		var wave := _minions(team)
		_check(wave.size() < 6 or wave.any(func(m): return m.hp < m.max_hp), "Wave took damage on team %d" % team)
	r.set_freeze_minions(true)
	enemy = _minions(red)[0]
	enemy.take_damage(100000.0, r.player, Unit.DMG_TRUE)
	_check(not enemy.alive, "Frozen minions can be last-hit")
	var gold := r.player.gold
	var xp := r.player.xp
	r.kill_all_minions()
	_check(_minions(blue).is_empty() and _minions(red).is_empty(), "Clear removes both teams")
	_check(r.player.gold == gold and r.player.xp == xp, "Clear pays no gold or XP")

	PracticeRange.wave_side = 1
	PracticeRange.wave_kind = 1
	r.spawn_wave_now()
	_check(_minions(blue).size() == 7 and _minions(red).is_empty(), "Ally-only cannon wave")
	r.kill_all_minions()
	PracticeRange.wave_side = 2
	PracticeRange.wave_kind = 2
	r.spawn_wave_now()
	_check(_minions(blue).is_empty() and _minions(red).size() == 7 and _minions(red)[0].is_super, "Enemy-only super wave")
	enemy = _minions(red)[0]
	enemy.global_position = Vector3.ZERO
	r.player.global_position = Vector3.RIGHT * 2.0
	await _frames()
	_check(enemy._pick_target() == r.player, "Player normally draws minion aggro")
	enemy.attack_target = r.player
	r.set_minions_ignore_you(true)
	_check(enemy.attack_target == null and enemy._pick_target() != r.player, "Ignore drops and excludes player")

	r._reset_world()
	r.set_auto_waves(true)
	await _seconds(2.0)
	_check(_minions(blue).is_empty(), "First wave waits")
	await _seconds(1.3)
	_check(_minions(blue).size() == 6, "First automatic wave after three seconds")
	r.set_clock_paused(true)
	var time := Game.match_time
	var frozen := r.clock_text()
	r.player.add_timed_stats("pause_fixture", {"armor": 5.0}, 0.2)
	var delay := r._wave_timer
	ally = _minions(blue)[0]
	spot = ally.global_position
	r.player.spell_cooldowns[0] = 3.0
	await _seconds(0.5)
	_check(Game.match_time > time and frozen == r.clock_text() and delay == r._wave_timer and spot == ally.global_position, "Pause stops clock, timer and minions")
	_check(not r.player.timed_stats.has("pause_fixture"), "timed buffs expire during pause")
	_check(r.player.spell_cooldowns[0] < 3.0, "Player continues during pause")
	r.set_clock_paused(false)
	r.fast_forward(30.0)
	_check(_minions(blue).size() == 12, "Second automatic wave after a full interval")
	r.kill_all_minions()
	r._wave_timer = 2.0
	r.fast_forward(10.0)
	_check(r._wave_count == 3 and r._wave_timer == 22.0, "Short skip counts the scheduled wave")
	_check(_minions(blue).any(func(m): return m.kind == "cannon"), "Short skip sends the third wave with a cannon")
	r._reset_world()
	r.set_auto_waves(true)
	r.fast_forward(35.0)
	_check(r._wave_count == 2 and r._wave_timer == 28.0 and _minions(blue).size() == 6, "Skip counts both boundaries and sends only the latest wave")
	r.set_clock_paused(true)
	var before := r._wave_count
	r.fast_forward(59.0)
	_check(r._wave_count == before + 1 and r._wave_timer == 28.0 and _minions(blue).size() == 6, "Paused skip counts full intervals without spawning")
	r._reset_world()
	r.spawn_wave_now()
	r.kill_all_minions()
	gold = r.player.gold
	r.fast_forward(300.0)
	_check(Game.match_time == 300.0 and r.clock_text() == "05:00" and r._wave_count == 11, "Skip five minutes and ten waves")
	var rules := Shop.rules()
	_check(r.player.gold == gold + floori(300.0 * rules.passive_gold / rules.passive_gold_interval), "Catch up passive gold")
	r.spawn_wave_now()
	_check(_minions(blue).any(func(m): return m.kind == "cannon"), "Wave twelve includes a cannon")
	PracticeRange.free_items = true
	gold = r.player.gold
	r.fast_forward(300.0)
	_check(r.player.gold == gold, "No catch-up with Free items")
	PracticeRange.free_items = false

	r._reset_world()
	r.set_freeze_minions(true)
	PracticeRange.wave_side = 1
	r.spawn_wave_now()
	r.set_practice_turrets(true)
	_check(_towers(blue).size() == 1 and _towers(red).size() == 1, "One turret per team")
	var tower: Tower = _towers(red)[0]
	ally = _minions(blue)[0]
	ally.global_position = tower.global_position + Vector3.LEFT * 3.0
	r.player.global_position = tower.global_position + Vector3.LEFT * 5.0
	r.player.stop()
	var dummy: TrainingDummy = r.dummies[0]
	dummy.global_position = tower.global_position + Vector3.LEFT * 4.0
	await _seconds(0.3)
	_check(tower.attack_target == ally, "Turret prioritizes the minion")
	var hp := r.player.hp
	dummy.take_damage(10.0, r.player, Unit.DMG_TRUE)
	await _seconds(0.4)
	_check(tower.attack_target == r.player, "Turret defends the dummy")
	await _seconds(1.6)
	_check(r.player.hp < hp, "Turret hits the diving player")
	r.set_turrets_never_die(true)
	tower.take_damage(100000.0, r.player, Unit.DMG_TRUE)
	_check(tower.alive and tower.hp == tower.max_hp, "Turret refills on lethal damage")

	r.set_clock_paused(true)
	r.set_minions_ignore_you(true)
	r.set_auto_waves(true)
	PracticeRange.wave_kind = 1
	r.restart()
	await _frames(8)
	r = _range()
	_check(PracticeRange.turrets_never_die and _towers(red).size() == 1 and _towers(blue).size() == 1, "Turrets restored")
	time = Game.match_time
	frozen = r.clock_text()
	await _seconds(0.5)
	_check(PracticeRange.clock_paused and Game.match_time > time and frozen == r.clock_text(), "Clock stays paused after reload")
	_check(PracticeRange.freeze_minions and PracticeRange.minions_ignore_you, "Minion settings restored")
	r.set_clock_paused(false)
	await _seconds(3.3)
	_check(_minions(blue).size() == 7 and _minions(red).is_empty(), "Automatic ally cannon wave restored")
	r._reset_world()
	_check(Game.is_processing() and r.clock_text() == "00:00" and _minions(blue).is_empty() and _towers(red).is_empty() and _towers(blue).is_empty(), "Reset clears the world and resumes time")
	r.set_clock_paused(true)
	get_tree().unload_current_scene()
	await _frames(6)
	_check(Game.is_processing(), "Leaving a paused scene releases the clock")
