extends Node
## Reactor panel (ui/reactor_panel.gd): the page edits keep every page legal
## (points, row order, pick rows, Module gate, Strains, mana-only picks),
## editing Recommended makes a saved page and leaves Recommended as it is,
## pages cap at ReactorPageRules.page_slots, and Voyager select shows the
## Reactor tile and opens the panel. Saves nothing (save_enabled off).

var failures := 0


func _ready() -> void:
	await run()
	print("reactor_panel_smoke: %s" % ("OK" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(1 if failures else 0)


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _click(panel: ReactorPanel, id: String, right := false) -> void:
	var e := InputEventMouseButton.new()
	e.pressed = true
	e.button_index = MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
	panel._node_input(e, id)


func run() -> void:
	var r := ReactorPage.rules()
	# Pure edits.
	var p := ReactorPage.empty_page()
	check(ReactorPanel.add_point(p, "brawler") != "", "row 1 locked until row 0 is full")
	for i in 4:
		check(ReactorPanel.add_point(p, "power_coil") == "", "power coil point %d" % (i + 1))
	check(ReactorPanel.add_point(p, "fire_control") != "", "row 0 full at 4")
	check(ReactorPanel.add_point(p, "brawler") == "", "row 1 opens")
	check(ReactorPanel.add_point(p, "tracer") == "" and not p.nodes.has("brawler") and p.nodes.get("tracer", 0) == 1, "pick row swaps")
	for i in 4:
		ReactorPanel.add_point(p, "finisher")
	ReactorPanel.add_point(p, "hot_barrel")
	check(ReactorPage.tree_points(p, "weapons") == r.module_gate, "weapons at the gate")
	check(ReactorPanel.set_module(p, "sweet_spot") == "" and p.module == "sweet_spot", "Module opens at the gate")
	check(ReactorPage.problem(p) == "", "page legal after edits")
	ReactorPanel.remove_point(p, "power_coil")
	check(not p.nodes.has("tracer") and not p.nodes.has("finisher") and not p.nodes.has("hot_barrel"), "taking a row 0 point clears the rows under it")
	check(p.module == "", "Module drops below the gate")
	check(ReactorPage.problem(p) == "", "page legal after trim")
	# Budget and Strains.
	var full := ReactorPage.recommended("Marksman")
	check(ReactorPage.spent(full) == r.base_points, "Recommended spends every point")
	check(ReactorPanel.add_point(full, "plating") != "" or ReactorPage.spent(full) <= r.base_points, "no point past the budget")
	check(ReactorPanel.set_strain(full, "thin_hull") == "" and ReactorPage.budget(full) == r.base_points + r.strain_points, "Strain adds points")
	var spent_before := ReactorPage.spent(full)
	var added := 0
	for o in r.options:
		if o.is_node() and added < 2 and ReactorPanel.add_point(full, o.id) == "" and ReactorPage.spent(full) > spent_before + added:
			added += 1
			if added == 1:
				check(ReactorPanel.set_strain(full, "") == "Take 1 point off first.", "singular Strain warning")
	check(added == 2 and ReactorPage.spent(full) == spent_before + 2, "Strain points spend")
	if ReactorPage.spent(full) > r.base_points:
		check(ReactorPanel.set_strain(full, "") != "" and full.strain == "thin_hull", "can't drop the Strain while over budget")
	check(ReactorPage.problem(full) == "", "Strain page legal")
	var shark = load("res://data/sharkbite.tres") if ResourceLoader.exists("res://data/sharkbite.tres") else null
	if shark != null:
		var q := ReactorPage.recommended("Assassin")
		check(ReactorPanel.set_strain(q, "leaky_tank", shark) != "", "Leaky Tank refused without mana")
		for t in ReactorPageRules.TREES:
			if ReactorPage.tree_points(q, t) >= r.module_gate:
				check(ReactorPanel.set_module(q, "mana_furnace", shark) != "", "Mana Furnace refused without mana")
				break

	# The panel.
	var voyager: ChampionData = null
	for d in ChampionSelect.find_champions():
		if d.champion_class == "Mage":
			voyager = d
			break
	var panel := ReactorPanel.new()
	panel.save_enabled = false
	panel.voyager = voyager
	panel.size = Vector2(1600, 900)
	add_child(panel)
	await get_tree().process_frame
	check(panel.slot == -1 and panel.page == ReactorPage.recommended("Mage"), "opens on Recommended")
	var rec_before := ReactorPage.recommended("Mage")
	# Recommended is full, so a right-click is the first edit.
	var any_id := ""
	for id in panel.page.nodes:
		any_id = id
	_click(panel, any_id, true)
	check(panel.slot == 0 and panel.pages.size() == 1, "editing Recommended makes a saved page")
	check(ReactorPage.recommended("Mage") == rec_before, "Recommended unchanged")
	check(ReactorPage.problem(panel.page, voyager) == "", "edited page legal")
	check(panel.pages[0].page == panel.page, "saved page matches")
	panel._start_rename()
	panel._name_edit.text = "Poke"
	panel._new_page()
	panel._name_edit.text_submitted.emit("Poke")
	check(panel.pages[0].name == "Poke" and panel.pages[1].name != "Poke" and not panel._name_edit.visible, "New Page completes the previous rename")
	panel._start_rename()
	panel._name_edit.text = "Guard"
	panel._copy_page()
	check(panel.pages[1].name == "Guard" and panel.pages[2].name == "Guard Copy", "Copy uses the finished rename")
	for i in 12:
		panel._new_page()
	check(panel.pages.size() == r.page_slots, "pages cap at %d" % r.page_slots)
	panel.pages[3].page = {"nodes": {"plating": []}}
	panel._load_slot(3)
	check(panel.slot == -1 and not panel._delete.disabled and panel._page_pick.selected == 4, "invalid page remains selectable for deletion")
	panel._delete_page()
	check(panel.pages.size() == r.page_slots - 1 and panel.slot == -1, "Delete drops the page and goes to Recommended")
	check(ReactorPage.problem(panel.pages[3].page) == "", "deleted the malformed slot")
	panel._load_slot(3)
	panel._delete_page()
	check(panel.pages.size() == r.page_slots - 2 and panel.slot == -1, "delete valid page")
	var got := []
	panel.done.connect(func(pg: Dictionary, s: int) -> void: got.append_array([pg, s]))
	panel.close()
	check(got.size() == 2 and got[1] == -1, "Done reports the page and slot")
	await get_tree().process_frame

	# Voyager select: tile, panel, page reported.
	var setup = load("res://data/match_setup.tres")
	var select := ChampionSelect.new()
	select.setup = setup
	select.reactor_saves = false
	add_child(select)
	await get_tree().process_frame
	var tile: Button = select.find_child("ReactorTile", true, false)
	check(tile != null and tile.text.begins_with("Reactor") and tile.tooltip_text.contains("Recommended"), "Reactor tile shows Recommended")
	check(ReactorPage.problem(select.reactor_page) == "" and ReactorPage.spent(select.reactor_page) == r.base_points, "select has a legal page")
	select.open_reactor()
	await get_tree().process_frame
	check(select._reactor_panel != null, "tile opens the panel")
	select._reactor_panel.close()
	await get_tree().process_frame
	check(select._reactor_panel == null, "Done closes it")
	select.queue_free()
	await get_tree().process_frame

	# Items And Builds: the Reactor button opens the panel for its Voyager.
	var items := ItemsScreen.new()
	items.reactor_saves = false
	add_child(items)
	await get_tree().process_frame
	check(items.find_child("ReactorButton", true, false) != null, "Items And Builds has a Reactor button")
	items.open_reactor()
	await get_tree().process_frame
	check(items._reactor != null and items._reactor.voyager == items.current_champion(), "Reactor opens for the shown Voyager")
	items._reactor.close()
	await get_tree().process_frame
	check(items._reactor == null, "Items And Builds panel closes")
	items.queue_free()

	# Scoreboard hover text lists the page.
	var txt := Scoreboard.reactor_text(ReactorPage.recommended("Tank"), "Bot")
	check(txt.contains("Module: ") and txt.contains("Hull"), "scoreboard page text")
