extends Node
## Headless test for the 5v5 Relay gate and relics. Run from the project folder:
##   godot --headless --path . res://tests/relay_gate_smoke.tscn
## Checks the 18:00 on-map fight, rewards, reform and relic effects.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var passive_gold := Shop.rules().passive_gold
	Shop.rules().passive_gold = 0.0
	await _run()
	Shop.rules().passive_gold = passive_gold
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _skip(seconds: float) -> void:
	Game.match_time += seconds
	await _frames(2)


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


func _start_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	get_tree().current_scene._wave_timer = 99999.0
	await _frames(1)
	# Bots may have started a base teleport before they were removed.
	for u in Game.units:
		if u.is_champion:
			# Isolate the relic's own heal and shield amounts.
			u.reactor_page = {}
			u.recalculate_stats()
			u.cancel_recall()
			# Bots can buy income items before their controllers are removed.
			for slot in Inventory.ITEM_SLOTS:
				u.inventory.clear_slot(slot)
			u.inventory.clear_slot(Inventory.WARD_SLOT)
			u.inventory.notify_changed()
			u._passive_gold_carry = 0.0


func _engage(c) -> void:
	var beast = Game.team_systems.beast
	_put(c, beast.home + Vector3(2, 0, 0))
	beast.take_damage(1.0, c)


