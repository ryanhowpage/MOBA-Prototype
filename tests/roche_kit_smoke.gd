extends Node3D
## Roche's kit (RocheKit) on the shared cut pool: Tidal Tithe theft and the
## no-stack rule, payouts and the Tidal Mass bank, Fracture Line's shield
## double, Turn the Tide, Tidebind and Roche Limit.
## Run: godot --headless res://tests/roche_kit_smoke.tscn

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int, pos := Vector3.ZERO) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.position = pos
	return c


func near(a: float, b: float, eps := 0.6) -> bool:
	return absf(a - b) <= eps


func ticks(c: Champion, seconds: float) -> void:
	var n := int(round(seconds / 0.05))
	for i in n:
		Game.match_time += 0.05
		RocheKit.tick(c, 0.05)


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := voyager("roche", Game.TEAM_BLUE)
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.mana = 10000.0
	var ally := voyager("glass", Game.TEAM_BLUE, Vector3(0, 0, 3))
	ally.hp = ally.max_hp * 0.3
	var foe := voyager("glass", Game.TEAM_RED, Vector3(4, 0, 0))
	foe.energy_resist = 0.0
	foe.max_hp = 5000.0
	foe.hp = 2000.0
	check(RocheKit.owns(c), "Roche's passive is Tidal Tithe")

	# Tidal Tithe: 25% of the enemy's healing is stolen and paid to the lowest ally.
	ticks(c, 0.3)
	check(near(foe.heal_cut_pct(), 0.25, 0.001), "enemies within 6 m carry a 25% cut")
	var hp0 := foe.hp
	foe.heal(100.0, foe)
	check(near(foe.hp - hp0, 75.0, 0.01) and near(c.roche_pool_heal, 25.0, 0.01) and near(c.roche_bank, 25.0, 0.01), "100 healing lands as 75; 25 is stolen into the pool and the bank")
	var ally_hp := ally.hp
	c.heal_shield_power = 0.2
	ticks(c, 0.6)
	check(near(ally.hp - ally_hp, 30.0, 0.5) and c.roche_pool_heal == 0.0, "ally healing power scales the stolen heal")
	foe.grant_shield(100.0, 3.0, foe)
	check(near(foe.shield, 75.0, 0.01) and near(c.roche_pool_shield, 25.0, 0.01), "a 100 shield lands as 75; 25 is stolen")
	ticks(c, 0.6)
	check(near(ally.shield, 30.0, 0.5), "ally shield power scales the stolen shield")

	# No stacking: a stronger wound applies instead, and nothing is stolen.
	foe.apply_wounds(0.4, 3.0)
	ticks(c, 0.3)
	hp0 = foe.hp
	var bank0 := c.roche_bank
	foe.heal(100.0, foe)
	check(near(foe.hp - hp0, 60.0, 0.01) and near(c.roche_bank, bank0, 0.01), "a 40% wound beats the 25% theft: 60 lands, nothing is stolen")
	foe.wounded_time = 0.0

	# Two Roches: each has its own Tithe; equal cuts pay the nearer one.
	ticks(c, 0.3)
	var c2 := voyager("roche", Game.TEAM_BLUE, Vector3(9, 0, 0))
	c2.roche_tick_left = 0.0
	RocheKit.tick(c2, 0.05)
	c.roche_pool_heal = 0.0
	c.roche_bank = 0.0
	foe.position = Vector3(2, 0, 0)
	foe.heal(100.0, foe)
	check(near(c.roche_pool_heal, 25.0, 0.01) and c2.roche_pool_heal == 0.0, "two Roches: the nearer one steals (%.0f / %.0f)" % [c.roche_pool_heal, c2.roche_pool_heal])
	foe.position = Vector3(7, 0, 0)
	foe.heal(100.0, foe)
	check(near(c2.roche_pool_heal, 25.0, 0.01), "and the other one once it is nearer (%.0f)" % c2.roche_pool_heal)
	c2.queue_free()
	Game.unregister(c2)
	c2.alive = false
	c.roche_pool_heal = 0.0
	foe.position = Vector3(4, 0, 0)

	# Out of range: no cut.
	foe.position = Vector3(9, 0, 0)
	ticks(c, 0.6)
	check(foe.heal_cut_pct() == 0.0, "the cut ends beyond 6 m")
	foe.position = Vector3(4, 0, 0)

	# Bank: capped at 150, drains 10/s after 4 s out of combat.
	RocheKit.on_steal(c, foe, 500.0, false)
	check(near(c.roche_bank, 150.0, 0.01), "Tidal Mass caps at 150")
	c.roche_pool_heal = 0.0
	c.roche_combat_at = Game.match_time
	c._last_damaged_at = -INF
	ticks(c, 3.0)
	check(near(c.roche_bank, 150.0, 0.01), "no drain within 4 s of combat")
	ticks(c, 3.0)
	check(c.roche_bank < 150.0 and c.roche_bank > 120.0, "then it drains about 10 per second (%.0f)" % c.roche_bank)
	var banked := c.roche_bank
	foe.take_damage(10.0, c, Unit.DMG_KINETIC)
	ticks(c, 3.0)
	check(near(c.roche_bank, banked, 0.01), "dealing damage keeps the bank from draining")

	# Fracture Line: the shield-absorbed part deals double.
	foe.shield = 50.0
	foe.shield_time = 5.0
	hp0 = foe.hp
	AbilityRunner.hit(c, foe, 100.0, c.abilities.Q)
	check(foe.shield <= 0.01 and near(hp0 - foe.hp, 75.0, 0.5), "100 into a 50 shield: shield gone, 75 to health (%.1f)" % (hp0 - foe.hp))
	check(foe.wounded_time > 0.0 and near(foe.wound_strength, 0.4, 0.001), "Fracture Line wounds 40%")
	foe.wounded_time = 0.0
	# Resists apply first: 100 energy into 100 E.Res is 50, which strips 100 shield.
	foe.energy_resist = 100.0
	foe.armor = 100.0
	foe.shield = 200.0
	foe.shield_time = 5.0
	hp0 = foe.hp
	AbilityRunner.hit(c, foe, 100.0, c.abilities.Q)
	check(near(foe.shield, 100.0, 0.5) and near(hp0 - foe.hp, 0.0, 0.01), "resists come before the double: 200 shield drops to 100 (%.1f)" % foe.shield)
	foe.energy_resist = 0.0
	foe.armor = 0.0
	foe.shield = 0.0
	foe.wounded_time = 0.0

	# Turn the Tide: cleanse, shield base + bank, bank empties.
	ally.apply_stun(2.0)
	ally.shield = 0.0
	c.roche_bank = 100.0
	check(c.cast("W", ally.position), "Turn the Tide casts")
	var expected: float = c.abilities.W.damage + c.abilities.W.ap_ratio * c.ability_power + 100.0
	check(ally.stun_time == 0.0 and near(ally.shield, expected * 1.2, 0.5) and c.roche_bank == 0.0, "cleanses the ally and scales the base and bank shield (%.0f)" % ally.shield)

	# Tidebind: drains 35% of the shield per second into Roche; full hold slows.
	foe.shield = 200.0
	foe.shield_time = 10.0
	c.shield = 0.0
	foe.slow_time = 0.0
	check(c.cast("E", foe.position), "Tidebind casts")
	check(c.roche_tether == foe, "Tidebind tethers the enemy Voyager")
	var tether_fx := {"unit": c, "tgt": foe, "st": "passive:roche", "pe": "tether"}
	AbilityFx.passive(tether_fx)
	var beam := c.get_node_or_null("TidebindBeam") as AbilityFx.Tether
	check(beam != null, "legacy Tidebind event attaches a beam without a duration")
	if beam != null:
		Game.paused = true
		beam._process(c.abilities.E.duration + 1.0)
		Game.paused = false
		check(not beam.is_queued_for_deletion() and near(beam.remaining, c.abilities.E.duration, 0.001), "paused tether retains its ability duration")
		beam._process(0.25)
		check(near(beam.remaining, c.abilities.E.duration - 0.25, 0.001), "tether countdown resumes with play")
	ticks(c, 1.05)
	check(near(foe.shield, 130.0, 1.0) and near(c.shield, 70.0, 1.0), "first second drains 35%% into Roche (%.0f / %.0f)" % [foe.shield, c.shield])
	ticks(c, 1.6)
	check(near(c.shield, 115.5, 0.1), "the second drain adds to Roche's remaining shield")
	check(c.roche_tether == null and foe.slow_time > 0.0, "a full hold slows the target")
	c.cooldowns.E = 0.0
	c.cast("E", foe.position)
	foe.position = Vector3(12, 0, 0)
	ticks(c, 0.1)
	check(c.roche_tether == null, "the tether breaks past 8 m")
	c.cooldowns.E = 0.0
	var mana_before := c.mana
	check(not c.cast("E", foe.position) and c.cooldowns.E == 0.0 and c.mana == mana_before, "an empty Tidebind costs no mana or cooldown")
	foe.position = Vector3(4, 0, 0)

	# Roche Limit: hit, pull, shatter, then 50% theft inside and ally cleanse.
	foe.shield = 600.0
	foe.shield_time = 10.0
	foe.slow_time = 0.0
	ally.apply_stun(2.0)
	hp0 = foe.hp
	var gap0 := Game.flat_dist(c.global_position, foe.global_position)
	c.ranks.R = 1
	c._refresh_ability("R")
	check(c.cast("R", c.position), "Roche Limit casts")
	check(near(foe.shield, 200.0, 2.0) and near(foe.hp, hp0, 1.0), "the cast breaks 250 shield, then the 150 hit lands on the rest (%.0f left)" % foe.shield)
	var fields := get_children().filter(func(n): return n is FieldEffect)
	check(fields.size() == 1, "Roche Limit leaves a zone")
	for i in 20:
		foe._simulate(0.05)
	check(Game.flat_dist(c.global_position, foe.global_position) < gap0 - 1.0, "enemies are pulled toward Roche")
	for f in fields:
		f._process(0.3)
	check(near(foe.heal_cut_pct(), 0.5, 0.001), "Tidal Tithe steals 50% inside the zone")
	check(ally.stun_time == 0.0, "an ally inside is cleansed")
	ally.apply_stun(2.0)
	for f in fields:
		f._process(0.3)
	check(ally.stun_time > 0.0, "only the first time")

	var target := voyager("glass", Game.TEAM_RED, Vector3(6, 0, 0))
	target.energy_resist = 0.0
	target.inventory._grounding_kind = Unit.DMG_ENERGY
	target.inventory._grounding_shield = 200.0
	target.inventory._grounding_until = Game.match_time + 5.0
	var amounts := {}
	var capture := func(kind: String, unit, _pos: Vector3, info: Dictionary):
		if unit == target and kind in ["hit", "crit"]:
			amounts[kind] = info.amount
	Game.fx.connect(capture)
	var energy_before: float = c.stats.damage_to_champions[Unit.DMG_ENERGY]
	hp0 = target.hp
	AbilityRunner.hit(c, target, 100.0, c.abilities.Q)
	check(near(target.hp, hp0) and near(target._kind_shield(Unit.DMG_ENERGY), 0.0), "energy shield absorbs the entire Fracture Line hit")
	check(near(c.stats.damage_to_champions[Unit.DMG_ENERGY] - energy_before, 200.0) and near(amounts.get("hit", -1.0), 200.0), "stats and hit text count all 200 shield points")
	target.hp = 50.0
	target.shield = 100.0
	energy_before = c.stats.damage_to_champions[Unit.DMG_ENERGY]
	Unit.pending_source = c.abilities.Q
	Unit.pending_crit = Crits.SPELL
	target.take_damage(200.0, c, Unit.DMG_ENERGY)
	Unit.pending_source = null
	Unit.pending_crit = Crits.NONE
	check(near(c.stats.damage_to_champions[Unit.DMG_ENERGY] - energy_before, 150.0) and near(amounts.get("hit", -1.0), 150.0) and near(amounts.get("crit", -1.0), 150.0), "stats, hit text and crit text exclude overkill")
	Game.fx.disconnect(capture)

	c._on_death(null)
	check(c.roche_bank == 0.0 and c.roche_tether == null, "death empties the bank and drops the tether")
	print("Roche kit failures: ", failures)
	get_tree().quit(1 if failures > 0 else 0)
