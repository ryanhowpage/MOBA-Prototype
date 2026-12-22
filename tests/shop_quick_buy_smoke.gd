extends Node
## Checks the shop's class tabs and stat rail, Buy Next and the quick-buy queue
## (ui/shop_panel.gd, ui/quick_buy_bar.gd, items/quick_buy.gd). Headless:
##   godot --headless --path . res://tests/shop_quick_buy_smoke.tscn
## With a window, pass a folder to also save screenshots there:
##   godot --path . --resolution 1920x1080 res://tests/shop_quick_buy_smoke.tscn -- /tmp/shots
## 1. Every completed item has a class tab, each class has items, each class
##    tab shows only its items, stat tabs combine with it (the recommended
##    build only under All with All Stats).
## 2. Buy Next buys the next step toward the suggested item.
## 3. Quick buy: pins (max 3, no consumables), buys parts as gold allows only
##    while you can shop, finishes the item and drops the pin.
## 4. After an Undo it pauses until you leave the fountain.
## 5. The HUD strip shows Buy Next at the fountain and the pins.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _shots := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and DisplayServer.get_name() != "headless":
		_shots = args[0]
		DirAccess.make_dir_recursive_absolute(_shots)
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _shot(file: String) -> void:
	if _shots == "":
		return
	await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join(file))
	print("saved ", file)


func _clear(c) -> void:
	for i in Inventory.ITEM_SLOTS:
		c.inventory.slots[i] = null
	c.inventory.counts.fill(0)
	c.inventory._undo = []
	c.inventory.notify_changed()


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


