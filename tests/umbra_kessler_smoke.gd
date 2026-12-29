extends Node3D
## Headless smoke test for Umbra's and Kessler's kits (abilities/eclipse_kits.gd)
## and the shared healing/shield cut rule (Champion.add_heal_cut):
##   godot --headless --path . res://tests/umbra_kessler_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = at
	for k in c.ability_order:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.mana = c.max_mana
	return c


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func reset(units: Array) -> void:
	for u in units:
		u.hp = u.max_hp
		u.shield = 0.0
		u.shield_time = 0.0
		u.heal_cuts.clear()
		u.heal_block_time = 0.0
		u.shield_lock_time = 0.0
		u.wounded_time = 0.0
		u.wound_strength = 0.0
		u.stun_time = 0.0
		u.slow_time = 0.0
		u.damage_cut_time = 0.0
		u.passive_stacks = 0
		for k in u.cooldowns:
			u.cooldowns[k] = 0.0
		u.mana = u.max_mana


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	await _shared_rule()
	await _umbra()
	await _kessler()
	print("FAILED: %d failure(s)" % failures if failures > 0 else "ALL PASSED")
	get_tree().quit(1 if failures > 0 else 0)


func _shared_rule() -> void:
	var u := voyager("umbra", Game.TEAM_BLUE, Vector3(-30, 0, 0))
	var e := voyager("glass", Game.TEAM_RED, Vector3(-28, 0, 0))
	e.hp = 100.0
	e.apply_wounds(0.4, 3.0)
	e.add_heal_cut("penumbra", 0.15, 3.0, u)
	check(is_equal_approx(e.heal_cut_pct(), 0.4), "cuts don't stack: a 40% wound and a 15% cut cut healing by 40%")
	e.heal(100.0, e)
	check(is_equal_approx(e.hp, 160.0), "a 100 heal restores 60 (%.1f)" % (e.hp - 100.0))
	check(e.shield_cut_pct() == 0.15, "wounds never cut shields; the kit cut does (%.2f)" % e.shield_cut_pct())
	e.add_heal_cut("full_eclipse", 1.0, 3.0, u)
	var hp0 := e.hp
	u.shield = 0.0
	e.heal(100.0, e)
	check(e.hp == hp0, "a full block stops all healing")
	check(u.shield > 99.0, "healing Umbra blocks feeds his Eclipse shield (%.0f)" % u.shield)
	var us := u.shield
	e.grant_shield(100.0, 2.0)
	check(e.shield == 0.0 and e.heal_block_time > 0.0, "a full block stops shields too and shows as eclipsed")
	check(is_equal_approx(u.shield, us), "a blocked shield (no healing) gives Umbra no Eclipse shield (%.0f -> %.0f)" % [us, u.shield])
	Game.match_time += 4.0
	e._tick_heal_cuts()
	check(e.heal_cuts.is_empty() and e.heal_block_time == 0.0, "cuts end on time")
	u.queue_free()
	e.queue_free()
	await frames(2)
	await _winner_pays()


## Only the cut that wins pays out, and overlapping Debris Fields don't chain.
func _winner_pays() -> void:
	var k := voyager("kessler", Game.TEAM_BLUE, Vector3(-30, 0, 10))
	var ka := voyager("kite", Game.TEAM_BLUE, Vector3(-30, 0, 11))
	var k2 := voyager("kessler", Game.TEAM_RED, Vector3(-29, 0, 10))
	var ea := voyager("glass", Game.TEAM_RED, Vector3(-29, 0, 11))
	var all := [k, ka, k2, ea]
	reset(all)
	var w: AbilityData = k.abilities["W"]
	var f1 := FieldEffect.new()
	f1.setup(k, 0.0, w)
	add_child(f1)
	f1.global_position = Vector3(-29.5, 0, 10.5)
	var f2 := FieldEffect.new()
	f2.setup(k2, 0.0, k2.abilities["W"])
	add_child(f2)
	f2.global_position = Vector3(-29.5, 0, 10.5)
	k.set_meta("debris_fields", [f1])
	k2.set_meta("debris_fields", [f2])
	# Syndrome's 100% shield lock wins over Debris Field: no splash.
	ea.add_heal_cut("debris_field", w.zone_cut_pct, 3.0, k)
	ea.add_heal_cut("kessler_syndrome", 1.0, 3.0, k, false, true)
	ka.shield = 0.0
	ea.grant_shield(100.0, 2.0)
	check(ea.shield == 0.0 and ka.shield == 0.0, "a shield stopped by Kessler Syndrome isn't splashed to allies (%.0f)" % ka.shield)
	# Opposing fields: each team's healing is cut by the other field once.
	ka.add_heal_cut("debris_field", w.zone_cut_pct, 3.0, k2)
	k.add_heal_cut("debris_field", w.zone_cut_pct, 3.0, k2)
	ea.heal_cuts.erase("kessler_syndrome")
	ka.hp = 100.0
	k.hp = 100.0
	ea.hp = 100.0
	k2.hp = 100.0
	ea.heal(200.0, ea)
	var gained := (ka.hp - 100.0) + (k.hp - 100.0)
	check(gained > 0.0 and k2.hp == 100.0, "overlapping enemy Debris Fields don't bounce healing back (blue +%.0f, red Kessler +%.0f)" % [gained, k2.hp - 100.0])
	check(not EclipseKits._splashing, "the splash guard resets")
	# An enemy Umbra's Penumbra on a Kessler ally still pays out on splashed healing.
	var um := voyager("umbra", Game.TEAM_RED, Vector3(-31, 0, 11))
	um.shield = 0.0
	ka.heal_cuts.clear()
	ka.add_heal_cut("penumbra", 0.15, 3.0, um)
	ka.hp = 100.0
	ea.hp = 100.0
	ea.heal(200.0, ea)
	check(ka.hp > 100.0 and um.shield > 0.0, "Penumbra on a Kessler ally still feeds Umbra from splashed healing (%.1f)" % um.shield)
	um.queue_free()
	f1.queue_free()
	f2.queue_free()
	for v in all:
		v.queue_free()
	await frames(2)


