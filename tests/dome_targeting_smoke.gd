extends Node3D
## Bivouac's Shelter Dome only takes damage: passives that heal per hit and
## single-target and bounce selectors must skip it (N19, N20). The pet still
## follows its owner's own attack onto the dome on purpose (bivouac_kit_smoke).
var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func unit(id: String, side: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), side)
	c.position = at
	add_child(c)
	c.set_process(false)
	return c


## A frozen melee minion: selectors that rank Voyagers first would pick a
## champion over the dome anyway, so the dome must compete with a minion.
func minion(side: int, at: Vector3) -> Minion:
	var m := Minion.new()
	m.configure("melee", side)
	add_child(m)
	m.position = at
	m.process_mode = Node.PROCESS_MODE_DISABLED
	return m


func dome_at(side: int, at: Vector3) -> ShelterDome:
	var d := ShelterDome.new()
	d.configure(side, 5.0, 100000.0, 60.0)
	d.ability = AbilityData.new()
	d.position = at
	add_child(d)
	d.set_process(false)
	return d


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var blue := Game.TEAM_BLUE
	var red := 1 - blue

	# N19: Ballast's Second Haul heals once per enemy hit; the dome is not one.
	var ballast := unit("ballast", blue, Vector3.ZERO)
	var victim := unit("glass", red, Vector3.RIGHT * 1.5)
	var p: PassiveData = ballast.data.passive
	check(p != null and p.effect == "cleave_heal", "Ballast's passive is Second Haul (cleave_heal)")
	ballast.hp = ballast.max_hp * 0.3
	var hp0 := ballast.hp
	ballast._fire_passive(p, victim)
	var heal_alone := ballast.hp - hp0
	var dome := dome_at(red, Vector3.RIGHT * 2.0)
	ballast.hp = hp0
	var dome_hp := dome.hp
	ballast._fire_passive(p, victim)
	check(is_equal_approx(ballast.hp - hp0, heal_alone), "Second Haul cleave near an enemy dome heals no more than without it")
	check(dome.hp < dome_hp, "Second Haul cleave still damages the dome")
	victim.position = Vector3.RIGHT * 40.0
	ballast.hp = hp0
	ballast._fire_passive(p, dome)
	check(is_equal_approx(ballast.hp, hp0), "Second Haul on the dome alone heals nothing")
	victim.position = Vector3.RIGHT * 1.5
	ballast.free()

	# N20: selectors pick the real enemy behind the dome. The dome sits
	# nearest every probe point; the minion is the only valid pick.
	var caster := unit("glass", blue, Vector3.ZERO)
	victim.position = Vector3.RIGHT * 40.0
	dome.position = Vector3.RIGHT * 1.0
	var mob := minion(red, Vector3.RIGHT * 2.5)

	# Goobler pet_leap target.
	check(AbilityRunner.pet_leap_target(caster, dome.position, 10.0) == mob, "pet_leap skips the dome for the enemy behind it")

	# Null's blink strike.
	var strike: AbilityData = AbilityData.new()
	strike.radius = 4.0
	strike.damage = 10.0
	var mob_hp := mob.hp
	dome_hp = dome.hp
	AbilityRunner._blink_strike(caster, strike)
	check(mob.hp < mob_hp and is_equal_approx(dome.hp, dome_hp), "blink strike hits the enemy, not the dome")

	# Hush E: blink_land_hit.
	var hush_e: AbilityData = AbilityData.new()
	hush_e.kind = "blink"
	hush_e.cast_range = 0.5
	hush_e.blink_land_hit = true
	hush_e.land_hit_radius = 4.0
	hush_e.damage = 10.0
	mob_hp = mob.hp
	dome_hp = dome.hp
	AbilityRunner.execute(caster, hush_e, Vector3.RIGHT * 0.5)
	check(mob.hp < mob_hp and is_equal_approx(dome.hp, dome_hp), "blink landing hit strikes the enemy, not the dome")
	caster.position = Vector3.ZERO

	# Cadence Carrier bounce pick.
	var carrier: AbilityData = AbilityData.new()
	carrier.cast_range = 10.0
	check(AbilityRunner.bounce_first(caster, dome.position, carrier) == mob, "Carrier bounce skips the dome")

	# Photon passive bounce.
	check(caster._bounce_target(dome.position, 4.0, []) == mob, "Photon bounce skips the dome")

	# Orrery W Align: planets pick the nearest real enemy.
	check(PlanetOrbiter._nearest_enemy(caster, dome.position, 4.0) == mob, "Orrery planets skip the dome")

	# Ricochet Coilgun crit bounce.
	var primary := unit("glass", red, Vector3.LEFT * 6.0)
	dome.position = primary.position + Vector3.RIGHT * 0.5
	mob.position = primary.position + Vector3.FORWARD * 2.0
	var coil := ItemData.new()
	mob_hp = mob.hp
	dome_hp = dome.hp
	caster.inventory._crit_bounce(coil, primary, 100.0)
	check(mob.hp < mob_hp and is_equal_approx(dome.hp, dome_hp), "Ricochet Coilgun bounce skips the dome")

	print("Dome targeting failures: ", failures)
	get_tree().quit(1 if failures else 0)
