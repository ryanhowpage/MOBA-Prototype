extends Node
## Headless test for consumables (Nanogel Injector and Plasma Ampoule). Run from
## the project folder:
##   godot --headless --path . res://tests/consumables_smoke.tscn
## 1. Both load as stackable "consumable" items with icons; keys 1-6 are
##    registered for the item slots, ward on 7, relic on 8.
## 2. Shop: each takes one item slot as a stack, capped at max_stack; a full
##    inventory refuses a new stack but not more of one you hold; selling
##    sells one; undo gives them back.
## 3. Use: one per press, health / mana restored over the duration (wounds
##    cut the healing), a cooldown, refused at full health or while stunned,
##    and the restore ends on death.
## 4. Slots: items swap between slots (order_swap_slots) and the number key
##    follows the item: a potion moved to slot 4 drinks with 4, an item
##    active fires with its slot key. Ctrl + 1 doesn't drink.
## 5. HUD: slots show their key and a consumable's count; dragging one slot
##    onto another swaps them.
## 6. Custom builds accept consumables. Recommended paths skip them.
## 7. Bots buy them with their starter, drink them when hurt, and sell them
##    when the build needs the slot.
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
	c.inventory.counts.fill(0)
	c.inventory.restores = []
	c.inventory.active_cooldowns = {}
	c.inventory._undo = []
	c.inventory.notify_changed()


