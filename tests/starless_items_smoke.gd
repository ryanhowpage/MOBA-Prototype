extends Node
## Headless test for the Nebula-Touched (Starless) items. Run:
##   godot --headless --path . res://tests/starless_items_smoke.tscn
## 1. Data: five completed "starless" items, one unique group, with icons,
##    recipes through Advanced items, and no tenacity or lifesteal.
## 2. Only one can be carried.
## 3. Starless arms after shroud_time unseen, fires once on a hit on an enemy
##    Voyager, caps their sight, then waits out its cooldown.
## 4. Each variant does its job: bonus damage, brand, shred, ground + shield,
##    isolated bonus.
## Exits 1 on any failure.

const IDS := ["umbral_lens", "fixation_brand", "shardglass_repeater", "quench_anchor", "hollow_signal"]

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 1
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


## Arms Starless without waiting on fog: pretend we've been unseen long enough.
func _arm(inv: Inventory, it: ItemData) -> void:
	inv._starless_cooldown = 0.0
	inv.shroud_time = it.param("shroud_time", 2.0)


func _reset(foe) -> void:
	foe.max_hp = 5000.0
	foe.hp = foe.max_hp
	foe.sight_cap_time = 0.0
	foe.brand_time = 0.0
	foe.grounded_time = 0.0
	foe.shred_stacks = 0
	foe.shield = 0.0


