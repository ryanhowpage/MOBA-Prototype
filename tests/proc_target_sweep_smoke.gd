extends Node3D
## Headless test for the 2026-12-02 sweep fixes around proc targets and hit
## bookkeeping. Run from the project folder:
##   godot --headless --path . res://tests/proc_target_sweep_smoke.tscn
## 1. Bivouac's Shelter Dome is not a proc target: Ballast's Second Haul
##    cleave doesn't hit or heal off it, and the single-target, bounce and pet
##    pickers (Hush blink strike, Null blink strike, Cadence bounce, Goobler
##    pet leap and pet focus, Ricochet Coilgun, Photon's mirror bounce) skip it
##    for a real enemy.
## 2. A pet or Mirage decoy that lands the killing blow on the Relay Gate
##    creature wins the gate for its owner's team.
## 3. An attack proc that deals damage of its own (Corvid's Flock Mark pop)
##    doesn't wipe the attack's crit, so crit lifesteal still applies.
## 4. A decoy's Feedback doesn't inherit the attacker's hit source or crit.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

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
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	return c


func dome(side: int, at: Vector3) -> ShelterDome:
	var d := ShelterDome.new()
	d.configure(side, 5.0, 600.0, 30.0)
	d.ability = AbilityData.new()
	d.position = at
	add_child(d)
	d.set_process(false)
	return d


func clear() -> void:
	for n in get_children():
		if n is Unit:
			n.queue_free()
			Game.units.erase(n)
	await get_tree().process_frame


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	await check_cleave()
	await check_pickers()
	await check_gate()
	await check_crit()
	await check_feedback()
	print("\n%s: %d failure(s)" % ["FAILED" if failures > 0 else "ALL PASSED", failures])
	get_tree().quit(1 if failures > 0 else 0)


func check_cleave() -> void:
	print("== Second Haul")
	var b := unit("ballast", Game.TEAM_BLUE, Vector3.ZERO)
	var target := unit("glass", Game.TEAM_RED, Vector3.RIGHT * 2.0)
	var p: PassiveData = b.data.passive
	check(p != null and p.effect == "cleave_heal", "Ballast's passive is Second Haul (cleave_heal)")
	b.hp = b.max_hp * 0.3
	b._fire_passive(p, target)
	var solo := b.hp - b.max_hp * 0.3
	var d := dome(Game.TEAM_RED, Vector3.RIGHT * 3.0)
	b.hp = b.max_hp * 0.3
	target.hp = target.max_hp
	b._fire_passive(p, target)
	var with_dome := b.hp - b.max_hp * 0.3
	check(is_equal_approx(d.hp, d.max_hp), "the cleave doesn't hit an enemy Shelter Dome (dome hp %.0f/%.0f)" % [d.hp, d.max_hp])
	check(solo > 0.0 and is_equal_approx(with_dome, solo), "the dome doesn't add a heal stack (%.1f vs %.1f)" % [with_dome, solo])
	await clear()


func check_pickers() -> void:
	print("== Target pickers")
	var c := unit("hush", Game.TEAM_BLUE, Vector3.ZERO)
	var point := Vector3.RIGHT * 6.0
	var d := dome(Game.TEAM_RED, point)
	var foe := unit("glass", Game.TEAM_RED, point + Vector3.RIGHT * 2.5)
	check(AbilityRunner.pet_leap_target(c, point, 12.0) == foe, "pet leap picks the Voyager, not the dome")
	check(AbilityRunner._bounce_pick(c, point, 12.0, c.global_position, []) == foe, "Cadence bounce picks the Voyager, not the dome")
	check(c._bounce_target(point, 6.0, []) == foe, "mirror bounce picks the Voyager, not the dome")
	# Against a non-Voyager the Voyager-first bias doesn't hide the dome.
	foe.is_champion = false
	check(c._bounce_target(point, 6.0, []) == foe, "mirror bounce picks a non-Voyager enemy over a closer dome")
	# Null-style blink strike: hits the nearest enemy in radius, Voyagers first.
	var strike := AbilityData.new()
	strike.damage = 50.0
	strike.radius = 10.0
	foe.hp = foe.max_hp
	c.global_position = point + Vector3.LEFT * 1.0
	AbilityRunner._blink_strike(c, strike)
	check(foe.hp < foe.max_hp, "Null's blink strike hits a non-Voyager enemy, not the closer dome")
	foe.is_champion = true
	# Hush's blink: hits the nearest enemy where it lands.
	var blink: AbilityData = null
	for k in c.abilities:
		if c.abilities[k].blink_land_hit:
			blink = c.abilities[k]
	check(blink != null, "Hush has a blink_land_hit ability")
	if blink != null:
		var land := blink.duplicate()
		land.land_hit_radius = 4.0
		c.global_position = point + Vector3.LEFT * minf(land.cast_range, 3.0)
		foe.global_position = point + Vector3.RIGHT * 1.5
		foe.hp = foe.max_hp
		AbilityRunner.execute(c, land, point)
		check(foe.hp < foe.max_hp and is_equal_approx(d.hp, d.max_hp), "Hush's blink strike hits the Voyager, not the dome it landed on")
	# Ricochet Coilgun: crit bounce to the nearest other enemy.
	var it := Shop.get_item("ricochet_coilgun")
	check(it != null, "Ricochet Coilgun loads")
	if it != null:
		var first := unit("glass", Game.TEAM_RED, point + Vector3.LEFT * 2.0)
		foe.global_position = point + Vector3.RIGHT * 1.0
		foe.hp = foe.max_hp
		c.inventory._crit_bounce(it, first, 100.0)
		check(foe.hp < foe.max_hp and is_equal_approx(d.hp, d.max_hp), "Ricochet Coilgun bounces to the Voyager, not the dome")
	await clear()


