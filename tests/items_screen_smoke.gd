extends Node
## Checks the item browser and build creator (ui/items_screen.gd) and that a
## saved build reaches the in-game shop. Headless:
##   godot --headless --path . res://tests/items_screen_smoke.tscn
## With a window, pass a folder to also check it fits 1280x720 and 1600x900
## and save screenshots there:
##   godot --path . res://tests/items_screen_smoke.tscn -- /tmp/shots
## 1. The main menu's "Items and builds" button opens the screen; Esc closes it.
## 2. Search, class tabs and the stat rail narrow the item list; the screen
##    opens on the Voyager's class tab and the Voyager picker switches Voyager.
## 3. The build creator loads a recommended path, refuses a second pair of
##    boots, adds, replaces, drags and removes items, and saves; the saved
##    build comes back
##    from SavedBuilds in the shop's path shape.
## 4. In a match as that champion, the shop shows the saved build first (in
##    gold) and "Suggested next" follows it.
## Uses its own save file (user://test_item_builds.cfg) and deletes it after.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const TEST_FILE := "user://test_item_builds.cfg"
const SIZES := [Vector2i(1280, 720), Vector2i(1600, 900)]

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
	_remove_test_file()
	SavedBuilds.file_path = TEST_FILE
	SavedBuilds.reload_builds()
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _finish() -> void:
	_remove_test_file()
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _remove_test_file() -> void:
	if FileAccess.file_exists(TEST_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_FILE))


func _visible_tiles(screen: ItemsScreen) -> int:
	var n := 0
	for id in screen._tiles:
		if (screen._tiles[id] as Button).visible:
			n += 1
	return n


## True if `c` is visible and entirely inside the window.
func _on_screen(c: Control) -> bool:
	var view := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	return c.is_visible_in_tree() and view.encloses(c.get_global_rect())


## The group toggle (Start / Core / Flex / Consumable) on `id`'s build row.
func _role_toggle(screen: ItemsScreen, id: String) -> Control:
	var index := screen.build_ids.find(id)
	assert(index >= 0, "Missing item: %s" % id)
	var rows := screen._rows.get_children().filter(func(c): return c.find_child("Roles", true, false) != null)
	return rows[index].find_child("Roles", true, false)


## The pressed group on `id`'s row ("start", "core", "flex", "consumables").
func _pressed_role(screen: ItemsScreen, id: String) -> String:
	for b in _role_toggle(screen, id).get_children():
		if (b as Button).button_pressed:
			return b.name
	return ""


func _press_role(screen: ItemsScreen, id: String, role: String) -> void:
	var b := _role_toggle(screen, id).get_node(role) as Button
	b.pressed.emit()


