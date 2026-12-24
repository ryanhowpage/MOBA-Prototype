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
	_case_1()
	_case_2()
	_case_8()
	_case_9()
	_case_10()
	_case_35()
	_case_7()
	_case_11()
	_case_36()
	_case_38()
	_case_39()
	_case_40()
	_case_41()
	_case_37()
	_case_6()
	_case_5()
	get_tree().quit(1 if failures else 0)


func _case_1() -> void:
	var c := _hero("astronaut")
	c.enter_stasis(1.0)
	c.start_recall()
	_check(not c.is_recalling(), "C1 Stasis blocks Recall")
	_step(c, 25)
	c.apply_stun(1.0)
	c.start_recall()
	_check(not c.in_stasis() and not c.is_recalling(), "C1 Stun blocks Recall")
	_step(c, 25)
	c.start_recall()
	_check(c.is_recalling(), "C1 Recall works after recovery")
	c.cancel_recall()
	c.beam_channel_left = 1.0
	c.start_recall()
	_check(not c.is_recalling(), "C1 A beam blocks Recall")


func _case_2() -> void:
	var c := _hero("shear")
	var systems := TeamSystems.new()
	systems.rules = load("res://data/team_rules.tres")
	Game.pool = TeamPool.new(systems.rules)
	Game.pool.store_cell(c.team, "signal", c)
	c.start_channel(1.0, "Planting", systems._finish_plant.bind(c))
	_step(c, 4)
	c.start_recall()
	_step(c, 200)
	_check(c.global_position == c.spawn_point and Game.pool.stored(c.team, "signal") == 1 and systems.beacons.is_empty() and not c.is_channeling(), "C2 Recall cancels planting and keeps the cell")
	Game.pool = null
	var drop := SalvageDrop.new()
	drop.rules = systems.rules
	add_child(drop)
	drop._finish(c)
	_check(not drop._taken, "C2 No distant pickups")
	systems.free()


func _case_8() -> void:
	for mode in ["recall", "channel", "beam"]:
		var c := _hero("quasar")
		c.grant_shield(100.0, 0.5)
		c.apply_slow(0.3, 0.5)
		c.parry_time = 0.5
		if mode == "recall":
			c.start_recall()
		elif mode == "channel":
			c.start_channel(3.0, "Picking up", Callable())
		else:
			c.beam_channel_left = 3.0
			c.beam_node = self
		_step(c, 15)
		_check(c.shield == 0.0 and c.slow_time <= 0.0 and c.parry_time <= 0.0, "C8 Timers during " + mode)


func _case_9() -> void:
	var c := _hero("shear")
	var k := _hero("parsec", 1)
	c.start_recall()
	c.apply_taunt(k, 1.0)
	_check(c.is_taunted() and not c.is_recalling(), "C9 Taunt interrupts Recall")
	var other := _hero("shear")
	other.start_channel(1.0, "Salvage", Callable())
	other.apply_taunt(k, 1.0)
	_check(not other.is_channeling(), "C9 Taunt interrupts pickup")
	var quiet := _hero("shear")
	quiet.start_recall()
	quiet.apply_silence(1.0)
	_check(quiet.is_silenced() and not quiet.is_recalling(), "Silence interrupts Recall")
	quiet.start_recall()
	_check(not quiet.is_recalling(), "Silence blocks Recall")


func _case_10() -> void:
	var c := _hero("shear")
	var foe := _hero("keel", 1, Vector3.RIGHT)
	c.order_attack(foe)
	_step(c, 2)
	_check(c.is_winding_up(), "C10 Started windup")
	foe.alive = false
	_step(c, 1)
	_check(not c.is_winding_up() and c._attack_cooldown == 0.0, "C10 Lost target refunds windup")


func _case_35() -> void:
	var c := _hero("cinder")
	var t := _hero("keel", 1)
	c.spell_drain = 0.5
	c.hp = 100.0
	var before := t.hp
	t.apply_burn(60.0, 0.5, c)
	t._tick_burn(0.5)
	_check(c.hp > 100.0 and is_equal_approx(c.hp - 100.0, (before - t.hp) * 0.5 * Champion.SPELL_DRAIN_AREA_SHARE), "C35 Burn heals at reduced drain rate")


func _case_7() -> void:
	var c := _hero("cinder")
	var t := _hero("equinox", 1)
	t.parry_time = 1.5
	t.parry_stun = 0.5
	t.apply_burn(10.0, 0.5, c)
	t._tick_burn(0.5)
	t.apply_item_burn(10.0, 0.5, c)
	t._tick_item_burn(0.5)
	_check(t.hp < t.max_hp and t.parry_time > 0.0 and not c.is_stunned(), "C7 Both burns leave Parry ready")


func _case_11() -> void:
	var c := _hero("lodestar", 0, Vector3(20, 0, 5))
	var ally := _hero("vesper", 0, c.position)
	c.heal_shield_power = 0.5
	var star := Construct.new()
	star.kind = "star"
	star.team = c.team
	star.caster = c
	star.ability = c.abilities["R"]
	star.amount = 120.0
	add_child(star)
	star.position = c.position
	star._tick()
	_check(is_equal_approx(ally.shield, 180.0) and is_equal_approx(c.shield, 120.0), "C11 North Star scales only on allies")
	star.free()


