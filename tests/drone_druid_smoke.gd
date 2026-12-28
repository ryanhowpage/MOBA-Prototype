extends Node3D

var failed := 0

func check(result: bool, label: String) -> void:
	if not result:
		failed += 1
	print(("PASS " if result else "FAIL ") + label)

func voyager(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	return c

func minions() -> Array:
	return get_children().filter(func(n): return n is Minion)

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := voyager("drone_druid", Game.TEAM_BLUE)
	var foe := voyager("glass", Game.TEAM_RED)
	foe.position = Vector3.RIGHT * 8
	c.max_mana = 10000.0
	c.mana = c.max_mana
	var spot := Game.clamp_to_map(Vector3(40, 0, 30))
	check(c.ranks.Q == 0 and c.can_cast("Q"), "Brood Shift (Q) is free to use at level one")
	check(c.ranks.R == 0 and not c.can_cast("R"), "spawns (R) need an R rank")
	for key in ["Q", "W", "E"]:
		c.ranks[key] = 2
		c._refresh_ability(key)
	c.ranks.R = 1
	c._refresh_ability("R")
	for i in 3:
		check(c.druid_brood == i and c.abilities.R.brood_slot == i + 1, "active brood and R agree")
		check(c.can_cast("R") and c.cast("R", spot), "each brood has an independent spawn")
		var m: Minion = minions().back()
		check(m.kind == DroneDruidKit.KINDS[i] and m.position == spot and m.druid_spawn_owner == c, "global spawn kind, point and owner")
		var plain := Minion.new()
		plain.configure(m.kind, c.team)
		check(is_equal_approx(m.max_hp, plain.max_hp * 1.25 * 1.1) and is_equal_approx(m.attack_damage, plain.attack_damage * 1.2 * 1.1) and m.xp_value == plain.xp_value, "R rank and Q Brood Maturity scale spawns and keep XP")
		plain.free()
		m.position = Vector3.RIGHT * 3
		var hauler: AlliedHauler
		if i == 2:
			hauler = AlliedHauler.new()
			hauler.configure_ship(c.team, 4500.0)
			add_child(hauler)
			hauler.position = Vector3.RIGHT * 4
			var claw = SpellRunner.claw_target(foe, hauler.position, 15.0)
			check(claw is Minion and claw != hauler, "Salvage Claw skips the enemy Hauler and selects a nearby lane minion")
		c.cooldowns.W = 0.0
		c.cooldowns.E = 0.0
		check(c.cast("W", c.position) and c.cast("E", foe.position), "active brood buffs and focus cast")
		check(m.druid_focus_target == foe and m._attack_damage_against(foe) > m.attack_damage, "focus chooses the Voyager and augments attacks")
		if i == 0:
			check(m.druid_buff_hp > 0.0, "Thornhide grants health")
		elif i == 1:
			check(m.current_attack_speed() > m.attack_speed, "Stinger Frenzy grants attack speed")
		else:
			check(m.druid_claim_owner == c and m.shield > 0.0, "Commandeer claims and Bombard shields cannon")
			check(hauler.druid_claim_owner == null and hauler.shield == 0.0 and hauler.druid_focus_target == null, "Commandeer and Bombard leave the allied Hauler alone")
			var bot := BotAI.new()
			bot.champ = foe
			foe.set_spells([load("res://data/spells/salvage_claw.tres")])
			foe.attack_target = hauler
			hauler.hp = 1.0
			check(foe.can_use_spell(0) and not bot._try_spells(1.0) and foe.spell_cooldown(0) == 0.0, "a bot attacking a low-health Hauler saves Salvage Claw")
			bot.free()
			foe.attack_target = null
			c.mana = 0.0
			c._on_any_unit_died(hauler, null)
			check(c.mana == 0.0 and c.druid_mana_ready <= Game.match_time, "a Hauler death does not trigger Hive Tending mana")
			hauler.free()
		var w: float = c.cooldowns.W
		var e: float = c.cooldowns.E
		c.cooldowns.Q = 0.0
		check(c.cast("Q", c.position), "Brood Shift cycles")
		check(c.cooldowns.W == w and c.cooldowns.E == e, "W and E share cooldowns across broods")
	check(c.druid_brood == 0 and c.cooldowns.R > 0.0, "returning to Bramble restores its spawn cooldown")
	var old: float = c.druid_q_cooldowns[1]
	var melee: Minion = minions()[0]
	melee.hp /= 2.0
	var hp0 := melee.hp
	var speed0 := melee.current_move_speed()
	DroneDruidKit.tick(c, 0.25)
	check(melee.hp == hp0 and melee.current_move_speed() == speed0 and melee.druid_tended_until <= Game.match_time, "Hive Tending no longer heals or speeds up nearby minions")
	check(c.druid_q_cooldowns[1] < old, "inactive spawn cooldown ticks")
	# Brood Shift passive: current-brood minions nearby take 15% less Voyager damage at Q rank 2.
	var off_brood: Minion = minions()[1]
	off_brood.position = c.position + Vector3.LEFT
	melee.position = c.position + Vector3.RIGHT
	DroneDruidKit.tick(c, 0.25)
	check(melee.druid_guard_until > Game.match_time and is_equal_approx(melee.druid_guard_pct, 0.15), "Brood Shift guards nearby current-brood minions")
	check(off_brood.druid_guard_until <= Game.match_time, "other broods' minions are not guarded")
	var hp_g := melee.hp
	melee.take_damage(100.0, foe, Unit.DMG_TRUE)
	check(is_equal_approx(hp_g - melee.hp, 85.0), "guarded minion takes 15%% less damage from a Voyager (took %.1f)" % (hp_g - melee.hp))
	hp_g = melee.hp
	melee.take_damage(10.0, off_brood, Unit.DMG_TRUE)
	check(is_equal_approx(hp_g - melee.hp, 10.0), "the guard ignores damage from non-Voyagers")
	melee.hp = hp0
	# Death mana is rate-limited across the whole wave.
	c.mana = 0.0
	c._on_any_unit_died(melee, null)
	c._on_any_unit_died(melee, null)
	check(is_equal_approx(c.mana, 0.01 * c.max_mana), "one mana restoration per second")
	# Hive Tending gold: a full wave of allied minions near him, each landing a kill.
	var wave: Array = []
	for i in 8:
		var ally := Minion.new()
		ally.configure(DroneDruidKit.KINDS[i % 3], c.team)
		add_child(ally)
		ally.global_position = c.global_position + Vector3(float(i) - 3.5, 0, 2)
		wave.append(ally)
	var gold0: int = c.gold
	for ally in wave:
		var prey := Minion.new()
		prey.configure("melee", Game.TEAM_RED)
		add_child(prey)
		prey.global_position = ally.global_position + Vector3.FORWARD
		prey.take_damage(prey.hp + 99999.0, ally, Unit.DMG_TRUE)
		check(not prey.alive, "an allied minion's hit kills the enemy minion")
	check(c.gold - gold0 == 80, "a full wave's kills near him pay 10 gold each (got %d)" % (c.gold - gold0))
	var far := Minion.new()
	far.configure("melee", c.team)
	add_child(far)
	far.global_position = c.global_position + Vector3.RIGHT * 16
	var far_prey := Minion.new()
	far_prey.configure("melee", Game.TEAM_RED)
	add_child(far_prey)
	far_prey.global_position = far.global_position + Vector3.RIGHT
	gold0 = c.gold
	far_prey.take_damage(far_prey.hp + 99999.0, far, Unit.DMG_TRUE)
	check(not far_prey.alive and c.gold == gold0, "kills by allied minions beyond 15 m pay nothing")
	var enemy_killer := Minion.new()
	enemy_killer.configure("melee", Game.TEAM_RED)
	add_child(enemy_killer)
	enemy_killer.global_position = c.global_position + Vector3.LEFT
	c._on_any_unit_died(wave[0], enemy_killer)
	check(c.gold == gold0, "enemy minion kills near him pay nothing")
	var decoy := SignalBeacon.new()
	decoy.team = Game.TEAM_RED
	c._on_any_unit_died(decoy, wave[1])
	check(c.gold == gold0, "minion kills on beacons, constructs and decoys pay nothing")
	decoy.free()
	for n in wave + [far, enemy_killer]:
		n.free()
	var caster: Minion = minions()[1]
	var cannon: Minion = minions()[2]
	var other := voyager("glass", Game.TEAM_RED)
	other.position = foe.position + Vector3.RIGHT
	var wave_target := Minion.new()
	wave_target.configure("melee", Game.TEAM_RED)
	add_child(wave_target)
	wave_target.position = other.position
	var wave_hp := wave_target.hp
	var excluded := [Unit.new(), Unit.new(), Unit.new()]
	excluded[0].is_ward = true
	excluded[1].is_monster = true
	for obj in excluded:
		obj.team = Game.TEAM_NEUTRAL if obj.is_monster else Game.TEAM_RED
		obj.hp = 500
		obj.max_hp = 500
		add_child(obj)
		obj.position = other.position
	var before := other.hp
	caster._on_attack_landed(foe, 10.0)
	check(other.hp < before, "Crossfire splashes a second enemy")
	check(wave_target.hp < wave_hp, "Crossfire splashes enemy minions")
	wave_target.free()
	for obj in excluded:
		check(obj.hp == 500, "Crossfire skips wards, monsters and other objects")
		obj.free()
	caster.position = Vector3.RIGHT * 16
	caster.hp = 50.0
	Game.match_time += 0.5
	DroneDruidKit.tick(c, 0.5)
	check(caster.hp == 50.0 and caster.current_move_speed() == caster.move_speed, "Hive Tending excludes distant minions")
	var helpers := []
	for i in 2:
		var helper := Minion.new()
		helper.configure("melee", melee.team)
		add_child(helper)
		helper.position = foe.position
		helper.attack_target = foe
		helpers.append(helper)
	melee.position = foe.position
	melee.druid_trample = true
	melee.druid_trample_slow = 0.15
	Minion.release_world()
	melee._druid_orders()
	check(foe.slow_time == 0.25, "three melee attackers trigger Trample")
	foe._tick_slows(0.25)
	helpers[0].position += Vector3.RIGHT * 8
	melee._druid_orders()
	check(foe.slow_time == 0.0, "Trample rechecks range when a third attacker moves away")
	for helper in helpers:
		helper.free()
	foe.targetable = false
	melee._druid_orders()
	check(melee.druid_focus_target == null, "focus drops an untargetable Voyager")
	foe.targetable = true
	c.ranks.R = 2
	c.talent_picks = {10: 0, 15: 0, 20: 0, 25: 0}
	for key in c.ability_order:
		c._refresh_ability(key)
	var count := minions().size()
	c.mana = c.max_mana
	c.cooldowns.R = 0.0
	c.cast("R", c.position)
	check(minions().size() == count + 2, "Big Brood spawns a pair")
	var grown: Minion = minions().back()
	check(is_equal_approx(grown.max_hp, 455.0 * 1.65 * 1.1) and is_equal_approx(grown.attack_damage, 12.0 * 1.35 * 1.1), "R rank 2, Deep Roots and Brood Maturity scale spawned units (hp %.1f, dmg %.2f)" % [grown.max_hp, grown.attack_damage])
	c.cooldowns.W = 0.0
	c.cast("W", c.position)
	check(is_equal_approx(grown._incoming_kind_mult(Unit.DMG_ENERGY), 0.85), "Iron Herd grants Thornhide reduction")
	c.cooldowns.E = 0.0
	grown.is_super = true
	c.cast("E", foe.position)
	check(grown.druid_buff_hp > 0.0 and grown.druid_focus_target == null and is_equal_approx(melee.druid_focus_until - Game.match_time, 13.0), "W includes super minions, E excludes them and Long Leash lasts 13 s")
	Game.match_time += 8.1
	melee._tick_status(0.01)
	check(melee.druid_buff_hp == 0.0 and not melee.druid_iron_herd, "Thornhide expires")
	c.talent_picks = {10: 1, 15: 1, 20: 1, 25: 1}
	for key in c.ability_order:
		c._refresh_ability(key)
	check(is_equal_approx(c.abilities.R.cooldown, 17.0 * 0.85), "Quick Hatch shortens the ranked spawn cooldown")
	DroneDruidKit.shift(c, 1)
	caster.position = c.position
	caster.druid_buff(c)
	caster._on_attack_landed(foe, 10.0)
	check(is_equal_approx(foe.slow_pct, 0.1), "Hornet Sting slows an attacked Voyager")
	DroneDruidKit.shift(c, 2)
	cannon.druid_buff(c)
	var claimed_hp := cannon.max_hp
	cannon.druid_buff(c)
	check(is_equal_approx(cannon.max_hp, claimed_hp) and is_equal_approx(cannon.druid_claim_until - Game.match_time, 150.0), "War Train refreshes without stacking")
	cannon.druid_focus_until = 0.0
	c.attack_target = foe
	cannon._druid_orders()
	check(cannon.attack_target == foe, "claimed cannon mirrors owner's attack target")
	var walk := cannon.current_move_speed()
	check(is_equal_approx(walk, c.current_move_speed() * ((1.0 + cannon.druid_tended_speed) if Game.match_time < cannon.druid_tended_until else 1.0)), "claimed cannon walks at the Drone Druid's speed")
	cannon.apply_slow(0.5, 2.0)
	check(cannon.current_move_speed() < walk * 0.6, "a slow still slows a claimed cannon")
	cannon.apply_root(2.0)
	check(cannon.current_move_speed() == 0.0, "a root still stops a claimed cannon")
	cannon.slow_time = 0.0
	cannon.root_until = 0.0
	var original := Lane.new("Original", PackedVector3Array([Vector3(-10, 0, 0), Vector3(10, 0, 0)]))
	var nearest := Lane.new("Nearest", PackedVector3Array([Vector3(-10, 0, 8), Vector3(10, 0, 8)]))
	Game.lanes = [original, nearest]
	cannon.set_lane(original)
	cannon.position = Vector3(0, 0, 7)
	c.alive = false
	cannon._tick_status(0.01)
	check(cannon.druid_claim_owner == null and cannon.druid_claim_hp == 0.0, "owner death releases the cannon and ends its claim bonuses")
	check(cannon.lane == nearest, "on owner death the cannon joins the lane nearest its current position")
	c.alive = true
	cannon.druid_buff(c)
	cannon.position = Vector3.ZERO
	Game.match_time = cannon.druid_claim_until
	cannon._tick_status(0.01)
	check(cannon.druid_claim_owner == null and cannon.lane == original, "claim expiry also finds the nearest current lane")
	print("Drone Druid failures: ", failed)
	get_tree().quit(1 if failed else 0)