func _run() -> void:
	# 1. Menu button.
	get_tree().change_scene_to_file("res://menu.tscn")
	await _frames(5)
	var menu := get_tree().current_scene
	var open_btn: Button = null
	for b in menu.find_children("*", "Button", true, false):
		if b.text == "Items And Builds":
			open_btn = b
	_check(open_btn != null, "main menu has an Items and builds button")
	if open_btn == null:
		_finish()
		return
	open_btn.pressed.emit()
	await _frames(3)
	var found := menu.find_children("*", "ItemsScreen", true, false)
	var screen: ItemsScreen = found[0] if not found.is_empty() else null
	_check(screen != null, "the button opens the items screen")
	if screen == null:
		_finish()
		return

	# 2. Browser filters.
	var first: ChampionData = screen._champions[0]
	_check(screen.class_tab == first.champion_class, "opens on %s's class tab (%s)" % [first.display_name, screen.class_tab])
	screen.set_class_tab("all")
	var all := Shop.all_items().size()
	_check(_visible_tiles(screen) == all, "browser lists all %d items" % all)
	screen.set_stat_tab("boots")
	var boots := 0
	for it in Shop.all_items():
		if it.unique_group == "boots":
			boots += 1
	_check(_visible_tiles(screen) == boots and boots > 0, "Boots rail tab shows the %d boots" % boots)
	screen.set_stat_tab("all")
	screen.set_class_tab("Mage")
	var mage := Shop.all_items().filter(func(it): return Shop.in_class(it, "Mage")).size()
	_check(_visible_tiles(screen) == mage and mage < all, "Mage tab shows its %d items" % mage)
	var mage_completed := Shop.all_items().filter(func(it): return Shop.in_class(it, "Mage") and it.tier == "completed").size()
	_check(screen._sections["completed"].box.visible == (mage_completed > 0), "the Completed group shows when it has items")
	screen.set_class_tab("all")
	var sample: ItemData = Shop.items_by_tier("completed")[0]
	screen._search.text = sample.display_name.to_upper()
	screen._apply_filters()
	_check((screen._tiles[sample.id] as Button).visible and _visible_tiles(screen) < all, "search finds %s" % sample.display_name)
	# Stat text is searched too ("NRG" finds Energy items).
	screen._search.text = "health nrg"
	screen._apply_filters()
	var multi := _visible_tiles(screen)
	var chips := ShopPanel.stat_chips()
	var expected := Shop.all_items().filter(func(it): return ShopPanel.matches_search(it, "health nrg", chips))
	_check(multi > 0 and multi == expected.size() and expected.all(func(it): return screen._tiles[it.id].visible),
			"health nrg shows the same items as the match shop")
	screen._search.text = "nrg health"
	screen._apply_filters()
	_check(_visible_tiles(screen) == multi and expected.all(func(it): return screen._tiles[it.id].visible),
			"search combines words in either order")
	screen._search.text = "nrg"
	screen._apply_filters()
	var nrg_items := Shop.all_items().filter(func(it): return it.stat("ability_power") != 0.0)
	var nrg_shown := nrg_items.filter(func(it): return (screen._tiles[it.id] as Button).visible)
	_check(not nrg_items.is_empty() and nrg_shown.size() == nrg_items.size(),
			"searching NRG finds all %d Energy items (%d shown)" % [nrg_items.size(), nrg_shown.size()])
	screen.clear_filters()
	_check(_visible_tiles(screen) == all and screen._search.text == "", "Clear Filters shows everything again")
	# The rail is the shop's: same tabs, same matching.
	for key in ["heal_shield", "sustain", "health"]:
		var want := Shop.all_items().filter(func(it): return ShopPanel.stat_tab_matches(key, it)).size()
		screen.set_stat_tab(key)
		_check(screen.stat_tab == key and want > 0 and _visible_tiles(screen) == want,
				"the %s rail tab shows its %d items" % [key, want])
	screen.set_stat_tab("all")
	screen._sort.select(1)
	screen._sort_tiles()
	var flow: HFlowContainer = screen._sections["completed"].flow
	var names := flow.get_children().map(func(t): return screen._tiles.find_key(t))
	var sorted_names := names.duplicate()
	sorted_names.sort_custom(func(a, b): return Shop.get_item(a).display_name < Shop.get_item(b).display_name)
	_check(names == sorted_names, "Sort: Name orders tiles by name")
	screen._sort.select(0)
	screen._sort_tiles()
	screen.select_item(sample)
	_check(screen._d_name.text == sample.display_name and screen._d_recipe_title.visible == not sample.recipe.is_empty(), "details show %s and its recipe" % sample.display_name)
	# Voyager picker.
	screen.open_picker()
	_check(screen._picker.visible and screen._picker_tiles.size() == screen._champions.size(), "Change Voyager opens a picker with every Voyager")
	screen._picker_search.text = screen._champions[1].display_name
	screen._filter_picker()
	_check((screen._picker_tiles[1] as Button).visible and screen._picker_tiles.filter(func(b): return b.visible).size() < screen._champions.size(), "picker search narrows the grid")
	(screen._picker_tiles[1] as Button).pressed.emit()
	_check(not screen._picker.visible and screen.current_champion() == screen._champions[1], "picking a portrait switches Voyager")

	# 3. Build creator.
	var data: ChampionData = screen._champions[0]
	screen._on_champion_picked(0)
	_check(screen._start_cards.size() == screen._start_sources.size() and screen._start_sources[1].kind == "recommended", "Start From lists Empty plus the recommended paths")
	var rec: Array = Shop.recommended_paths(data)
	_check(screen.build_ids == ChampionBuilds.path_items(rec[0]), "%s starts from the first recommended path" % data.display_name)
	var other_boots: ItemData = null
	for it in Shop.all_items():
		if it.unique_group == "boots" and it.purchasable and not screen.build_ids.has(it.id):
			other_boots = it
	screen.add_item(other_boots)
	_check(screen._save.disabled and screen._problems.visible, "a second pair of boots blocks saving: %s" % screen._problems.text.replace("\n", " / "))
	screen._remove(screen.build_ids.find(other_boots.id))
	_check(not screen._save.disabled, "removing it allows saving again")
	# Swap the last item for something else and move it up one.
	var last: String = screen.build_ids[-1]
	screen._remove(screen.build_ids.size() - 1)
	var pick: ItemData = null
	for it in Shop.items_by_tier("completed"):
		if it.purchasable and not screen.build_ids.has(it.id) and it.active == null:
			pick = it
	screen.select_item(pick)
	screen._d_add.pressed.emit()
	_check(screen.build_ids[-1] == pick.id, "Add to build appends %s (replacing %s)" % [pick.display_name, last])
	_check(screen._badges[pick.id].visible and screen._badges[pick.id].text == str(screen.build_ids.size()), "its tile shows its buy-order number")
	# Replace a slot, then put the original back.
	var swap: ItemData = null
	for it in Shop.items_by_tier("completed"):
		if it.purchasable and not screen.build_ids.has(it.id) and it.active == null and it != pick:
			swap = it
	var at := screen.build_ids.size() - 1
	screen._active_row = at
	screen.select_item(swap)
	_check(screen._d_replace.visible and screen._d_replace.text == "Replace Slot %d" % (at + 1), "Replace Slot button names the clicked row")
	screen._d_replace.pressed.emit()
	_check(screen.build_ids[at] == swap.id and not screen.build_ids.has(pick.id), "Replace Slot swaps the item in place")
	screen.replace_item(at, pick)
	_check(screen.build_ids[at] == pick.id, "replace_item puts it back")
	var core_index := screen.build_ids.find(rec[0]["core"][1][0])
	var moved_id: String = screen.build_ids[core_index]
	screen._move(core_index, -1)
	_check(screen.build_ids[core_index - 1] == moved_id, "moving a core item up swaps it with the previous core item")
	var start_id: String = screen.build_ids[0]
	screen._move(1, -1)
	_check(screen.build_ids[1] == start_id, "starting purchases can be reordered")
	screen._move(0, 1)
	# Dragging a Flex row onto a Core row moves it there and makes it Core.
	var flex_ids := screen.build_ids.filter(func(id): return screen._roles[id] == "flex")
	var core_ids := screen.build_ids.filter(func(id): return screen._roles[id] == "core")
	if not flex_ids.is_empty() and not core_ids.is_empty():
		var before := screen.build_ids.duplicate()
		var dragged: String = flex_ids[0]
		screen._drop_row(screen.build_ids.find(dragged), screen.build_ids.find(core_ids[0]))
		_check(screen._roles[dragged] == "core" and screen.build_ids.find(dragged) == before.find(core_ids[0]), "dropping a Flex row on a Core row makes it Core there")
		screen.set_role(dragged, "flex")
		_check(screen._roles[dragged] == "flex", "set_role puts it back in Flex")
	# Removing the clicked row clears the Replace Slot target.
	screen._active_row = 0
	screen._remove(screen.build_ids.size() - 1)
	_check(screen._active_row == -1, "removing a row clears the Replace Slot target")
	screen.add_item(pick)
	# The whole screen fits 1280x720, even with Replace Slot showing.
	screen._active_row = 0
	screen.select_item(swap)
	screen.size = Vector2(1280, 720)
	screen._apply_layout()
	await _frames(3)
	var min_w: float = (screen.get_node("Margin") as Control).get_combined_minimum_size().x
	_check(min_w <= 1280.0, "the layout needs at most 1280 px wide (%d)" % min_w)
	# Every item's details fit the details column at 1280x720 (long restore
	# and ward lines wrap instead of widening it).
	var wide := []
	for it in Shop.all_items():
		screen.select_item(it)
		if (screen.get_node("Margin") as Control).get_combined_minimum_size().x > 1280.0:
			wide.append(it.id)
	_check(wide.is_empty(), "no item's details widen the screen past 1280 px (%s)" % ", ".join(wide))
	screen.select_item(swap)
	screen._active_row = -1
	screen._refresh_build()
	screen._name.text = "Test build"
	screen.save_build()
	var lit := []
	for i in screen._start_cards.size():
		var sb := (screen._start_cards[i] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
		if sb.border_color == DarkRelay.UI_LINE:
			lit.append(i)
	_check(lit == [screen._start_index] and screen._start_sources[screen._start_index].kind == "saved", "after saving, only the saved build's card is highlighted (%s)" % str(lit))
	var saved := SavedBuilds.paths_for(data)
	_check(saved.size() == 1 and saved[0].get("name") == "Test build" and saved[0].get("custom", false), "build saved for %s" % data.display_name)
	var want: Array = screen.build_ids.duplicate()
	_check(saved.size() == 1 and ChampionBuilds.path_items(saved[0]) == want, "saved items in buy order: %s" % ", ".join(want))
	SavedBuilds.reload_builds()
	_check(SavedBuilds.paths_for(data).size() == 1, "the build is read back from the save file")
	_check(screen.edit_index == 0 and not screen._delete.disabled, "editing the saved build; Delete is available")

	# Fit at each window size (needs a window).
	if _shots != "":
		for size in SIZES:
			get_tree().root.size = size
			await _frames(10)
			var fits := _on_screen(screen._save) and _on_screen(screen._d_add) and _on_screen(screen._search)
			_check(fits, "Save, Add to build and search fit at %dx%d" % [size.x, size.y])
			get_viewport().get_texture().get_image().save_png(_shots.path_join("items_%dx%d.png" % [size.x, size.y]))

	# Dropping a tile on the empty build list adds it.
	var empty_at := screen._start_sources.find({"kind": "empty", "index": -1})
	screen._on_start_picked(empty_at)
	screen.add_item(Shop.get_item("ruby_shard"))
	screen.add_item(Shop.get_item("quarantine_field"))
	_check(screen._total.text == "1500 g" and screen._step_costs == [400, 1100], "the curve and total credit Vital Cell once")
	var first_row := screen._rows.get_child(1)
	var second_row := screen._rows.get_child(2)
	var upgrade_price := false
	for label in second_row.find_children("*", "Label", true, false):
		if label.text == "1100":
			upgrade_price = true
	_check(upgrade_price, "V59 upgrade row shows the remaining cost")
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	first_row.gui_input.emit(press)
	_check(first_row.is_inside_tree() and screen._active_row == 0, "V58 pressing a row keeps the drag source alive")
	# A loaded build can list an item twice (the editor says so until it is fixed).
	var health: float = Shop.get_item("quarantine_field").max_hp + Shop.get_item("ruby_shard").max_hp
	screen.build_ids.assign(["ruby_shard", "quarantine_field", "quarantine_field"])
	screen._refresh_build()
	_check(screen._total.text == "3000 g" and screen._step_costs == [400, 1100, 1500], "a repeated item is paid for at each step")
	screen.build_ids.assign(["ruby_shard", "quarantine_field", "ruby_shard"])
	screen._refresh_build()
	_check(screen._total.text == "1900 g" and _grid_has(screen, "%d" % health), "a used-up component gives no stats when it is listed again")
	screen._on_start_picked(empty_at)
	var drop_item: ItemData = Shop.items_by_tier("completed")[0]
	_check(screen._can_drop_new(Vector2.ZERO, {"item": drop_item.id}), "the empty build list accepts a dragged tile")
	screen._drop_new(Vector2.ZERO, {"item": drop_item.id})
	_check(screen.build_ids == [drop_item.id], "dropping it adds the item")
	_check(not screen._can_drop_new(Vector2.ZERO, {"item": drop_item.id}), "the same item can't be dropped twice")

	# A saved build that names a removed item still loads, without it.
	var stale := {"name": "Stale", "custom": true, "start": [["iron_buckler", ""]], "core": [["no_such_item", ""], ["iron_edge", ""]], "flex": []}
	var stale_cfg := ConfigFile.new()
	stale.core.append("broken")
	stale_cfg.set_value(SavedBuilds.SECTION, SavedBuilds.champion_id(data), ["broken", stale])
	stale_cfg.save(TEST_FILE)
	SavedBuilds.reload_builds()
	var clean_paths := SavedBuilds.paths_for(data)
	_check(clean_paths.size() == 1 and clean_paths[0].core.size() == 2, "malformed builds and picks are dropped individually")
	var bad_start := {"name": "Bad Start", "custom": true, "start": ["broken", ["iron_buckler", ""]], "core": [["iron_edge", ""]], "flex": []}
	var bad_cfg := ConfigFile.new()
	bad_cfg.set_value(SavedBuilds.SECTION, SavedBuilds.champion_id(data), [bad_start])
	bad_cfg.save(TEST_FILE)
	SavedBuilds.reload_builds()
	_check(SavedBuilds.paths_for(data)[0].start == [["iron_buckler", ""]], "a broken entry in Starting Buy leaves the valid pick")
	stale_cfg.save(TEST_FILE)
	SavedBuilds.reload_builds()
	screen._on_champion_picked(0)
	await _frames(2)
	_check(not screen.build_ids.has("no_such_item") and screen.build_ids.has("iron_edge"), "a removed item in a saved build is skipped")

	# Load the pre-dropdown file shape directly, then extend it through the editor.
	var legacy := {"name": "Legacy", "custom": true, "start": ["iron_buckler", ""], "core": [["iron_edge", ""]], "flex": [["ruby_shard", ""]]}
	var cfg := ConfigFile.new()
	cfg.set_value(SavedBuilds.SECTION, SavedBuilds.champion_id(data), [legacy])
	_check(cfg.save(TEST_FILE) == OK, "wrote a legacy save fixture")
	SavedBuilds.reload_builds()
	screen._on_champion_picked(0)
	await _frames(2)
	_check(screen.build_ids == ["iron_buckler", "iron_edge", "ruby_shard"] and
			_pressed_role(screen, "ruby_shard") == "flex", "legacy save restores its Flex item")

	screen.add_item(Shop.get_item("nanogel_injector"))
	screen.add_item(Shop.get_item("nanogel_injector"))
	screen.add_item(Shop.get_item("plasma_ampoule"))
	for it in Shop.all_items():
		if screen.build_ids.size() == 12:
			break
		if it.purchasable and it.active == null and it.tier != "starter" and it.unique_group == "" and not it.is_consumable():
			screen.add_item(it)
	var item_rows := screen._rows.get_children().filter(func(c): return c.find_child("Roles", true, false) != null)
	_check(item_rows.size() == screen.build_ids.size(), "build rows update in the same frame")
	var fallback := SavedBuilds.make_path("Fallback", ["iron_edge"], "", {"iron_edge": "name"})
	_check(fallback["core"] == [["iron_edge", ""]], "unknown role falls back to the item default")
	_check(screen.build_ids.size() == 12 and not screen._save.disabled, "can add and save twelve items")
	_check(screen._roles.values().count("core") == 3, "new items default to Core until three exist")
	_press_role(screen, "iron_edge", "flex")
	await _frames(2)
	_press_role(screen, "plasma_ampoule", "start")
	screen._move(screen.build_ids.find("plasma_ampoule"), -1)
	want = screen.build_ids.duplicate()
	screen.save_build()
	SavedBuilds.reload_builds()
	screen._on_champion_picked(0)
	await _frames(2)
	var loaded: Dictionary = SavedBuilds.paths_for(data)[0]
	_check(loaded["start"] == [["plasma_ampoule", ""], ["iron_buckler", ""]] and screen.build_ids.slice(0, 2) == ["plasma_ampoule", "iron_buckler"], "two Starting Buy items reload in chosen order")
	_check(loaded["consumables"] == [["nanogel_injector", ""]] and _pressed_role(screen, "nanogel_injector") == "consumables", "consumable is listed once and reloads in its group")
	_check(loaded["flex"].has(["iron_edge", ""]) and not loaded["core"].has(["iron_edge", ""]), "changed role saved in Flex")
	_check(screen.build_ids == want and _pressed_role(screen, "iron_edge") == "flex", "long build reloads in buy order with its selected role")

	var esc := InputEventAction.new()
	esc.action = "main_menu"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames(4)
	_check(not is_instance_valid(screen), "Esc closes the screen")

	# 4. The shop uses it.
	Game.picked_champion = data
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var huds := get_tree().current_scene.find_children("*", "Hud", true, false)
	var hud: Hud = huds[0] if not huds.is_empty() else null
	if hud == null:
		for c in get_tree().current_scene.get_children():
			if c is Hud:
				hud = c
	_check(hud != null, "HUD exists")
	if hud == null:
		_finish()
		return
	var shop: ShopPanel = hud._shop
	shop.visible = true
	shop._search.text = "no_matching_item"
	shop.apply_filters()
	await _frames(3)
	var catalog := shop._no_match.get_parent() as Control
	_check(shop._no_match.visible and catalog.size.x >= ShopPanel.TILE_SIZE.x * shop._columns, "catalog retains its width when search hides all tiles")
	shop.clear_filters()
	_check(shop._rec_paths.size() == rec.size() + 1, "shop lists the saved build plus %d recommended paths" % rec.size())
	var got := []
	for p in shop._rec_picks:
		var id: String = p["item"].id
		got.append(id)
		var caption: String = p["button"].get_parent().get_child(0).text
		var group := "Starting Buy"
		if loaded["core"].has([id, ""]):
			group = "Core"
		elif loaded["flex"].has([id, ""]):
			group = "Flex"
		elif loaded["consumables"].has([id, ""]):
			group = "Consumables"
		_check(caption.begins_with(group), "%s is shown under %s" % [id, group])
	_check(got == want, "shop shows the saved build first: %s" % ", ".join(got))
	_check(shop._rec_path_buttons[0].has_theme_color_override("font_color"), "its path button is marked in gold")
	var next := shop.suggested_next()
	_check(next != null and next.id == want[0], "Suggested next follows it (%s)" % (next.id if next != null else "none"))

	SavedBuilds.delete_build(SavedBuilds.champion_id(data), 0)
	_check(SavedBuilds.paths_for(data).is_empty(), "Delete removes it")
	_finish()


## True when a tile of the editor's stat grid shows `text`.
func _grid_has(screen, text: String) -> bool:
	for tile in screen._stat_grid.get_children():
		if not tile.is_queued_for_deletion() and tile.find_children("*", "Label", true, false).any(func(l): return l.text == text):
			return true
	return false
