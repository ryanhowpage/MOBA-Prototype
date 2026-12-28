extends "res://tests/item_pool_update_smoke.gd"
## Reuse the item suite's match, equipment and hit helpers.

func _near(actual: float, expected: float, label: String) -> void:
	_check(absf(actual - expected) < 0.01, "%s (%.3f vs %.3f)" % [label, actual, expected])


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	# Check base stats and kit effects without Reactor bonuses.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
	var me: Champion = Game.player
	var ally: Champion = Game.units.filter(func(u): return u.is_champion and u.team == me.team and u != me)[0]
	var enemies := Game.units.filter(func(u): return u.is_champion and u.team != me.team)
	var foe: Champion = enemies[0]
	var other: Champion = enemies[1]
	for c in [me, ally, foe, other]:
		_give(c, [])
		c.hp = 5000.0
		c.max_hp = 5000.0
		c.armor = 0.0
		c.energy_resist = 0.0
		c.shield = 0.0
	var spell := AbilityData.new()
	spell.key = "Q"
	spell.kind = "skillshot"
	_give(me, ["cycle_edge"])
	for key in ["Q", "W", "E", "R"]:
		me.cooldowns[key] = 50.0
	_attack(me, foe)
	_attack(me, foe)
	for key in ["Q", "W", "E"]:
		_near(me.cooldowns[key], 50.0 - 0.2 * me.cooldown_after_haste(me.abilities[key]), "Recharge Loop once on " + key)
	_near(me.cooldowns.R, 50.0, "R untouched")
	Game.match_time += 1.0
	_attack(me, foe)
	_near(me.cooldowns.Q, 50.0 - 0.4 * me.cooldown_after_haste(me.abilities.Q), "Recharge ready after one second")

	_give(me, ["storm_bow", "thermal_cutter"])
	_attack(me, foe)
	_attack(me, foe)
	var before := other.hp
	var base := _attack(me, other)
	_near(before - other.hp - base, 30.0, "Hot Barrel counts across targets")
	_attack(me, foe)
	_attack(me, foe)
	_check(foe.inventory.passives_c.burns.is_empty(), "Thermal Bite resets on switching targets")
	_attack(me, foe)
	foe.apply_item_burn(1.0, 4.0, me)
	before = foe.hp
	foe.parry_time = 1.0
	foe.parry_stun = 0.5
	for i in 6:
		foe.inventory.tick(0.5)
		_near(before - foe.hp, foe.max_hp * 0.03 * (i + 1) / 6.0, "Thermal Bite tick %d" % (i + 1))
	_check(foe.parry_time == 1.0 and not me.is_stunned(), "Thermal Cutter leaves Parry armed through all six ticks")
	foe.parry_time = 0.0
	_near(foe.item_burn_time, 4.0, "Ability burn remains separate")

	var structure := Unit.new()
	structure.team = foe.team
	structure.is_structure = true
	structure.hp = 1000.0
	structure.max_hp = 1000.0
	add_child(structure)
	for i in 3:
		me.inventory.on_attack_landed(structure, 1.0, false)
	_near(structure.hp, 970.0, "Hot Barrel also hits structures")
	structure.queue_free()

	_give(me, ["hairtrigger_carbine"])
	_attack(me, foe, true)
	_near(foe.take_damage(100.0, me), 100.0, "Overlay excludes wielder")
	_near(foe.take_damage(100.0, ally), 106.0, "Overlay boosts ally")
	Game.match_time += 3.0
	_near(foe.take_damage(100.0, ally), 100.0, "Overlay expired")

	_give(me, ["riot_gauntlet", "polarity_edge", "nebula_veil"])
	me.hp = me.max_hp
	me.armor = 0.0
	me.energy_resist = 0.0
	_attack(foe, me)
	before = foe.hp
	base = _attack(me, foe)
	_near(before - foe.hp - base, 20.0 + 0.06 * me.inventory.bonus_health(), "Riot damage")
	_near(foe.slow_time, 1.0, "Riot duration")
	_near(foe.slow_pct, 0.2, "Riot strength")
	_check(foe.cc_by == me and not foe.cc_was_stun, "Riot credits the wielder for slowing")
	_near(_ability_hit(foe, me, spell), 75.0, "Scatter Field cuts first ability")
	_near(_ability_hit(foe, me, spell), 100.0, "Scatter Field on cooldown")
	var hp := me.hp
	before = foe.hp
	base = _attack(me, foe)
	var bonus := 20.0 + 0.08 * me.inventory.bonus_health()
	_near(before - foe.hp - base, bonus, "Reverse Polarity damage")
	_near(me.hp - hp, bonus, "Reverse Polarity heal")
	before = foe.hp
	_ability_hit(me, foe, spell)
	_ability_hit(me, foe, spell)
	_near(before - foe.hp, 230.0, "Scatter Field bonus only once")
	Game.match_time += 20.0
	_attack(foe, me)
	_near(_ability_hit(foe, me, spell), 75.0, "Scatter Field ready after 20 seconds")
	Game.match_time += 4.0
	before = foe.hp
	base = _attack(me, foe)
	_ability_hit(me, foe, spell)
	_near(before - foe.hp - base, 100.0, "Unused retaliation charges expire")

	Game.match_time += 20.0
	_attack(foe, me)
	_ability_hit(foe, me, spell)
	hp = me.hp
	var victim := Unit.new()
	victim.team = foe.team
	victim.hp = 1.0
	add_child(victim)
	_attack(me, victim)
	_check(not victim.alive, "Basic attack alone kills the target")
	_near(me.hp - hp, 0.0, "No heal from an already dead target")
	foe.energy_resist = 100.0
	before = foe.hp
	base = _attack(me, foe)
	var riot := 20.0 + 0.06 * me.inventory.bonus_health()
	_near(before - foe.hp - base, riot + bonus * 0.5, "Both charges survive a killing attack")
	_near(me.hp - hp, bonus * 0.5, "Reverse Polarity heals only energy damage dealt")
