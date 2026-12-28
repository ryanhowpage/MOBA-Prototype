extends Node3D

var failures := 0


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)


func _hero(id: String, side := 0, pos := Vector3.ZERO) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), side)
	add_child(c)
	c.global_position = pos
	c.spawn_point = Vector3(-40, 0, 0)
	c.set_process(false)
	c.set_physics_process(false)
	for slot in c.ability_order:
		c.ranks[slot] = 1
		c._refresh_ability(slot)
	return c


func _step(c: Champion, ticks: int) -> void:
	for i in ticks:
		c._simulate(0.05)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	await get_tree().process_frame
	_freed_attacker()
	_case_43()
	_case_12()
	_case_13()
	_case_14()
	_case_42()
	get_tree().quit(1 if failures else 0)


func _freed_attacker() -> void:
	var monster := Monster.new()
	monster.team = Game.TEAM_NEUTRAL
	add_child(monster)
	var gone := Minion.new()
	var live := _hero("keel")
	monster._recent_attackers[gone] = Game.match_time
	monster._recent_attackers[live] = Game.match_time
	gone.free()
	monster._think(0.05)
	_check(monster.attack_target == live and monster._recent_attackers.size() == 1,
		"E123 Camp drops a freed attacker and keeps the live one")
	monster.free()
	live.free()


func _case_43() -> void:
	var c := _hero("goobler")
	var a := c.abilities["R"].duplicate() as AbilityData
	var normal := AbilityText.effect(a)
	_check("first basic attack on each enemy Voyager" in normal and "takedown" not in normal, "C43 One stun per Voyager on basic attacks")
	a.refresh_on_takedown = 8.0
	_check("A Voyager takedown resets the time left to 8 s." in AbilityText.effect(a), "C43 Accretion refreshes instead of adding time")


func _case_12() -> void:
	var target := _hero("keel", 0, Vector3(1.5, 0, 0))
	var sentinel := Monster.new()
	sentinel.configure(load("res://data/map/overclock_sentinel_camp.tres"), true)
	var ship := SalvageHauler.new()
	ship.configure_hauler(0.0)
	var beast := RelayBeast.new()
	beast.configure_beast(load("res://data/team_rules.tres"))
	for m in [sentinel, ship, beast]:
		add_child(m)
		m.home = Vector3.ZERO
		var delay: float
		if m == sentinel:
			sentinel._attacks_since_pulse = sentinel.camp_data.pulse_every - 1
			sentinel._on_attack_landed(target, 0.0)
			delay = sentinel.camp_data.pulse_delay
		elif m == ship:
			ship._on_damaged(100.0, target)
			ship.next_slam = Game.match_time + 0.1
			ship._simulate(0.05)
			delay = SalvageHauler.WINDUP
		else:
			beast._start_slam(target.position)
			delay = beast.rules.beast_slam_windup
		target.hp = target.max_hp
		m.apply_stun(1.5)
		var steps := roundi(delay / 0.05)
		for i in steps - 1:
			Game.match_time += 0.05
			m._simulate(0.05)
		_check(target.hp == target.max_hp, "C12 No early damage from " + m.unit_name)
		Game.match_time += 0.05
		m._simulate(0.05)
		_check(target.hp < target.max_hp and m.is_stunned(), "C12 Timely impact from " + m.unit_name)
		m.free()


func _case_13() -> void:
	var c := _hero("goobler")
	var p := Pet.new()
	p.setup(c, c.data.pet)
	add_child(p)
	var t := _hero("keel", 1, Vector3(7, 0, 0))
	p.start_leap(t, c.abilities["Q"])
	for i in 100:
		p._simulate(0.02)
		if p._leaping:
			break
	p._simulate(0.02)
	_check(p._leaping, "C13 Leap launched")
	p.heel_to_owner()
	_check(not p._leaping and p._leap_target == null, "C13 Return cancels the leap")
	for i in 100:
		if not p.knocked:
			break
		p._simulate(0.02)
	_check(not p.knocked and t.hp == t.max_hp and p._command_target == null, "C13 Returning home cannot ram the old target")
	p._leap_target = t
	p._leap_ability = c.abilities["Q"]
	p._land_leap()
	_check(t.hp == t.max_hp and t.slow_time <= 0.0 and p._command_target == null, "C13 No remote ram or chase")
	p.position = t.position - Vector3.RIGHT
	p._leap_target = t
	p._leap_ability = c.abilities["Q"]
	p._land_leap()
	_check(t.hp < t.max_hp and p._command_target == t, "C13 Nearby landing still rams")
	p.free()


func _case_14() -> void:
	var c := _hero("orrery", 0, Vector3(20, 0, 0))
	var ally := _hero("orrery", 0, c.position)
	var enemy := _hero("vesper", 1, c.position)
	c.set_meta("spin_ability", c.abilities["E"])
	ally.set_meta("spin_ability", ally.abilities["E"])
	var planets := PlanetOrbiter.grant(c, c, 4, 10.0)
	planets.append_array(PlanetOrbiter.grant(c, ally, 1, 10.0))
	planets[0]._contact()
	var after := enemy.hp
	Game.match_time += 0.59
	for p in planets:
		p._contact()
	_check(after < enemy.max_hp and enemy.hp == after, "C14 All hosts and planets share one hit interval")
	var other := PlanetOrbiter.grant(ally, ally, 1, 10.0)
	other[0]._contact()
	_check(enemy.hp < after, "C14 A second Orrery has an independent interval")
	after = enemy.hp
	Game.match_time += 0.02
	planets.back()._contact()
	_check(enemy.hp < after, "C14 Contact allowed again after 0.6 seconds")


func _case_42() -> void:
	var pos := Vector3(-20, 0, 0)
	var target := _hero("vesper", 1, pos + Vector3.RIGHT)
	var c := _hero("rime", 0, pos)
	var field := FieldEffect.new()
	var a := c.abilities["W"].duplicate() as AbilityData
	a.delay = 0.25
	a.duration = 3.0
	field.setup(c, 20.0, a)
	add_child(field)
	field.position = pos
	var trail := TrailZone.lay(c, pos, pos + 2.0 * Vector3.RIGHT, 3.0, 1.0, 0.0, 20.0, "burn", "")
	var flare := _hero("perihelion", 0, pos)
	flare.flare_time = 3.0
	flare.flare_tick = 0.0
	flare.flare_damage = 20.0
	flare.flare_ability = flare.abilities["W"]
	var quasar := _hero("quasar", 0, pos)
	quasar.beam_aim = target.position
	var beam := BeamEffect.new()
	beam.setup_channel(quasar, Vector3.RIGHT, 20.0, quasar.abilities["R"])
	beam.delay = 0.25
	beam.duration = 3.0
	add_child(beam)
	for effect in [field, trail, flare, beam]:
		var hits := 0
		for i in 26:
			var hp := target.hp
			if effect == flare:
				DuelKits.tick(flare, 0.125)
			elif not effect.is_queued_for_deletion():
				effect._process(0.125)
			if target.hp < hp:
				hits += 1
		var expected := 6 if effect == field or effect == flare else 12
		_check(hits == expected, "C42 %s deals %d ticks, expected %d" % [effect.name, hits, expected])