func _umbra() -> void:
	var u := voyager("umbra", Game.TEAM_BLUE, Vector3.ZERO)
	var a := voyager("kite", Game.TEAM_BLUE, Vector3(0, 0, 2.0))
	var e1 := voyager("glass", Game.TEAM_RED, Vector3(3, 0, 0))
	var e2 := voyager("glass", Game.TEAM_RED, Vector3(0, 0, -3))
	var all := [u, a, e1, e2]
	reset(all)
	var p: PassiveData = u.data.passive
	EclipseKits._penumbra_pulse(u)
	var per := p.amount + p.bonus_hp_ratio * u.bonus_health()
	check(is_equal_approx(u.shield, per * 2.0), "Penumbra: two enemies near give 2 x %.0f Eclipse shield (%.1f)" % [per, u.shield])
	check(e1.heal_cut_pct() >= p.cut_pct - 0.001 and e2.shield_cut_pct() >= p.cut_pct - 0.001, "Penumbra cuts enemy healing and shielding")
	check(a.damage_cut_time > 0.0 and a.damage_cut >= p.ally_damage_cut - 0.001, "allies near a shielded Umbra take 10% less damage")
	for i in 30:
		EclipseKits._penumbra_pulse(u)
	check(is_equal_approx(u.shield, EclipseKits.eclipse_cap(u)), "the Eclipse shield caps at %.0f (%.0f)" % [EclipseKits.eclipse_cap(u), u.shield])

	# Totality: shares the shield, cleanses allies and himself.
	reset(all)
	u.shield = 120.0
	a.apply_stun(2.0)
	u.slow_time = 2.0
	u.slow_pct = 0.3
	check(u.cast("W", u.global_position), "Totality casts")
	check(not a.is_stunned() and u.slow_time == 0.0, "Totality cleanses the ally and Umbra")
	check(is_equal_approx(u.shield, 60.0) and a.shield >= 60.0, "Totality splits 120 between two (%.0f / %.0f)" % [u.shield, a.shield])
	reset(all)
	u.cast("W", u.global_position)
	var empty: float = u.base_abilities["W"].empty_share / 2.0
	check(is_equal_approx(u.shield, empty), "with no shield, Totality shares its minimum (%.0f)" % u.shield)

	# Eclipse Step on an enemy: hit, knock-up, shield.
	reset(all)
	var hp0 := e1.hp
	check(u.cast("E", e1.global_position), "Eclipse Step casts on an enemy")
	for i in 30:
		u._tick_dash(0.05)
	check(e1.hp < hp0 and e1.is_stunned(), "Eclipse Step hits and knocks up (%d -> %d)" % [int(hp0), int(e1.hp)])
	check(u.shield >= u.base_abilities["E"].eclipse_gain - 0.1, "Eclipse Step gives Eclipse shield (%.0f)" % u.shield)
	# On an ally: clears slows, lands between it and the enemy.
	reset(all)
	u.global_position = Vector3(-4, 0, 0)
	a.global_position = Vector3(0, 0, 0)
	e1.global_position = Vector3(4, 0, 0)
	e2.global_position = Vector3(30, 0, 0)
	a.slow_time = 3.0
	a.slow_pct = 0.4
	check(u.cast("E", a.global_position), "Eclipse Step casts on an ally")
	for i in 40:
		u._tick_dash(0.05)
	check(a.slow_time == 0.0, "Eclipse Step clears the ally's slows")
	check(u.global_position.x > a.global_position.x, "Umbra lands on the enemy's side of the ally (x %.1f)" % u.global_position.x)

	# Full Eclipse: cast damage, healing block, ally first-entry cleanse.
	reset(all)
	u.global_position = Vector3.ZERO
	a.global_position = Vector3(0, 0, 2)
	e1.global_position = Vector3(3, 0, 0)
	e2.global_position = Vector3(20, 0, 0)
	hp0 = e1.hp
	a.apply_stun(3.0)
	check(u.cast("R", u.global_position), "Full Eclipse casts")
	check(e1.hp < hp0 and is_equal_approx(e2.hp, e2.max_hp), "Full Eclipse hits enemies inside on cast, not outside")
	var dome: FieldEffect = null
	for n in get_children():
		if n is FieldEffect and n.ability.kit_zone == "full_eclipse":
			dome = n
	check(dome != null, "Full Eclipse leaves a dome")
	if dome != null:
		dome._process(0.01)
		check(e1.heal_block_time > 0.0 and e1.heal_cut_pct() >= 0.999, "enemies in the dome can't be healed")
		check(not a.is_stunned(), "allies are cleansed on first entry")
		var before := u.shield
		dome._process(0.5)
		check(u.shield > before, "each second an enemy is inside feeds the Eclipse shield (%.0f -> %.0f)" % [before, u.shield])
		check(EclipseKits.eclipse_cap(u) > u.passive_value("cap"), "the cap is higher while the dome stands")
		a.apply_stun(3.0)
		dome._process(0.5)
		check(a.is_stunned(), "only the first entry cleanses")
		# Fountain healing goes around heal(): Champion._process heals at the
		# fountain directly, so the dome never blocks it.
		dome.queue_free()
		for extra in [0.0, 1.5]:
			reset(all)
			var r: AbilityData = u.abilities.R.duplicate()
			r.duration += extra
			r.end_burst = true
			EclipseKits._full_eclipse(u, r)
			var echo := get_child(-1) as FieldEffect
			var cast_damage := e1.max_hp - e1.hp
			var after := e1.hp
			echo._process(r.delay + r.duration - 0.01)
			check(e1.hp == after, "Eclipse Echo waits for expiry")
			e1.position = Vector3.RIGHT * 20
			e2.position = Vector3.RIGHT * 3
			echo._process(0.02)
			echo._process(0.01)
			check(e1.hp == after and is_equal_approx(e2.max_hp - e2.hp, cast_damage), "Eclipse Echo hits current occupants exactly once at %.1f s" % r.duration)
			e1.position = Vector3.RIGHT * 3
			e2.position = Vector3.RIGHT * 20
		reset(all)
		var dead_r: AbilityData = u.abilities.R.duplicate()
		dead_r.end_burst = true
		EclipseKits._full_eclipse(u, dead_r)
		var last := get_child(-1) as FieldEffect
		var remaining := e1.hp
		u.alive = false
		last._process(dead_r.delay + dead_r.duration)
		check(e1.hp == remaining, "no Eclipse Echo while Umbra is dead")
	for n in all:
		n.queue_free()
	await frames(2)


