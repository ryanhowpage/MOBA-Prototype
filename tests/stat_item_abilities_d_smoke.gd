extends Node
## Run headless with res://tests/stat_item_abilities_d_smoke.tscn.

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(value: float, expected: float, label: String) -> void:
	var ok := is_equal_approx(value, expected)
	print("PASS " if ok else "FAIL ", label, " got ", value, " expected ", expected)
	if not ok:
		failures += 1


func _equip(c: Champion, ids: Array) -> void:
	for i in Inventory.ITEM_SLOTS:
		c.inventory.slots[i] = null
	for id in ids:
		c.inventory.add(Shop.get_item(id))
	c.inventory.notify_changed()
	c.max_hp = 1000.0
	c.hp = 500.0


func _run() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	# Check base stats and kit effects without Reactor bonuses.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
	var c: Champion = Game.player
	var foe: Champion = Game.units.filter(func(u): return u.is_champion and u.team != c.team)[0]
	_equip(c, ["chrono_charm", "lifeline_rig"])
	c.cooldowns.Q = 7.0
	c.inventory.on_cast(c.abilities.Q)
	_check(c.inventory.restores.size(), 0, "basic cast has no Spare Cells")
	c.inventory.on_cast(c.abilities.R)
	_check(c.cooldowns.Q, 7, "existing cooldown unchanged")
	var a := AbilityData.new()
	a.cooldown = 10.0
	for key in ["Q", "W", "E", "R"]:
		a.key = key
		c.cooldowns[key] = 0.0
		c.charges[key] = 1
		c._spend_charge(key, a)
		_check(c.cooldowns[key], c.cooldown_after_haste(a) * (1.0 if key == "R" else 0.7), "Wind Back " + key)
	var hawser := Champion.new()
	hawser.apply_data(load("res://data/hawser.tres"), c.team)
	add_child(hawser)
	_equip(hawser, ["chrono_charm"])
	hawser.inventory.on_cast(hawser.abilities.R)
	hawser.hawser.end_snag(hawser)
	var full_w := hawser.cooldown_after_haste(hawser.abilities.W)
	_check(hawser.cooldowns.W, full_w * 0.7, "Wind Back on Snag end")
	Game.match_time += 10.0
	hawser.hawser.end_snag(hawser)
	_check(hawser.cooldowns.W, full_w, "Snag ending after Wind Back")
	hawser.queue_free()
	a.key = "Q"
	c.cooldowns.Q = 0.0
	c._spend_charge("Q", a)
	_check(c.cooldowns.Q, c.cooldown_after_haste(a), "Wind Back expires")
	c.inventory.tick(1.5)
	_check(c.hp, 540, "Spare Cells halfway")
	c.apply_wounds(0.5, 5.0)
	c.inventory.tick(2.0)
	_check(c.hp, 560, "Spare Cells stops at 3 s and respects wounds")
	c.wounded_time = 0.0
	c.wound_strength = 0.0
	_equip(c, ["bloodglass_edge"])
	foe.hp = foe.max_hp * 0.5
	c._on_attack_landed(foe, 100)
	_check(c.hp, 507, "Drink Deep inactive at half")
	foe.hp -= 1
	c._on_attack_landed(foe, 100)
	_check(c.hp, 516.8, "Drink Deep lifesteal")
	a.kind = "projectile"
	Unit.pending_source = a
	c._spell_drain(foe, 100)
	_check(c.hp, 526.6, "Drink Deep spell drain")
	_equip(c, ["leech_core", "drain_prism"])
	c.mana = 0
	c.hp = 400
	c._spell_drain(foe, 100)
	_check(c.hp, 422, "Overdraw inactive at 40%")
	c.hp = 399
	c._spell_drain(foe, 100)
	_check(c.hp, 443, "Overdraw doubles drain")
	_check(c.mana, 16.5, "Backscatter includes Overdraw")
	c.hp = 996
	c._spell_drain(foe, 100)
	_check(c.mana, 17.5, "Backscatter excludes overheal")
	_equip(c, [])
	c.spell_drain = 0.1
	var turret: AbilityData = load("res://data/truss.tres").abilities[0]
	var bolt := turret.duplicate() as AbilityData
	bolt.single_bolt = true
	var dust: AbilityData = load("res://data/zerus.tres").abilities[0]
	var charge: AbilityData = load("res://data/comet.tres").abilities[3]
	for row in [[dust, 10.0], [turret, 10.0], [bolt, 30.0], [charge, 30.0]]:
		var source: AbilityData = row[0]
		Unit.pending_source = source
		c.hp = 500.0
		c._spell_drain(foe, 300.0)
		_check(c.hp - 500.0, row[1], "Spell drain " + source.display_name + (" bolt" if source == bolt else ""))
	Unit.pending_source = null
	_equip(c, ["crimson_reaver"])
	c.level = 13
	c.hp = 995
	c.shield = 0
	c._on_attack_landed(foe, 100)
	_check(c.shield, 9, "Swarm Reserve gets only excess at 14% lifesteal")
	c._on_attack_landed(foe, 2000)
	_check(c.shield, 144, "Swarm Reserve cap")
	c.shield_time = 1
	c._on_attack_landed(foe, 100)
	_check(c.shield_time, 5, "Swarm Reserve refresh at cap")
	_equip(c, ["reservoir_plating"])
	_check(Shop.get_item("reservoir_plating").max_hp, 225, "Reservoir Plating health")
	c.shield = 0
	c.shield_time = 0
	c.max_mana = 950
	c.hp = 360
	c.take_damage(10.0, foe, Unit.DMG_TRUE)
	_check(c.shield, 0, "Cell Reserve inactive at 35%")
	c.take_damage(1.0, foe, Unit.DMG_TRUE)
	_check(c.shield, 155, "Cell Reserve mana scaling")
	_check(c.shield_time, 3, "Cell Reserve duration")
	c.shield = 0
	Game.match_time += 59
	c.take_damage(1.0, foe, Unit.DMG_TRUE)
	_check(c.shield, 0, "Cell Reserve cooldown")
	Game.match_time += 1
	c.take_damage(1.0, foe, Unit.DMG_TRUE)
	_check(c.shield, 155, "Cell Reserve ready at 60 s while still below 35%")
	print("Lane D failures: ", failures)
	get_tree().quit(1 if failures else 0)
