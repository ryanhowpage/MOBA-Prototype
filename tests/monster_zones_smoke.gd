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
	_case_43()
	_case_12()
	get_tree().quit(1 if failures else 0)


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