func _kessler() -> void:
	var k := voyager("kessler", Game.TEAM_BLUE, Vector3.ZERO)
	var a := voyager("kite", Game.TEAM_BLUE, Vector3(0, 0, 2.0))
	var e1 := voyager("glass", Game.TEAM_RED, Vector3(5, 0, 0))
	var e2 := voyager("glass", Game.TEAM_RED, Vector3(7, 0, 0))
	var all := [k, a, e1, e2]
	reset(all)
	var q: AbilityData = k.abilities["Q"]
	AbilityRunner.hit(k, e1, 10.0, q)
	await frames(2)
	check(k.passive_stacks == 1, "D25 Cascade: an ability hit on a Voyager adds a shard")
	var hp1 := e1.hp
	AbilityRunner.hit(k, e1, 10.0, q)
	var bonus: float = k.passive_value("amount") + k.passive_value("ap_ratio") * k.ability_power
	check(hp1 - e1.hp > 10.0 and k.passive_stacks == 1, "the next hit spends the shard for bonus damage (+%.0f before resists)" % bonus)
	for i in 6:
		EclipseKits.gain_shard(k)
	check(k.passive_stacks == 4, "shards cap at 4")
	Game.match_time += 9.0
	EclipseKits.tick(k, 0.0)
	check(k.passive_stacks == 0, "shards fade after 8 s")

	# Clear Orbit spends shards for a bigger shield and cleanses.
	reset(all)
	k.passive_stacks = 3
	a.apply_stun(2.0)
	check(k.cast("E", a.global_position), "Clear Orbit casts on an ally")
	var e: AbilityData = k.abilities["E"]
	var want := e.damage + e.ap_ratio * k.ability_power + 3.0 * e.per_shard_shield
	check(not a.is_stunned() and a.shield >= want - 0.5 and k.passive_stacks == 0, "Clear Orbit cleanses and shields for %.0f (%.0f), spending the shards" % [want, a.shield])

	# Debris Field: cut on enemies, splash to allies inside.
	reset(all)
	a.global_position = Vector3(5, 0, 1)
	a.hp = a.max_hp * 0.5
	check(k.cast("W", e1.global_position), "Debris Field casts")
	var field: FieldEffect = null
	for n in get_children():
		if n is FieldEffect and n.ability.kit_zone == "debris_field":
			field = n
	check(field != null, "Debris Field leaves a zone")
	if field != null:
		field._process(0.01)
		check(e1.heal_cut_pct() >= 0.399, "enemies inside get 40% less healing")
		e1.hp = 100.0
		var ally_hp: float = a.hp
		e1.heal(100.0, e1)
		check(is_equal_approx(e1.hp, 160.0), "a 100 heal on an enemy inside restores 60")
		check(a.hp > ally_hp + 39.0, "the stopped 40 goes to the ally inside (+%.0f)" % (a.hp - ally_hp))
		e1.apply_wounds(0.5, 3.0)
		ally_hp = a.hp
		e1.heal(100.0, e1)
		check(is_equal_approx(a.hp, ally_hp), "a stronger wound wins and the field splashes nothing")
		reset(all)
		var late := FieldEffect.new()
		late.setup(k, 10.0, k.abilities.W)
		add_child(late)
		late.position = Vector3.LEFT * 20
		late._process(late.ability.duration - 0.6)
		late.position = e1.position
		late._process(0.55)
		check(k.passive_stacks == 2, "a late Scrap Field hit gives one shard per Voyager")
		var fresh := FieldEffect.new()
		fresh.setup(k, 10.0, k.abilities.W)
		add_child(fresh)
		fresh.position = e1.position
		fresh._tick()
		check(k.passive_stacks == 4, "the next Scrap Field awards both shards again")
		k.passive_stacks = 0
		fresh._tick()
		late._tick()
		check(k.passive_stacks == 0, "neither field pays twice after spending shards")
		late.queue_free()
		fresh.queue_free()
		field.queue_free()

	# Kessler Syndrome: hit cap, extra bounces, shield lock.
	reset(all)
	var r: AbilityData = k.abilities["R"]
	var state := {"hits": {e1: 2}, "budget": r.bounces, "done": 1, "base": 10.0}
	check(EclipseKits._next_bounce(k, r, state, e2) == null, "a Voyager hit twice is skipped (no one else in reach)")
	state.hits = {}
	check(EclipseKits._next_bounce(k, r, state, e2) == e1, "the chain bounces to the nearest other enemy")
	e1.hp = e1.max_hp * 0.3
	state = {"hits": {}, "budget": r.bounces, "done": 0, "base": 10.0}
	EclipseKits._chain_arrive(k, r, state, e1)
	check(int(state.budget) == r.bounces + 1, "a hit on a Voyager below 40%% adds a bounce (%d)" % int(state.budget))
	check(e1.shield_cut_pct() >= 0.999 and e1.heal_cut_pct() == 0.0 and e1.shield_lock_time > 0.0, "a hit enemy can't gain shields (healing is untouched)")
	state = {"hits": {}, "budget": 50, "done": 0, "base": 10.0}
	e1.hp = e1.max_hp * 0.3
	for i in 10:
		EclipseKits._chain_arrive(k, r, state, e1)
	check(int(state.budget) <= r.max_bounces, "bounces never pass %d" % r.max_bounces)
	# A real cast flies hops between the two enemies.
	reset(all)
	var h1 := e1.hp
	var h2 := e2.hp
	check(k.cast("R", e1.global_position), "Kessler Syndrome casts")
	for i in 120:
		await get_tree().process_frame
		Game.match_time += 0.016
	var dmg_one := AbilityRunner.scaled_damage(k, r) + 4.0 * (k.passive_value("amount") + k.passive_value("ap_ratio") * k.ability_power)
	check(h1 - e1.hp > 0.0 and h2 - e2.hp > 0.0, "the cascade hits both enemies")
	check(h1 - e1.hp <= dmg_one * 2.0 + 1.0 and h2 - e2.hp <= dmg_one * 2.0 + 1.0, "no Voyager takes more than two hits")
	for n in all:
		n.queue_free()
	await frames(2)
