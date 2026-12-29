extends Node3D

const Held := preload("res://tests/held.gd")

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func reset() -> void:
	for child in get_children():
		child.free()
	Game.reset()
	Game.world = self
	Game.presentation = false
	Game.match_time = 100.0


func voyager(id: String, team := 0, x := 0.0) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	c.position.x = x
	add_child(c)
	c.set_process(false)
	c.level = 6
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.mana = c.max_mana
	return c


func parry() -> Champion:
	var eq := voyager("equinox")
	eq.parry_time = 1.5
	eq.parry_stun = 0.5
	return eq


func _ready() -> void:
	test_feedback()
	test_mirror()
	test_indirect()
	test_control()
	test_hauler()
	test_beacon()
	test_tether()
	test_ride()
	print("Unit interactions: %d failures" % failures)
	get_tree().quit(int(failures > 0))


func test_feedback() -> void:
	reset()
	var maker := voyager("mirage", 1, 30)
	var decoy := Decoy.spawn(voyager("glass", 1, 2), 1, 5)
	decoy.arm(maker, maker.abilities.W)
	var eq := parry()
	eq._release_attack(decoy)
	check(eq.hp < eq.max_hp and eq.parry_time > 0 and not maker.is_stunned(), "E24 Feedback bypasses Parry")


func test_mirror() -> void:
	reset()
	var eq := parry()
	var c := voyager("cordon", 1, 3)
	var ally := voyager("albedo", 1, 4)
	var syn := Synergies.new()
	add_child(syn)
	Game.synergies = syn
	Unit.pending_source = c.abilities.W
	ally.grant_shield(300, 5, c)
	Unit.pending_source = "attack"
	ally.take_damage(100, eq)
	check(eq.hp < eq.max_hp and eq.parry_time > 0 and not c.is_stunned() and Unit.pending_source == "attack", "E26 Mirror Wall preserves Parry and restores the attack source")
	Unit.pending_source = null


func test_indirect() -> void:
	reset()
	var eq := parry()
	var tank := voyager("rover", 1, 2)
	tank.inventory._reactive_pulse(load("res://data/items/reactive_ablative.tres"))
	check(eq.hp < eq.max_hp and eq.parry_time > 0 and not tank.is_stunned(), "E2 Reactive Ablative ignores Parry")
	for id in ["rail_strike", "supply_pod"]:
		reset()
		eq = parry()
		var caller := voyager("glass", 1, 60)
		var systems := TeamSystems.new()
		systems._calldown_impact({"buff": load("res://data/team_buffs/%s.tres" % id), "level": 1,
				"team": 1, "caller": caller, "point": Vector3.RIGHT, "stats": {}})
		systems.free()
		check(eq.hp < eq.max_hp and eq.parry_time > 0 and not caller.is_stunned(), "E2 Parry ignores " + id)
		eq.take_damage(10, caller)
		check(eq.parry_time == 0 and caller.is_stunned(), "E2 the next direct hit still triggers Parry")


func test_control() -> void:
	for id in ["mirage", "rover", "ballast"]:
		reset()
		var eq := parry()
		var caster := voyager(id, 1, 1)
		match id:
			"mirage":
				var decoy := Decoy.spawn(caster, 1, 5)
				decoy.arm(caster, caster.abilities.W)
			"rover":
				var anchor := caster.abilities.R.duplicate() as AbilityData
				anchor.delay = 0
				AbilityRunner.anchor(caster, anchor)
			"ballast":
				AbilityRunner._root_around(caster, caster.abilities.W)
		check(eq.parry_time == 0 and caster.is_stunned() and eq.taunt_time == 0 and eq.root_until <= Game.match_time, "E25 Parry blocks control from " + id)


func test_hauler() -> void:
	reset()
	var ship := SalvageHauler.new()
	ship.configure_hauler(900)
	add_child(ship)
	ship.take_damage(100, voyager("glass"))
	ship.knock_to(Vector3.RIGHT * 5, 20)
	check(not ship.knocked and ship.hp < ship.max_hp, "E27 Hauler takes damage but stays docked")


func test_beacon() -> void:
	reset()
	var beacon := SignalBeacon.new()
	beacon.configure(1, load("res://data/team_rules.tres"))
	add_child(beacon)
	beacon.apply_burn(10, 1, voyager("cinder"), Unit.DMG_ENERGY, "test")
	beacon.apply_stun(0.5)
	beacon._simulate(1)
	check(beacon.hp < beacon.max_hp and beacon.burn_time == 0 and beacon.stun_time == 0, "E28 beacon burn ticks and statuses expire")


func test_tether() -> void:
	for mode in ["stasis", "untargetable", "normal"]:
		reset()
		var roche := voyager("roche")
		var target := voyager("zerus", 1, 3)
		target.grant_shield(1000, 5)
		roche.cast("E", target.position)
		if mode == "stasis":
			target.enter_stasis(4)
		elif mode == "untargetable":
			target.targetable = false
		var before := target.shield
		RocheKit._tick_tether(roche, 1)
		if mode == "normal":
			check(target.shield < before and roche.roche_tether == target, "E45 normal Tidebind still drains")
		else:
			check(target.shield == before and roche.roche_tether == null, "E45 Tidebind breaks on " + mode)


func test_ride() -> void:
	if Held.out("stowaway"):
		return
	reset()
	var rider := voyager("stowaway")
	var carrier := Minion.new()
	carrier.configure("melee", rider.team)
	add_child(carrier)
	carrier.position = Vector3.RIGHT
	rider.hp = rider.max_hp / 2
	rider.add_heal_cut("full_eclipse@1", 1.0, 5.0)
	rider.cast("W", carrier.position)
	var before := rider.hp
	StowawayKit.tick(rider, 1)
	check(StowawayKit.stowed(rider) and rider.hp == before, "E47 Free Ride respects a full healing cut")