func _run() -> void:
	print("== Data")
	for id in IDS:
		var it := Shop.get_item(id)
		if it == null:
			_check(false, "%s exists" % id)
			continue
		var adv := false
		for cid in it.recipe:
			var c := Shop.get_item(cid)
			adv = adv or (c != null and c.tier == "advanced")
		_check(it.tier == "completed" and it.effect == "starless" and it.unique_group == "starless" and it.icon != null,
				"%s is a completed Starless item with an icon" % it.display_name)
		_check(adv and it.tenacity == 0.0 and it.lifesteal == 0.0, "%s builds through an Advanced item, no tenacity or lifesteal" % it.display_name)

	var me = Game.player
	var foe = _enemy(me)
	if foe == null:
		_check(false, "found an enemy Voyager")
		return
	var inv: Inventory = me.inventory
	for i in Inventory.ITEM_SLOTS:
		inv.slots[i] = null

	print("\n== One per Voyager")
	inv.slots[0] = Shop.get_item("umbral_lens")
	var why := Shop.why_cannot_buy(me, Shop.get_item("fixation_brand"))
	_check(why.begins_with("You already have"), "a second Starless item is refused (%s)" % why)

	print("\n== Arming and cooldown")
	var lens := Shop.get_item("umbral_lens")
	inv.shroud_time = 0.0
	inv._starless_cooldown = 0.0
	inv._starless_window = 0.0
	_check(not inv.starless_ready(), "not ready before being unseen")
	_arm(inv, lens)
	_check(inv.starless_ready(), "ready after %s s unseen" % lens.param("shroud_time", 2.0))
	_reset(foe)
	var before: float = foe.hp
	inv.on_damage_dealt(foe, 100.0, Unit.DMG_ENERGY)
	var bonus: float = before - foe.hp
	_check(bonus > 0.0, "Umbral Lens: the Starless hit deals bonus damage (%.1f)" % bonus)
	# N34: the hit that landed was already past the target's resist, so
	# "20% of that hit again" must not go through the resist a second time.
	_arm(inv, lens)
	_reset(foe)
	var saved_er: float = foe.energy_resist
	foe.energy_resist = 100.0
	before = foe.hp
	inv.on_damage_dealt(foe, 100.0, Unit.DMG_ENERGY)
	bonus = before - foe.hp
	foe.energy_resist = saved_er
	_check(absf(bonus - 100.0 * lens.param("bonus_pct", 0.2)) < 0.5, "Umbral Lens: the bonus is 20%% of the landed hit through 100 Energy Resist (%.1f, not halved again)" % bonus)
	_check(foe.sight_cap_time > 0.0 and is_equal_approx(foe.sight_cap, lens.param("sight_cap_radius", 6.0)), "the target's sight is capped to %s m" % lens.param("sight_cap_radius", 6.0))
	_check(not inv.starless_ready(), "it goes on cooldown")
	before = foe.hp
	inv.on_damage_dealt(foe, 100.0, Unit.DMG_ENERGY)
	_check(is_equal_approx(before, foe.hp), "no second bonus while on cooldown")
	inv._starless_cooldown = 0.0
	inv.shroud_time = 0.0
	inv._starless_window = lens.param("window", 3.0)
	_check(inv.starless_ready(), "still ready for a few seconds after being seen")

	print("\n== Fixation Brand")
	var brand := Shop.get_item("fixation_brand")
	inv.slots[0] = brand
	_reset(foe)
	_arm(inv, brand)
	# Another Voyager (standing in for Vigil) has already marked the target.
	var vigil = null
	for u in Game.units:
		if u.is_champion and u != me and u != foe:
			vigil = u
			break
	foe.marked_by = vigil
	foe.mark_time = 4.0
	foe.brand_time = 0.0
	inv.on_damage_dealt(foe, 50.0, Unit.DMG_KINETIC)
	_check(foe.brand_time > 0.0 and inv._brand_target == foe, "the Starless hit brands the target")
	_check(foe.marked_by == vigil and foe.mark_time > 0.0, "the Brand leaves Vigil's Fixation mark alone (QA #6, #7)")
	foe.marked_by = null
	foe.mark_time = 0.0
	# Branding never counts as our own Fixation mark (a Vigil holding Brand).
	var hp_before: float = foe.hp
	me._mark_bonus(foe)
	_check(foe.marked_by != me and is_equal_approx(hp_before, foe.hp), "Brand doesn't trigger Fixation's max-health hit")
	before = foe.hp
	inv._brand_tick = 0.0
	inv.on_damage_dealt(foe, 50.0, Unit.DMG_KINETIC)
	var want: float = foe.max_hp * brand.param("brand_max_hp_ratio", 0.03)
	_check(before - foe.hp > 0.0, "a later hit on the brand deals max-health damage (%.1f, before resists %.1f)" % [before - foe.hp, want])

	print("\n== Shardglass Repeater")
	var shard := Shop.get_item("shardglass_repeater")
	inv.slots[0] = shard
	_reset(foe)
	_arm(inv, shard)
	inv.on_damage_dealt(foe, 50.0, Unit.DMG_KINETIC)
	_check(foe.shred_stacks == int(shard.param("shred_stacks", 2.0)), "strips %d armor shred stacks (%d)" % [int(shard.param("shred_stacks", 2.0)), foe.shred_stacks])

	print("\n== Quench Anchor")
	var anchor := Shop.get_item("quench_anchor")
	inv.slots[0] = anchor
	_reset(foe)
	me.shield = 0.0
	_arm(inv, anchor)
	inv.on_damage_dealt(foe, 50.0, Unit.DMG_KINETIC)
	_check(foe.is_grounded(), "grounds the target")
	_check(me.shield > 0.0, "shields the holder (%.0f)" % me.shield)

	print("\n== Hollow Signal")
	var hollow := Shop.get_item("hollow_signal")
	inv.slots[0] = hollow
	_reset(foe)
	_arm(inv, hollow)
	before = foe.hp
	inv.on_damage_dealt(foe, 100.0, Unit.DMG_KINETIC)
	_check(before - foe.hp > 0.0, "an isolated target takes bonus damage (%.1f)" % (before - foe.hp))
	_reset(foe)
	_arm(inv, hollow)
	var saved_armor: float = foe.armor
	foe.armor = 100.0
	before = foe.hp
	inv.on_damage_dealt(foe, 100.0, Unit.DMG_KINETIC)
	foe.armor = saved_armor
	_check(absf((before - foe.hp) - 100.0 * hollow.param("bonus_pct", 0.25)) < 0.5, "Hollow Signal: the isolated bonus is %d%% of the landed hit through 100 Kinetic Resist (%.1f)" % [int(hollow.param("bonus_pct", 0.25) * 100), before - foe.hp])

	for item in [lens, hollow]:
		var totals := []
		_reset(foe)
		inv.slots[0] = Shop.get_item("zerus_blade")
		inv.slots[1] = null
		inv._energy_burst_cooldown = 0.0
		inv.on_damage_dealt(foe, 250.0, Unit.DMG_ENERGY)
		var burst: float = foe.max_hp - foe.hp
		for slot in [0, 1]:
			_reset(foe)
			inv.slots[slot] = item
			inv.slots[1 - slot] = Shop.get_item("zerus_blade")
			inv._energy_burst_cooldown = 0.0
			_arm(inv, item)
			inv.on_damage_dealt(foe, 250.0, Unit.DMG_ENERGY)
			totals.append(foe.max_hp - foe.hp)
		_check(burst > 0 and is_equal_approx(totals[0], totals[1]) and absf(totals[0] - burst - 250.0 * item.param("bonus_pct", 0.2)) < 0.5, item.display_name + " uses the main hit in either slot")
	inv.slots[1] = null

	print("\n== Pet hits")
	inv.slots[0] = lens
	_reset(foe)
	_arm(inv, lens)
	inv.pet_hit = true
	before = foe.hp
	inv.on_damage_dealt(foe, 100.0, Unit.DMG_ENERGY)
	inv.pet_hit = false
	_check(is_equal_approx(before, foe.hp) and inv.starless_ready(), "a pet's hit doesn't use Starless")

	print("\n== Shroud from fog")
	inv.slots[0] = lens
	inv.shroud_time = 0.0
	var seen := not inv.is_shrouded()
	inv._tick_starless(0.5)
	_check((inv.shroud_time == 0.0) == seen, "shroud time only builds while unseen (seen: %s)" % seen)
	inv.slots[0] = null
