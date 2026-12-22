extends Node
## Headless test for the main menu's Champions screen (ui/champion_browser.gd):
##   godot --headless --path . res://tests/champion_browser_smoke.tscn
## Opens menu.tscn, checks the Champions button sits after Single player and
## Multiplayer, opens the browser and checks it lists every champion, shows
## each one's name, class, lore, backstory, story role, stats, model and talents, steps through the passive
## and Q / W / E / R with the keys and Shift + wheel, filters by class, fits
## inside 1280x720 and 1920x1080, and closes with Esc back to the menu.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const SIZES := [Vector2i(1280, 720), Vector2i(1920, 1080)]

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
	tree.change_scene_to_file("res://menu.tscn")
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _finish() -> void:
	var net := get_tree().root.get_node_or_null("DedicatedServer")
	if net != null:
		net.stop_local_server()
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _key(k: Key, shift := false) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame
	await get_tree().process_frame


func _wheel(down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
	ev.shift_pressed = true
	ev.pressed = true
	ev.position = Vector2(900, 400)
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame
	await get_tree().process_frame


func _set_window(size: Vector2i) -> void:
	get_tree().root.size = size
	get_tree().root.content_scale_size = Vector2i.ZERO
	for i in 4:
		await get_tree().process_frame


func _inside(c: Control, win: Rect2) -> bool:
	var r := c.get_global_rect()
	return c.is_visible_in_tree() and win.grow(0.5).encloses(r) and r.size.x > 0.0 and r.size.y > 0.0


func _run() -> void:
	await _wait(0.5)
	var menu = get_tree().current_scene
	_check(menu is MainMenu, "the game opens on the main menu")
	if not menu is MainMenu:
		_finish()
		return
	menu._collection_button.pressed.emit()
	var buttons: Array = menu._collection_box.get_children()
	_check(menu._collection_box.visible and buttons.map(func(b): return b.text) == ["Voyagers", "Items And Builds", "Draft Tool", "Profile", "Back"],
		"Collection opens the Voyager and item browsers, the Draft Tool and the Profile")
	buttons[0].pressed.emit()
	await _wait(0.2)
	var br: ChampionBrowser = menu.get_node_or_null("ChampionBrowser")
	_check(br != null and br.is_visible_in_tree(), "Voyagers opens the Voyager browser")
	if br == null:
		_finish()
		return
	_check(not menu._menu_center.visible, "the menu buttons are hidden behind it")

	var all: Array = ChampionSelect.find_champions()
	_check(all.size() > 0 and br.champions().size() == all.size(), "it lists every Voyager (%d of %d)" % [br.champions().size(), all.size()])
	var visible_rows := 0
	for r in br._rows:
		if r.visible:
			visible_rows += 1
	_check(visible_rows == all.size(), "every Voyager has a row in the list")

	# Every champion: name, class, stats, model, passive and Q/W/E/R.
	var bad := []
	for i in all.size():
		br.select(i)
		await get_tree().process_frame
		var d: ChampionData = all[i]
		var problems := []
		var ident := br.identity_text()
		if d.attack_style() not in ["Melee", "Ranged"] or not ident.contains(d.attack_style()):
			problems.append("attack style")
		if d.display_name in ["Shear", "Rivet", "Summit"] and d.attack_style() != "Melee":
			problems.append("expected Melee")
		if d.resource_path == "res://data/drone_druid.tres":
			for id in ["hidden_swarm", "one_garden"]:
				var bond: SynergyData = load("res://data/synergies/%s.tres" % id)
				_check(br.bonds_text().contains(bond.display_name) and bond.description.contains(d.display_name)
						and not bond.description.contains("Druid"), "%s uses Thrum's current name" % bond.display_name)
		if d.resource_path == "res://data/strafe.tres":
			_check(br.bonds_text().contains("Her Ride (with Parsec)") and br.bonds_text().contains("Never Stop (with Redshift)"), "Strafe's card lists both bonds and their partners")
		if br._name.text != d.display_name.to_upper():
			problems.append("name")
		if not ident.contains(d.champion_class) or not ident.contains(d.faction) or not ident.contains(ChampionBrowser.damage_profile(d) + " Damage"):
			problems.append("class")
		if d.story_role != "" and not ident.to_lower().contains(d.story_role.to_lower()):
			problems.append("story role")
		if br._stats.get_child_count() != 8:
			problems.append("stats")
		if br._preview.voyager() != d:
			problems.append("model")
		if br._splash.texture == null or br._splash.texture != AbilityIcons.splash(d):
			problems.append("splash art")
		if not br._rows[i].visible or br._rows[i].get_node("Stack/Art").get_child(0).texture != AbilityIcons.portrait(d):
			problems.append("model")
		var n := br._entries().size()
		var want := (1 if d.passive != null else 0) + d.abilities.size()
		for a in d.abilities:
			if a.form_variant != null:
				want += 1
		for variant in d.brood_variants:
			if variant != null:
				want += 1
		if d.resource_kind == "shark_bar":
			for a in d.abilities:
				for entry in [a, a.form_variant]:
					var slot := br._entries().find(entry)
					br._show_slot(slot)
					var label: String = "Jarvis " + a.key if entry == a.form_variant else a.key
					_check(br._keys.get_child(slot).text == label and br._ability_title.text.begins_with(label + "  "), entry.display_name + " shows the form hotkey")
					_check(br._ability_cost.text.begins_with("Cooldown") and "Mana" not in br._ability_cost.text, entry.display_name + " omits mana")
					if entry.kind == "thrash":
						_check("Thrash Harder" in br.shown_talent_names(), "Jarvis W still lists its CW talent")
		if d.resource_path == "res://data/drone_druid.tres":
			var hover := ChampionHoverCard.new()
			add_child(hover)
			hover.show_for(d, Rect2())
			for variant in d.brood_variants:
				var slot := br._entries().find(variant)
				_check(slot >= 0, "browser includes " + variant.display_name)
				if slot >= 0:
					br._keys.get_child(slot).pressed.emit()
					_check(br.shown_entry() == variant, "browser selects " + variant.display_name)
			for step in hover._entries().size():
				hover.cycle(1)
				var entry = hover._entries()[hover._slot]
				if entry is PassiveData:
					_check(hover._ability_title.text == "Passive  " + entry.display_name, "hover shows the Drone Druid passive")
				elif entry is AbilityData and entry in d.brood_variants:
					_check(hover._ability_title.text.contains(entry.display_name), "hover shows " + entry.display_name)
			_check(hover._entries() == br._entries(), "hover cycles through the full browser list")
			hover.queue_free()
		if n != want or br._keys.get_child_count() != n:
			problems.append("ability keys %d/%d" % [br._keys.get_child_count(), want])
		if br._ability_title.text == "" or br._ability_body.text == "":
			problems.append("ability text")
		var want_talents := 0
		for t in d.talents:
			want_talents += 1 + t.options.size()
		if d.talents.size() != 4 or br._talents.get_child_count() != want_talents:
			problems.append("talents %d/%d" % [br._talents.get_child_count(), want_talents])
		if not problems.is_empty():
			bad.append("%s (%s)" % [d.display_name, ", ".join(problems)])
	_check(bad.is_empty(), "each Voyager shows name, class, stats, model, abilities and talents%s" % ("" if bad.is_empty() else ": " + "; ".join(bad)))
	var with_lore := all.filter(func(d) -> bool: return d.lore != "").size()
	_check(with_lore == all.size(), "every Voyager has lore on file (%d of %d)" % [with_lore, all.size()])
	var with_story := all.filter(func(d) -> bool: return d.backstory.length() > 200).size()
	_check(with_story == all.size(), "every Voyager has a backstory on file (%d of %d)" % [with_story, all.size()])
	var narrators := all.filter(func(d) -> bool: return d.story_role == "Narrator").map(func(d): return d.display_name)
	var mains := all.filter(func(d) -> bool: return d.story_role == "Main character").map(func(d): return d.display_name)
	_check(narrators == ["Astronaut"], "Astronaut is the one narrator (%s)" % [narrators])
	_check(mains.size() == 5, "five main characters (%s)" % [mains])

	# Stepping through abilities: Right, Left, Shift + wheel; it wraps.
	br.select(0)
	var d0: ChampionData = all[0]
	var n0 := br._entries().size()
	br._show_slot(0)
	_check(d0.passive == null or br.shown_entry() == d0.passive, "the first ability shown is the passive")
	await _key(KEY_RIGHT)
	_check(br.shown_entry() == br._entries()[1 % n0], "Right steps to the next ability (%s)" % br._ability_title.text)
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	_check(br.shown_entry() == br._entries()[n0 - 1], "Left wraps around to the ultimate (%s)" % br._ability_title.text)
	_check(br._ability_title.text.contains("(Ultimate)"), "the R ability is marked as the ultimate")
	await _wheel(true)
	_check(br.shown_entry() == br._entries()[0], "Shift + wheel down steps forward and wraps")
	await _wheel(false)
	_check(br.shown_entry() == br._entries()[n0 - 1], "Shift + wheel up steps back")
	br._keys.get_child(2).pressed.emit()
	await get_tree().process_frame
	_check(br.shown_entry() == br._entries()[2], "clicking an ability key shows it")
	var shown_before = br.shown_entry()
	await _key(KEY_DOWN)
	_check(br.champion() == all[1], "Down steps to the next Voyager (%s)" % br.champion().display_name)
	_check(br.shown_entry() == br._entries()[2] and br.shown_entry() != shown_before, "the same ability slot stays on show for the next Voyager")
	await _key(KEY_UP)
	await _key(KEY_UP)
	_check(br.champion() == all[all.size() - 1], "Up wraps to the last Voyager")

	# Filters: chips in a row are "any of", rows combine, search matches
	# names, titles, factions and ability names.
	var cls: String = all[0].champion_class
	br.set_chip("class", cls, true)
	await get_tree().process_frame
	var expect := all.filter(func(d) -> bool: return d.champion_class == cls or d.secondary_class == cls).size()
	var shown_rows := br._rows.filter(func(r) -> bool: return r.visible).size()
	_check(shown_rows == expect and br.champion().champion_class == cls, "the class chip shows only %s Voyagers (%d)" % [cls, shown_rows])
	_check(br._count.text.begins_with(str(expect)), "the count follows the filter (%s)" % br._count.text)
	_check(not br._clear.disabled, "Clear Filters turns on with a filter on")
	br.set_chip("class", "Mage", true)
	await get_tree().process_frame
	expect = all.filter(func(d) -> bool: return d.champion_class in [cls, "Mage"] or d.secondary_class in [cls, "Mage"]).size()
	_check(br._shown.size() == expect, "two class chips show either class (%d)" % br._shown.size())
	br.set_chip("range", "Melee", true)
	await get_tree().process_frame
	expect = all.filter(func(d) -> bool: return (d.champion_class in [cls, "Mage"] or d.secondary_class in [cls, "Mage"]) and d.attack_style() == "Melee").size()
	_check(br._shown.size() == expect, "range combines with class (%d)" % br._shown.size())
	br.clear_filters()
	await get_tree().process_frame
	_check(br._rows.filter(func(r) -> bool: return r.visible).size() == all.size() and br._clear.disabled, "Clear Filters lists everyone again")
	br.set_chip("damage", "Energy", true)
	await get_tree().process_frame
	expect = all.filter(func(d) -> bool: return ChampionBrowser.damage_profile(d) == "Energy").size()
	_check(br._shown.size() == expect and expect > 0, "the Energy chip shows energy Voyagers (%d)" % expect)
	br.clear_filters()
	br.set_chip("faction", "Kestrel", true)
	await get_tree().process_frame
	expect = all.filter(func(d) -> bool: return d.faction == "Kestrel").size()
	_check(br._shown.size() == expect and expect > 0, "the Kestrel chip shows Kestrel Voyagers (%d)" % expect)
	br.clear_filters()
	br.set_chip("new", "", true)
	await get_tree().process_frame
	expect = all.filter(func(d) -> bool: return NewContent.is_new_voyager(d)).size()
	_check(br._shown.size() == expect, "the New chip shows new Voyagers only (%d)" % expect)
	br.clear_filters()
	br._search.text = "corona"
	br._search.text_changed.emit("corona")
	await get_tree().process_frame
	_check(br._shown.size() == 1 and br.champion().display_name == "Corona", "searching a name finds that Voyager")
	var ability_name: String = all[3].abilities[0].display_name
	br._search.text = ability_name.to_lower()
	br._search.text_changed.emit(br._search.text)
	await get_tree().process_frame
	_check(br._shown.has(3), "searching an ability name finds its Voyager (%s)" % ability_name)
	br._search.text = "zzzz no such voyager"
	br._search.text_changed.emit(br._search.text)
	await get_tree().process_frame
	_check(br._shown.is_empty() and br._empty.visible, "a search with no match says so")
	br._search.grab_focus()
	await _key(KEY_ESCAPE)
	_check(br.visible and br._search.text == "" and not br._search.has_focus(), "Esc in the search box clears it, not the screen")
	_check(br._shown.size() == all.size(), "everyone is listed again")
	await _key(KEY_SLASH)
	_check(br._search.has_focus(), "/ jumps to the search box")
	br._search.release_focus()

	# Splash art toggle.
	br.show_splash(true)
	_check(not br._preview.visible and br._art_toggle.text == "3D Model", "Splash Art hides the model")
	br._art_toggle.toggled.emit(false)
	_check(br._preview.visible and br._art_toggle.text == "Splash Art", "3D Model brings it back")

	# Kit tabs and the rank table.
	for i in all.size():
		if all[i].display_name == "Null":
			br.select(i)
	br._show_slot(br._entries().find(br.champion().abilities[1]))
	await get_tree().process_frame
	var rows := ChampionBrowser.rank_rows(AbilityText.effect(br.shown_entry()), AbilityText.cost_text(br.shown_entry()))
	_check(br._ranks.visible and br._ranks.columns == 5 and rows.size() >= 3, "Void Edge shows a 4-rank table (%d rows)" % rows.size())
	_check(rows[0][1] == ["80", "100", "120", "140"], "the table reads Void Edge's damage by rank (%s)" % [rows[0]])
	_check(rows.any(func(r) -> bool: return r[0] == "Cooldown" and r[1] == ["8 s", "7.5 s", "7 s", "6.5 s"]), "the table has Void Edge's cooldowns")
	_check("Silencing Edge" in br.shown_talent_names() and "Hungering Edge" in br.shown_talent_names(), "the talents that change Void Edge are listed under it")
	_check("[color=" in br._ability_body.text and "80 / 100 / 120 / 140 (+40% KIN +20% NRG)" in br._ability_body.get_parsed_text(), "rank numbers are colored")
	_check(ChampionBrowser.rank_rows("Slows by 20 / 25 / 30 / 35% for 2 s.", "")[0][1] == ["20%", "25%", "30%", "35%"], "a % written once applies to every rank")
	var tight := ChampionBrowser.rank_rows("Deals 80/120/160/200 (+40% NRG) energy damage.", "")
	_check(tight.size() == 1 and tight[0][1] == ["80", "120", "160", "200"], "unspaced rank lists still make a table (%s)" % [tight])
	_check("[color=#%s]8/12/16/20 (+10%% NRG)" % DarkRelay.ENERGY_TEXT.to_html(false) in ChampionBrowser.colored_numbers("Gains 8/12/16/20 (+10% NRG) KIN."), "unspaced rank lists are colored whole")
	var druid := all.filter(func(d) -> bool: return d.resource_path == "res://data/drone_druid.tres")
	if not druid.is_empty():
		var brood_shift = druid[0].abilities[0]
		_check(ChampionBrowser.rank_rows(AbilityText.effect(brood_shift), AbilityText.cost_text(brood_shift)).size() > 0, "%s gets a rank table" % brood_shift.display_name)
	_check(not br._tab_buttons.has("Lore") and br._tab_buttons.size() == 3, "no Lore tab until the lore is fleshed out")
	for t in ChampionBrowser.TABS:
		br._tab_buttons[t].pressed.emit()
		await get_tree().process_frame
		_check(br.current_tab() == t and br._tab_buttons.keys().filter(func(k) -> bool: return br._tab_buttons[k].button_pressed) == [t] and br._tab_pages[t].visible and br._tab_pages.keys().filter(func(k) -> bool: return br._tab_pages[k].visible).size() == 1, "the %s tab shows only its page" % t)
	await _key(KEY_RIGHT)
	_check(br.current_tab() == "Abilities", "stepping abilities goes back to the Abilities tab")

	# Fits the window.
	for size in SIZES:
		await _set_window(size)
		var win := Rect2(Vector2.ZERO, Vector2(size))
		var tag := "%dx%d" % [size.x, size.y]
		_check(get_viewport().get_visible_rect().size == Vector2(size), "%s: the window is that size" % tag)
		_check(br.get_global_rect().is_equal_approx(win), "%s: the browser fills the window (%s)" % [tag, br.get_global_rect()])
		_check(br._detail_panel.get_global_rect().end.x > size.x - 30.0 and br._detail_panel.get_global_rect().end.y > size.y - 30.0, "%s: the detail panel reaches the bottom right corner" % tag)
		var parts := {"Back": br._back, "search": br._search, "grid": br._grid_scroll, "Clear Filters": br._clear, "detail panel": br._detail_panel,
			"model": br._preview, "name": br._name, "stats": br._stats, "ability text": br._text_scroll}
		var outside := []
		for k in parts:
			if not _inside(parts[k], win):
				outside.append("%s %s" % [k, parts[k].get_global_rect()])
		_check(outside.is_empty(), "%s: everything fits on screen%s" % [tag, "" if outside.is_empty() else ": " + ", ".join(outside)])
		_check(br._preview.size.y >= 200.0 and br._preview.size.x >= 280.0, "%s: the model has room (%s)" % [tag, br._preview.size])
		# The longest text: every champion's abilities stay reachable (scrolls, never clipped off the panel).
		_check(br._text_scroll.get_global_rect().end.y <= br._detail_panel.get_global_rect().end.y + 0.5, "%s: the text column stays inside the panel" % tag)
	var small_preview: float
	await _set_window(SIZES[0])
	small_preview = br._preview.size.y
	await _set_window(SIZES[1])
	_check(br._preview.size.y > small_preview, "the model grows with the window (%d to %d px tall)" % [int(small_preview), int(br._preview.size.y)])

	# Esc closes.
	await _key(KEY_ESCAPE)
	await get_tree().process_frame
	_check(not br.visible and menu._menu_center.visible, "Esc closes the browser and shows the menu again")
	menu.open_champions()
	_check(br.visible, "it opens again")
	br._back.pressed.emit()
	_check(not br.visible and menu._menu_center.visible, "Back closes it too")
	_finish()