func check_gate() -> void:
	print("== Relay Gate kill credit")
	var c := unit("goobler", Game.TEAM_RED, Vector3.ZERO)
	var pet := Pet.new()
	pet.team = Game.TEAM_RED
	pet.is_pet = true
	pet.owner_champ = c
	check(TeamSystems.gate_winner(c) == Game.TEAM_RED, "a Voyager's kill wins the gate for its team")
	check(TeamSystems.gate_winner(pet) == Game.TEAM_RED, "a pet's kill wins the gate for its owner's team")
	var decoy := Decoy.new()
	decoy.team = Game.TEAM_RED
	decoy.maker = c
	check(TeamSystems.gate_winner(decoy) == Game.TEAM_RED, "a decoy's kill wins the gate for its maker's team")
	check(TeamSystems.gate_winner(null) == -1, "no killer wins nothing")
	pet.free()
	decoy.free()
	await clear()


func check_crit() -> void:
	print("== Crit survives attack procs")
	var c := unit("corvid", Game.TEAM_BLUE, Vector3.ZERO)
	var target := unit("ballast", Game.TEAM_RED, Vector3.RIGHT * 2.0)
	var p: PassiveData = c.data.passive
	check(p != null and p.trigger == "flock_mark", "Corvid's passive is Flock Mark")
	c.inventory.add(Shop.get_item("crimson_scope"))
	c.recalculate_stats()
	var mult: float = c.inventory.crit_lifesteal_mult()
	check(mult > 1.0, "Crimson Scope raises crit lifesteal (x%.2f)" % mult)
	c.lifesteal = 0.1
	c.surge_time = 0.0
	c.max_hp = 5000.0
	c.hp = 100.0
	target.flock_by = c
	target.flock_stacks = p.count
	target.flock_time = p.duration
	var was = Unit.pending_source
	Unit.pending_source = "attack"
	Unit.pending_crit = Crits.ATTACK
	var dealt: float = target.take_damage(100.0, c, Unit.DMG_KINETIC)
	Unit.pending_crit = Crits.NONE
	var before := c.hp
	c._on_attack_landed(target, dealt)
	Unit.pending_source = was
	var healed := c.hp - before
	check(target.flock_stacks == 0, "the attack popped Flock Mark")
	check(is_equal_approx(healed, dealt * 0.1 * mult), "crit lifesteal still applies after the pop (healed %.2f, expected %.2f)" % [healed, dealt * 0.1 * mult])
	await clear()


func check_feedback() -> void:
	print("== Decoy Feedback")
	var maker := unit("ballast", Game.TEAM_BLUE, Vector3.ZERO)
	var attacker := unit("glass", Game.TEAM_RED, Vector3.RIGHT * 3.0)
	var decoy := Decoy.new()
	decoy.team = Game.TEAM_BLUE
	decoy.max_hp = 1000.0
	decoy.hp = 1000.0
	decoy.position = Vector3.RIGHT * 1.0
	add_child(decoy)
	decoy.set_process(false)
	decoy.maker = maker
	decoy.feedback = 10.0
	decoy.feedback_interval = 1.0
	maker._last_hit_crit = false
	var was = Unit.pending_source
	Unit.pending_source = "attack"
	Unit.pending_crit = Crits.ATTACK
	var hp_before := attacker.hp
	decoy.take_damage(50.0, attacker, Unit.DMG_KINETIC)
	var src_after = Unit.pending_source
	var crit_after := Unit.pending_crit
	Unit.pending_source = was
	Unit.pending_crit = Crits.NONE
	check(attacker.hp < hp_before, "Feedback hits the attacker")
	check(not maker._last_hit_crit, "Feedback doesn't count as the maker's critical attack")
	check(src_after is String and src_after == "attack" and crit_after == Crits.ATTACK, "the attacker's hit source and crit are restored after Feedback")
	await clear()
