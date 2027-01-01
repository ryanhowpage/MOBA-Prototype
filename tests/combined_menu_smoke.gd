extends Node
## Smoke test for the main menu's Play Vs Bots map buttons:
##   godot --headless --path . res://tests/combined_menu_smoke.tscn
## Checks the menu has one centered "Play Vs Bots" button whose map dropdown
## (Relay Prime 5v5, The Delta 3v3v3 and The Spire 1v1 to 5v5) opens only when
## you click it, no separate per-map buttons, and the version, commit and
## protocol in the bottom-left corner. Clicks Play Vs Bots, picks
## each map in the dropdown and checks champion select opens with three teams of three (The Delta), two
## teams of five (Relay Prime) or two teams of three (The Spire, first time).
## With a display and a folder after "--", also saves menu.png and
## select_3v3v3.png / select_5v5.png / select_spire.png there.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(60.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_run()


func _run() -> void:
	for map_id in [MatchSetup.MAP_DELTA, MatchSetup.MAP_PRIME, MatchSetup.MAP_SPIRE]:
		get_tree().change_scene_to_file("res://menu.tscn")
		var on_menu: bool = await _until(func() -> bool: return get_tree().current_scene is MainMenu, 5.0)
		_check(on_menu, "menu opens")
		if not on_menu:
			break
		var menu: MainMenu = get_tree().current_scene
		await _shot("menu.png")
		var ver := menu._version
		_check(ver != null and ver.text.begins_with("Patch %s" % BuildInfo.patch())
			and ver.text.ends_with("Protocol %d" % DedicatedServer.PROTOCOL_VERSION)
			and RegEx.create_from_string("^Patch \\d+\\.\\d{2}(\\.\\d+)? · Protocol \\d+$").search(ver.text) != null,
			"the patch number (numbers only) and protocol show on the menu")
		if ver != null:
			var r := ver.get_global_rect()
			var screen := menu.get_viewport_rect().size
			_check(r.position.x < 40.0 and r.end.y > screen.y - 40.0 and r.end.y <= screen.y + 0.5,
				"the version sits in the bottom-left corner")
		var label: String = {MatchSetup.MAP_DELTA: "The Delta (3v3v3)", MatchSetup.MAP_PRIME: "Relay Prime (5v5)",
			MatchSetup.MAP_SPIRE: "The Spire (1v1 To 5v5)"}[map_id]
		menu._play_button.pressed.emit()
		var button := _find_button(menu, "Play Vs Bots")
		_check(button != null, "menu has a \"Play Vs Bots\" button")
		if button == null:
			continue
		var maps := menu._single_map as VBoxContainer
		_check(maps != null and maps.is_visible_in_tree() and button.button_pressed, "Play opens with the maps and Play Vs Bots lit")
		menu._show_join()
		_check(not maps.visible and not button.button_pressed and menu._online_button.button_pressed, "Online takes their place")
		_check(_find_button(menu, "Single player: The Delta (3v3v3)") == null and _find_button(menu, "Single player: Relay Prime (5v5)") == null,
			"the old per-map buttons are gone")
		if maps == null:
			continue
		button.pressed.emit()
		await get_tree().process_frame
		_check(maps.visible and menu._play_box.is_visible_in_tree() and button.button_pressed
			and maps.get_children().filter(func(c: Node) -> bool: return c.name.begins_with("Map_")).size() == 3, "clicking Play Vs Bots shows the three maps beside the list")
		_check(get_tree().current_scene is MainMenu, "clicking Play Vs Bots alone doesn't start yet")
		var map_button := maps.get_node_or_null("Map_" + map_id) as Button
		_check(map_button != null and map_button.tooltip_text.contains(label.get_slice(" (", 0)), "the map buttons offer %s" % label)
		if map_button == null:
			continue
		var glyph := map_button.find_child("MapGlyph", true, false) as MapGlyph
		_check(glyph != null and glyph.map_id == map_id and MapGlyph.SHAPES.has(map_id), "%s shows its map drawing" % label)
		map_button.pressed.emit()
		_check(map_button.button_pressed and get_tree().current_scene is MainMenu and not menu.has_meta("scene_loading"), "picking %s chooses it and doesn't start yet" % label)
		(maps.get_node("Continue") as Button).pressed.emit()
		var loading := menu.get_meta("scene_loading") as MatchLoading
		_check(is_instance_valid(loading) and loading.title.text == "Voyager Select", "%s loads with a Title Case caption" % label)
		var opened: bool = await _until(func() -> bool: return _find_select(get_tree().root) != null, 5.0)
		_check(opened, "%s opens Voyager select" % label)
		if not opened:
			continue
		var select := _find_select(get_tree().root)
		if map_id == MatchSetup.MAP_SPIRE:
			_check(select._spire != null and select._spire_panel._choices.get_child_count() == 3
					and not select._voyagers.visible and not select._filter.is_visible_in_tree() and select._start.text.begins_with("Lock In ")
					and select._mode_pick.is_visible_in_tree() and not select._mode_pick.disabled,
					"The Spire opens directly on three offers with an active mode picker")
		await get_tree().process_frame
		await _shot({MatchSetup.MAP_DELTA: "select_3v3v3.png", MatchSetup.MAP_PRIME: "select_5v5.png",
			MatchSetup.MAP_SPIRE: "select_spire.png"}[map_id])
		if map_id == MatchSetup.MAP_DELTA:
			_check(select._three() and select._teams().size() == 3 and select._team_size == 3,
				"3v3v3: select shows three teams of three")
			_check(int(select._mode_pick.get_item_metadata(select._mode_pick.selected)) == ChampionSelect.MODE_DELTA, "3v3v3: the Mode dropdown shows 3v3v3")
		elif map_id == MatchSetup.MAP_PRIME:
			_check(not select._three() and select._teams().size() == 2 and select._team_size == 5,
				"5v5: select shows two teams of five (size %d)" % select._team_size)
		else:
			_check(not select._three() and select._teams().size() == 2 and select._team_size == 3,
				"The Spire: select shows two teams of three (size %d)" % select._team_size)
			_check(MatchSetup.map_name(select._team_size) == MatchSetup.map_title(MatchSetup.MAP_SPIRE),
				"The Spire: that size plays on The Spire")
			var first_draft := select._spire
			if first_draft != null:
				first_draft.tick(5.0)
			# The Mode dropdown offers The Spire at 5v5 next to Relay Prime's 5v5.
			var spire_five := -1
			var prime_five := -1
			for i in select._mode_pick.item_count:
				var meta := int(select._mode_pick.get_item_metadata(i))
				if meta == ChampionSelect.MODE_SPIRE_FIVE:
					spire_five = i
				elif meta == MatchSetup.THREE_LANE_SIZE:
					prime_five = i
			_check(spire_five >= 0 and prime_five >= 0, "Mode lists 5v5 on The Spire and on Relay Prime")
			if spire_five >= 0 and prime_five >= 0:
				select._mode_pick.select(spire_five)
				select._on_mode_pick(spire_five)
				_check(select._spire != null and select._spire != first_draft and select._spire.seats[0].size() == 5
						and select._spire.time_left == select._spire.rules.spire_personal_time,
						"Changing size redeals five seats with a fresh clock")
				await get_tree().process_frame
				_check(select._team_size == 5 and select._map_id() == MatchSetup.MAP_SPIRE and select._is_spire_mode()
					and select._mode_pick.selected == spire_five and select.picked_map == MatchSetup.MAP_SPIRE,
					"5v5 · The Spire: two teams of five on The Spire, with the Spire draft")
				_check(not select._relic_row.visible and not select._jammer_applies(), "5v5 · The Spire: no relics or Jammer pick")
				select._mode_pick.select(prime_five)
				select._on_mode_pick(prime_five)
				await get_tree().process_frame
				_check(select._team_size == 5 and select._map_id() == MatchSetup.MAP_PRIME and not select._is_spire_mode()
					and select._mode_pick.selected == prime_five, "5v5 · Relay Prime switches back to Relay Prime")
				_check(select._spire == null and select._voyagers.visible and select._filter.visible
						and select._start.visible and select._random_box.visible, "Prime restores the normal select")
				select._mode_pick.item_selected.emit(spire_five)
				_check(select._spire != null and not select._voyagers.visible, "Returning to Spire opens the pool")
				select._back.pressed.emit()
				_check(not select._voyagers.visible, "Back never reveals the normal grid")
				var returned := await _until(func() -> bool: return get_tree().current_scene is MainMenu, 5.0)
				_check(returned, "Back from the pool returns to the main menu")
	_finish()


func _shot(file: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	for i in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(args[0].path_join(file))


func _find_button(n: Node, text: String) -> Button:
	if n is Button and n.text == text:
		return n
	for c in n.get_children():
		var b := _find_button(c, text)
		if b != null:
			return b
	return null


func _find_select(n: Node) -> ChampionSelect:
	if n is ChampionSelect:
		return n
	for c in n.get_children():
		var s := _find_select(c)
		if s != null:
			return s
	return null


func _until(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while t < timeout:
		if cond.call():
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return cond.call()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("RESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
