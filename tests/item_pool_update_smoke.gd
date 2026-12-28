extends Node
## Headless test for the item pool update (starters, crit, on-hit, spell
## drain, burns, speed, support, tank and assassin items). Run from the
## project folder:
##   godot --headless --path . res://tests/item_pool_update_smoke.tscn
## 1. Every new item loads with an icon, a price that covers its recipe and
##    real stats or an effect.
## 2. Four different crit item paths reach 100% crit chance.
## 3. Passives do what their text says (on-hit, crits, burns, spell drain,
##    auras, speed, support, tank and assassin effects).
## 4. The new actives work: Clarity Relay, Mender Pylon, Charge Beacon,
##    Phase Blinker and the reworked Interceptor Harness.
## Exits 1 on any failure.

const NEW_IDS := ["recon_sidearm", "leech_coil", "insulated_liner", "scout_fins", "medic_satchel",
	"trim_fins", "drain_filament", "charged_rounds", "igniter_cell", "mending_prism", "sight_rail",
	"trigger_assembly", "care_matrix", "ultralight_thrusters", "strider_optics", "ricochet_coilgun",
	"lifeline_tracer", "deadeye_scope", "hullbreaker_lance", "crimson_scope", "grinder_rounds",
	"arc_cartridge", "spin_up_barrel", "primer_gauntlet", "static_primer", "drain_prism", "void_siphon",
	"ravager_gauntlet", "leech_core", "bloodglass_edge", "thermite_codex", "pyre_matrix", "scorch_mantle",
	"slipstream_mantle", "couriers_halo", "pursuit_servos", "wake_coil", "ghost_vane", "inertia_plating",
	"charge_beacon", "clarity_relay", "sanctum_lens", "harmonic_conduit", "overflow_vessel", "anchor_bond",
	"resonant_chime", "starlight_censer", "mender_pylon", "recovery_matrix", "leech_furnace",
	"frostbound_hull", "gravlock_bulwark", "unyielding_core", "colossus_frame", "reactive_ablative",
	"lattice_bastion", "cutthroat_edge", "reaper_coil", "nightfall_shard", "bailout_harness", "coup_blade",
	"phase_blinker", "forge_core"]

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


func _give(c, ids: Array) -> void:
	for i in Inventory.ITEM_SLOTS:
		c.inventory.slots[i] = null
	for id in ids:
		c.inventory.add(Shop.get_item(id))
	c.inventory.active_cooldowns = {}
	c.timed_stats = {}
	c.inventory.notify_changed()


func _reset(c) -> void:
	if not c.alive:
		var p: Vector3 = c.global_position
		c.revive_now()
		_put(c, p)
	c.hp = c.max_hp
	c.shield = 0.0
	c.wounded_time = 0.0
	c.slow_time = 0.0
	c.stun_time = 0.0
	c.item_burn_time = 0.0
	c.timed_stats = {}
	c.recalculate_stats()


## A basic attack from `c` on `t` that lands now (melee path).
func _attack(c, t, crit := false) -> float:
	Unit.pending_source = "attack"
	Unit.pending_crit = Crits.ATTACK if crit else Crits.NONE
	var dealt: float = t.take_damage(100.0, c, Unit.DMG_KINETIC)
	Unit.pending_crit = Crits.NONE
	c._on_attack_landed(t, dealt)
	Unit.pending_source = null
	return dealt


func _ability_hit(c, t, a: AbilityData, amount := 100.0) -> float:
	Unit.pending_source = a
	var dealt: float = t.take_damage(amount, c, Unit.DMG_ENERGY)
	Unit.pending_source = null
	return dealt


func _clear_area(center: Vector3, keep: Array) -> void:
	for u in Game.units:
		if keep.has(u) or u.is_structure or not u.alive:
			continue
		if Game.flat_dist(u.global_position, center) < 30.0:
			if u.is_ward:
				u.die(null)
			else:
				_put(u, u.global_position + Vector3(0, 0, 70))


