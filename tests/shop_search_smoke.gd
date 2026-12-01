extends Node
## Checks the in-game shop's search box, stat filter chips and build path
## tree (ui/shop_panel.gd, ui/build_tree.gd). Headless:
##   godot --headless --path . res://tests/shop_search_smoke.tscn
## With a window, pass a folder to also save screenshots there:
##   godot --path . --resolution 1600x900 res://tests/shop_search_smoke.tscn -- /tmp/shots
## 1. Every stat any item gives has a chip (read from ItemData.STAT_FIELDS),
##    with no duplicate chip names and no misspelled fields.
## 2. Search matches names and stat names, case-insensitive; empty sections hide.
## 3. Chips filter by stat; two chips need both.
## 4. Clicking an item shows its tree: builds-into icons, every recipe part
##    down to base components, costs; owning a part marks it owned.
## 5. Clicking a node in the tree selects that item while the tree stays on
##    the item being built; right-click buying a part (tree or catalog) keeps
##    that view; an owned item opened from the catalog can be sold.
## 6. Typing in the search box does not ping or move the camera, and a click
##    elsewhere hands the keys back.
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


func _frames(n: int) -> void:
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


func _shown(shop: ShopPanel) -> Array:
	var out: Array = []
	for id in shop._tiles:
		if (shop._tiles[id]["button"] as Button).visible:
			out.append(shop._tiles[id]["item"])
	return out


func _chip(shop: ShopPanel, label: String) -> Button:
	for c in shop._chips:
		if c["label"] == label:
			return c["button"]
	return null


## Levels in the recipe tree under `it` (1 for a base component).
func _depth(it: ItemData) -> int:
	var d := 0
	for cid in it.recipe:
		var c := Shop.get_item(str(cid))
		if c != null:
			d = maxi(d, _depth(c))
	return d + 1


## Every item id in the recipe tree under `it`, with repeats.
func _parts(it: ItemData, out: Array) -> Array:
	for cid in it.recipe:
		var c := Shop.get_item(str(cid))
		if c != null:
			out.append(c.id)
			_parts(c, out)
	return out