func _run() -> void:
	await _start_match()
	var ts: TeamSystems = Game.team_systems
	var rules: TeamRules = Game.rules
	var pool: TeamPool = Game.pool
	var blue := Game.TEAM_BLUE
	var red := Game.TEAM_RED
	var me: Champion = Game.player
	var allies: Array = Game.units.filter(func(u): return u.is_champion and u.team == blue and u != me)
	var foes: Array = Game.units.filter(func(u): return u.is_champion and u.team == red)
	var ally: Champion = allies[0]
	var foe: Champion = foes[0]

	_check(ts.gate_state == "closed" and Game.arena_rect.size == Vector2.ZERO, "closed without an off-map arena")
	ts.drone_packs_spawned = 2
	Game.match_time = 1079
	ts._tick_relay_gate()
	_check(ts.gate_state == "closed", "drone packs do not open the gate")
	Game.match_time = 1080
	ts._tick_relay_gate()
	_check(ts.gate_state == "ready" and ts.beast.global_position == ts._gate_pos(), "Leviathan forms on the map at 18:00")
	var why := ""
	var gold := me.gold
	var shared := pool.available(blue)
	var cannon := Minion.new()
	cannon.configure("cannon", blue)
	cannon.druid_spawn_owner = me
	Game.world.add_child(cannon)
	cannon.global_position = ts.beast.home
	cannon.set_process(false)
	ts.beast.take_damage(1.0, cannon)
	_check(ts.gate_entered[blue].has(me), "a spawned minion enters its owner in the fight")
	_put(me, ts.beast.home + Vector3(2, 0, 0))
	_check(ts.gate_state == "fight" and me.gold == gold and pool.available(blue) == shared, "first hit starts a free fight")
	_engage(foe)
	cannon.druid_claim_owner = ally
	ts.beast.take_damage(1.0, cannon)
	_check(ts.gate_entered[blue].has(ally), "a Commandeered cannon enters its current commander")
	_put(ally, ts.beast.home + Vector3(2, 0, 0))

	print("\n== Winning")
	var foe_relic_before = foe.relic
	_engage(allies[1])
	ts.beast.take_damage(1e7, cannon)
	_check(me.stats.objectives == 1 and ally.stats.objectives == 1, "the spawning and commanding Voyagers each earn one objective")
	_check(allies[1].stats.objectives == 1 and allies[2].stats.objectives == 0, "only participating teammates earn an objective")
	_check(foe.stats.objectives == 0, "an opposing hitter earns no objective")
	cannon.queue_free()
	await _frames(3)
	_check(ts.gate_state == "reforming" and ts.gate_wins[blue] == 1, "the blue killing blow wins it; the creature will reform")
	_check(ts.near_gate(me) and ts.near_gate(ally) and ts.near_gate(foe), "participants stay at the river pit after a win")
	_check(me.relic_choice_pending and me.relic == null, "you're offered your loadout to pick from")
	_check(ally.relic == ally.relic_loadout[0] and ally.relic_tier == 1, "a bot ally takes its first relic (%s)" % (ally.relic.display_name if ally.relic else "none"))
	_check(foe.relic == foe_relic_before, "the losing team gets nothing")
	_check(me.order_pick_relic(1) and me.relic == me.relic_loadout[1] and me.relic_tier == 1 and not me.relic_choice_pending, "you pick one: %s, tier 1" % (me.relic.display_name if me.relic else "none"))
	_check(ts.beast == null, "Leviathan is absent while reforming")

	print("\n== Online players pick their own relic")
	# On a server Game.player is null: a person's champion is marked
	# human_peer and gets the pick window like the local player; the window
	# running out takes the first relic.
	var srv_ally = ally
	srv_ally.relic = null
	srv_ally.relic_tier = 0
	srv_ally.set_meta("human_peer", 5)
	Relics.award(srv_ally, 2.0)
	_check(srv_ally.relic_choice_pending and srv_ally.relic == null, "a server player's champion gets the pick window, not the first relic")
	var state := DedicatedServer._relic_state(srv_ally)
	_check(state.pending and state.loadout.size() == 3 and state.id == "", "the private state carries the window and the loadout (%s)" % [state.loadout])
	var puppet := Champion.new()
	ClientWorld._set_relic(puppet, state)
	srv_ally.add_timed_stats("bastion_field", {"armor": 1.0, "energy_resist": 1.0}, 2.0)
	_check(ClientWorld._set_relic(puppet, DedicatedServer._relic_state(srv_ally)) and puppet.timed_stats.has("bastion_field"), "Bastion Field reaches a client without a relic")
	for power in [1.0, 2.0]:
		srv_ally.add_timed_stats("momentum_core", {"attack_damage": power}, 2.0)
		_check(ClientWorld._set_relic(puppet, DedicatedServer._relic_state(srv_ally)) and puppet.timed_stats.momentum_core.stats.attack_damage == power, "Momentum Core updates client damage as it stacks")
	_check(ClientWorld._set_relic(puppet, state) and puppet.timed_stats.is_empty(), "Cleared relic buffs leave the client panel")
	_check(puppet.relic_choice_pending and puppet.relic_loadout == srv_ally.relic_loadout, "and the client's champion shows the same picker")
	await _skip(3.0)
	_check(srv_ally.relic == srv_ally.relic_loadout[0] and not srv_ally.relic_choice_pending, "when the window runs out the first relic is taken")
	_check(ClientWorld._set_relic(puppet, DedicatedServer._relic_state(srv_ally)), "the client sees the new relic as a change (so it recalculates stats)")
	_check(not ClientWorld._set_relic(puppet, DedicatedServer._relic_state(srv_ally)), "and the same state again isn't a change")
	_check(puppet.relic == srv_ally.relic and puppet.relic_tier == 1 and not puppet.relic_choice_pending, "and the client shows it (%s)" % (puppet.relic.display_name if puppet.relic else "none"))
	puppet.free()
	srv_ally.remove_meta("human_peer")

	_check(rules.gate_start_cost == 0 and rules.gate_follow_cost == 0, "gate entry costs are zero")
	print("\n== Time limit and repeat wins")
	await _skip(rules.gate_reform_seconds + 1.0)
	_check(ts.gate_state == "ready", "the creature reforms 3 min after the fight")
	me.gold = 2000
	_engage(me)
	var hp_in := me.hp + me.shield
	await _wait(4.0)
	_check(me.hp + me.shield < hp_in, "the creature fights back (%.0f -> %.0f)" % [hp_in, me.hp + me.shield])
	await _skip(rules.gate_fight_seconds + 1.0)
	await _frames(2)
	_check(ts.gate_state == "reforming" and not Game.in_arena(me.global_position) and me.relic_tier == 1, "after 90 s the fight ends without a reward")
	await _skip(rules.gate_reform_seconds + 1.0)
	_engage(me)
	_engage(foe)
	var wave_minion := Minion.new()
	wave_minion.configure("cannon", blue)
	Game.world.add_child(wave_minion)
	ts.beast.take_damage(1e7, wave_minion)
	wave_minion.queue_free()
	await _frames(3)
	_check(me.stats.objectives == 2 and foe.stats.objectives == 0, "a lane minion finish credits only recent hitters on its team")
	_check(me.relic_tier == 2 and not me.relic_choice_pending, "a second win upgrades your relic to tier 2")
	for i in 3:
		Relics.award(me, 10.0)
	_check(me.relic_tier == 3, "tiers cap at 3")

	print("\n== Gate gold and the Leviathan siege")
	var wins := 0
	for w in ts.gate_wins:
		wins += w
	_check(ts.gate_win_gold(1) == rules.gate_win_gold_each and ts.gate_win_gold(3) == rules.gate_win_gold_each + 2 * rules.gate_win_gold_step, "later gate wins pay more gold (%d, then %d)" % [ts.gate_win_gold(1), ts.gate_win_gold(3)])
	_check(not ts.siege_active(blue) or wins >= rules.siege_from_win, "no siege before win %d" % rules.siege_from_win)
	while wins < rules.siege_from_win:
		await _skip(rules.gate_reform_seconds + 1.0)
		_engage(me)
		var g_before := ally.gold
		ts.beast.take_damage(1e7, me)
		await _frames(3)
		wins += 1
		_check(ally.gold - g_before >= ts.gate_win_gold(wins), "win %d pays every blue Voyager %d gold, even ones outside" % [wins, ts.gate_win_gold(wins)])
	_check(ts.siege_active(blue) and not ts.siege_active(red), "win %d starts blue's Leviathan siege" % rules.siege_from_win)
	var smults := {}
	_check(ts.take_reinforced_wave(blue, smults) and absf(float(smults.get("hp", 0.0)) - rules.siege_minion_hp_mult) < 0.001, "blue's waves spawn stronger during the siege")
	_check(not ts.take_reinforced_wave(red, {}), "red's waves stay normal")
	_check(absf(ts.attacker_structure_mult(me) - rules.siege_structure_damage_mult) < 0.001 and absf(ts.attacker_structure_mult(foe) - 1.0) < 0.001, "blue deals x%.2f damage to structures" % rules.siege_structure_damage_mult)
	await _skip(rules.siege_seconds + 1.0)
	_check(not ts.siege_active(blue), "the siege ends after %d s" % int(rules.siege_seconds))

	print("\n== Relic effects")
	_put(me, Vector3(0, 0, 10))
	_put(ally, Vector3(1, 0, 10))
	_put(foe, Vector3(3, 0, 10))
	var foe2: Champion = foes[1]
	_put(foe2, Vector3(5, 0, 10))
	await _frames(2)
	var give := func(id: String):
		me.relic = Relics.by_id(id)
		me.relic_tier = 1
		me.relic_ready_at = 0.0
		me.recalculate_stats()
	me.relic = null
	me.recalculate_stats()
	var kin_bare := me.attack_damage
	var as_bare := me.attack_speed
	give.call("railcharge")
	_check(is_equal_approx(me.attack_damage - kin_bare, me.relic.stats_at(1)["attack_damage"]), "Relic stats: Railcharge I gives +%d KIN" % me.relic.stats_at(1)["attack_damage"])
	give.call("phase_drive")
	var rc: RelicData = me.relic
	var ap_bare := me.ability_power
	me.relic = null
	me.recalculate_stats()
	ap_bare = me.ability_power
	give.call("phase_drive")
	var adapt: float = rc.stats_at(1)[RelicData.ADAPTIVE]
	var druid := Champion.new()
	druid.data = load("res://data/drone_druid.tres")
	_check(druid.adaptive_is_energy({}), "Adaptive stat: an Enchanter with no NRG ratios (Drone Druid) defaults to NRG")
	druid.free()
	if me.adaptive_is_energy({}):
		_check(is_equal_approx(me.ability_power - ap_bare, adapt), "Adaptive stat: an NRG kit with no items gets +%d NRG" % adapt)
	else:
		_check(is_equal_approx(me.attack_damage - kin_bare, roundf(adapt * RelicData.ADAPTIVE_KIN)), "Adaptive stat: a KIN kit with no items gets +%d KIN" % roundf(adapt * RelicData.ADAPTIVE_KIN))
	me.synergy_stats["test_nrg"] = {"ability_power": 100.0}
	me.recalculate_stats()
	_check(is_equal_approx(me.ability_power - ap_bare, 100.0 + adapt) and is_equal_approx(me.attack_damage, kin_bare), "Adaptive stat: building NRG makes it NRG")
	# A timed KIN buff mid-fight (Momentum Core) doesn't flip an NRG build.
	me.add_timed_stats("test_kin", {"attack_damage": 150.0}, 30.0)
	_check(is_equal_approx(me.ability_power - ap_bare, 100.0 + adapt), "Adaptive stat: a timed KIN buff doesn't flip an NRG build")
	me.timed_stats.erase("test_kin")
	me.synergy_stats.erase("test_nrg")
	me.synergy_stats["test_kin"] = {"attack_damage": 100.0}
	me.recalculate_stats()
	_check(is_equal_approx(me.attack_damage - kin_bare, 100.0 + roundf(adapt * RelicData.ADAPTIVE_KIN)) and is_equal_approx(me.ability_power, ap_bare), "Adaptive stat: building KIN makes it KIN")
	me.synergy_stats.erase("test_kin")
	me.recalculate_stats()
	_check(rc.text_at(1).begins_with("+40 NRG or +24 KIN"), "Relic text starts with its stats (%s)" % rc.text_at(1))
	me.relic_tier = 3
	me.synergy_stats["test_kin"] = {"attack_damage": 100.0}
	me.recalculate_stats()
	_check(is_equal_approx(me.attack_damage - kin_bare, 100.0 + roundf(rc.stats_at(3)[RelicData.ADAPTIVE] * RelicData.ADAPTIVE_KIN)), "Relic stats follow the tier")
	me.synergy_stats.erase("test_kin")
	me.recalculate_stats()
	give.call("railcharge")
	me.relic_counter = 0
	var hp2 := foe2.hp
	var rail: RelicData = me.relic
	var every := int(rail.at(rail.amount_b, 1))
	for i in every - 1:
		Relics.on_attack(me, foe)
	_check(is_equal_approx(foe2.hp, hp2), "Railcharge: attacks 1-%d don't pierce" % (every - 1))
	Relics.on_attack(me, foe)
	_check(foe2.hp < hp2, "Railcharge: attack %d pierces to the enemy behind (%.0f -> %.0f)" % [every, hp2, foe2.hp])
	give.call("momentum_core")
	var ad0 := me.attack_damage
	Relics.on_damaged(me, 400.0)
	var mc: RelicData = me.relic
	var want_kin := floorf(minf(mc.at(mc.amount, 1), 400.0 / mc.at(mc.amount_b, 1)))
	_check(is_equal_approx(me.attack_damage - ad0, want_kin), "Momentum Core: 400 damage taken -> +%d KIN (%.1f)" % [want_kin, me.attack_damage - ad0])
	await _skip(5.0)
	_check(is_equal_approx(me.attack_damage, ad0), "Momentum Core: it fades after 4 s")
	give.call("hull_plating")
	me.shield = 0.0
	Relics.on_damaged(me, 500.0)
	var hp_r: RelicData = me.relic
	_check(is_equal_approx(me.shield, 500.0 * hp_r.at(hp_r.amount, 1) / 100.0), "Hull Plating: %d%% of 500 damage comes back as a shield (%.0f)" % [hp_r.at(hp_r.amount, 1), me.shield])
	give.call("phase_drive")
	var rcl: RelicData = me.relic
	me.cooldowns["Q"] = 10.0
	me.cooldowns["R"] = 10.0
	me.on_assist(foe)
	_check(is_equal_approx(me.cooldowns["Q"], 10.0 * (1.0 - rcl.at(rcl.amount, 1) / 100.0)) and is_equal_approx(me.cooldowns["R"], 10.0),
			"Phase Drive: an assist takes %d%% off Q/W/E cooldowns, not R (Q %.1f, R %.1f)" % [rcl.at(rcl.amount, 1), me.cooldowns["Q"], me.cooldowns["R"]])
	me.cooldowns["Q"] = 0.0
	me.cooldowns["R"] = 0.0
	var pdr: RelicData = me.relic
	me.set_meta("phase_combat_at", -INF)
	foe.shield = 0.0
	var fhp := foe.hp
	Relics.on_attack(me, foe)
	_check(is_equal_approx(fhp, foe.hp), "Phase Drive: releasing an attack doesn't fire it (it waits for the hit)")
	Relics.on_attack_landed(me, foe, 0.0)
	_check(is_equal_approx(fhp, foe.hp), "Phase Drive: a hit that did nothing (parried) doesn't fire or spend it")
	Relics.on_attack_landed(me, foe, 10.0)
	var want_true := foe.max_hp * pdr.at(pdr.duration, 1) / 100.0
	_check(fhp - foe.hp >= want_true - 0.5, "Phase Drive: the first hit out of combat deals %.1f%% max health true damage (%.0f)" % [pdr.at(pdr.duration, 1), fhp - foe.hp])
	fhp = foe.hp
	Relics.on_attack_landed(me, foe, 10.0)
	_check(is_equal_approx(fhp, foe.hp), "Phase Drive: the next hit right after doesn't")
	await _skip(pdr.at(pdr.amount_b, 1) + 0.5)
	fhp = foe.hp
	Relics.on_ability_hit(me, foe, AbilityData.new(), 0.0)
	_check(is_equal_approx(fhp, foe.hp), "Phase Drive: a parried ability doesn't fire it")
	Relics.on_ability_hit(me, foe, AbilityData.new(), 20.0)
	_check(fhp - foe.hp >= want_true - 0.5, "Phase Drive: %d s out of combat arms it again (an ability hit)" % pdr.at(pdr.amount_b, 1))
	me.set_meta("phase_combat_at", Game.match_time - 10.0)
	Relics.on_damaged(me, 50.0, foe)
	fhp = foe.hp
	Relics.on_attack_landed(me, foe, 10.0)
	_check(is_equal_approx(fhp, foe.hp), "Phase Drive: taking a hit from an enemy Voyager is combat")
	var pet := Pet.new()
	pet.owner_champ = me
	pet.team = me.team
	me.set_meta("phase_combat_at", -INF)
	pet._on_attack_landed(foe, 0.0)
	_check(is_equal_approx(fhp, foe.hp), "A blocked pet attack leaves Phase Drive armed")
	pet._on_attack_landed(foe, 10.0)
	_check(fhp - foe.hp >= want_true - 0.5, "A pet attack triggers its owner's Phase Drive")
	me.set_meta("phase_combat_at", -INF)
	fhp = foe.hp
	pet._after_ram(foe, 10.0, false, AbilityData.new())
	_check(fhp - foe.hp >= want_true - 0.5, "Intercept Course triggers its owner's Phase Drive")
	pet.free()
	_check(Relics.default_loadout("Assassin").size() == 3 and Relics.default_loadout("Assassin")[0].champion_class == "Assassin", "Assassins default to an Assassin relic")
	_put(foe, Vector3(3, 0, 10))
	_put(foe2, Vector3(5, 0, 10))
	give.call("singularity_lens")
	var area := AbilityData.new()
	area.kind = "area"
	Relics.on_ability_hit(me, foe, area)
	_check(foe.is_slowed(), "Singularity Lens: area abilities slow")
	give.call("resonance_prism")
	ally.shield = 0.0
	ally.set_meta("resonance_prism_ready", -INF)
	Relics.on_support(me, ally, "heal")
	var rp: RelicData = me.relic
	_check(ally.haste_time > 0.0, "Resonance Prism: heals give move speed")
	_check(is_equal_approx(ally.shield, rp.at(rp.amount_b, 1)), "Resonance Prism: and a %d shield (%.0f)" % [rp.at(rp.amount_b, 1), ally.shield])
	var sh1 := ally.shield
	Relics.on_support(me, ally, "heal")
	_check(is_equal_approx(ally.shield, sh1), "Resonance Prism: the shield waits %d s per ally" % rp.at(rp.cooldown, 1))
	give.call("bastion_field")
	ally.timed_stats.erase("bastion_field")
	ally.recalculate_stats()
	var ar0 := ally.armor
	var er0 := ally.energy_resist
	Relics.on_cc(me, foe)
	var bf: RelicData = me.relic
	_check(is_equal_approx(ally.armor - ar0, bf.at(bf.amount, 1)) and is_equal_approx(ally.energy_resist - er0, bf.at(bf.amount, 1)),
			"Bastion Field: crowd-controlling an enemy Voyager gives nearby allies +%d Kinetic and Energy Resist" % bf.at(bf.amount, 1))
	_check(me.relic_ready_at > Game.match_time, "Bastion Field: then waits %d s" % bf.at(bf.cooldown, 1))
	ally.timed_stats.erase("bastion_field")
	ally.recalculate_stats()
	Relics.on_support(me, ally, "shield")
	_check(is_equal_approx(ally.armor, ar0), "Bastion Field: a shield during the wait does nothing")
	me.relic_ready_at = 0.0
	Relics.on_support(me, ally, "shield")
	_check(is_equal_approx(ally.armor - ar0, bf.at(bf.amount, 1)), "Bastion Field: shielding anyone triggers it too")
	me.relic_ready_at = 0.0
	ally.timed_stats.erase("bastion_field")
	ally.recalculate_stats()
	Relics.on_cc(me, ally)
	_check(is_equal_approx(ally.armor, ar0), "Bastion Field: crowd control on an ally doesn't count")
	me.relic_ready_at = 0.0
	var speed_up := AbilityData.new()
	speed_up.kind = "haste"
	AbilityRunner.execute(me, speed_up, me.global_position)
	_check(is_equal_approx(ally.armor - ar0, bf.at(bf.amount, 1)), "Bastion Field: casting a buff (a speed boost) triggers it too")
	var shield_spell := AbilityData.new()
	shield_spell.kind = "turn_the_tide"
	shield_spell.duration = 2.0
	shield_spell.radius = 0.0
	shield_spell.cast_range = 6.0
	shield_spell.empty_share = 10.0
	me.roche_bank = 10.0
	me.relic_ready_at = 0.0
	RocheKit.execute(me, shield_spell, me.global_position, Vector3.ZERO)
	_check(me.relic_ready_at > Game.match_time, "Turn The Tide triggers Bastion on self")
	me.relic_ready_at = 0.0
	me.roche_pool_heal = 10.0
	me.hp -= 10.0
	RocheKit._payout(me)
	_check(me.relic_ready_at > Game.match_time, "A heal-only Tidal Tithe payout triggers Bastion")
	me.relic_ready_at = 0.0
	me.roche_pool_shield = 10.0
	RocheKit._payout(me)
	_check(me.relic_ready_at > Game.match_time, "Tidal Tithe shield triggers Bastion")
	me.relic_ready_at = 0.0
	EclipseKits._totality(me, shield_spell)
	_check(me.relic_ready_at > Game.match_time, "Totality triggers Bastion on self")
	me.relic_ready_at = 0.0
	EclipseKits._clear_orbit(me, shield_spell, me.global_position)
	_check(me.relic_ready_at > Game.match_time, "Clear Orbit triggers Bastion on self")
	me.relic_ready_at = 0.0
	EclipseKits._eclipse_step(me, shield_spell, ally.global_position)
	await _wait(0.5)
	_check(me.relic_ready_at > Game.match_time, "Shield Step triggers Bastion on arrival")
	_put(me, Vector3(0, 0, 10))
	give.call("resonance_prism")
	shield_spell.also_caster = true
	me.set_meta("resonance_prism_ready", -INF)
	ally.set_meta("resonance_prism_ready", -INF)
	EclipseKits._clear_orbit(me, shield_spell, ally.global_position)
	_check(me.get_meta("resonance_prism_ready") > Game.match_time and ally.get_meta("resonance_prism_ready") > Game.match_time, "Shared Orbit triggers Prism on both recipients")
	give.call("gravity_anchor")
	_check(not me.relic.effect_text_at(1).contains("(8)"), "Gravity Anchor leaves the binding to the HUD")
	_check(Shop.get_item("inertia_plating").description.contains("basic attack"), "Inertia Plating names the attack that spends its charge")
	var d0 := Game.flat_dist(me.global_position, foe.global_position)
	var bot := BotAI.new()
	bot.champ = me
	me.hp = me.max_hp
	for timer in ["recall_left", "channel_left", "beam_channel_left"]:
		var previous = me.get(timer)
		me.set(timer, 1.0)
		bot._try_relic_active()
		_check(me.relic_ready_at <= Game.match_time, "Gravity Anchor waits during " + timer)
		me.set(timer, previous)
	me.hp = 1.0
	bot._try_relic_active()
	_check(me.relic_ready_at <= Game.match_time, "A retreating bot saves Gravity Anchor")
	me.hp = me.max_hp
	foe.cc_immune_time = 1.0
	foe2.cc_immune_time = 1.0
	bot._try_relic_active()
	_check(me.relic_ready_at <= Game.match_time, "A bot saves Gravity Anchor against immune enemies")
	foe.cc_immune_time = 0.0
	bot._try_relic_active()
	bot.free()
	_check(me.relic_ready_at > Game.match_time, "A bot uses its ready Gravity Anchor near an enemy Voyager")
	await _wait(0.5)
	_check(Game.flat_dist(me.global_position, foe.global_position) < d0 - 0.5, "Gravity Anchor: pulls nearby enemies in")
	why = Relics.use_active(me)
	_check(why != "", "Gravity Anchor: then on cooldown (%s)" % why)
