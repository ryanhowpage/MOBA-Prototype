extends Node
## Checks the shop picks 4-7 and drag-to-resize (ui/shop_panel.gd,
## ui/inventory_bar.gd, ui/hud.gd). Headless:
##   godot --headless --path . res://tests/shop_picks_smoke.tscn
## With a window, pass a folder to also save screenshots there:
##   godot --path . --resolution 1920x1080 res://tests/shop_picks_smoke.tscn -- /tmp/shots
## 1. Recommended picks show their price (gold/red) or Owned.
## 2. Can Afford hides what you can't pay for; sort orders tiles.
## 3. Hovering an item slot with the shop open offers Sell; Undo names what it reverts.
## 4. Stat preview: "KIN a -> b" for the selected item, minus used-up components.
## 5. Dragging the left/bottom edge resizes the shop, snaps to columns and is saved.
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
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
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


func _shown(shop: ShopPanel) -> Array:
	var out: Array = []
	for id in shop._tiles:
		if (shop._tiles[id]["button"] as Button).visible:
			out.append(shop._tiles[id]["item"])
	return out


func _move_mouse(vp: Viewport, at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	vp.warp_mouse(at)
	Input.parse_input_event(ev)


func _mouse_button(at: Vector2, pressed: bool, double := false, button := MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = pressed
	ev.double_click = double
	ev.position = at
	ev.global_position = at
	Input.parse_input_event(ev)


func _run() -> void:
	# The headless display starts with a 64 px window. Give mouse events a real HUD layout.
	get_window().size = Vector2i(1600, 900)
	# Start from the default shop size.
	var cfg := ConfigFile.new()
	if cfg.load(Hud.HUD_CONFIG) == OK and cfg.has_section("shop"):
		cfg.erase_section("shop")
		cfg.save(Hud.HUD_CONFIG)
	Game.picked_champion = load("res://data/glass.tres")
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for i in 600:
		if Game.player != null and not get_tree().root.find_children("*", "Hud", true, false).is_empty() \
				and get_tree().root.find_children("*", "MatchLoading", true, false).is_empty():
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
	me.global_position = fountain
	me._last_pos = fountain
	me.stop()
	await _frames(1)
	_check(me.can_shop(), "the player can shop at the fountain")

	print("\n== 1. Recommended picks: price, owned, can afford")
	_clear(me)
	me.gold = 1300
	shop.show()
	await _frames(2)
	_check(not shop._rec_picks.is_empty(), "the recommended build has picks (%d)" % shop._rec_picks.size())
	var cheap: Dictionary = {}
	var dear: Dictionary = {}
	for pick in shop._rec_picks:
		var p := Shop.buy_price(me, pick["item"])
		if p > 0 and p <= me.gold and cheap.is_empty():
			cheap = pick
		if p > me.gold and dear.is_empty():
			dear = pick
	if not cheap.is_empty():
		var pl: Label = cheap["price"]
		_check(pl.text == str(Shop.buy_price(me, cheap["item"])) and pl.get_theme_color("font_color") == ShopPanel.COL_GOLD,
				"an affordable pick shows its price in gold (%s)" % pl.text)
	if not dear.is_empty():
		var pl2: Label = dear["price"]
		_check(pl2.get_theme_color("font_color") == ShopPanel.COL_CANT, "an unaffordable pick shows its price in grey (%s)" % pl2.text)
	await _shot("1_recommended_prices.png")
	if not cheap.is_empty():
		me.order_buy(cheap["item"].id)
		await _frames(2)
		var cl: Label = cheap["price"]
		_check(cl.text == "Owned" or cheap["item"].is_consumable(), "a bought pick shows Owned (%s)" % cl.text)
		var t: Dictionary = shop._tiles[cheap["item"].id]
		if cheap["item"].unique:
			_check((t["price"] as Label).text.begins_with("Sell "), "an owned item's tile shows its sell price (%s)" % (t["price"] as Label).text)

	print("\n== 2. Can Afford, sort")
	me.gold = 500
	shop._afford.button_pressed = true
	await _frames(2)
	var shown := _shown(shop)
	_check(not shown.is_empty() and shown.all(func(it) -> bool: return Shop.buy_price(me, it) <= Shop.spendable_gold(me)),
			"Can Afford shows only items you can pay for (%d)" % shown.size())
	_check(not shop._rec_box.visible and not shop._clear.disabled, "Can Afford counts as a filter")
	me.gold = 3000
	await _frames(2)
	_check(_shown(shop).size() > shown.size(), "more gold shows more items (%d)" % _shown(shop).size())
	await _shot("2_can_afford.png")
	shop.clear_filters()
	_check(not shop._afford.button_pressed and _shown(shop).size() == shop._tiles.size(), "Clear Filters turns Can Afford off")
	shop.set_sort("price_down")
	await _frames(1)
	var ok := true
	for sec in shop._sections:
		var last := 1 << 30
		for b in (sec["grid"] as GridContainer).get_children():
			var it: ItemData = null
			for id in shop._tiles:
				if shop._tiles[id]["button"] == b:
					it = shop._tiles[id]["item"]
			if it.cost > last:
				ok = false
			last = it.cost
	_check(ok, "Price: High To Low orders every section")
	await _shot("3_sort_price.png")
	shop.set_sort("tier")
	var first_comp: Button = (shop._sections[2]["grid"] as GridContainer).get_child(0)
	_check(shop._tiles[shop._sections[2]["items"][0].id]["button"] == first_comp, "Sort: Default restores the data order")

	print("\n== 3. Sell from the item bar, named Undo")
	_clear(me)
	me.gold = 5000
	var comp: ItemData = null
	for it in Shop.items_by_tier("component"):
		if it.purchasable and Shop.can_buy(me, it):
			comp = it
			break
	_check(comp != null and me.order_buy(comp.id), "bought a component (%s)" % (comp.id if comp else "none"))
	await _frames(2)
	_check(shop._undo.text == "Undo Buy %s" % comp.display_name, "Undo names the buy: %s" % shop._undo.text)
	var slot: int = me.inventory.find_slot_with(comp.id, [])
	var bar: InventoryBar = hud._items
	var s: Dictionary = bar._slots[slot]
	var sb: Button = s["button"]
	var centre := sb.get_global_rect().get_center()
	_move_mouse(get_viewport(), centre)
	await _frames(3)
	var sell: Button = s["sell"]
	_check(sell.visible and sell.text == "Sell %d" % Shop.sell_price(comp), "hovering the slot shows %s" % sell.text)
	await _shot("4_hover_sell.png")
	var gold_before: int = me.gold
	var sell_center := sell.get_global_rect().get_center()
	_move_mouse(get_viewport(), sell_center)
	await _frames(1)
	_mouse_button(sell_center, true, false, MOUSE_BUTTON_RIGHT)
	await _frames(1)
	_mouse_button(sell_center, false, false, MOUSE_BUTTON_RIGHT)
	await _frames(2)
	_check(me.inventory.get_slot(slot) == null and me.gold >= gold_before + Shop.sell_price(comp), "the hover Sell button sold it (passive gold may tick too)")
	_check(shop._undo.text == "Undo Sell %s" % comp.display_name, "Undo names the sale: %s" % shop._undo.text)
	shop.hide()
	await _frames(3)
	_check(not bar._slots[slot]["sell"].visible, "no Sell button while the shop is closed")
	shop.show()
	me.order_undo()
	me.order_undo()
	await _frames(2)
	_check(shop._undo.text == "Undo Last Buy Or Sell" and shop._undo.disabled, "with nothing to undo the button is generic")
	_move_mouse(get_viewport(), Vector2(10, 10))

	print("\n== 4. Stat preview")
	_clear(me)
	me.gold = 9000
	var target: ItemData = null
	var part: ItemData = null
	for it in Shop.items_by_tier("completed"):
		if not it.purchasable or it.stat("attack_damage") <= 0.0 and it.stat("ability_power") <= 0.0:
			continue
		for cid in it.recipe:
			var c := Shop.get_item(str(cid))
			if c != null and (c.stat("attack_damage") > 0.0 or c.stat("ability_power") > 0.0):
				target = it
				part = c
				break
		if target != null:
			break
	_check(target != null, "found a completed item with a KIN/NRG part (%s)" % (target.id if target else "none"))
	if target != null:
		var field := "attack_damage" if part.stat("attack_damage") > 0.0 else "ability_power"
		var label := "KIN" if field == "attack_damage" else "NRG"
		var now: float = float(me.get(field))
		var lines := shop.preview_lines(target)
		# A completed item can flip Power Coil as well as add its own stats.
		_check(me.order_buy(target.id), "bought the previewed item")
		var want := "%s %d → %d" % [label, roundi(now), roundi(me.get(field))]
		_check(lines.has(want), "preview shows %s (%s)" % [want, lines])
		_clear(me)
		me.gold = 9000
		me.order_buy(part.id)
		await _frames(2)
		var change := shop.stat_change(target)
		_check(is_equal_approx(float(change.get(field, 0.0)), target.stat(field) - part.stat(field)),
				"owned parts are subtracted (%s +%s)" % [label, change.get(field, 0.0)])
		shop._select(target, -1)
		await _frames(2)
		_check(shop._d_preview.visible and shop._d_preview.text.begins_with("After Buying:"), "the details show the preview")
		var stats := shop.selected.stat_text().split(", ", false)
		var boxes := shop._d_stats.get_children().map(func(l: Label) -> String: return l.text)
		_check(boxes == Array(stats), "every stat has its own box: %s" % [boxes])
		var cut := shop._tiles.values().filter(func(t: Dictionary) -> bool:
			var l: Label = t["name"]
			return l.is_visible_in_tree() and l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x > l.size.x)
		_check(cut.is_empty(), "no item name is cut off: %s" % [cut.map(func(t: Dictionary) -> String: return t["name"].text)])
		var tile: Button = shop._tiles[target.id]["button"]
		tile.mouse_entered.emit()
		_check(tile.tooltip_text.contains("After Buying:"), "hovering a tile adds the preview to its tooltip")
		await _shot("5_stat_preview.png")
		_check(shop.preview_lines(part).is_empty() == false, "an unowned part still previews")
	# Health with an item max health % already held: preview matches the real buy.
	var frame := Shop.get_item("colossus_frame")
	var ruby := Shop.get_item("ruby_shard")
	var original_page: Dictionary = me.reactor_page
	me.reactor_page = {"nodes": {}, "strain": "thin_hull", "module": ""}
	me.recalculate_stats()
	if frame != null and ruby != null:
		_clear(me)
		me.gold = 9000
		me.order_buy(frame.id)
		await _frames(2)
		var frame_slot: int = me.inventory.find_slot_with(frame.id, [])
		var frame_button: Button = bar._slots[frame_slot]["button"]
		var frame_sell: Button = bar._slots[frame_slot]["sell"]
		_move_mouse(get_viewport(), frame_button.get_global_rect().get_center())
		await _frames(2)
		_check(frame_sell.visible and frame_sell.text == "Sell %d" % Shop.sell_price(frame) and Shop.sell_price(frame) >= 1000
				and -frame_sell.offset_top + frame_sell.offset_bottom >= frame_sell.get_combined_minimum_size().y
				and frame_sell.get_rect().end.y <= frame_button.size.y - 2.0,
				"the four-digit Sell button gets its full minimum height inside the slot")
		var row := ""
		for l in shop.preview_lines(ruby):
			if l.begins_with("Health "):
				row = l
		me.order_buy(ruby.id)
		await _frames(2)
		_check(row.ends_with("→ %d" % roundi(me.max_hp)), "health preview with max health %% held matches the buy (%s, real %d)" % [row, roundi(me.max_hp)])

	_clear(me)
	me.reactor_page = {"nodes": {}, "strain": "leaky_tank", "module": ""}
	me.recalculate_stats()
	var tome := Shop.get_item("apprentice_tome")
	var regen_row := ""
	for line in shop.preview_lines(tome):
		if line.begins_with("Mana/s "):
			regen_row = line
	me.gold = 9000
	_check(me.order_buy(tome.id) and regen_row.ends_with(" " + shop._fmt(me.mana_regen, "dec1")), "Leaky Tank mana preview matches purchase")
	me.reactor_page = original_page
	me.recalculate_stats()
	_clear(me)
	me.gold = 0
	var cutter := Shop.get_item("duelists_blade")
	Game.pool.items_unlocked[me.team] = true
	Game.pool.add(me.team, cutter.cost)
	_check(me.order_buy(cutter.id), "bought Arc Cutter with pool gold")
	shop._refresh()
	var cutter_price: Label = shop._tiles[cutter.id]["price"]
	_check(cutter_price.text == "Sell 0", "owned tile shows the personal refund on a pool-funded purchase")

	# Glass's Recommended Power Coil flips with Flux Cell, independently of
	# Phase Drive. Compare both preview lines with actual post-purchase stats.
	_check(ReactorPage.has(me, "power_coil"), "Power Coil is active during the shop preview")
	var cell := Shop.get_item("amplifying_shard")
	for with_relic in [false, true]:
		_clear(me)
		me.gold = 9000
		me.relic = load("res://data/relics/phase_drive.tres") if with_relic else null
		me.relic_tier = 1 if with_relic else 0
		me.recalculate_stats()
		var label := "with Phase Drive" if with_relic else "without a relic"
		var kin := roundi(me.attack_damage)
		var nrg := roundi(me.ability_power)
		var preview := shop.preview_lines(cell)
		_check(me.order_buy(cell.id), "bought Flux Cell " + label)
		_check(me.attack_damage < kin and preview.has("KIN %d \u2192 %d" % [kin, roundi(me.attack_damage)]),
				"preview includes adaptive KIN lost " + label)
		_check(preview.has("NRG %d \u2192 %d" % [nrg, roundi(me.ability_power)]),
				"preview includes item and adaptive NRG " + label)

	print("\n== 5. Drag to resize")
	var w3 := shop.size.x
	var h0 := shop.size.y
	var cols0 := shop._columns
	# A click on an edge without moving changes nothing.
	var corner := shop.get_global_rect().position + Vector2(3, shop.size.y - 3) * shop.scale.x
	_mouse_button(corner, true)
	await _frames(1)
	_mouse_button(corner, false)
	await _frames(2)
	_check(hud._shop_cols == 0 and is_equal_approx(shop.size.y, h0), "a click on the edge doesn't resize")
	var left_mid := shop.get_global_rect().position + Vector2(3, shop.size.y / 2.0) * shop.scale.x
	_check(shop.edge_at(Vector2(3, shop.size.y / 2.0)) == "left" and shop.edge_at(Vector2(3, shop.size.y - 3)) == "corner"
			and shop.edge_at(Vector2(shop.size.x / 2.0, shop.size.y - 3)) == "bottom", "edges are found")
	_mouse_button(left_mid, true)
	await _frames(1)
	_move_mouse(get_viewport(), left_mid + Vector2(ShopPanel.TILE_SIZE.x, 0))
	await _frames(1)
	_mouse_button(left_mid + Vector2(ShopPanel.TILE_SIZE.x, 0), false)
	await _frames(3)
	var want_cols := maxi(cols0 - 1, ShopPanel.MIN_COLUMNS)
	if want_cols < cols0:
		_check(shop._columns == want_cols and shop.size.x < w3, "dragging the left edge right drops a column (%d -> %d, %d px)" % [cols0, shop._columns, shop.size.x])
	else:
		_check(shop._columns == cols0, "the shop never drops below %d columns" % ShopPanel.MIN_COLUMNS)
	var view_w := get_viewport().get_visible_rect().size.x
	_check(shop.get_global_rect().end.x <= view_w - 8.0, "the shop's right edge stays on screen (%d of %d)" % [shop.get_global_rect().end.x, view_w])
	var bottom := shop.get_global_rect().position + Vector2(shop.size.x / 2.0, shop.size.y - 3) * shop.scale.x
	_mouse_button(bottom, true)
	await _frames(1)
	_move_mouse(get_viewport(), bottom - Vector2(0, 60))
	await _frames(1)
	_mouse_button(bottom - Vector2(0, 60), false)
	await _frames(3)
	_check(shop.size.y < h0 - 20, "dragging the bottom edge up makes it shorter (%d -> %d)" % [h0, shop.size.y])
	var saved := ConfigFile.new()
	saved.load(Hud.HUD_CONFIG)
	_check(int(saved.get_value("shop", "columns", 0)) == want_cols, "the size is saved")
	await _shot("6_resized.png")
	hud._shop_cols = 0
	hud._shop_height = 0.0
	hud._load_shop_size()
	_check(hud._shop_cols == want_cols, "a new match loads the saved size")
	hud._on_shop_resize_dragged(0, 0.0, true)
	await _frames(3)
	_check(shop._columns == cols0 and is_equal_approx(shop.size.x, w3), "reset gives the default size back")
	var win := get_window()
	var original_size := win.size
	win.size = Vector2i(800, 900)
	await _frames(3)
	var rect := shop.get_global_rect()
	_check(get_viewport().get_visible_rect().size.x == 800.0 and rect.position.x >= 0.0 and rect.end.x <= 800.0, "the shop fits an 800 px window, including its left resize grip")
	var kept_height: float = hud._shop_height
	hud._shop_height = 5000.0  # dragged as tall as it goes
	for at in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080)]:
		win.size = at
		await _frames(3)
		hud._minimap.offset_top = -100.0  # a short map, like The Spire's strip
		hud._fit_shop()
		await _frames(1)
		_check(not hud._quick_buy.get_global_rect().intersects(shop.get_global_rect()), "the open shop stays clear of the Quick Buy bar at %s (%s, %s)" % [at, hud._quick_buy.get_global_rect(), shop.get_global_rect()])
	hud._shop_height = kept_height
	hud._place_minimap()
	win.size = original_size

	shop._select(ruby, -1)
	var before_level := shop._d_preview.text
	me.gain_xp(me.xp_to_next())
	shop._refresh(false)
	_check(shop._d_preview.text != before_level and shop._d_preview.text.contains("\n".join(shop.preview_lines(ruby))),
			"leveling while shopping redraws the selected item's stat preview")

	while me.level < Champion.max_level():
		me.gain_xp(me.xp_to_next())
	for key in me.ability_order:
		while me.order_level_ability(key):
			pass
	while me.order_pick_talent(0):
		pass
	shop._refresh(false)
	var before_point := shop._d_preview.text
	var health_option := StatPointRules.get_rules().options.find(StatPointRules.get_rules().find("health"))
	_check(me.order_stat_point(health_option), "spent a leftover point on health while shopping")
	shop._refresh(false)
	_check(shop._d_preview.text != before_point and shop._d_preview.text.contains("\n".join(shop.preview_lines(ruby))),
			"spending a health point redraws the selected item's stat preview")
	_finish()
