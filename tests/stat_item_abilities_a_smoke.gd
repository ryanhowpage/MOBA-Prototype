extends Node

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
	# Measure the items without Recommended page bonuses to damage, tenacity or healing.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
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
	u.hp = u.max_hp


func _equip(u, ids: Array) -> void:
	_fresh(u)
	for i in ids.size():
		u.inventory.slots[i] = Shop.get_item(ids[i])
	u.inventory.notify_changed()
	u.hp = u.max_hp


func _hit(c: Champion, t: Champion, crit := false) -> float:
	var before := t.hp
	c._deliver_attack(t, 100.0, true, [], false, crit)
	return before - t.hp


func _run() -> void:
	var me: Champion = Game.player
	var foes: Array[Champion] = []
	for u in Game.units:
		if u is Champion and u.team != me.team:
			foes.append(u)
	if foes.size() < 2:
		_check(false, "two enemy Voyagers")
		return
	var foe := foes[0]
	for u in foes:
		_fresh(u)
		u.armor = 100.0
		u.energy_resist = 0.0
		u.hp = 10000.0
	_equip(me, ["blazing_codex", "wellspring_orb"])
	_check(is_equal_approx(me.ability_power, (110.0 + me.max_mana * 0.04) * 1.12), "Fusion Output before Dense Matter")
	_check("+12% NRG" in Shop.get_item("blazing_codex").stat_text(), "Dense Matter stat line")

	var shop := ShopPanel.new()
	shop.champ = me
	_equip(me, ["flux_battery"])
	for id in ["wellspring_orb", "blazing_codex", "sapphire_shard", "amplifying_shard"]:
		var it := Shop.get_item(id)
		var before := roundi(me.ability_power)
		var lines := shop.preview_lines(it)
		if id == "wellspring_orb":
			_fresh(me) # The recipe consumes Flux Battery.
		me.inventory.add(it)
		me.inventory.notify_changed()
		_check(lines.has("NRG %d \u2192 %d" % [before, roundi(me.ability_power)]), "NRG preview matches " + id)
	shop.free()

	_equip(me, ["armor_breaker"])
	foe.max_hp = me.max_hp
	var normal := me.damage_after_resist(100.0, foe)
	foe.max_hp += 1.0
	_check(is_equal_approx(me.damage_after_resist(100.0, foe), normal * 1.1), "Seam Finder requires strictly more max health")
	_check(is_equal_approx(me.damage_after_resist(100.0, foe, Unit.DMG_ENERGY), 100.0), "Seam Finder excludes energy")

	_equip(me, ["overclock_rail"])
	_check(absf(_hit(me, foe, true) - 100.0 / 1.8) < 0.01, "Punch Through ignores 20% on a crit")
	_check(absf(_hit(me, foe) - 50.0) < 0.01 and me.armor_pen == 0.0, "Punch Through ends with the hit")

	for source in [AbilityData.new(), "double_shot"]:
		Unit.pending_source = source
		Unit.pending_crit = Crits.ATTACK
		var dealt := foe.take_damage(100.0, me, Unit.DMG_KINETIC)
		Unit.pending_crit = Crits.NONE
		Unit.pending_source = null
		_check(absf(dealt - 100.0 / 1.8) < 0.01, "Punch Through works on attack crits from %s" % source)

	_equip(me, ["quantum_shiv"])
	for i in 5:
		var t := foes[i % 2]
		var expected := 100.0 if i == 3 else Unit.mitigate(100.0, 100.0, 0.0, 18.0)
		t.preview_damage(100.0, me, Unit.DMG_KINETIC)
		# An extra on-hit packet still carries the attack label.
		Unit.pending_source = "attack"
		t.take_damage(1.0, me, Unit.DMG_ENERGY)
		Unit.pending_source = null
		_check(absf(_hit(me, t) - expected) < 0.01, "Half-Phased across targets, attack %d" % (i + 1))

	_equip(me, ["pulsar_focus"])
	_check(me.ability_power == 45.0, "Pulsar Focus grants 45 NRG")
	foe.shield = 210.0
	foe.take_damage(100.0, me, Unit.DMG_ENERGY)
	_check(is_equal_approx(foe.shield, 70.0), "Piercing Beat removes 140 shield")
	var hp := foe.hp
	foe.take_damage(100.0, me, Unit.DMG_ENERGY)
	_check(foe.shield == 0.0 and is_equal_approx(hp - foe.hp, 50.0), "Piercing Beat leaves normal health damage")

	foe.inventory._grounding_shield = 42.0
	foe.inventory._grounding_kind = Unit.DMG_ENERGY
	foe.inventory._grounding_until = Game.match_time + 1.0
	foe.shield = 28.0
	hp = foe.hp
	foe.take_damage(100.0, me, Unit.DMG_ENERGY)
	_check(foe.shield == 0.0 and is_equal_approx(hp - foe.hp, 50.0), "Piercing Beat crosses typed and ordinary shields once")

	_equip(me, ["hullbreaker_lance"])
	_check(Shop.get_item("hullbreaker_lance").attack_damage == 25.0, "Hullbreaker Lance grants 25 KIN")
	_fresh(foe)
	var base := foe.armor
	_hit(me, foe)
	_check(is_equal_approx(foe.armor, base), "Split Plating requires a crit")
	for i in 4:
		_hit(me, foe, true)
		_check(is_equal_approx(foe.armor, base - minf(12.0, (i + 1) * 4.0)), "Split Plating crit %d" % (i + 1))
	_check(is_equal_approx(foe.timed_stats[ItemPassivesA.SPLIT].until, Game.match_time + 4.0), "Split Plating refreshes for four seconds")
