extends Node
## Headless test for consumables (Nanogel Injector and Plasma Ampoule). Run from
## the project folder:
##   godot --headless --path . res://tests/consumables_smoke.tscn
## 1. Both load as stackable "consumable" items with icons, and the bar puts
##    the health one on key 1 and the mana one on key 2.
## 2. Shop: they stack on the consumable bar without an item slot, cap at
##    max_stack, need the fountain and gold, and undo gives them back.
## 3. Use: one per press, health / mana restored over the duration (wounds
##    cut the healing), a cooldown, refused at full health or while stunned,
##    and the restore ends on death. Keys 1 and 2 use them; Ctrl + 1 doesn't.
## 4. HUD: the item bar shows a consumable slot per item with its count.
## 5. Builds: recommended paths gain the consumables the starting gold
##    covers; saved builds can list a consumable more than once.
## 6. Bots buy them with their starter and drink them when hurt.
## Exits 1 on any failure.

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


func _key(k: Key, ctrl := false) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.keycode = k
		ev.ctrl_pressed = ctrl
		ev.pressed = pressed
		Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await _frames(3)


func _start_match(keep_bots := false) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	if not keep_bots:
		for n in get_tree().root.find_children("*", "BotAI", true, false):
			n.queue_free()
	await _frames(1)


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


## Empties `c`'s inventory, consumables, restores and cooldowns.
func _clear(c) -> void:
	for i in Inventory.ITEM_SLOTS:
		c.inventory.slots[i] = null
	c.inventory.consumables = {}
	c.inventory.restores = []
	c.inventory.active_cooldowns = {}
	c.inventory._undo = []
	c.inventory.notify_changed()


## Runs `seconds` of the inventory's own tick in small steps, without frames
## in between, so nothing else (regen, fountain) moves health or mana.
func _tick(c, seconds: float) -> void:
	var steps := int(round(seconds / 0.1))
	for i in steps:
		c.inventory.tick(0.1)