func _mouse(pos: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	get_viewport().push_input(ev)
	await _frames(2)


func _motion(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ev.relative = Vector2(8, 0)
	get_viewport().push_input(ev)
	await _frames(1)


## Puts `n` of consumable `id` in item slot `slot`.
func _stack(c, slot: int, id: String, n: int) -> void:
	c.inventory.slots[slot] = Shop.get_item(id)
	c.inventory.counts[slot] = n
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
	var group := Shop.items_by_tier("consumable")
	_check(group.has(gel) and group.has(vial), "the shop lists a Consumables group (%d items)" % group.size())
	var keys_ok := true
	for i in 6:
		var evs := InputMap.action_get_events("item_slot_%d" % (i + 1))
		keys_ok = keys_ok and evs.size() == 1 and (evs[0] as InputEventKey).physical_keycode == KEY_1 + i
	_check(keys_ok, "item slots 1-6 are on keys 1-6, each its own action")
	_check((InputMap.action_get_events("place_ward")[0] as InputEventKey).physical_keycode == KEY_7, "wards moved to 7")
	_check((InputMap.action_get_events("relic_active")[0] as InputEventKey).physical_keycode == KEY_8, "relic active moved to 8")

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
	var custom := [gel.id, "iron_buckler"]
	_check(Shop.next_in_build(me, custom, true) == gel, "Buy Next starts with the saved consumable")
	_check(me.order_buy(gel.id) and me.order_undo() and Shop.next_in_build(me, custom, true) == gel, "undo restores the starting suggestion")
	me.hp = me.max_hp - 100.0
	_check(me.order_buy(gel.id) and me.order_use_consumable(gel.id), "buy and use the last starting charge")
	_check(Shop.next_in_build(me, custom, true) == Shop.get_item("iron_buckler"), "Buy Next advances after the last charge")
	_check(me.order_buy(gel.id) and me.order_undo() and Shop.next_in_build(me, custom, true) != gel, "undoing a manual refill keeps the original purchase")
	var refill := ["iron_buckler", gel.id]
	_check(Shop.next_in_build(me, refill, true, 1) == Shop.get_item("iron_buckler"), "refills wait for the build's items")
	me.inventory.add(Shop.get_item("iron_buckler"))
	_check(Shop.next_in_build(me, refill, true, 1) == gel, "a used Consumables pick is suggested again")
	_check(Shop.next_in_build(me, [gel.id] + refill, true, 1) == gel and Shop.next_in_build(me, [gel.id, "iron_buckler"], true) == null, "only the Consumables group repeats, not the starting buy")
	me.inventory.add(gel)
	_check(Shop.next_in_build(me, refill, true, 1) == null, "no refill while one is held")
	_clear(me)
	me.gold = 1000
	# Online the shop sees snapshots, not Shop.buy or the server's undo stack.
	var remote := NetChampion.new()
	remote.inventory = Inventory.new(remote)
	var panel := ShopPanel.new()
	panel.hide()
	panel.champ = remote
	_check(Shop.next_in_build(remote, custom, true) == gel, "another Voyager starts with no purchase history")
	remote.inventory.add(gel)
	panel._on_inventory_changed(remote)
	panel._remote_undo = "Buy %s" % gel.display_name
	remote.inventory.take_one(0)
	panel._on_inventory_changed(remote)
	_check(Shop.next_in_build(remote, custom, true) == gel, "online undo restores the suggestion")
	remote.inventory.add(gel)
	panel._on_inventory_changed(remote)
	remote.inventory.take_one(0)
	panel._on_inventory_changed(remote)
	_check(Shop.next_in_build(remote, custom, true) == Shop.get_item("iron_buckler"), "online Buy Next remembers a depleted stack")
	panel.free()
	remote.free()
	_clear(me)
	me.gold = 1000
	_check(me.order_buy("nanogel_injector") and me.inventory.consumable_count(gel.id) == 1, "buy one Nanogel Injector")
	_check(me.gold == 950, "it costs 50 (gold %d)" % me.gold)
	_check(me.inventory.slots[0] == gel and me.inventory.free_slot_count() == Inventory.ITEM_SLOTS - 1, "it takes item slot 1")
	_check(me.order_buy("nanogel_injector") and me.inventory.count_at(0) == 2 and me.inventory.free_slot_count() == 5, "a second one stacks in the same slot")
	_check(me.order_undo() and me.inventory.consumable_count(gel.id) == 1 and me.gold == 950, "undo takes one back and refunds it")
	for i in 4:
		me.order_buy("nanogel_injector")
	_check(me.inventory.consumable_count(gel.id) == 5, "stack fills to 5")
	var why := Shop.why_cannot_buy(me, gel)
	_check(why != "" and not me.order_buy("nanogel_injector"), "a sixth is refused (%s)" % why)
	var gold0 := me.gold
	_check(me.order_sell(0) and me.inventory.count_at(0) == 4 and me.gold == gold0 + 35, "selling sells one for 35")
	_check(not me.inventory.has_non_starter(), "consumables don't count as items for starter rules")
	me.gold = 20000
	for id in ["bulwark_plate", "blazing_codex", "storm_bow", "chrono_charm", "last_stand_aegis"]:
		me.order_buy(id)
	_check(me.inventory.free_slot_count() == 0, "five items plus the stack fill the slots")
	_check(Shop.why_cannot_buy(me, vial) == "Inventory is full", "a full inventory refuses a new stack (%s)" % Shop.why_cannot_buy(me, vial))
	_check(me.order_buy("nanogel_injector") and me.inventory.count_at(0) == 5, "but still adds to a stack you hold")
	_clear(me)
	_put(me, Vector3(0, me.global_position.y, 0))
	_check(Shop.why_cannot_buy(me, vial) == "Only at your fountain or while dead", "away from the fountain: %s" % Shop.why_cannot_buy(me, vial))
	_put(me, me.spawn_point)
	me.gold = 20
	_check(Shop.why_cannot_buy(me, vial) == "Not enough gold", "20 gold isn't enough")

	Game.pool.items_unlocked[me.team] = true
	Game.pool.gold[me.team] = gel.cost
	me.gold = gel.cost
	_check(me.order_buy(gel.id) and me.order_buy(gel.id), "buy one injector with team gold and one with personal gold")
	me.hp = me.max_hp - 100.0
	_check(me.order_use_consumable(gel.id), "use one injector from the mixed-funded stack")
	_check(me.order_sell(0) and Game.pool.available(me.team) == 17 and me.gold == 18, "remaining injector splits its 35 gold resale proportionally")
	Game.pool.items_unlocked[me.team] = false
	Game.pool.gold[me.team] = 0

	print("\n== Using a Nanogel Injector")
	_clear(me)
	_put(me, Vector3(0, me.global_position.y, 0))
	_stack(me, 0, gel.id, 2)
	_stack(me, 1, vial.id, 2)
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
	_stack(me, 0, gel.id, 2)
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

	print("\n== Slots and number keys")
	_clear(me)
	_put(me, Vector3(0, me.global_position.y, 0))
	_stack(me, 0, gel.id, 3)
	_stack(me, 1, vial.id, 3)
	me.inventory.slots[2] = Shop.get_item("burst_capacitor")
	me.inventory.counts[2] = 1
	me.inventory.notify_changed()
	me.mana = 0.0
	me.hp = me.max_hp
	await _key(KEY_2)
	_check(me.inventory.consumable_count(vial.id) == 2 and me.inventory.restore_left(vial.id) > 0.0, "2 drinks the Plasma Ampoule in slot 2")
	var mana0 := me.mana
	_tick(me, 10.0)
	_check(me.mana - mana0 > 95.0, "about 100 mana back (+%.1f)" % (me.mana - mana0))
	await _key(KEY_1)
	_check(me.inventory.consumable_count(gel.id) == 3, "1 at full health does nothing")
	_check(me.order_swap_slots(0, 3) and me.inventory.slots[3] == gel and me.inventory.slots[0] == null and me.inventory.count_at(3) == 3,
			"the Nanogel stack moves to slot 4 with its count")
	me.hp = me.max_hp * 0.5
	await _key(KEY_1)
	_check(me.inventory.consumable_count(gel.id) == 3, "1 now does nothing (empty slot)")
	await _key(KEY_4, true)
	_check(me.inventory.consumable_count(gel.id) == 3, "Ctrl + 4 doesn't drink")
	await _key(KEY_4)
	_check(me.inventory.consumable_count(gel.id) == 2 and me.inventory.restore_left(gel.id) > 0.0, "4 drinks it")
	me.mana = 0.0
	await _key(KEY_2)
	_check(me.inventory.restores.size() == 2 and me.inventory.restore_left(vial.id) > 0.0 \
			and me.inventory.restore_left(gel.id) > 0.0, "both restores can run at once")
	await _key(KEY_3)
	var burst := Shop.get_item("burst_capacitor")
	_check(me.inventory.active_cooldown(burst) > 0.0, "3 fires the Burst Capacitor active in slot 3")
	_check(me.order_swap_slots(2, 5) and me.inventory.slots[5] == burst and me.inventory.active_item(0) == burst, "items rearrange too; the active follows the item")
	_check(me.order_swap_slots(1, 5) and me.inventory.slots[1] == burst and me.inventory.slots[5] == vial, "swapping two full slots trades them")
	_check(not me.order_swap_slots(0, 2), "swapping two empty slots does nothing")
	_check(not me.order_swap_slots(0, Inventory.WARD_SLOT), "the ward slot can't be swapped")

	print("\n== HUD")
	var bar: InventoryBar = get_tree().root.find_children("*", "InventoryBar", true, false)[0]
	get_window().size = Vector2i(1280, 720)
	await _frames(3)
	_check((bar._slots[3]["label"] as Label).text == "2" and (bar._slots[3]["key"] as Label).text == "4",
			"slot 4 shows its key and the stack (2)")
	_check((bar._slots[3]["quest_bg"] as Control).visible, "a strip shows the restore running")
	_check((bar._slots[1]["key"] as Label).text == "2", "an active item shows its slot key")
	_check((bar._slots[Inventory.WARD_SLOT]["key"] as Label).text == "7", "the ward slot shows 7")
	var dragged: Variant = bar._drag_data(Vector2.ZERO, 3, bar._slots[3]["button"])
	_check(dragged is Dictionary and bar._can_drop(Vector2.ZERO, dragged, 0), "a slot can be dragged onto another")
	_check(not bar._can_drop(Vector2.ZERO, dragged, 3), "but not onto itself")
	bar._drop(Vector2.ZERO, dragged, 0)
	_check(me.inventory.slots[0] == gel and me.inventory.slots[3] == null, "dropping it swaps the slots")
	_check(bar._drag_data(Vector2.ZERO, 2, bar._slots[2]["button"]) == null, "an empty slot can't be dragged")
	# A real mouse drag (headless needs a real window size for the layout):
	# press on slot 1, move past the drag threshold, release on slot 6.
	var from: Vector2 = (bar._slots[0]["button"] as Control).get_global_rect().get_center()
	var to: Vector2 = (bar._slots[5]["button"] as Control).get_global_rect().get_center()
	await _mouse(from, true)
	for i in 8:
		await _motion(from.lerp(to, (i + 1) / 8.0))
	_check(get_viewport().gui_is_dragging(), "pressing and moving starts a drag")
	await _mouse(to, false)
	_check(me.inventory.slots[5] == gel and me.inventory.slots[0] == vial, "dropping it on slot 6 swaps it with the Plasma Ampoule there")

	print("\n== Consumables in builds")
	var ballast: ChampionData = load("res://data/ballast.tres")
	var listed := 0
	for p in Shop.recommended_paths(ballast):
		for id in ChampionBuilds.path_items(p):
			if Shop.get_item(id).is_consumable():
				listed += 1
	_check(listed == 0, "no recommended path lists a consumable")
	var screen := ItemsScreen.new()
	screen.build_ids = []
	_check(screen._why_cannot_add(gel) == "", "the build creator accepts consumables")
	screen.free()
	_clear(me)
	_put(me, me.spawn_point)
	_stack(me, 0, gel.id, 2)
	var next := Shop.next_in_build(me, ["nanogel_injector", "iron_buckler"])
	_check(next != null and next.id == "iron_buckler", "Suggested next skips them")
	var buckler := Shop.get_item("iron_buckler")
	var tome := Shop.get_item("apprentice_tome")
	_check(Shop.starting_consumables(ballast, buckler) == ["nanogel_injector"], "bots: Iron Buckler leaves gold for one Nanogel")
	var mage: ChampionData = null
	for c in ChampionSelect.find_champions():
		if c.champion_class == "Mage":
			mage = c
			break
	_check(mage != null and Shop.starting_consumables(mage, tome) == ["plasma_ampoule"], "bots: a mage starts with a Plasma Ampoule")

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
		for c in b.inventory.consumable_counts().values():
			n += c
		if n > 0:
			stocked += 1
	_check(not bots.is_empty() and stocked == bots.size(), "every bot buys consumables with its starter (%d / %d)" % [stocked, bots.size()])
	var bot: Champion = bots[0]
	# Only this bot thinks, so the others don't walk into the test.
	for n in brains:
		n.set_physics_process(n.champ == bot)
	for i in Inventory.ITEM_SLOTS:
		bot.inventory.slots[i] = null
	_stack(bot, 0, gel.id, 2)
	_stack(bot, 1, vial.id, 2)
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

	# A bot with a full inventory (potions included) sells them for its build.
	var brain: BotAI = null
	for n in brains:
		if n.champ == bot:
			brain = n
	var build := Shop.recommended_build(bot)
	for i in Inventory.ITEM_SLOTS:
		bot.inventory.slots[i] = null
	_stack(bot, 0, gel.id, 1)
	var filled := 1
	for id in build:
		var it := Shop.get_item(id)
		if filled >= Inventory.ITEM_SLOTS - 1 or it.ward_slot or it.tier == "starter":
			continue
		bot.inventory.slots[filled] = it
		filled += 1
	_stack(bot, filled, vial.id, 1)
	bot.inventory.notify_changed()
	var target := Shop.next_build_target(bot)
	_put(bot, bot.spawn_point)
	bot.gold = 5000
	brain._shop()
	_check(target != null and bot.inventory.has_item(target.id), "a bot sells a potion stack to fit its next item (%s)" % (target.id if target else "none"))
