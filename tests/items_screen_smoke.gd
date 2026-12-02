extends Node
## Checks the item browser and build creator (ui/items_screen.gd) and that a
## saved build reaches the in-game shop. Headless:
##   godot --headless --path . res://tests/items_screen_smoke.tscn
## With a window, pass a folder to also check it fits 1280x720 and 1600x900
## and save screenshots there:
##   godot --path . res://tests/items_screen_smoke.tscn -- /tmp/shots
## 1. The main menu's "Items and builds" button opens the screen; Esc closes it.
## 2. Search, tier and stat filters narrow the item list.
## 3. The build creator loads a recommended path, refuses a second pair of
##    boots, adds and removes items, and saves; the saved build comes back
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
	SavedBuilds.reload()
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
	var all := Shop.all_items().size()
	_check(_visible_tiles(screen) == all, "browser lists all %d items" % all)
	screen._stat.select(ItemsScreen.STAT_FILTERS.find(["Boots", "boots"]))
	screen._apply_filters()
	var boots := 0
	for it in Shop.all_items():
		if it.unique_group == "boots":
			boots += 1
	_check(_visible_tiles(screen) == boots and boots > 0, "Boots filter shows the %d boots" % boots)
	screen._stat.select(0)
	screen._tier.select(1 + ItemData.TIERS.find("starter"))
	screen._apply_filters()
	_check(_visible_tiles(screen) == Shop.items_by_tier("starter").size(), "Starter tier filter")
	screen._tier.select(0)
	var sample: ItemData = Shop.items_by_tier("completed")[0]
	screen._search.text = sample.display_name.to_upper()
	screen._apply_filters()
	_check((screen._tiles[sample.id] as Button).visible and _visible_tiles(screen) < all, "search finds %s" % sample.display_name)
	# Stat text is searched too ("NRG" finds Energy items), and every stat
	# the in-match shop can filter on has a filter here.
	screen._search.text = "nrg"
	screen._apply_filters()
	var nrg_items := Shop.all_items().filter(func(it): return it.stat("ability_power") != 0.0)
	var nrg_shown := nrg_items.filter(func(it): return (screen._tiles[it.id] as Button).visible)
	_check(not nrg_items.is_empty() and nrg_shown.size() == nrg_items.size(),
			"searching NRG finds all %d Energy items (%d shown)" % [nrg_items.size(), nrg_shown.size()])
	screen._search.text = ""
	for f in ["heal_shield_power", "spell_drain", "max_hp_pct"]:
		var idx := -1
		for i in ItemsScreen.STAT_FILTERS.size():
			if ItemsScreen.STAT_FILTERS[i][1] == f:
				idx = i
		var want := Shop.all_items().filter(func(it): return it.stat(f) != 0.0).size()
		if idx >= 0:
			screen._stat.select(idx)
			screen._apply_filters()
		_check(idx >= 0 and want > 0 and _visible_tiles(screen) == want,
				"the %s filter exists and shows its %d items" % [f, want])
	screen._stat.select(0)
	screen._apply_filters()
	screen.select_item(sample)
	_check(screen._d_name.text == sample.display_name and screen._d_recipe_title.visible == not sample.recipe.is_empty(), "details show %s and its recipe" % sample.display_name)

	# 3. Build creator.
	var data: ChampionData = screen._champions[0]
	screen._on_champion_picked(0)
	var rec: Array = Shop.recommended_paths(data)
	_check(screen.build_ids == SavedBuilds.normalize(ChampionBuilds.path_items(rec[0])), "%s starts from the first recommended path" % data.display_name)
	var other_boots: ItemData = null
	for it in Shop.all_items():
		if it.unique_group == "boots" and it.purchasable and not screen.build_ids.has(it.id):
			other_boots = it
	screen.build_ids = SavedBuilds.normalize(screen.build_ids + [other_boots.id])
	screen._refresh_build()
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
	screen._move(screen.build_ids.size() - 1, -1)
	_check(screen.build_ids[-2] == pick.id, "moving it up swaps it with the item before")
	var start_id: String = screen.build_ids[0]
	screen._move(1, -1)
	_check(screen.build_ids[0] == start_id, "the starter stays first")
	screen._name.text = "Test build"
	screen.save_build()
	var saved := SavedBuilds.paths_for(data)
	_check(saved.size() == 1 and saved[0].get("name") == "Test build" and saved[0].get("custom", false), "build saved for %s" % data.display_name)
	var want: Array = screen.build_ids.duplicate()
	_check(saved.size() == 1 and ChampionBuilds.path_items(saved[0]) == want, "saved items in buy order: %s" % ", ".join(want))
	SavedBuilds.reload()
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
	_check(shop._rec_paths.size() == rec.size() + 1, "shop lists the saved build plus %d recommended paths" % rec.size())
	var got := []
	for p in shop._rec_picks:
		got.append((p["item"] as ItemData).id)
	_check(got == want, "shop shows the saved build first: %s" % ", ".join(got))
	_check(shop._rec_path_buttons[0].has_theme_color_override("font_color"), "its path button is marked in gold")
	var next := shop._suggested_next()
	_check(next != null and next.id == want[0], "Suggested next follows it (%s)" % (next.id if next != null else "none"))

	SavedBuilds.delete_build(SavedBuilds.champion_id(data), 0)
	_check(SavedBuilds.paths_for(data).is_empty(), "Delete removes it")
	_finish()