func _run() -> void:
	Game.picked_champion = ChampionSelect.find_champions()[0]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	var huds := get_tree().current_scene.find_children("*", "Hud", true, false)
	var hud: Hud = huds[0] if not huds.is_empty() else null
	_check(hud != null, "HUD exists")
	if hud == null:
		_finish()
		return
	var shop: ShopPanel = hud._shop
	shop.show()
	await _frames(3)
	await _shot("shop_open.png")

	# 1. Chips from data.
	var missing: Array = []
	for f in ItemData.STAT_FIELDS:
		var used := false
		for it in Shop.all_items():
			if it.purchasable and it.stat(f) != 0.0:
				used = true
		if not used:
			continue
		var covered := false
		for c in shop._chips:
			if (c["fields"] as Array).has(f):
				covered = true
		if not covered:
			missing.append(f)
	_check(missing.is_empty(), "every stat items give has a chip (%d chips) %s" % [shop._chips.size(), missing])
	var labels := {}
	var bad_fields: Array = []
	for c in shop._chips:
		labels[c["label"]] = labels.get(c["label"], 0) + 1
		for f in c["fields"]:
			if not ItemData.STAT_FIELDS.has(f):
				bad_fields.append(f)
	var dupes: Array = labels.keys().filter(func(k) -> bool: return labels[k] > 1)
	_check(dupes.is_empty() and labels.size() == shop._chips.size(), "no two chips share a name %s" % [dupes])
	_check(bad_fields.is_empty(), "every chip uses real stat fields %s" % [bad_fields])
	for pair in [["Crit", "crit_chance"], ["Kinetic Pen", "armor_pen"], ["Energy Pen", "energy_pen"], ["Spell Crit", "spell_crit_chance"]]:
		var ch = null
		for c in shop._chips:
			if c["label"] == pair[0]:
				ch = c
		var used_f := false
		for it in Shop.all_items():
			if it.purchasable and it.stat(pair[1]) != 0.0:
				used_f = true
		_check(not used_f or (ch != null and (ch["fields"] as Array).has(pair[1])),
				"the %s chip covers %s" % [pair[0], pair[1]])
	if ItemData.STAT_FIELDS.has("tenacity"):
		var has_ten := false
		for it in Shop.all_items():
			if it.stat("tenacity") != 0.0:
				has_ten = true
		_check(not has_ten or _chip(shop, "Tenacity") != null, "Tenacity chip once items give tenacity")

	# 2. Search.
	var all := shop._tiles.size()
	var sample: ItemData = Shop.items_by_tier("completed")[0]
	shop._search.text = sample.display_name.to_lower()
	shop.apply_filters()
	var shown := _shown(shop)
	_check(shown.has(sample) and shown.size() < all, "search finds %s by name" % sample.display_name)
	_check(not shop._rec_box.visible, "recommended build hides while filtering")
	shop._search.text = "nrg"
	shop.apply_filters()
	shown = _shown(shop)
	var ap_ok := not shown.is_empty()
	for it in shown:
		if it.stat("ability_power") == 0.0 and not ("%s %s %s" % [it.display_name, it.identity, it.stat_text()]).to_lower().contains("nrg"):
			ap_ok = false
	_check(ap_ok, "search \"nrg\" finds items by stat name (%d)" % shown.size())
	shop._search.text = "zzzz no such item"
	shop.apply_filters()
	_check(_shown(shop).is_empty() and shop._no_match.visible, "no match says so")
	var any_section := false
	for sec in shop._sections:
		any_section = any_section or (sec["grid"] as Control).visible
	_check(not any_section, "empty tier sections hide")
	shop.clear_filters()
	_check(_shown(shop).size() == all and shop._rec_box.visible, "Clear filters shows all %d items again" % all)

	# 3. Chips.
	var ad := _chip(shop, "KIN")
	var crit := _chip(shop, "Crit")
	_check(ad != null, "Kinetic chip exists")
	if ad != null:
		ad.button_pressed = true
		shown = _shown(shop)
		var ok := not shown.is_empty()
		for it in shown:
			ok = ok and it.stat("attack_damage") != 0.0
		_check(ok, "Kinetic chip shows only items with Kinetic (%d)" % shown.size())
		if crit != null:
			crit.button_pressed = true
			var both := _shown(shop)
			ok = both.size() <= shown.size()
			for it in both:
				ok = ok and it.stat("attack_damage") != 0.0 and (it.stat("crit_chance") != 0.0 or it.stat("crit_damage") != 0.0)
			_check(ok, "Kinetic + Crit shows only items with both (%d)" % both.size())
			await _shot("shop_filter_ad_crit.png")
			crit.button_pressed = false
		ad.button_pressed = false

	# 4. Build tree on the deepest completed item.
	var deep: ItemData = null
	for it in Shop.items_by_tier("completed"):
		if it.purchasable and (deep == null or _depth(it) > _depth(deep) \
				or (_depth(it) == _depth(deep) and _parts(it, []).size() > _parts(deep, []).size())):
			deep = it
	shop._select(deep, -1)
	await _frames(2)
	var tree: BuildTree = shop._d_tree
	_check(tree.visible and tree.item == deep, "clicking %s shows its build path" % deep.display_name)
	var want := _parts(deep, [])
	var got := 0
	for id in want:
		got += 1 if tree.nodes.has(id) else 0
	_check(got == want.size() and (tree.nodes[deep.id] as Array).size() >= 1,
			"tree has %s and all %d parts over %d levels" % [deep.display_name, want.size(), _depth(deep)])
	var comp: ItemData = Shop.get_item(str(deep.recipe[0]))
	var into := Shop.builds_into(comp.id)
	shop._select(comp, -1)
	await _frames(2)
	var into_ok := true
	for it in into:
		into_ok = into_ok and tree.nodes.has(it.id)
	_check(into_ok and not into.is_empty(), "%s shows the %d items it builds into" % [comp.display_name, into.size()])
	shop._select(deep, -1)

	# Owning a part marks it.
	var p = Game.player
	p.gold = maxi(p.gold, comp.cost)
	_check(Shop.buy(p, comp), "bought %s" % comp.display_name)
	await _frames(3)
	var owned_label := false
	for c in tree.get_children():
		if c is Label and (c as Label).text == "owned":
			owned_label = true
	_check(owned_label, "owning %s marks it owned in the tree" % comp.display_name)
	_check(shop._d_price.text.contains(str(Shop.buy_price(p, deep))), "price shows the cost after owned parts: %s" % shop._d_price.text)
	await _shot("shop_build_tree_owned.png")

	# 5. Clicking a node selects it.
	var leaf_id: String = want[-1]
	(tree.nodes[leaf_id][0] as Button).pressed.emit()
	await _frames(2)
	_check(shop.selected != null and shop.selected.id == leaf_id, "clicking a tree node selects %s" % leaf_id)
	_check(tree.item == deep and shop.build_target == deep,
			"the build path stays on %s while a part is open" % deep.display_name)
	_check(shop._d_back.visible, "a Back button leads to the item being built")
	shop._d_back.pressed.emit()
	await _frames(2)
	_check(shop.selected == deep and not shop._d_back.visible, "Back shows %s again" % deep.display_name)

	# 5b. Right-click buying a part (tree or catalog) keeps the view on the
	# item being built; right-clicking an unrelated item opens it.
	var parts_left: Array = []
	for id in want:
		if id != deep.id and not p.inventory.has_item(id) and not parts_left.has(id):
			parts_left.append(id)
	if parts_left.size() >= 2:
		var part1: ItemData = Shop.get_item(parts_left[0])
		p.gold = maxi(p.gold, 5000)
		tree.item_right_clicked.emit(part1)
		await _frames(3)
		_check(p.inventory.has_item(part1.id), "right-clicking %s in the tree buys it" % part1.display_name)
		_check(shop.selected == deep and tree.item == deep,
				"buying a part from the tree stays on %s" % deep.display_name)
		var part2: ItemData = Shop.get_item(parts_left[1])
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT
		e.pressed = true
		shop._on_tile_input(e, part2)
		await _frames(3)
		_check(p.inventory.has_item(part2.id) and shop.selected == deep and tree.item == deep,
				"right-clicking %s in the catalog buys it and stays on %s" % [part2.display_name, deep.display_name])
	else:
		_check(false, "%s has two parts left to buy" % deep.display_name)
	var other: ItemData = null
	for it in Shop.items_by_tier("starter"):
		if it.purchasable and not ShopPanel._in_recipe(deep, it.id):
			other = it
			break
	shop._buy_item(other)
	await _frames(2)
	_check(shop.selected == other, "right-clicking an unrelated item opens it")

	# 5c. An owned item picked from the catalog can be sold there.
	shop._select(comp, -1)
	await _frames(2)
	_check(shop.selected_slot >= 0 and shop._sell.visible,
			"an owned item opened from the catalog shows Sell (slot %d)" % shop.selected_slot)
	shop._select(Shop.get_item("scout_ward"), -1)
	_check(shop.selected_slot == Inventory.WARD_SLOT and shop._sell.visible,
			"the equipped Sensor Buoy can be sold from its catalog entry")
	shop._select(deep, -1)

	# 6. Typing.
	shop._search.grab_focus()
	var cam = get_tree().current_scene.find_children("*", "CameraRig", true, false)
	var key := InputEventKey.new()
	key.keycode = KEY_V
	key.physical_keycode = KEY_V
	key.unicode = "v".unicode_at(0)
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(2)
	var pc = get_tree().current_scene.find_children("*", "PlayerController", true, false)
	_check(pc.is_empty() or pc[0]._ping_hold == "", "typing V in search does not start a ping")
	_check(shop._search.text.contains("v"), "the letter goes into the search box")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(20, 400)
	Input.parse_input_event(click)
	await _frames(2)
	_check(not shop._search.has_focus(), "clicking elsewhere hands keys back to the game")
	shop.clear_filters()
	shop._select(deep, -1)
	await _shot("shop_build_tree.png")
	_finish()