func _run() -> void:
	print("\n== Data")
	var gel := Shop.get_item("nanogel_injector")
	var vial := Shop.get_item("plasma_ampoule")
	for it in [gel, vial]:
		_check(it != null and it.is_consumable() and it.max_stack == 5 and it.icon != null and it.purchasable,
				"%s loads as a stackable consumable with an icon" % (it.id if it != null else "?"))
	_check(gel.cost == 50 and vial.cost == 50, "both cost 50 gold")
	_check(gel.restore_text() == "Restores 120 health over 10 s (10 s cooldown)", "Nanogel text: %s" % gel.restore_text())
	_check(vial.restore_text() == "Restores 100 mana over 10 s (10 s cooldown)", "Plasma Ampoule text: %s" % vial.restore_text())
	_check(Inventory.consumable_bar() == [gel, vial], "bar: 1 = Nanogel Injector, 2 = Plasma Ampoule")
	_check(Shop.items_by_tier("consumable").size() == 2, "the shop lists a Consumables group")
	_check(InputMap.has_action("consumable_1") and InputMap.has_action("consumable_2"), "1 and 2 actions registered")

	await _start_match()
	var me: Champion = Game.player
	var foe: Champion = null
	for u in Game.units:
		if u.is_champion and u.team != me.team:
			foe = u
			break

	print("\n== Shop")
	_clear(me)
	_put(me, me.spawn_point)
	me.gold = 1000
	_check(me.order_buy("nanogel_injector") and me.inventory.consumable_count(gel.id) == 1, "buy one Nanogel Injector")
	_check(me.gold == 950, "it costs 50 (gold %d)" % me.gold)
	_check(me.inventory.free_slot_count() == Inventory.ITEM_SLOTS, "it takes no item slot")
	_check(me.order_buy("nanogel_injector") and me.inventory.consumable_count(gel.id) == 2, "a second one stacks (2)")
	_check(me.order_undo() and me.inventory.consumable_count(gel.id) == 1 and me.gold == 950, "undo takes one back and refunds it")
	for i in 4:
		me.order_buy("nanogel_injector")
	_check(me.inventory.consumable_count(gel.id) == 5, "stack fills to 5")
	var why := Shop.why_cannot_buy(me, gel)
	_check(why != "" and not me.order_buy("nanogel_injector"), "a sixth is refused (%s)" % why)
	_check(me.inventory.has_non_starter() == false, "consumables don't count as items for starter rules")
	me.gold = 20000
	for id in ["bulwark_plate", "blazing_codex", "storm_bow", "chrono_charm", "last_stand_aegis", "rending_edge"]:
		me.order_buy(id)
	_check(me.inventory.free_slot_count() == 0 and me.order_buy("plasma_ampoule"), "a full inventory can still buy a Plasma Ampoule")
	_put(me, Vector3(0, me.global_position.y, 0))
	_check(Shop.why_cannot_buy(me, vial) == "Only at your fountain", "away from the fountain: %s" % Shop.why_cannot_buy(me, vial))
	_put(me, me.spawn_point)
	me.gold = 20
	_check(Shop.why_cannot_buy(me, vial) == "Not enough gold", "20 gold isn't enough")

	print("\n== Using a Nanogel Injector")
	_clear(me)
	_put(me, Vector3(0, me.global_position.y, 0))
	me.inventory.consumables = {gel.id: 2, vial.id: 2}
	me.hp = me.max_hp
	_check(me.inventory.why_cannot_use(gel) == "Already full" and not me.order_use_consumable(gel.id), "refused at full health")
	me.hp = me.max_hp - 300.0
	var hp0 := me.hp
	_check(me.order_use_consumable(gel.id), "used one while hurt")
	_check(me.inventory.consumable_count(gel.id) == 1, "the stack drops to 1")
	_check(is_equal_approx(me.inventory.active_cooldown(gel), 10.0), "10 s cooldown starts")
	_check(me.inventory.why_cannot_use(gel) == "Cooling down" and not me.order_use_consumable(gel.id), "can't drink another while it cools down")
	_tick(me, 5.0)
	_check(absf(me.hp - hp0 - 60.0) < 1.0, "half the restore after 5 s (+%.1f)" % (me.hp - hp0))
	_tick(me, 6.0)
	_check(absf(me.hp - hp0 - 120.0) < 1.0, "120 health after 10 s, then it stops (+%.1f)" % (me.hp - hp0))
	_check(me.inventory.restore_left(gel.id) == 0.0 and me.inventory.restores.is_empty(), "the restore has ended")
	_check(me.inventory.why_cannot_use(gel) == "", "ready again after the cooldown")

	print("\n== Wounds, stuns and death")
	me.hp = me.max_hp - 300.0
	hp0 = me.hp
	me.apply_wounds(0.5, 30.0)
	me.order_use_consumable(gel.id)
	_tick(me, 10.0)
	_check(absf(me.hp - hp0 - 60.0) < 1.0, "wounds halve the healing (+%.1f)" % (me.hp - hp0))
	me.wounded_time = 0.0
	me.inventory.consumables[gel.id] = 2
	me.inventory.active_cooldowns = {}
	me.apply_stun(2.0)
	_check(me.inventory.why_cannot_use(gel) != "" and not me.order_use_consumable(gel.id), "refused while stunned")
	me.stun_time = 0.0
	me.order_use_consumable(gel.id)
	me.die(foe)
	_tick(me, 0.2)
	_check(me.inventory.restores.is_empty(), "dying ends the restore")
	me._respawn()
	await _frames(2)

	print("\n== Plasma Ampoule (key 2) and Nanogel (key 1)")
	_clear(me)
	_put(me, Vector3(0, me.global_position.y, 0))
	me.inventory.consumables = {gel.id: 3, vial.id: 3}
	me.mana = 0.0
	me.hp = me.max_hp
	await _key(KEY_2)
	_check(me.inventory.consumable_count(vial.id) == 2 and me.inventory.restore_left(vial.id) > 0.0, "2 drinks a Plasma Ampoule")
	var mana0 := me.mana
	_tick(me, 10.0)
	_check(me.mana - mana0 > 95.0, "about 100 mana back (+%.1f)" % (me.mana - mana0))
	await _key(KEY_1)
	_check(me.inventory.consumable_count(gel.id) == 3, "1 at full health does nothing")
	me.hp = me.max_hp * 0.5
	await _key(KEY_1, true)
	_check(me.inventory.consumable_count(gel.id) == 3, "Ctrl + 1 picks a talent, it doesn't drink")
	await _key(KEY_1)
	_check(me.inventory.consumable_count(gel.id) == 2 and me.inventory.restore_left(gel.id) > 0.0, "1 drinks a Nanogel Injector")
	_check(me.inventory.restores.size() == 2 or me.inventory.restore_left(vial.id) == 0.0, "both restores can run at once")

	print("\n== HUD")
	var bar: InventoryBar = get_tree().root.find_children("*", "InventoryBar", true, false)[0]
	await _frames(2)
	_check(bar._consumables.size() == 2, "the item bar has two consumable slots")
	_check((bar._consumables[0]["label"] as Label).text == "2" and (bar._consumables[0]["key"] as Label).text == "1",
			"slot 1 shows key 1 and the count (2)")
	_check((bar._consumables[0]["quest_bg"] as Control).visible, "a strip shows the restore running")
	_check((bar._consumables[1]["button"] as Button).tooltip_text.contains("Plasma Ampoule"), "slot 2 is the Plasma Ampoule")
	var used := 0.0
	for c in bar.get_children():
		used += (c as Control).get_combined_minimum_size().x
	used += bar.get_theme_constant("separation") * (bar.get_child_count() - 1)
	_check(used <= bar.size.x and bar.size.x <= 900.0, "the slots fit the bar's 900 px (%.0f px used)" % used)

	print("\n== Builds")
	var ballast: ChampionData = load("res://data/ballast.tres")
	var paths := Shop.recommended_paths(ballast)
	var with_potions := 0
	for p in paths:
		if p.has("consumables"):
			with_potions += 1
	_check(not paths.is_empty() and with_potions == paths.size(), "every Ballast path suggests consumables (%d / %d)" % [with_potions, paths.size()])
	var buckler := Shop.get_item("iron_buckler")
	var pouch := Shop.get_item("pathfinders_pouch")
	var tome := Shop.get_item("apprentice_tome")
	_check(Shop.starting_consumables(ballast, buckler) == ["nanogel_injector"], "Iron Buckler leaves gold for one Nanogel")
	_check(Shop.starting_consumables(ballast, pouch) == ["nanogel_injector", "nanogel_injector"], "Pathfinder's Pouch leaves gold for two")
	var mage: ChampionData = null
	for c in ChampionSelect.find_champions():
		if c.champion_class == "Mage":
			mage = c
			break
	_check(mage != null and Shop.starting_consumables(mage, tome) == ["plasma_ampoule"], "a mage starts with a Plasma Ampoule")
	var ids := ["bulwark_plate", "nanogel_injector", "iron_buckler", "nanogel_injector", "plated_greaves"]
	_check(SavedBuilds.normalize(ids) == ["iron_buckler", "nanogel_injector", "nanogel_injector", "plated_greaves", "bulwark_plate"],
			"saved builds order: starter, consumables, boots, rest")
	_check(SavedBuilds.problems(ids).is_empty(), "two of the same consumable is fine")
	var six := []
	for i in 6:
		six.append("nanogel_injector")
	_check(not SavedBuilds.problems(six).is_empty(), "six is more than a stack")
	var path := SavedBuilds.make_path("Test", ids)
	_check(path.get("consumables", []).size() == 2 and path["start"][0] == "iron_buckler", "a saved path keeps its consumables")
	_check(ChampionBuilds.path_items(path).slice(0, 3) == ["iron_buckler", "nanogel_injector", "nanogel_injector"], "path items list them after the starter")
	_check(SavedBuilds.item_count(ids) == 3, "consumables don't count toward the 7-item limit")

	print("\n== Bots")
	await _start_match(true)
	await get_tree().create_timer(1.0).timeout
	var bots := []
	var brains := get_tree().root.find_children("*", "BotAI", true, false)
	for n in brains:
		bots.append(n.champ)
	var stocked := 0
	for b in bots:
		var n := 0
		for it in Inventory.consumable_bar():
			n += b.inventory.consumable_count(it.id)
		if n > 0:
			stocked += 1
	_check(not bots.is_empty() and stocked == bots.size(), "every bot buys consumables with its starter (%d / %d)" % [stocked, bots.size()])
	var bot: Champion = bots[0]
	# Only this bot thinks, so the others don't walk into the test.
	for n in brains:
		n.set_physics_process(n.champ == bot)
	bot.inventory.consumables = {gel.id: 2, vial.id: 2}
	bot.inventory.active_cooldowns = {}
	_put(bot, Vector3(0, bot.global_position.y, bot.spawn_point.z * 0.3))
	bot.hp = bot.max_hp * 0.5
	bot.mana = bot.max_mana * 0.2
	var drank := false
	var drank_mana := false
	for i in 40:
		await get_tree().create_timer(0.1).timeout
		bot.hp = minf(bot.hp, bot.max_hp * 0.5)
		if bot.inventory.consumable_count(gel.id) < 2:
			drank = true
		if bot.inventory.consumable_count(vial.id) < 2:
			drank_mana = true
		if drank and drank_mana:
			break
	_check(drank, "a hurt bot drinks a Nanogel Injector")
	_check(drank_mana, "a bot low on mana drinks a Plasma Ampoule")