func _case_36() -> void:
	var c := _hero("shear")
	var dest := Vector3(-10, 0, -5)
	c.dashing = true
	c.order_attack_move(Vector3.RIGHT)
	c.order_move(dest)
	c.dashing = false
	c._tick_attack_move()
	_check(c.move_target == dest and c.attack_move_dest == null, "C36 Latest move runs after dash")


func _case_38() -> void:
	var c := _hero("albedo", 1)
	var src := _hero("astronaut")
	c.inventory.add(load("res://data/items/igniter_cell.tres"))
	var before := src.hp
	Unit.pending_source = src.abilities["Q"]
	Unit.pending_crit = Crits.SPELL
	c._after_hit(200.0, src, Unit.DMG_ENERGY)
	_check(src.hp < before and src.item_burn_time <= 0.0, "C38 Reflected energy does not ignite")
	_check(Unit.pending_source == src.abilities["Q"] and Unit.pending_crit == Crits.SPELL, "C38 Restore incoming hit")
	Unit.pending_source = null
	Unit.pending_crit = Crits.NONE


func _case_39() -> void:
	var c := _hero("astronaut")
	c.inventory.add(load("res://data/items/pathfinders_pouch.tres"))
	var pet := Unit.new()
	pet.is_pet = true
	pet.team = 1
	add_child(pet)
	var before := c.gold
	c.inventory.on_unit_died(pet, null)
	_check(c.gold == before and c.inventory.quest_gold == 0.0, "C39 Pets do not pay minion rewards")
	pet.free()


func _case_40() -> void:
	var c := _hero("keel")
	c.grant_shield(100.0, 1.0)
	c.apply_stun(1.0)
	c.apply_slow(0.3, 1.0)
	c.apply_grounded(1.0)
	c.enter_stasis(1.5)
	_step(c, 32)
	_check(not c.in_stasis() and not c.is_stunned() and not c.is_grounded() and c.slow_time <= 0.0, "C40 Control expires in stasis")
	_check(c.shield == 100.0, "C40 Preserve stasis shield")


func _case_41() -> void:
	var foe := _hero("vesper", 1, Vector3(6, 0, 0))
	for state in ["stun", "stasis", "root", "ground"]:
		var c := _hero("redshift")
		var a: AbilityData = c.abilities["R"]
		if state == "ground":
			c.apply_grounded(1.0)
			_check(not c.cast("R", foe.position), "C41 Cannot cast while grounded")
			continue
		if state == "stun":
			c.apply_stun(1.0)
		elif state == "stasis":
			c.enter_stasis(1.0)
		else:
			c.apply_root(1.0)
		AbilityRunner.light_delay_land(c, foe, a, 20.0, 0)
		_check((c.position.x > foe.position.x) == (state == "root"), "C41 Landing during " + state)


func _case_37() -> void:
	var c := _hero("astronaut")
	var lost := _hero("keel", 1, Vector3.RIGHT)
	c.passive_cooldown_left = 99.0
	c._release_attack(lost)
	lost.alive = false
	var next := _hero("keel", 1, Vector3.RIGHT)
	c.passive_cooldown_left = 0.0
	c._release_attack(next)
	for p in get_children():
		if p is Projectile and p.source == c:
			p._process(1.0)
	_check(next.slow_time > 0.0 and c._charged_bonus == 0.0, "C37 Lost shot cannot delay Charged Glove")


func _case_6() -> void:
	for id in ["shear", "astronaut"]:
		var c := _hero(id)
		var t := _hero("equinox", 1, Vector3.RIGHT)
		c.inventory.add(load("res://data/items/inertia_plating.tres"))
		c.inventory.add(load("res://data/items/arc_cartridge.tres"))
		c.inventory._momentum = 1.0
		if id == "shear":
			c.cast("W", t.position)
		t.parry_time = 1.5
		t.parry_stun = 0.5
		c._release_attack(t)
		for p in get_children():
			if p is Projectile and p.source == c:
				p._process(1.0)
		_check(c.is_stunned() and t.hp == t.max_hp and not t.is_stunned() and t.slow_time <= 0.0 and c._empower_landing.is_empty(), "C6 Block attack payload from " + id)
	for id in ["coil", "rime", "ballast"]:
		var c := _hero(id)
		var t := _hero("equinox", 1, Vector3.RIGHT)
		var p: PassiveData = c.data.passive
		c.passive_stacks = maxi(p.count, 1)
		c.attack_counter = maxi(p.count, 1) - 1
		c.passive_cooldown_left = 0.0
		t.parry_time = 1.5
		t.parry_stun = 0.5
		c._release_attack(t)
		_check(c.is_stunned() and t.hp == t.max_hp and t.slow_time <= 0.0, "C6 Block passive from " + id)


func _case_5() -> void:
	var c := _hero("ion")
	var t := _hero("equinox", 1, Vector3.RIGHT)
	t.parry_time = 1.0
	t.parry_stun = 0.5
	var landed := AbilityRunner.hit(c, t, 80.0, c.abilities["Q"])
	_check(not landed and c.is_stunned() and t.hp == t.max_hp and not t.is_stunned() and not t.is_slowed(), "C5 Ion cannot stun or slow through Parry")
	var coil := _hero("coil", 0, Vector3(30, 0, 0))
	t.position = coil.position + Vector3(3, 0, 0)
	t.parry_time = 1.0
	AbilityRunner._repulse(coil, coil.abilities["R"])
	_check(coil.is_stunned() and not t.knocked and not t.is_stunned(), "C5 Coil cannot displace through Parry")