func _shown(shop: ShopPanel) -> Array:
	var out: Array = []
	for id in shop._tiles:
		if (shop._tiles[id]["button"] as Button).visible:
			out.append(shop._tiles[id]["item"])
	return out


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for i in 300:
		if Game.player != null and not get_tree().root.find_children("*", "Hud", true, false).is_empty():
			break
		await _frames(1)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		if n.champ == Game.player:
			n.queue_free()
	await _frames(1)
	var me = Game.player
	var huds := get_tree().current_scene.find_children("*", "Hud", true, false)
	var hud: Hud = huds[0] if not huds.is_empty() else null
	_check(me != null and hud != null, "the player and the HUD exist")
	if me == null or hud == null:
		_finish()
		return
	var shop: ShopPanel = hud._shop
	var fountain: Vector3 = Game.map_info[me.team]["fountain"]
	var mid: Vector3 = fountain.lerp(Game.map_info[1 - me.team]["fountain"], 0.5)
	_put(me, fountain)
	await _frames(1)
	_check(me.can_shop(), "the player can shop at the fountain")

	print("\n== 1. Class tabs and stat rail")
	var counts := {}
	var bad: Array = []
	for it in Shop.all_items():
		if not it.purchasable:
			continue
		for c in it.shop_classes:
			if not Shop.CLASSES.has(c):
				bad.append("%s:%s" % [it.id, c])
		if it.tier == "completed" and Shop.classes_of(it).is_empty():
			bad.append(it.id + ": no class")
		for c in Shop.classes_of(it):
			counts[c] = counts.get(c, 0) + 1
	_check(bad.is_empty(), "every completed item has a known class tab %s" % [bad])
	for c in Shop.CLASSES:
		_check(counts.get(c, 0) >= 15, "%s has items (%d)" % [c, counts.get(c, 0)])
	shop.show()
	await _frames(2)
	_check(shop._rec_box.visible, "All shows the recommended build")
	await _shot("tabs_all.png")
	for c in Shop.CLASSES:
		shop.set_class_tab(c)
		await _frames(1)
		var shown := _shown(shop)
		var wrong := shown.filter(func(it) -> bool: return not Shop.classes_of(it).has(c))
		_check(shown.size() == counts.get(c, 0) and wrong.is_empty(), "%s tab shows only its %d items" % [c, shown.size()])
		_check(not shop._rec_box.visible, "%s hides the recommended build" % c)
		_check((shop._class_buttons[c] as Button).button_pressed and not (shop._class_buttons["all"] as Button).button_pressed, "%s tab is the pressed one" % c)
	shop.set_class_tab("Fighter")
	shop.set_stat_tab("nrg")
	await _frames(1)
	var fn := _shown(shop)
	_check(not fn.is_empty() and fn.all(func(it) -> bool: return Shop.classes_of(it).has("Fighter") and it.ability_power > 0.0), "class tab and stat tab combine (%d Fighter NRG items)" % fn.size())
	_check((shop._rail_buttons["nrg"] as Button).button_pressed and not (shop._rail_buttons["all"] as Button).button_pressed, "NRG stat tab is the pressed one")
	await _shot("tabs_fighter_nrg.png")
	shop.set_stat_tab("active")
	await _frames(1)
	_check(_shown(shop).all(func(it) -> bool: return it.active != null), "Active tab shows only items with an active")
	shop.set_stat_tab("all")
	shop.set_class_tab("Marksman")
	shop._search.text = "lifesteal"
	shop.apply_filters()
	var ls := _shown(shop)
	_check(not ls.is_empty() and ls.all(func(it) -> bool: return Shop.classes_of(it).has("Marksman")), "search works inside a class tab (%d)" % ls.size())
	shop.clear_filters()
	shop.set_class_tab("all")
	await _frames(1)
	_check(_shown(shop).size() == shop._tiles.size() and shop._rec_box.visible, "All shows every item again")

	# Exercise the polling path without emitting inventory_changed.
	_clear(me)
	me.gold = 0
	shop._process(0.0)
	var snapshot := shop._last_shop_state
	shop._process(0.0)
	_check(is_same(snapshot, shop._last_shop_state), "idle frames reuse the shop snapshot")
	var flare := Shop.get_item("sweep_flare")
	var tile: Dictionary = shop._tiles[flare.id]
	var price: Label = tile["price"]
	var pool_gold: float = Game.pool.gold[me.team]
	var unlocked: bool = Game.pool.items_unlocked[me.team]
	Game.pool.items_unlocked[me.team] = true
	Game.pool.gold[me.team] = flare.cost
	shop._process(0.0)
	_check(price.get_theme_color("font_color") == ShopPanel.COL_GOLD, "pool gold alone makes the tile affordable")
	Game.pool.gold[me.team] = 0
	shop._process(0.0)
	_check(price.get_theme_color("font_color") == ShopPanel.COL_CANT, "losing pool gold updates the tile")
	Game.pool.gold[me.team] = pool_gold
	Game.pool.items_unlocked[me.team] = unlocked
	me.inventory.slots[0] = flare
	me.inventory.counts[0] = 1
	shop._process(0.0)
	me.inventory.counts[0] = 2
	shop._process(0.0)
	_check(tile["name"].text.ends_with(" x2"), "in-place stack changes update the tile")
	shop.hide()
	me.gold = 123
	shop.show()
	_check(shop._gold.text.begins_with("Gold 123"), "opening refreshes before the next frame")

	print("\n== 2. Buy Next")
	_clear(me)
	me.gold = 5000
	var next: ItemData = shop.suggested_next()
	_check(next != null, "there is a suggested next item (%s)" % (next.id if next != null else "none"))
	if next != null:
		var step := Shop.next_step_toward(me, next)
		_check(shop.buy_next() and step != null and me.inventory.has_item(step.id), "Buy Next bought %s" % (step.id if step != null else "nothing"))
		await _frames(2)
		_check(hud._quick_buy.visible and hud._quick_buy._next.visible, "the HUD shows Buy Next at the fountain: %s" % hud._quick_buy._next.text)
		_put(me, mid)
		await _frames(2)
		_check(not hud._quick_buy._next.visible, "no HUD Buy Next away from the fountain")
		me.gold = 5000
		_check(not shop.buy_next(), "Buy Next can't buy away from the fountain")

	print("\n== 3. Quick buy")
	var qb: QuickBuy = shop.quick_buy
	_check(qb != null, "the shop has a quick-buy queue")
	if qb == null:
		_finish()
		return
	_clear(me)
	var reaver := Shop.get_item("crimson_reaver")
	_check(not qb.pin(Shop.get_item("sweep_flare")), "consumables can't be pinned")
	_check(qb.pin(reaver) and qb.has("crimson_reaver"), "pin an item")
	_check(not qb.pin(reaver), "the same item pins once")
	var others: Array = []
	for it in Shop.all_items():
		if it.tier == "completed" and it.purchasable and it.id != reaver.id and others.size() < 3:
			others.append(it)
	qb.pin(others[0])
	qb.pin(others[1])
	_check(qb.is_full() and not qb.pin(others[2]), "the queue holds %d" % QuickBuy.MAX_PINS)
	qb.unpin(others[0].id)
	qb.unpin(others[1].id)
	_check(qb.pins.size() == 1 and qb.pins[0] == "crimson_reaver", "unpin leaves the reaver")

	# Away from the fountain nothing is bought.
	_put(me, mid)
	me.gold = 5000
	await get_tree().create_timer(QuickBuy.BUY_INTERVAL * 2.5).timeout
	_check(me.gold >= 5000 and not me.inventory.has_item("leech_fang") and not me.inventory.has_item("iron_edge"), "nothing bought away from the fountain")

	# At the fountain with 450 gold: one component, then it saves up.
	_put(me, fountain)
	me.gold = 450
	await get_tree().create_timer(QuickBuy.BUY_INTERVAL * 3.5).timeout
	var parts := int(me.inventory.has_item("leech_fang")) + int(me.inventory.has_item("iron_edge"))
	_check(parts == 1 and not me.inventory.has_item("crimson_reaver"), "450 gold buys one part (gold left %d)" % me.gold)
	_check(qb.has("crimson_reaver"), "the pin stays until the item is done")
	await _shot("quick_buy_part.png")
	me.gold = 5000
	await get_tree().create_timer(QuickBuy.BUY_INTERVAL * 3.5).timeout
	_check(me.inventory.has_item("crimson_reaver"), "more gold finishes the item")
	await _frames(2)
	_check(qb.pins.is_empty(), "the finished pin drops off")

	print("\n== 4. Undo pauses it")
	qb.pin(Shop.get_item("armor_breaker"))
	await get_tree().create_timer(QuickBuy.BUY_INTERVAL * 3.5).timeout
	_check(me.inventory.has_item("armor_breaker"), "a second pin is bought straight away")
	shop._on_undo_pressed()
	await _frames(2)
	_check(not me.inventory.has_item("armor_breaker") and qb.paused(), "Undo refunds it and pauses the queue")
	qb.pin(Shop.get_item("armor_breaker"))
	await get_tree().create_timer(QuickBuy.BUY_INTERVAL * 3.5).timeout
	_check(not me.inventory.has_item("armor_breaker"), "paused: not bought back during this visit")
	await _shot("quick_buy_paused.png")
	_put(me, mid)
	await _frames(3)
	_put(me, fountain)
	await get_tree().create_timer(QuickBuy.BUY_INTERVAL * 3.5).timeout
	_check(me.inventory.has_item("armor_breaker"), "the next visit buys it")

	print("\n== 5. HUD strip")
	_clear(me)
	qb.pin(reaver)
	qb.pause_visit()
	await _frames(3)
	_check(hud._quick_buy.visible and (hud._quick_buy._pins[0] as Button).visible, "the HUD shows the pinned item")
	shop._select(reaver, -1)
	await _frames(2)
	_check(shop._pin.visible and shop._pin.text == "Unpin From Quick Buy", "the details offer Unpin for a pinned item")
	await _shot("quick_buy_hud.png")
	var nb: Button = hud._quick_buy._next
	if nb.is_visible_in_tree():
		_check(hud._quick_buy.mouse_over(nb.get_global_rect().get_center()), "the strip's buttons count as HUD under the mouse")
	var talents_were: bool = hud._talents.visible
	hud._talents.visible = true
	hud._quick_buy._process(0.0)
	_check(not hud._quick_buy.visible, "the strip hides while the talent picker shows")
	hud._talents.visible = talents_were
	await _frames(2)

	print("\n== 6. Review fixes")
	var ward: ItemData = null
	for it in Shop.all_items():
		if it.ward_slot and it.purchasable:
			ward = it
	_check(ward == null or not QuickBuy.pinnable(ward), "ward-slot items can't be pinned")
	# Six full slots holding the reaver's parts: a pin with no free slot is
	# skipped and the reaver (which frees a slot) is bought.
	qb.pins.clear()
	_clear(me)
	var filler := Shop.get_item("cloth_vest") if Shop.get_item("cloth_vest") != null else Shop.get_item("vital_cell")
	for i in 4:
		me.inventory.slots[i] = filler
	me.inventory.slots[4] = Shop.get_item("leech_fang")
	me.inventory.slots[5] = Shop.get_item("iron_edge")
	me.inventory.notify_changed()
	var blocked: ItemData = null
	for it in Shop.items_by_tier("component"):
		if QuickBuy.pinnable(it) and it.recipe.is_empty() and it.id != "leech_fang" and it.id != "iron_edge" and it != filler:
			blocked = it
			break
	me.gold = 5000
	qb.pin(blocked)
	qb.pin(reaver)
	_check(qb.active_target() == reaver, "a pin with no free slot is skipped for the next one")
	# Leave and come back: section 5 paused the queue for that visit.
	_put(me, mid)
	await _frames(3)
	_put(me, fountain)
	await get_tree().create_timer(QuickBuy.BUY_INTERVAL * 3.5).timeout
	_check(me.inventory.has_item("crimson_reaver"), "the next pin is bought")
	_check(qb._pending == 0.0, "offline the in-flight wait clears at once")
	# Full inventory and too little gold for pin 1: the slot block (not the
	# gold) decides, so pin 2, which frees a slot, is still bought.
	qb.pins.clear()
	_clear(me)
	for i in 4:
		me.inventory.slots[i] = filler
	me.inventory.slots[4] = Shop.get_item("leech_fang")
	me.inventory.slots[5] = Shop.get_item("iron_edge")
	me.inventory.notify_changed()
	me.gold = Shop.buy_price(me, reaver) + 10
	var dear: ItemData = Shop.get_item("chrono_charm")
	if dear == null or dear.cost <= me.gold:
		for it in Shop.items_by_tier("completed"):
			if QuickBuy.pinnable(it) and it.cost > me.gold and it != reaver:
				dear = it
				break
	qb.pin(dear)
	qb.pin(reaver)
	_check(qb.active_target() == reaver, "full inventory: a pin costing more than your gold doesn't block the next")
	# Gold-only shortfall still saves up instead of skipping ahead.
	qb.pins.clear()
	_clear(me)
	me.gold = 100
	qb.pin(reaver)
	qb.pin(Shop.get_item("armor_breaker"))
	_check(qb.active_target() == null, "short on gold: saves up for the first pin")
	qb.pins.clear()
	_clear(me)
	me.gold = 5000
	var knife := Shop.get_item("iron_edge")
	_check(me.order_buy(knife.id) and not qb.pin(knife), "owned components cannot be pinned again")
	shop._select(knife, -1)
	shop._refresh()
	_check(shop._pin.disabled, "owned component pin button is disabled")
	qb.pin(reaver)
	qb.pin(Shop.get_item("leech_fang"))
	_check(me.order_buy(reaver.id), "manual purchase completes the pinned item")
	qb.tick(QuickBuy.BUY_INTERVAL)
	_check(qb.pins.is_empty() and not me.inventory.has_item("leech_fang"), "completed recipe clears pinned parts before another purchase")
	_clear(me)
	for i in Inventory.ITEM_SLOTS:
		me.inventory.slots[i] = filler
	me.inventory.notify_changed()
	me.gold = 5000
	shop._refresh()
	_check(shop._suggest.text.contains("Inventory Is Full"), "full inventory gives the actual reason")
	_clear(me)
	me.gold = 5000
	qb.pause_visit()
	qb.pin(reaver)
	me.relic_choice_until = Game.match_time + 30.0
	var window := get_tree().root
	window.content_scale_size = Vector2i.ZERO
	for percent in [100, 115, 130]:
		me.relic_choice_pending = true
		window.size = Vector2i(Vector2(1280, 720) * 100.0 / percent)
		shop.show()
		await _frames(5)
		var screen := window.get_visible_rect().grow(0.5)
		var panel := hud._panel.get_global_rect()
		var picker := hud._relic_picker.get_global_rect()
		_check(hud._relic_picker.visible and hud._relic_picker._row.get_child_count() > 0 and screen.encloses(picker) and not picker.intersects(panel), "relic picker clears ability bar at %d%%" % percent)
		_check(not picker.intersects(hud._bonds.get_global_rect()), "relic picker clears bonds at %d%%" % percent)
		var bounds := shop.get_global_rect()
		_check(screen.encloses(bounds) and not bounds.intersects(panel) and not bounds.intersects(hud._minimap.get_global_rect()), "shop clears panel and minimap at %d%%" % percent)
		shop.hide()
		await _frames(3)
		_check(hud._relic_picker.visible and not hud._quick_buy.visible, "Quick Buy yields to relic choices at %d%%" % percent)
		me.relic_choice_pending = false
		await _frames(3)
		_check(hud._quick_buy.visible and hud._quick_buy._pins[0].visible and screen.encloses(hud._quick_buy.get_global_rect()), "Quick Buy stays on screen at %d%%" % percent)
	_finish()