func _run() -> void:
	print("\n== Data")
	for id in NEW_IDS:
		var it := Shop.get_item(id)
		if it == null:
			_check(false, "%s loads" % id)
			continue
		var parts := 0
		for r in it.recipe:
			var p := Shop.get_item(r)
			parts += p.cost if p != null else 999999
		var has_power: bool = it.stat_text() != "" or it.effect != "none" or it.active != null
		_check(it.icon != null and it.cost >= parts and has_power and it.purchasable,
				"%s: icon, %d g covers its parts (%d g), %s" % [it.display_name, it.cost, parts, it.stat_text()])
	var h := Shop.get_item("interceptor_harness")
	_check(h.heal_shield_power == 0.0 and h.cost == 1550 and h.max_hp == 250.0, "Interceptor Harness reworked: no heal and shield power, 1550 g")

	print("\n== Crit paths")
	var paths := {
		"attack speed": ["hairtrigger_carbine", "strider_optics", "ricochet_coilgun", "lifeline_tracer"],
		"raw damage": ["overclock_rail", "deadeye_scope", "hullbreaker_lance", "crimson_scope"],
		"mixed": ["overclock_rail", "hairtrigger_carbine", "strider_optics", "crimson_scope"],
		"safe": ["overclock_rail", "lifeline_tracer", "crimson_scope", "hairtrigger_carbine"],
	}
	for k in paths:
		var total := 0.0
		for id in paths[k]:
			total += Shop.get_item(id).crit_chance
		_check(is_equal_approx(total, 1.0), "%s path reaches 100%% crit (%.0f%%)" % [k, total * 100.0])

	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)
	# Measure the items without Recommended page bonuses to damage, tenacity or healing.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
	var me: Champion = Game.player
	var blue := Game.TEAM_BLUE
	var allies: Array = Game.units.filter(func(u): return u.is_champion and u.team == blue and u != me)
	var ally: Champion = allies[0]
	var ally2: Champion = allies[1]
	var foe: Champion = Game.units.filter(func(u): return u.is_champion and u.team != blue)[0]
	var y: float = me.global_position.y
	var center := Vector3(0, y, 40)
	_clear_area(center, [me, ally, ally2, foe])
	_put(me, center)
	_put(ally, center + Vector3(3, 0, 0))
	_put(ally2, center + Vector3(0, 0, 20))
	_put(foe, center + Vector3(-2, 0, 0))
	var a := AbilityData.new()
	a.key = "Q"
	a.kind = "skillshot"
	var area := AbilityData.new()
	area.key = "W"
	area.kind = "area"
	area.radius = 3.0

	print("\n== On-hit")
	_reset(foe)
	_give(me, ["grinder_rounds"])
	var before := foe.hp
	_attack(me, foe)
	var plain_hp := foe.hp
	_reset(foe)
	_give(me, [])
	_attack(me, foe)
	_check(plain_hp < foe.hp - 10.0, "Grinder Rounds adds current-health damage on hit (%.0f vs %.0f)" % [before - plain_hp, before - foe.hp])
	_reset(foe)
	_give(me, ["spin_up_barrel"])
	for i in 6:
		_attack(me, foe)
	_check(me.inventory._spin_stacks == 6 and me.timed_stats.has("item_spin_up"), "Spin-Up Barrel stacks to 6")
	_give(me, ["primer_gauntlet"])
	_reset(foe)
	me.inventory.on_cast(a)
	var hp_a := foe.hp
	_attack(me, foe)
	var primed := hp_a - foe.hp
	hp_a = foe.hp
	_attack(me, foe)
	_check(primed > hp_a - foe.hp + 20.0, "Primer Gauntlet: the attack after a cast hits harder (%.0f vs %.0f)" % [primed, hp_a - foe.hp])
	_give(me, ["colossus_frame"])
	_check(me.max_hp > me.data.max_hp + me.data.hp_per_level * (me.level - 1) + 450.0, "Colossus Frame raises max health by 6% too")

	print("\n== Crit effects")
	_give(me, ["strider_optics"])
	_reset(foe)
	_attack(me, foe, true)
	_check(me.timed_stats.has("item_crit_haste"), "Strider Optics: a crit gives move speed")
	_give(me, ["crimson_scope"])
	me.hp = me.max_hp * 0.5
	var hp_m := me.hp
	_attack(me, foe, false)
	var normal_heal := me.hp - hp_m
	hp_m = me.hp
	_attack(me, foe, true)
	_check(me.hp - hp_m > normal_heal * 1.2, "Crimson Scope: crits heal more from lifesteal")
	_give(me, ["deadeye_scope"])
	_reset(foe)
	foe.hp = foe.max_hp * 0.3
	Unit.pending_crit = Crits.ATTACK
	var m1 := me.outgoing_damage_mult(foe)
	Unit.pending_crit = Crits.NONE
	_check(m1 > 1.1, "Deadeye Scope: crits on low-health Voyagers deal more (x%.2f)" % m1)

	print("\n== Spell drain and burns")
	_reset(foe)
	_give(me, ["drain_prism"])
	me.hp = me.max_hp * 0.5
	var hp_d := me.hp
	_ability_hit(me, foe, a, 200.0)
	var single := me.hp - hp_d
	hp_d = me.hp
	_reset(foe)
	_ability_hit(me, foe, area, 200.0)
	var area_heal := me.hp - hp_d
	_check(single > 0.0 and area_heal > 0.0 and area_heal < single * 0.5, "spell drain heals, a third from area hits (%.1f vs %.1f)" % [single, area_heal])
	_give(me, ["thermite_codex"])
	_reset(foe)
	_ability_hit(me, foe, a)
	_check(foe.item_burn_time > 2.5 and foe.item_burn_dps > foe.max_hp * 0.014, "Thermite Codex burns for 1.5% max health per second")
	var hp_b := foe.hp
	await get_tree().create_timer(1.2).timeout
	_check(foe.hp < hp_b, "and the burn ticks")

	print("\n== Speed and auras")
	_give(me, ["slipstream_mantle"])
	_put(ally, center + Vector3(3, 0, 0))
	await get_tree().create_timer(0.4).timeout
	_check(ally.timed_stats.has("item_aura_slipstream_mantle"), "Slipstream Mantle: nearby allies get its aura")
	_check(not ally2.timed_stats.has("item_aura_slipstream_mantle"), "far allies don't")
	_give(me, ["ultralight_thrusters"])
	var boots_speed := me.move_speed
	_give(me, ["ultralight_thrusters", "trim_fins"])
	_check(me.move_speed > boots_speed + 0.2, "Trim Fins stack with boots (+%.2f)" % (me.move_speed - boots_speed))
	_give(me, ["pursuit_servos"])
	_attack(me, foe)
	_check(me.timed_stats.has("item_hit_haste"), "Pursuit Servos: hitting a Voyager speeds you up")

	print("\n== Support")
	_give(me, ["sanctum_lens"])
	ally.hp = ally.max_hp * 0.3
	var low := AbilityRunner.ally_amount(me, ally, 100.0)
	ally.hp = ally.max_hp
	var high := AbilityRunner.ally_amount(me, ally, 100.0)
	_check(low > high * 1.15, "Sanctum Lens: heals on low-health allies are stronger (%.0f vs %.0f)" % [low, high])
	_give(me, ["overflow_vessel"])
	_reset(ally)
	ally.heal(200.0, me)
	_check(ally.shield > 0.0, "Overflow Vessel: overhealing becomes a shield (%.0f)" % ally.shield)
	_give(me, ["harmonic_conduit"])
	_reset(ally)
	ally.hp = ally.max_hp * 0.5
	ally.heal(50.0, me)
	_check(ally.conduit_until > Game.match_time and ally.timed_stats.has("item_conduit"), "Harmonic Conduit: a heal powers up the ally's attacks")
	_give(me, ["couriers_halo"])
	ally.hp = ally.max_hp * 0.5
	ally.heal(50.0, me)
	_check(ally.current_haste_move_pct() > 0.1, "Courier's Halo: a heal speeds the ally up")
	_give(me, ["anchor_bond"])
	ally.hp = ally.max_hp * 0.5
	ally.heal(50.0, me)
	await get_tree().create_timer(0.4).timeout
	_check(me.inventory.bonded == ally and ally.timed_stats.has("item_bond"), "Anchor Bond: the healed ally is bonded")
	_give(me, ["starlight_censer"])
	_reset(foe)
	_ability_hit(me, foe, a)
	ally.hp = ally.max_hp * 0.5
	var hp_c := ally.hp
	_attack(ally, foe)
	_check(ally.hp > hp_c, "Starlight Censer: an ally hitting your mark heals")

	print("\n== Tank")
	_give(me, ["frostbound_hull"])
	_reset(foe)
	var as0 := foe.attack_speed
	_reset(me)
	_attack(foe, me)
	_check(foe.attack_speed < as0, "Frostbound Hull: attackers lose attack speed")
	_give(me, ["gravlock_bulwark"])
	_reset(foe)
	foe.apply_slow(0.3, 1.0)
	foe.mark_cc(me, 1.0, false)
	_check(foe.is_grounded(), "Gravlock Bulwark: your slows ground")
	_give(me, ["unyielding_core"])
	_check(is_equal_approx(me.tenacity, 0.2), "Unyielding Core gives 20% tenacity")
	me.apply_stun(0.5)
	_check(me.timed_stats.has("item_unyielding"), "and resists when stunned")
	_reset(me)
	_give(me, ["leech_furnace"])
	_reset(foe)
	me.inventory._out_of_combat = 0.0
	var hp_f := foe.hp
	await get_tree().create_timer(1.1).timeout
	_check(foe.hp < hp_f, "Leech Furnace drains enemies next to you")
	_give(me, ["reactive_ablative"])
	_reset(me)
	_reset(foe)
	var hp_r := foe.hp
	me.take_damage(250.0, foe, Unit.DMG_TRUE)
	me.take_damage(250.0, foe, Unit.DMG_TRUE)
	_check(foe.hp < hp_r and foe.is_slowed(), "Reactive Ablative pulses after a burst")
	_give(me, ["recovery_matrix"])
	_reset(me)
	me.hp = me.max_hp * 0.5
	me.inventory._since_damaged = 10.0
	var hp_rec := me.hp
	await get_tree().create_timer(0.5).timeout
	_check(me.hp > hp_rec + me.max_hp * 0.005, "Recovery Matrix regenerates out of combat")

	print("\n== Assassin")
	_reset(me)
	_give(me, ["cutthroat_edge"])
	_reset(foe)
	var hp_o := foe.hp
	_attack(me, foe)
	var first := hp_o - foe.hp
	hp_o = foe.hp
	_attack(me, foe)
	_check(first > hp_o - foe.hp + 30.0, "Cutthroat Edge: the opening hit deals more")
	_give(me, ["coup_blade"])
	foe.hp = foe.max_hp * 0.2
	_check(me.outgoing_damage_mult(foe) >= 1.19, "Coup Blade: +20% on low-health targets")
	_give(me, ["nightfall_shard"])
	_reset(foe)
	_ability_hit(me, foe, a)
	var hp_n := foe.hp
	_ability_hit(me, foe, area, 0.01)
	_check(foe.hp < hp_n - 30.0, "Nightfall Shard: two different abilities burst")
	_give(me, ["bailout_harness"])
	_reset(me)
	me.apply_slow(0.5, 3.0)
	me.take_damage(me.max_hp * 0.7, foe, Unit.DMG_TRUE)
	_check(not me.is_slowed() and me.current_haste_move_pct() > 0.5, "Bailout Harness: removes slows and speeds you at low health")
	_reset(me)

	print("\n== Actives")
	_reset(ally)
	_put(me, center)
	_put(ally, center + Vector3(3, 0, 0))
	_give(me, ["clarity_relay"])
	ally.apply_stun(3.0)
	me.apply_slow(0.5, 3.0)
	_check(me.use_active(0, me.global_position), "Clarity Relay fires")
	_check(not ally.is_stunned() and not me.is_slowed() and ally.tenacity >= 0.2, "and cleanses you and nearby allies, with tenacity")
	_give(me, ["mender_pylon"])
	ally.hp = ally.max_hp * 0.5
	var hp_p := ally.hp
	_check(me.use_active(0, ally.global_position), "Mender Pylon fires")
	var pylon: FieldEffect
	for node in Game.world.get_children():
		if node is FieldEffect and node.ability == Shop.get_item("mender_pylon").active:
			pylon = node
	_check(pylon != null, "Mender Pylon creates the healing field")
	if pylon != null:
		var tick := AbilityRunner.ally_amount(me, ally, ally.max_hp * 0.01)
		pylon._process(pylon.ability.delay)
		_check(is_equal_approx(ally.hp - hp_p, tick), "the first half-second of healing uses allied heal power")
		pylon._process(pylon.ability.duration)
		_check(is_equal_approx(ally.hp - hp_p, 8 * tick), "the full four seconds heal for eight ticks")
	_give(me, ["charge_beacon"])
	_put(ally, center + Vector3(3, 0, 0))
	_check(me.use_active(0, me.global_position) and ally.current_haste_move_pct() >= 0.39 and me.current_haste_move_pct() >= 0.39, "Charge Beacon speeds you and nearby allies")
	_give(me, ["phase_blinker"])
	var p0 := me.global_position
	_check(me.use_active(0, p0 + Vector3(10, 0, 0)) and absf(Game.flat_dist(p0, me.global_position) - 4.0) < 0.3, "Phase Blinker blinks 4 m")
	_give(me, ["interceptor_harness"])
	_put(me, center)
	_put(ally, center + Vector3(6, 0, 0))
	_put(foe, center + Vector3(7, 0, 0))
	_reset(foe)
	_check(me.use_active(0, ally.global_position), "Interceptor Harness dashes to an ally")
	await get_tree().create_timer(1.0).timeout
	_check(foe.is_slowed() and me.timed_stats.has("item_guard_resist"), "and slows enemies where it lands, with resists per enemy")

	print("\n== Forge Cores")
	_reset(me)
	var core := Shop.get_item("forge_core")
	var build := ["overclock_rail", "crimson_scope", "deadeye_scope", "hullbreaker_lance", "strider_optics", "lifeline_tracer"]
	_put(me, me.spawn_point)
	me.gold = 5000
	_give(me, build.slice(0, 5))
	_check(Shop.why_cannot_buy(me, core) == "Needs 6 completed items", "Forge Cores need 6 completed items (%s)" % Shop.why_cannot_buy(me, core))
	_check(Shop.next_in_build(me, ["forge_core", build[5]], true) == Shop.get_item(build[5]), "Buy Next skips a premature Core")
	_give(me, build)
	_check(Shop.next_in_build(me, ["forge_core"], true) == core, "Buy Next keeps an eligible Core")
	_check(Shop.buy_price(me, core) == 500 and me.order_buy("forge_core"), "with a full build a Core costs 500 g and can be bought")
	_check(me.gold == 4500 and me.forge_offer.size() == 2 and me.forge_offer[0]["id"] != me.forge_offer[1]["id"], "it offers two different stats (%s)" % str(me.forge_offer))
	_check(not Shop.can_buy(me, core) and Shop.buy_price(me, core) == 550, "the next one waits for a pick and costs 550 g")
	_check(me.inventory.free_slot_count() == 0 and me.inventory.consumable_count("forge_core") == 0, "the Core takes no slot")
	me.forge_offer = [{"id": "hull", "over": false}, {"id": "kinetic", "over": true}]
	var hp0 := me.max_hp
	var ad0 := me.attack_damage
	_check(me.order_forge_pick(1) and is_equal_approx(me.attack_damage - ad0, 13.5) and is_equal_approx(me.max_hp, hp0), "an Overcharged Kinetic pick gives +13.5 KIN (%.1f)" % (me.attack_damage - ad0))
	_check(me.forge_offer.is_empty() and me.order_buy("forge_core") and me.forge_offer.size() == 2, "after the pick the next Core rolls a new offer")
	me.forge_offer = []
	for id in ["kinetic", "energy", "hull", "bulwark", "tempo", "servo", "stride", "vamp", "precision"]:
		me.forge_picks[id] = 5
	me.forge_over = {}
	_check(Shop.why_cannot_buy(me, core) == "Every stat is maxed", "a stat picked 5 times stops showing up")
	_check(Shop.next_in_build(me, ["forge_core"], true) == null, "Buy Next skips a maxed Core")
	me.forge_picks = {"tempo": 4}
	var seen_tempo := 0
	for i in 200:
		for o in ForgeRules.get_rules().roll(me):
			if o["id"] == "tempo":
				seen_tempo += 1
	_check(seen_tempo > 10 and seen_tempo < 80, "each stat shows up about 20%% of the time (%d of 200)" % seen_tempo)
	me.forge_picks = {}
	me.forge_offer = []
	me.recalculate_stats()
