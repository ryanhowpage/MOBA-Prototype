extends Node
## Headless test for the 6 Dec 2026 items: Dielectric Scope, Slipguard
## Blade, Arcguard Blade, Rustbloom Plating and Staticbloom Mantle. Run:
##   godot --headless --path . res://tests/resist_shred_items_smoke.tscn
## 1. Data: buyable completed items with icons, valid recipes and unique groups.
## 2. Dielectric Scope's low-health shield blocks energy damage only.
## 3. Slipguard / Arcguard cut one damage type for 2 s after a dash, then cool down.
## 4. Rustbloom / Staticbloom strip nearby enemy resists, don't stack with
##    each other's copies, and a bigger Codito's Cloak strip wins.
## 5. No active-item cap.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	_run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _fresh(u) -> void:
	u.shield = 0.0
	u.timed_stats.clear()
	for i in Inventory.ITEM_SLOTS:
		u.inventory.slots[i] = null
	u.inventory.notify_changed()
	u.recalculate_stats()
	u.hp = u.max_hp


func _equip(u, ids: Array) -> void:
	_fresh(u)
	for i in ids.size():
		u.inventory.slots[i] = Shop.get_item(ids[i])
	u.inventory.notify_changed()
	u.recalculate_stats()
	u.hp = u.max_hp


