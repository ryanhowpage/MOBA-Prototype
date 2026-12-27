extends Node
## Headless test for the anti-heal items Razorwire Plating (tank) and
## Quarantine Field (enchanter active). Run:
##   godot --headless --path . res://tests/antiheal_items_smoke.tscn
## 1. Data: both are completed 1500-gold items with icons, valid recipes and
##    effect recipes; Quarantine Field's active is a damage-free wounding field.
## 2. Razorwire: an enemy Voyager's basic attack wounds them 40% before their
##    lifesteal heals, and deals thorns damage; stunning a Voyager wounds 60%.
## 3. Quarantine Field wounds enemy Voyagers inside 50%, not allies, and the
##    wound runs out about 1 s after leaving.
## 4. Bots: heal-threat counting and the heal swaps.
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


func _enemy(me):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team != me.team:
			return u
	return null


func _fresh(u) -> void:
	u.max_hp = 5000.0
	u.hp = 2500.0
	u.wounded_time = 0.0
	u.wound_strength = 0.0
	u.shield = 0.0
	u.lifesteal = 0.0
	for i in Inventory.ITEM_SLOTS:
		u.inventory.slots[i] = null


func _run() -> void:
	print("== Data")
	for id in ["razorwire_plating", "quarantine_field"]:
		var it := Shop.get_item(id)
		if it == null:
			_check(false, "%s exists" % id)
			continue
		var parts_ok := true
		var parts := 0
		for cid in it.recipe:
			var c := Shop.get_item(cid)
			parts_ok = parts_ok and c != null
			parts += c.cost if c != null else 0
		_check(it.tier == "completed" and it.cost == 1500 and it.icon != null and it.purchasable,
				"%s is a buyable 1500-gold completed item with an icon" % it.display_name)
		_check(parts_ok and parts < it.cost, "%s has a valid recipe (%d gold of parts)" % [it.display_name, parts])
		_check(FxCatalog.RECIPES.has("item:" + id), "%s has an effect recipe" % it.display_name)
	var rw := Shop.get_item("razorwire_plating")
	var qf := Shop.get_item("quarantine_field")
	_check(rw.effect == "razorwire" and rw.armor > 0.0, "Razorwire Plating runs the razorwire effect")
	var qa: AbilityData = qf.active
	_check(qa != null and qa.kind == "field" and qa.damage == 0.0 and is_equal_approx(qa.heal_cut_pct, 0.5),
			"Quarantine Field's active is a damage-free field that wounds 50%")

	var me = Game.player
	var foe = _enemy(me)
	if foe == null:
		_check(false, "found an enemy Voyager")
		return
	foe.global_position = me.global_position + Vector3(3, 0, 0)

	foe.apply_wounds(0.5, 1.0)
	foe.apply_wounds(0.2, 4.0)
	_check(is_equal_approx(foe.wound_strength, 0.5) and is_equal_approx(foe.wounded_time, 1.0), "a weaker wound does not extend a stronger one")
	foe._simulate(1.25)
	_check(is_equal_approx(foe.wound_strength, 0.2) and is_equal_approx(foe.wounded_time, 2.75), "the weaker wound lasts only its remaining duration")

	print("\n== Razorwire Plating")
	_fresh(me)
	_fresh(foe)
	foe.inventory.slots[0] = rw
	foe.inventory.notify_changed()
	me.lifesteal = 0.5
	var hp0: float = me.hp
	me._on_attack_landed(foe, 100.0)
	_check(me.wounded_time > 0.0 and is_equal_approx(me.wound_strength, 0.4), "the attacker is wounded 40%% (%.2f)" % me.wound_strength)
	var thorns: float = rw.param("thorns", 10.0) + rw.param("thorns_bonus_armor_ratio", 0.1) * foe.inventory.bonus_armor()
	var change: float = me.hp - hp0
	# Lifesteal 50 cut to 30 by the wound, minus the thorns after resists.
	_check(change < 30.0 - 0.1 and change > 30.0 - thorns - 0.1, "lifesteal is cut and thorns land (health change %.1f, thorns %.1f before resists)" % [change, thorns])
	_check(foe.inventory.bonus_armor() >= rw.armor - 0.01, "bonus Kinetic Resist counts the item (%.0f)" % foe.inventory.bonus_armor())
	_fresh(me)
	foe.inventory.slots[0] = null
	foe.inventory.notify_changed()
	me._on_attack_landed(foe, 100.0)
	_check(me.wounded_time == 0.0, "no wound without the item")

	_fresh(me)
	_fresh(foe)
	me.inventory.slots[0] = rw
	me.inventory.notify_changed()
	foe.mark_cc(me, 1.0, false)
	_check(foe.wounded_time == 0.0, "a slow doesn't wound")
	foe.mark_cc(me, 1.0, true)
	_check(foe.wounded_time > 0.0 and is_equal_approx(foe.wound_strength, 0.6), "stunning an enemy Voyager wounds them 60%")
	var before: float = foe.hp
	foe.heal(100.0, foe)
	_check(is_equal_approx(foe.hp - before, 40.0), "their heal is cut to 40 of 100 (%.1f)" % (foe.hp - before))

	print("\n== Quarantine Field")
	_fresh(me)
	_fresh(foe)
	var ally = null
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == me.team and u != me:
			ally = u
	_fresh(ally)
	var field := FieldEffect.new()
	field.setup(me, 0.0, qa)
	Game.world.add_child(field)
	field.global_position = Vector3(foe.global_position.x, 0.0, foe.global_position.z)
	me.global_position = foe.global_position + Vector3(1, 0, 0)
	ally.global_position = foe.global_position + Vector3(0, 0, 1)
	field._process(qa.delay + 0.01)
	_check(foe.wounded_time > 0.0 and is_equal_approx(foe.wound_strength, 0.5), "an enemy Voyager inside is wounded 50%")
	_check(me.wounded_time == 0.0, "the caster inside is not wounded")
	_check(ally.wounded_time == 0.0, "an ally inside is not wounded")
	var hp_before: float = foe.hp
	field._process(1.0)
	_check(is_equal_approx(foe.hp, hp_before), "the field deals no damage")
	foe.global_position += Vector3(30, 0, 0)
	_check(foe.wounded_time <= 1.0 + 0.01, "the wound lingers at most 1 s after leaving (%.2f)" % foe.wounded_time)
	field.queue_free()

	print("\n== Bots")
	_fresh(foe)
	foe.lifesteal = 0.0
	var base_threat := Shop.enemy_heal_threat(me)
	foe.lifesteal = 0.2
	_check(Shop.enemy_heal_threat(me) == base_threat + (0 if Shop.kit_heals(foe.data) else 1), "a lifesteal Voyager counts as a heal threat")
	var r := Shop.rules()
	_check(r.heal_threat_count >= 1 and r.heal_swaps.get("reservoir_plating", "") == "razorwire_plating"
			and r.heal_swaps.get("stasis_projector", "") == "quarantine_field", "tank and enchanter heal swaps are set")
	for k in r.heal_swaps:
		_check(Shop.get_item(k) != null and Shop.get_item(r.heal_swaps[k]) != null, "heal swap %s -> %s names real items" % [k, r.heal_swaps[k]])
	_check(Shop.swap_items(["plated_greaves", "reservoir_plating"], r.heal_swaps) == ["plated_greaves", "razorwire_plating"], "swap_items turns Reservoir Plating into Razorwire Plating")
