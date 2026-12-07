extends Node
## Headless test for the 5v5 team buffs. Run from the project folder:
##   godot --headless --path . res://tests/team_buffs_smoke.tscn
## Checks the four buffs load in order, cost 400 paid pool first, only one
## runs per team at a time, each has a cooldown after it ends, and each does
## its job: Overcharge (attack speed and haste), Shield Lattice (shields and
## sturdier towers), Relay Sweep (map reveal, then wards only) and Reinforced
## Wave (the next 3 waves are stronger). Exits 1 on any failure.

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


func _start_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)


## Jumps the match clock forward (buff timers run on match time).
func _skip(seconds: float) -> void:
	Game.match_time += seconds
	await _frames(2)


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


func _run() -> void:
	await _start_match()
	var ts: TeamSystems = Game.team_systems
	var me: Champion = Game.player
	var pool: TeamPool = Game.pool
	var cost: int = Game.rules.buff_cost
	var blue := Game.TEAM_BLUE
	var red := Game.TEAM_RED
	var allies: Array = Game.units.filter(func(u): return u.is_champion and u.team == blue)
	var foes: Array = Game.units.filter(func(u): return u.is_champion and u.team == red)
	var foe: Champion = foes[0]

	print("\n== Buying")
	var ids := ts.buffs.map(func(b): return b.id)
	_check(ids == ["overcharge", "shield_lattice", "relay_sweep", "reinforced_wave"], "four buffs, in F5..F8 order (%s)" % [ids])
	me.gold = 0
	pool.gold[blue] = 0.0
	var over := ts.buff_by_id("overcharge")
	var why := ts.activate_buff(me, over)
	_check(why != "" and ts.active_buff[blue] == null, "no gold: refused (%s)" % why)
	pool.gold[blue] = 300.0
	me.gold = 250
	why = ts.activate_buff(me, over)
	_check(why == "" and ts.active_buff[blue] == over, "Overcharge starts")
	_check(pool.available(blue) == 0 and me.gold == 150, "costs %d: pool first (300), then own gold (100) -> pool %d, gold %d" % [cost, pool.available(blue), me.gold])

	print("\n== Overcharge")
	var other: Champion = allies[1]
	var base_as: float = other.data.attack_speed
	_check(is_equal_approx(other.attack_speed, minf(Champion.MAX_ATTACK_SPEED, base_as * 1.1)) and other.ability_haste >= 10.0, "allies get +10%% attack speed and +10 haste (%.3f -> %.3f, haste %.0f)" % [base_as, other.attack_speed, other.ability_haste])
	_check(is_equal_approx(foe.attack_speed, foe.data.attack_speed), "enemies don't")
	pool.gold[blue] = 2000.0
	why = ts.activate_buff(me, ts.buff_by_id("shield_lattice"))
	_check(why != "" and ts.active_buff[blue] == over, "a second buff is blocked while one runs (%s)" % why)
	await _skip(61.0)
	_check(ts.active_buff[blue] == null, "Overcharge ends after 60 s")
	_check(is_equal_approx(other.attack_speed, base_as) and other.ability_haste < 10.0, "stats return to normal")
	why = ts.activate_buff(me, over)
	_check(why != "" and ts.buff_cooldown_left(blue, over) > 170.0, "Overcharge is on its own 3 min cooldown (%s)" % why)

	print("\n== Shield Lattice")
	var tower: Tower = null
	for u in Game.units:
		if u is Tower and u.team == blue:
			tower = u
			break
	var hp0: float = tower.hp
	tower.take_damage(100.0, null)
	var plain: float = hp0 - tower.hp
	for c in allies:
		c.shield = 0.0
	var lattice := ts.buff_by_id("shield_lattice")
	why = ts.activate_buff(me, lattice)
	_check(why == "", "a different buff can start once the first has ended")
	var want: float = 150.0 + 15.0 * (other.level - 1)
	_check(is_equal_approx(other.shield, want) and me.shield > 0.0, "every ally gets a 150 + 15/level shield (%.0f)" % other.shield)
	_check(foe.shield < 1.0, "enemies don't")
	hp0 = tower.hp
	tower.take_damage(100.0, null)
	var lat: float = hp0 - tower.hp
	_check(is_equal_approx(lat, plain * 0.75), "allied towers take 25%% less damage (%.1f vs %.1f)" % [lat, plain])
	await _skip(61.0)
	hp0 = tower.hp
	tower.take_damage(100.0, null)
	_check(is_equal_approx(hp0 - tower.hp, plain), "tower damage back to normal after it ends")

	print("\n== Relay Sweep")
	var far := Vector3(40, 0, -40)
	_put(foe, far)
	for c in foes:
		if c != foe:
			_put(c, far + Vector3(2, 0, 0))
	var ward_item: ItemData = load("res://data/items/scout_ward.tres")
	var ward := Ward.new()
	ward.configure(red, foe, ward_item)
	Game.world.add_child(ward)
	ward.global_position = far + Vector3(-3, 0, 3)
	await _frames(3)
	_check(not Game.can_see(blue, foe) and not Game.can_see(blue, ward), "a distant enemy and their ward start hidden")
	why = ts.activate_buff(me, ts.buff_by_id("relay_sweep"))
	await _frames(2)
	_check(why == "" and Game.can_see(blue, foe) and Game.can_see(blue, ward), "Relay Sweep reveals the whole map and wards")
	await _skip(9.0)
	_check(not Game.can_see(blue, foe), "the map reveal ends after 8 s")
	_check(Game.can_see(blue, ward), "wards stay revealed")
	await _skip(52.0)
	_check(not Game.can_see(blue, ward), "ward reveal ends after 60 s")

	print("\n== Reinforced Wave")
	var main := get_tree().current_scene
	main._wave_timer = 9999.0  # no natural waves mixed in
	why = ts.activate_buff(me, ts.buff_by_id("reinforced_wave"))
	_check(why == "" and ts.reinforced_waves[blue] == 3, "Reinforced Wave queues 3 waves")
	ts.siege_until[blue] = Game.match_time + 10.0
	var siege_wave := {}
	_check(ts.take_reinforced_wave(blue, siege_wave) and ts.reinforced_waves[blue] == 3, "siege waves preserve purchased wave charges")
	ts.siege_until[blue] = 0.0
	var seen := {}
	for u in Game.units:
		seen[u.get_instance_id()] = true
	var waves_ok := []
	var red_reinforced := 0
	for i in 4:
		main._spawn_wave()
		await get_tree().create_timer(main.SPAWN_STAGGER * 8 + 0.5).timeout
		var n := 0
		var r := 0
		for u in Game.units:
			if u is Minion and not seen.has(u.get_instance_id()):
				seen[u.get_instance_id()] = true
				if u.team == blue:
					n += 1
					if u.is_reinforced:
						r += 1
				elif u.is_reinforced:
					red_reinforced += 1
		waves_ok.append(n > 0 and r == (n if i < 3 else 0))
	_check(waves_ok == [true, true, true, true], "the next 3 blue waves come out reinforced, the 4th doesn't (%s)" % [waves_ok])
	_check(red_reinforced == 0, "red's waves don't")
	var m: Minion = null
	for u in Game.units:
		if u is Minion and u.is_reinforced and u.kind == "melee":
			m = u
			break
	var plain_m := Minion.new()
	plain_m.configure("melee", blue)
	_check(m != null and is_equal_approx(m.max_hp, plain_m.max_hp * 1.3) and is_equal_approx(m.attack_damage, plain_m.attack_damage * 1.3), "reinforced minions have +30% health and damage")
	plain_m.free()