func _run() -> void:
	print("== Data")
	var ids := ["dielectric_scope", "slipguard_blade", "arcguard_blade", "rustbloom_plating", "staticbloom_mantle"]
	for id in ids:
		var it := Shop.get_item(id)
		if it == null:
			_check(false, "%s exists" % id)
			continue
		var parts := 0
		var ok := true
		for cid in it.recipe:
			var c := Shop.get_item(cid)
			ok = ok and c != null
			parts += c.cost if c != null else 0
		_check(it.tier == "completed" and it.cost == 1650 and it.icon != null and it.purchasable and it.unique,
				"%s is a buyable unique 1650-gold completed item with an icon" % it.display_name)
		_check(ok and parts < it.cost, "%s has a valid recipe (%d gold of parts)" % [it.display_name, parts])
	_check(Shop.get_item("dielectric_scope").unique_group == Shop.get_item("lifeline_tracer").unique_group
			and Shop.get_item("dielectric_scope").unique_group != "", "Dielectric Scope and Lifeline Tracer share a unique group")
	_check(Shop.get_item("rustbloom_plating").unique_group == "shred_aura" and Shop.get_item("staticbloom_mantle").unique_group == "shred_aura",
			"the two shred auras share a unique group")
	_check(Shop.rules().max_active_items >= Inventory.ITEM_SLOTS, "no active-item cap")

	var me: Champion = Game.player
	var foe: Champion = null
	var ally: Champion = null
	for u in Game.units:
		if u.is_champion and u != me:
			if u.team != me.team and foe == null:
				foe = u
			elif u.team == me.team and ally == null:
				ally = u
	if foe == null or ally == null:
		_check(false, "found an ally and an enemy Voyager")
		return
	var spot := Vector3(0, me.global_position.y, 40)
	me.global_position = spot
	foe.global_position = spot + Vector3(2, 0, 0)
	ally.global_position = spot + Vector3(30, 0, 0)

	print("\n== Dielectric Scope")
	_equip(me, ["dielectric_scope"])
	_fresh(foe)
	me.hp = me.max_hp * 0.25
	me.inventory.on_damaged(foe, 1.0)
	var hp0: float = me.hp
	me.take_damage(50.0, foe, Unit.DMG_KINETIC)
	_check(me.hp < hp0, "kinetic damage still lands (%.1f -> %.1f)" % [hp0, me.hp])
	hp0 = me.hp
	me.take_damage(50.0, foe, Unit.DMG_ENERGY)
	_check(is_equal_approx(me.hp, hp0), "energy damage is absorbed by the shield")
	me.take_damage(5000.0, foe, Unit.DMG_ENERGY)
	_check(not me.alive or me.hp < hp0, "a big energy hit breaks through")
	if not me.alive:
		me.respawn() if me.has_method("respawn") else null
	me.alive = true

	print("\n== Dielectric Scope edge cases")
	_equip(me, ["dielectric_scope"])
	me.inventory._grounding_cooldown = 0.0
	me.heal_cuts["test_cut"] = {"pct": 0.5, "until": Game.match_time + 5.0, "shields": true, "heals": false}
	me.hp = me.max_hp * 0.25
	me.inventory.on_damaged(foe, 1.0)
	var full: float = 100.0 + 10.0 * me.level
	_check(is_equal_approx(me.inventory.typed_shield(Unit.DMG_ENERGY), full * 0.5), "shielding cuts shrink it (%.0f of %.0f)" % [me.inventory.typed_shield(Unit.DMG_ENERGY), full])
	me.heal_cuts.erase("test_cut")
	_check(me.inventory.typed_shield(Unit.DMG_KINETIC) == 0.0, "it reports nothing for kinetic hits")
	me.inventory.on_death()
	_check(me.inventory.typed_shield(Unit.DMG_ENERGY) == 0.0, "death clears it")
	me.hp = me.max_hp

	print("\n== Slipguard and Arcguard")
	_equip(me, ["slipguard_blade", "arcguard_blade"])
	_check(is_equal_approx(me.inventory.incoming_mult(Unit.DMG_KINETIC), 1.0), "no cut before a dash")
	me.last_dash_at = Game.match_time
	me.inventory._tick_dash_guards()
	_check(is_equal_approx(me.inventory.incoming_mult(Unit.DMG_KINETIC), 0.85), "kinetic damage cut 15%% after a dash (%.2f)" % me.inventory.incoming_mult(Unit.DMG_KINETIC))
	_check(is_equal_approx(me.inventory.incoming_mult(Unit.DMG_ENERGY), 0.85), "energy cut 15% too with both blades")
	_check(is_equal_approx(me.inventory.incoming_mult(Unit.DMG_TRUE), 1.0), "true damage isn't cut")
	me.inventory.on_death()
	_check(is_equal_approx(me.inventory.incoming_mult(Unit.DMG_KINETIC), 1.0), "death clears the dash cut")
	me.inventory._dash_guard_until["slipguard_blade"] = Game.match_time + 2.0
	me.inventory._dash_guard_until["arcguard_blade"] = Game.match_time + 2.0
	_equip(me, ["slipguard_blade"])
	me.inventory._dash_guard_ready.clear()
	me.inventory._dash_guard_until.clear()
	me.last_dash_at = Game.match_time + 0.001
	me.inventory._tick_dash_guards()
	_check(is_equal_approx(me.inventory.incoming_mult(Unit.DMG_KINETIC), 0.85) and is_equal_approx(me.inventory.incoming_mult(Unit.DMG_ENERGY), 1.0),
			"Slipguard alone cuts kinetic, not energy")
	var a: float = me.preview_damage(100.0, foe, Unit.DMG_KINETIC)
	me.inventory._dash_guard_until["slipguard_blade"] = Game.match_time - 1.0
	_check(me.preview_damage(100.0, foe, Unit.DMG_KINETIC) > a, "the cut shows in damage taken")
	me.last_dash_at = Game.match_time + 0.002
	me.inventory._tick_dash_guards()
	_check(is_equal_approx(me.inventory.incoming_mult(Unit.DMG_KINETIC), 1.0), "a second dash inside 12 s doesn't restart it")

	print("\n== Shred auras")
	_equip(me, ["rustbloom_plating"])
	_fresh(foe)
	var armor0: float = foe.armor
	me.inventory._tick_auras()
	_check(is_equal_approx(foe.armor, armor0 - 8.0), "Rustbloom strips 8 Kinetic Resist in range (%.1f -> %.1f)" % [armor0, foe.armor])
	_equip(ally, ["rustbloom_plating"])
	ally.global_position = spot + Vector3(1, 0, 0)
	ally.inventory._tick_auras()
	_check(is_equal_approx(foe.armor, armor0 - 8.0), "a second Rustbloom doesn't stack")
	foe.global_position = spot + Vector3(20, 0, 0)
	foe.timed_stats.clear()
	foe.recalculate_stats()
	me.inventory._tick_auras()
	ally.inventory._tick_auras()
	_check(is_equal_approx(foe.armor, armor0), "nothing out of range")
	foe.global_position = spot + Vector3(2, 0, 0)
	_fresh(ally)
	_equip(me, ["staticbloom_mantle"])
	_fresh(foe)
	var er0: float = foe.energy_resist
	me.inventory._tick_auras()
	_check(is_equal_approx(foe.energy_resist, er0 - 10.0), "Staticbloom strips 10 Energy Resist (%.1f -> %.1f)" % [er0, foe.energy_resist])
	foe.add_timed_stats(Inventory.ENERGY_SHRED_KEY, {"energy_resist": -15.0}, 4.0)
	me.inventory._tick_auras()
	_check(is_equal_approx(foe.energy_resist, er0 - 15.0), "Codito's bigger strip wins and isn't overwritten (%.1f)" % foe.energy_resist)
	_check(ally.armor >= 0.0 and not ally.timed_stats.has("item_kinetic_shred"), "allies aren't stripped")

	_equip(me, ["faraday_shroud", "mask_of_marples"])
	var decoy := Decoy.new()
	decoy.maker = foe
	decoy.team = foe.team
	me.set_meta("phase_combat_at", -INF)
	me._on_damaged(0.0, foe)
	_check(me.inventory.resist_stacks == 0 and me.inventory._shroud_left == 0.0, "Absorbed damage gives no Mask stacks or Shroud healing")
	me._on_damaged(1.0, decoy)
	_check(me.inventory.resist_stacks == 1 and me.inventory._shroud_left > 0.0, "Decoy damage triggers Mask and Shroud")
	_check(me.get_meta("phase_combat_at") == Game.match_time, "Decoy damage counts as combat for Phase Drive")
	decoy.free()
