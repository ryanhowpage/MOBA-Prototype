extends Node
## Headless test for the 5v5 Relay gate and relics. Run from the project folder:
##   godot --headless --path . res://tests/relay_gate_smoke.tscn
## Checks the gate opens with the second drone pack, entry costs (300 for the
## starting team, 150 to follow, paid every entry, pool first), the two-way
## portal, the 90 s limit, the 3 min reform, relics for the killing team only
## (pick from the loadout, later wins upgrade to tier 3), and each relic's
## effect. Exits 1 on any failure.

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
			u.cancel_recall()
			# Bots can buy income items before their controllers are removed.
			for slot in Inventory.ITEM_SLOTS:
				u.inventory.clear_slot(slot)
			u.inventory.clear_slot(Inventory.WARD_SLOT)
			u.inventory.notify_changed()
			u._passive_gold_carry = 0.0


## G at the gate (or exit portal), then wait out the channel.
func _use_gate(c) -> String:
	var why: String = Game.team_systems.use_gate(c)
	if why == "":
		await _wait(Game.rules.gate_channel + 0.4)
	return why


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

	print("\n== Gate opening")
	_check(ts.gate_state == "closed" and ts.arena != null and Game.arena_rect.size.x > 0.0, "the gate starts closed; the arena exists off the map")
	_check(me.relic_loadout.size() == 3 and foe.relic_loadout.size() == 3, "every Voyager has a 3-relic loadout")
	_put(me, ts.gate_exit_point(blue))
	var why := ts.use_gate(me)
	_check(why != "", "closed gate refuses entry (%s)" % why)
	ts.drone_packs_spawned = 2
	await _frames(2)
	_check(ts.gate_state == "ready", "the gate opens when the second drone pack spawns")

	print("\n== Entering and leaving")
	_check(rules.gate_start_cost == 0 and rules.gate_follow_cost == 0, "the shipped gate is free to enter")
	var me_broke := me.gold
	pool.gold[blue] = 0.0
	me.gold = 0
	_check(ts.why_cannot_enter(me) == "", "with free entry, a Voyager with no gold can go in")
	me.gold = me_broke
	# The rest of this section checks the paid path, so give the gate a price.
	rules.gate_start_cost = 300
	rules.gate_follow_cost = 150
	pool.gold[blue] = 200.0
	me.gold = 500
	why = await _use_gate(me)
	_check(why == "" and Game.in_arena(me.global_position), "G at the gate starts the fight and takes you into the arena")
	_check(ts.gate_state == "fight" and ts.gate_starting_team == blue and ts.beast != null, "blue started it; the creature is there")
	# Hold the creature still so its hits don't cancel the channels below.
	ts.beast.apply_stun(9999.0)
	_check(pool.available(blue) == 0 and me.gold == 400, "entry costs 300: pool first (200), then your gold (100)")
	me.order_move(me.global_position + Vector3(40, 0, 40))
	_check(Game.in_arena(me.move_target) and me.move_target.x <= Game.arena_rect.end.x + 0.01, "moves inside the arena stay inside it, even to far clicks")
	me.stop()
	_put(foe, ts.gate_exit_point(red))
	pool.gold[red] = 0.0
	foe.gold = 1000
	why = await _use_gate(foe)
	_check(why == "" and Game.in_arena(foe.global_position) and foe.gold == 850, "the other team follows for 150 (%s, gold %d)" % [why, foe.gold])
	_put(me, ts.arena.spawn_point(blue))
	why = await _use_gate(me)
	_check(why == "" and not Game.in_arena(me.global_position) and ts.near_gate(me), "G at your exit portal takes you back out to the gate (free)")
	var g0 := me.gold
	why = await _use_gate(me)
	_check(why == "" and Game.in_arena(me.global_position) and g0 - me.gold == 300, "going back in costs another 300")
	_put(ally, ts.gate_exit_point(blue))
	ally.gold = 1000
	await _use_gate(ally)
	_check(Game.in_arena(ally.global_position), "an ally joins the fight")

	print("\n== Winning")
	var foe_relic_before = foe.relic
	ts.beast.take_damage(1e7, me)
	await _frames(3)
	_check(ts.gate_state == "reforming" and ts.gate_wins[blue] == 1, "the blue killing blow wins it; the creature will reform")
	_check(not Game.in_arena(me.global_position) and not Game.in_arena(foe.global_position) and not Game.in_arena(ally.global_position), "everyone comes back out of the gate")
	_check(me.relic_choice_pending and me.relic == null, "you're offered your loadout to pick from")
	_check(ally.relic == ally.relic_loadout[0] and ally.relic_tier == 1, "a bot ally takes its first relic (%s)" % (ally.relic.display_name if ally.relic else "none"))
	_check(foe.relic == foe_relic_before, "the losing team gets nothing")
	_check(me.order_pick_relic(1) and me.relic == me.relic_loadout[1] and me.relic_tier == 1 and not me.relic_choice_pending, "you pick one: %s, tier 1" % (me.relic.display_name if me.relic else "none"))
	why = ts.use_gate(me)
	_check(why != "", "while it reforms the gate is shut (%s)" % why)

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
	_check(puppet.relic_choice_pending and puppet.relic_loadout == srv_ally.relic_loadout, "and the client's champion shows the same picker")
	await _skip(3.0)
	_check(srv_ally.relic == srv_ally.relic_loadout[0] and not srv_ally.relic_choice_pending, "when the window runs out the first relic is taken")
	ClientWorld._set_relic(puppet, DedicatedServer._relic_state(srv_ally))
	_check(puppet.relic == srv_ally.relic and puppet.relic_tier == 1 and not puppet.relic_choice_pending, "and the client shows it (%s)" % (puppet.relic.display_name if puppet.relic else "none"))
	puppet.free()
	srv_ally.remove_meta("human_peer")

	rules.gate_start_cost = 0
	rules.gate_follow_cost = 0
	print("\n== Time limit and repeat wins")
	await _skip(rules.gate_reform_seconds + 1.0)
	_check(ts.gate_state == "ready", "the creature reforms 3 min after the fight")
	me.gold = 2000
	await _use_gate(me)
	var hp_in := me.hp + me.shield
	await _wait(4.0)
	_check(me.hp + me.shield < hp_in, "the creature fights back (%.0f -> %.0f)" % [hp_in, me.hp + me.shield])
	await _skip(rules.gate_fight_seconds + 1.0)
	await _frames(2)
	_check(ts.gate_state == "reforming" and not Game.in_arena(me.global_position) and me.relic_tier == 1, "after 90 s everyone is sent back with nothing")
	await _skip(rules.gate_reform_seconds + 1.0)
	await _use_gate(me)
	ts.beast.take_damage(1e7, me)
	await _frames(3)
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
		_put(me, ts.gate_exit_point(blue))
		await _use_gate(me)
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
	give.call("railcharge")
	me.relic_counter = 0
	var hp2 := foe2.hp
	for i in 4:
		Relics.on_attack(me, foe)
	_check(is_equal_approx(foe2.hp, hp2), "Railcharge: attacks 1-4 don't pierce")
	Relics.on_attack(me, foe)
	_check(foe2.hp < hp2, "Railcharge: the fifth pierces to the enemy behind (%.0f -> %.0f)" % [hp2, foe2.hp])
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
	_put(foe, Vector3(9, 0, 10))
	_put(foe2, Vector3(10, 0, 10))
	Relics.on_takedown(me)
	await _frames(3)
	_check(me.stealthed and not Game.can_see(red, me), "Phase Drive: hidden after a takedown")
	await _skip(1.5)
	_check(not me.stealthed, "Phase Drive: visible again after 1 s")
	_put(foe, Vector3(3, 0, 10))
	_put(foe2, Vector3(5, 0, 10))
	give.call("singularity_lens")
	var area := AbilityData.new()
	area.kind = "area"
	Relics.on_ability_hit(me, foe, area)
	_check(foe.is_slowed(), "Singularity Lens: area abilities slow")
	give.call("resonance_prism")
	Relics.on_support(me, ally, "heal")
	_check(ally.haste_time > 0.0, "Resonance Prism: heals give move speed")
	give.call("bastion_field")
	var ar0 := ally.armor
	Relics.on_support(me, ally, "shield")
	var bf: RelicData = me.relic
	_check(is_equal_approx(ally.armor - ar0, bf.at(bf.amount, 1)), "Bastion Field: shielding gives nearby allies +%d Kinetic Resist" % bf.at(bf.amount, 1))
	give.call("gravity_anchor")
	var d0 := Game.flat_dist(me.global_position, foe.global_position)
	why = Relics.use_active(me)
	await _wait(0.5)
	_check(why == "" and Game.flat_dist(me.global_position, foe.global_position) < d0 - 0.5, "Gravity Anchor (5): pulls nearby enemies in")
	why = Relics.use_active(me)
	_check(why != "", "Gravity Anchor: then on cooldown (%s)" % why)
