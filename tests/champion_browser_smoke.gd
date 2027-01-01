extends Node
## Headless test for the Collection's Voyagers tab (ui/champion_browser.gd):
##   godot --headless --path . res://tests/champion_browser_smoke.tscn
## Opens the Collection from the menu and checks that the card wall lists every
## Voyager and moves with the arrow keys; that each one's page shows its name,
## class, stats, model, abilities, talents and bonds and steps through them with
## the keys and Shift + wheel; the filters; that both views fit 1280x720 and
## 1920x1080; and Esc and Back, from the page to the wall to the menu.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Held := preload("res://tests/held.gd")
const Account := preload("res://tests/voyager_unlock_screenshot.gd")
const SIZES := [Vector2i(1280, 720), Vector2i(1920, 1080)]

var _failures := 0


## The text of every label under `box`.
func _texts(box: Node) -> Array:
	return box.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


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


func _fits(tag: String, win: Rect2, parts: Dictionary) -> void:
	var outside := []
	for k in parts:
		if not _inside(parts[k], win):
			outside.append("%s %s" % [k, parts[k].get_global_rect()])
	_check(outside.is_empty(), "%s: everything fits on screen%s" % [tag, "" if outside.is_empty() else ": " + ", ".join(outside)])


## The card wall: art, the arrow keys, the drawer and the ways to a page.
func _wall(br: ChampionBrowser) -> void:
	_check(not br.on_page() and br._drawer.is_visible_in_tree() and br._preview.voyager() == null, "it opens on the cards, with no model loaded yet")
	for f in 300:
		if br._cards[0].art() != null:
			break
		await get_tree().process_frame
	_check(br._cards[0].art() != null and br._cards[-1].art() == null, "only the cards on screen have loaded their art")
	var cols: int = br._grids["Owned"].columns
	br.select(0)
	for step in [[KEY_DOWN, cols, "Down goes to the card below"], [KEY_RIGHT, cols + 1, "Right goes to the next card"], [KEY_UP, 1, "Up goes to the card above"], [KEY_LEFT, 0, "Left goes to the card before"]]:
		await _key(step[0])
		_check(br._selected == step[1] and br._cards[step[1]]._picked and br._drawer_name.text == br.champion().display_name.to_upper(), step[2])
	br.select(br.champions().size() - 1)
	for f in 6:
		await get_tree().process_frame
	_check(br._grid_scroll.get_global_rect().grow(0.5).encloses(br._cards[-1].get_global_rect()), "the wall scrolls to the card picked (%s in %s)" % [br._cards[-1].get_global_rect(), br._grid_scroll.get_global_rect()])
	br._cards[2].pressed.emit()
	_check(br.champion() == br.champions()[2] and not br.on_page(), "a click picks a card")
	_check(br._drawer_icons.get_child_count() == int(br.champion().passive != null) + br.champion().abilities.size(), "the drawer shows its abilities")
	br._cards[2].pressed.emit()
	_check(br.on_page() and br._preview.voyager() == br.champions()[2], "a second click opens its page")
	br.show_wall()
	await _key(KEY_ENTER)
	_check(br.on_page(), "so does Enter")
	br.show_wall()
	br._to_page.pressed.emit()
	_check(br.on_page() and not br._wall.visible and br._to_wall.is_visible_in_tree(), "and Open Full Page")


func _run() -> void:
	await _wait(0.5)
	var menu = get_tree().current_scene
	_check(menu is MainMenu, "the game opens on the main menu")
	if not menu is MainMenu:
		_finish()
		return
	menu._collection_button.pressed.emit()
	await _wait(0.2)
	var screen: CollectionScreen = menu._collection
	_check(screen != null and screen._tab_buttons.map(func(b): return b.text) == ["Voyagers", "Skins", "Styles", "Items And Builds", "Draft Tool"], "Collection opens one screen with a tab for each part")
	var br: ChampionBrowser = screen.page(CollectionScreen.VOYAGERS)
	_check(br != null and br.is_visible_in_tree(), "it opens on the Voyager browser")
	if br == null:
		_finish()
		return
	_check(not menu._menu_center.visible, "the menu buttons are hidden behind it")

	var all: Array = ChampionSelect.find_champions()
	_check(all.size() > 0 and br.champions().size() == all.size(), "it lists every Voyager (%d of %d)" % [br.champions().size(), all.size()])
	var visible_rows := 0
	for r in br._cards:
		if r.visible:
			visible_rows += 1
	_check(visible_rows == all.size(), "every Voyager has a card on the wall")
	await _wall(br)

	# Every champion: name, class, stats, model, passive and Q/W/E/R.
	var bad := []
	for i in all.size():
		br.select(i)
		await get_tree().process_frame
		var d: ChampionData = all[i]
		var problems := []
		for bond in Synergies.load_all():
			if bond.trigger == "squad" and Synergies.faction_of(d) == bond.faction:
				_check(_texts(br._bonds).any(func(t: String) -> bool: return t.begins_with(bond.display_name) and t.contains("Squad: " + bond.faction)), "squad listed for " + d.display_name)
			if bond.trigger == "rival" and d in [bond.champion_a, bond.champion_b]:
				_check(_texts(br._bonds).any(func(t: String) -> bool: return t.begins_with(bond.display_name) and t.contains("Against ")), "rival listed for " + d.display_name)
		var ident := "  ".join([br._title.text] + _texts(br._tags))
		if d.attack_style() not in ["Melee", "Ranged"] or not ident.contains(d.attack_style()):
			problems.append("attack style")
		if d.display_name in ["Shear", "Rivet", "Summit"] and d.attack_style() != "Melee":
			problems.append("expected Melee")
		if d.resource_path == "res://data/drone_druid.tres":
			for id in ["hidden_swarm", "one_garden"]:
				var bond: SynergyData = load("res://data/synergies/%s.tres" % id)
				_check(_texts(br._bonds).any(func(t: String) -> bool: return t.begins_with(bond.display_name + "  ·  With ")) and bond.description.contains(d.display_name)
						and not bond.description.contains("Druid"), "%s uses Thrum's current name" % bond.display_name)
		if d.resource_path == "res://data/strafe.tres":
			_check("Her Ride  ·  With Parsec" in _texts(br._bonds) and "Never Stop  ·  With Redshift" in _texts(br._bonds), "Strafe's card lists both bonds and their partners")
		if br._name.text != d.display_name:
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
		if not br._cards[i].visible:
			problems.append("card")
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
					_check(br._key_buttons[slot].text.begins_with(label + "  "), entry.display_name + " shows the form hotkey")
					_check(br._ability_cost.text.begins_with("Cooldown") and "Mana" not in br._ability_cost.text, entry.display_name + " omits mana")
					if entry.kind == "thrash":
						_check("Thrash Harder" in _texts(br._ability_talents), "Jarvis W still lists its CW talent")
		if d.resource_path == "res://data/drone_druid.tres":
			var info := VoyagerInfo.new()
			add_child(info)
			info.show_voyager(d)
			var tips := "\n".join(info._rows.map(func(row): return row.tooltip_text))
			for variant in d.brood_variants:
				var slot := br._entries().find(variant)
				_check(slot >= 0, "browser includes " + variant.display_name)
				if slot >= 0:
					br._key_buttons[slot].pressed.emit()
					_check(br.shown_entry() == variant, "browser selects " + variant.display_name)
				_check(variant.display_name in tips, "Voyager select tells about " + variant.display_name)
			info.queue_free()
		if n != want or br._key_buttons.size() != n:
			problems.append("ability keys %d/%d" % [br._key_buttons.size(), want])
		if br._key_buttons[br._slot].text == "" or br._ability_body.text == "":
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
	var mains := all.filter(func(d) -> bool: return d.story_role == "Main Character").map(func(d): return d.display_name)
	_check(narrators == ["Astronaut"], "Astronaut is the one narrator (%s)" % [narrators])
	_check(mains.size() == 5, "five main characters (%s)" % [mains])

	# Stepping through abilities: Right, Left, Shift + wheel; it wraps.
	br.select(0)
	var d0: ChampionData = all[0]
	var n0 := br._entries().size()
	br._show_slot(0)
	_check(d0.passive == null or br.shown_entry() == d0.passive, "the first ability shown is the passive")
	await _key(KEY_DOWN)
	_check(br.shown_entry() == br._entries()[1 % n0], "Down steps to the next ability (%s)" % br._key_buttons[br._slot].text)
	await _key(KEY_UP)
	await _key(KEY_UP)
	_check(br.shown_entry() == br._entries()[n0 - 1], "Up wraps around to the ultimate (%s)" % br._key_buttons[br._slot].text)
	_check(br._key_buttons[br._slot].text.contains("(Ultimate)"), "the R ability is marked as the ultimate")
	await _wheel(true)
	_check(br.shown_entry() == br._entries()[0], "Shift + wheel down steps forward and wraps")
	await _wheel(false)
	_check(br.shown_entry() == br._entries()[n0 - 1], "Shift + wheel up steps back")
	br._key_buttons[2].pressed.emit()
	await get_tree().process_frame
	_check(br.shown_entry() == br._entries()[2] and br._keys.get_child(2).is_ancestor_of(br._ability), "clicking an ability opens it in its place")
	var shown_before = br.shown_entry()
	await _key(KEY_RIGHT)
	_check(br.champion() == all[1], "Right steps to the next Voyager (%s)" % br.champion().display_name)
	_check(br.shown_entry() == br._entries()[2] and br.shown_entry() != shown_before, "the same ability slot stays on show for the next Voyager")
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	_check(br.champion() == all[all.size() - 1], "Left wraps to the last Voyager")

	# Filters: chips in a row are "any of", rows combine, search matches
	# names, titles, factions and ability names.
	var cls: String = all[0].champion_class
	br.set_chip("class", cls, true)
	await get_tree().process_frame
	var expect := all.filter(func(d) -> bool: return d.champion_class == cls or d.secondary_class == cls).size()
	var shown_rows := br._cards.filter(func(r) -> bool: return r.visible).size()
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
	_check(br._cards.filter(func(r) -> bool: return r.visible).size() == all.size() and br._clear.disabled, "Clear Filters lists everyone again")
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
	_check(br._shown.is_empty() and br._empty.visible and br._count.text == "No Voyager Matches", "a search with no match says so")
	br._search.grab_focus()
	await _key(KEY_ESCAPE)
	_check(br.visible and br._search.text == "" and not br._search.has_focus(), "Esc in the search box clears it, not the screen")
	_check(br._shown.size() == all.size(), "everyone is listed again")
	await _key(KEY_SLASH)
	_check(br._search.has_focus(), "/ jumps to the search box")
	br._search.release_focus()

	# Splash art toggle.
	br.show_splash(true)
	_check(not br._preview.visible and br._splash.is_visible_in_tree() and br._art_toggle.text == "3D Model", "Splash Art hides the model")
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
	_check("Silencing Edge" in _texts(br._ability_talents) and "Hungering Edge" in _texts(br._ability_talents), "the talents that change Void Edge are listed under it")
	_check("[color=" in br._ability_body.text and "80 / 100 / 120 / 140 (+40% KIN +20% NRG)" in br._ability_body.get_parsed_text(), "rank numbers are colored")
	_check(ChampionBrowser.rank_rows("Slows by 20 / 25 / 30 / 35% for 2 s.", "")[0][1] == ["20%", "25%", "30%", "35%"], "a % written once applies to every rank")
	var tight := ChampionBrowser.rank_rows("Deals 80/120/160/200 (+40% NRG) energy damage.", "")
	_check(tight.size() == 1 and tight[0][1] == ["80", "120", "160", "200"], "unspaced rank lists still make a table (%s)" % [tight])
	_check("[color=#%s]8/12/16/20 (+10%% NRG)" % DarkRelay.ENERGY_TEXT.to_html(false) in ChampionBrowser.colored_numbers("Gains 8/12/16/20 (+10% NRG) KIN."), "unspaced rank lists are colored whole")
	var druid := all.filter(func(d) -> bool: return d.resource_path == "res://data/drone_druid.tres")
	if not druid.is_empty():
		var brood_shift = druid[0].abilities[0]
		_check(ChampionBrowser.rank_rows(AbilityText.effect(brood_shift), AbilityText.cost_text(brood_shift)).size() > 0, "%s gets a rank table" % brood_shift.display_name)
	_check(not br._tab_buttons.has("Lore") and br._tab_buttons.size() == 4, "no Lore tab until the lore is fleshed out")
	for t in ChampionBrowser.TABS:
		br._tab_buttons[t].pressed.emit()
		await get_tree().process_frame
		_check(br.current_tab() == t and br._tab_buttons.keys().filter(func(k) -> bool: return br._tab_buttons[k].button_pressed) == [t] and br._tab_pages[t].visible and br._tab_pages.keys().filter(func(k) -> bool: return br._tab_pages[k].visible).size() == 1, "the %s tab shows only its page" % t)
	await _key(KEY_DOWN)
	_check(br.current_tab() == "Abilities", "stepping abilities goes back to the Abilities tab")

	# Fits the window.
	var back: Button = screen.find_child("BackButton", true, false)
	for size in SIZES:
		await _set_window(size)
		var win := Rect2(Vector2.ZERO, Vector2(size))
		var tag := "%dx%d" % [size.x, size.y]
		_check(get_viewport().get_visible_rect().size == Vector2(size), "%s: the window is that size" % tag)
		win = win.grow_side(SIDE_TOP, -menu.top_room())
		_check(screen.get_global_rect().is_equal_approx(win), "%s: the Collection fills the window under the bar (%s)" % [tag, screen.get_global_rect()])
		br.show_wall()
		await _wait(0.1)
		var top := {"Profile": screen.find_child("ProfileButton", true, false), "last tab": screen._tab_buttons[-1], "Filters": br._filters_button, "search": br._search, "Clear Filters": br._clear}
		if not screen.under_bar():
			top["Back"] = back
		_fits(tag + " wall", win, top.merged({"cards": br._grid_scroll, "drawer": br._drawer, "Open Full Page": br._to_page}))
		_check((screen._tab_buttons + [back, br._to_page, br._open]).all(func(b: Button) -> bool: return b.custom_minimum_size.y >= 52.0 and b.get_theme_font_size("font_size") >= 18), "%s: the tabs and the drawer's buttons are as big as the main menu's" % tag)
		var squeezed := []
		var picked := br._selected
		for i in all.size():
			br.select(i)
			br._open.show()
			br._open.text = "Spend 1 Key On %s?" % br.champion().display_name
			if br._wall.get_combined_minimum_size().x > br._wall.size.x or not br._drawer_icons.is_visible_in_tree():
				squeezed.append(br.champion().display_name)
		br.select(picked)
		_check(squeezed.is_empty(), "%s: the drawer fits every Voyager's name, abilities and Key question (%s)" % [tag, squeezed])
		var first: Rect2 = br._cards[0].get_global_rect()
		var last: Rect2 = br._cards[br._grids["Owned"].columns - 1].get_global_rect()
		_check(first.size.x / screen._margin.scale.x >= ChampionBrowser.CARD_MIN - 0.1 and last.position.y == first.position.y and last.end.x > size.x - 60.0 and last.end.x < size.x, "%s: %d cards fill a row" % [tag, br._grids["Owned"].columns])
		br.show_page()
		await _wait(0.1)
		_fits(tag + " page", win, top.merged({"All Voyagers": br._to_wall, "model": br._preview, "name": br._name, "the look's words": br._skin_act, "ability text": br._text_scroll, "skins": br._skin_scroll}))
		_check(br._preview.size.y >= 400.0 and br._preview.size.x >= 330.0, "%s: the model has room (%s)" % [tag, br._preview.size])
		_check(br._text_scroll.size.y >= 200.0, "%s: the abilities have room (%s)" % [tag, br._text_scroll.size])
		_check(br.backdrop.get_global_rect().is_equal_approx(win) and br.backdrop.is_visible_in_tree(), "%s: the page's backdrop fills the window" % tag)
	# Under the main menu's bar there is less room, and it has the way back.
	await _set_window(SIZES[0])
	screen.offset_top = 72.0
	await _wait(0.1)
	_fits("under the top bar", Rect2(0, 72, SIZES[0].x, SIZES[0].y - 72), {"All Voyagers": br._to_wall, "name": br._name, "ability text": br._text_scroll, "skins": br._skin_scroll, "last tab": screen._tab_buttons[-1], "first tab": screen._tab_buttons[0]})
	_check(not back.visible and not screen._title.visible and br._ident.get_combined_minimum_size().y <= br._ident.get_parent().size.y, "under the top bar: no Back or title, and the left side fits (%s in %s)" % [br._ident.get_combined_minimum_size(), br._ident.get_parent().size])
	_check(screen._margin.scale.x == 1.0, "nothing shrinks under the top bar")
	screen.offset_top = 0.0
	var small_preview: float
	await _set_window(SIZES[0])
	small_preview = br._preview.size.y
	await _set_window(SIZES[1])
	_check(br._preview.size.y > small_preview, "the model grows with the window (%d to %d px tall)" % [int(small_preview), int(br._preview.size.y)])

	# One step back at a time: from the page to the cards, then to the menu.
	await _key(KEY_ESCAPE)
	_check(screen.visible and not br.on_page() and not br.backdrop.visible, "Esc on a Voyager's page goes back to the cards")
	for step_back: Button in [back, br._to_wall, screen._tab_buttons[0]]:
		br.show_page()
		step_back.pressed.emit()
		_check(screen.visible and br.is_visible_in_tree() and not br.on_page(), "so does %s" % step_back.text)
	# Esc closes.
	await _key(KEY_ESCAPE)
	await get_tree().process_frame
	_check(not screen.visible and menu._menu_center.visible, "Esc closes the Collection and shows the menu again")
	await _tabs(menu, screen, br)
	await _yours(menu, screen, br)
	menu.open_collection()
	_check(br.is_visible_in_tree(), "it opens again")
	back.pressed.emit()
	_check(not screen.visible and menu._menu_center.visible, "Back closes it too")
	_finish()


## Every tab opens its page, Esc closes the Collection from each one, and the
## Profile opened from here comes back to the same tab.
func _tabs(menu: MainMenu, screen: CollectionScreen, br: ChampionBrowser) -> void:
	for i in CollectionScreen.TABS.size():
		menu.open_collection()
		screen._tab_buttons[i].pressed.emit()
		await _wait(0.1)
		var shown := screen._pages.values().filter(func(p: Control) -> bool: return p.visible)
		_check(shown == [screen.page(i)] and screen._tab_buttons.filter(func(b: Button) -> bool: return b.button_pressed) == [screen._tab_buttons[i]], "the %s tab shows only its page" % CollectionScreen.TABS[i])
		screen.find_child("ProfileButton", true, false).pressed.emit()
		await get_tree().process_frame
		_check(not screen.visible, "%s: the Profile covers the Collection" % CollectionScreen.TABS[i])
		await _key(KEY_ESCAPE)
		_check(screen.visible and screen.tab == i and not menu._art.visible, "%s: Esc in the Profile comes back to this tab" % CollectionScreen.TABS[i])
		await _key(KEY_ESCAPE)
		_check(not screen.visible and menu._menu_center.visible and menu._art.visible, "%s: Esc closes the Collection" % CollectionScreen.TABS[i])
	_check(get_tree().get_node_count_in_group(SettingsSync.EDITORS) == 0, "a closed Collection leaves no page editing saved builds or plans")
	# The Skins tab lists every skin, and picking one opens its Voyager in it.
	menu.open_collection(CollectionScreen.SKINS)
	var skins: SkinsPage = screen.page(CollectionScreen.SKINS)
	_check(skins._cards.size() == VoyagerSkins.catalog().size(), "the Skins tab has every skin (%d)" % skins._cards.size())
	var card: SkinCard = skins._cards[-1]
	card.picked.emit()
	await get_tree().process_frame
	_check(br.is_visible_in_tree() and br.champion() == card.voyager and br.on_page() and br._preview._skin == card.skin, "picking a skin shows its Voyager wearing it")
	_check(not br._skin_action.visible and not br._own_tag.visible and not br._deed.visible and not br._own_row.visible, "signed out there is nothing to wear or open")
	_check(br._skin_act.visible and "Sign in" in br._skin_hint.text, "and it says how to")
	screen.close()
	_check(not br.on_page() and not br.backdrop.visible, "closing the Collection goes back to the cards")


## Signed in with some Voyagers locked: the grid's parts, the Key button and
## the skins, on a made-up account whose service never answers.
func _yours(menu: MainMenu, screen: CollectionScreen, br: ChampionBrowser) -> void:
	var url := OS.get_environment("RELAY_ACCOUNTS_URL")
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")
	Account.sign_in()
	menu.open_collection()
	await _wait(0.1)
	var at := func(id: String) -> int: return br.champions().find_custom(func(d) -> bool: return AccountProgress.voyager_id(d) == id)
	var access := br._shown.map(func(i: int) -> String: return ChampionBrowser.PART_OF[AccountProgress.access(AccountProgress.voyager_id(br.champions()[i]))])
	var sorted := access.duplicate()
	sorted.sort_custom(func(a: String, b: String) -> bool: return ChampionBrowser.PARTS.find(a) < ChampionBrowser.PARTS.find(b))
	# The made-up account has nine free Voyagers, some of them held off LIVE.
	var gone := Held.ids().filter(Held.out)
	var free: int = 9 - gone.filter(func(id: String) -> bool: return id in Account.FREE).size()
	_check(access == sorted and access.count("Owned") == 10 and access.count("Free") == free, "the grid lists yours, then free ones, then locked ones (%d, %d, %d)" % ChampionBrowser.PARTS.map(func(p: String) -> int: return access.count(p)))
	_check(br._shown.all(func(i: int) -> bool: return br._cards[i].get_parent() == br._grids[br._part[i]]), "each card sits under its heading")
	_check(br._count.text == "%d Of %d Open To You" % [10 + free, 78 - gone.size()], "the count says how many you can play (%s)" % br._count.text)
	br.select(br._shown[9])
	await _key(KEY_RIGHT)
	_check(br.champion() == br.champions()[br._shown[10]] and br._part[br._selected] == "Free", "Right goes from your last Voyager to the first free one")
	br.set_chip("own", "Unowned", true)
	await get_tree().process_frame
	_check(br._shown.size() == access.count("Unowned") and br._part[br._selected] == "Unowned" and br._cards[br._selected]._shut, "the Unowned chip shows only locked Voyagers")
	_check(not br._all_chip.button_pressed, "All goes out while a part is picked")
	br._all_chip.pressed.emit()
	_check(br._shown.size() == br.champions().size() and br._all_chip.button_pressed and br._clear.disabled, "All shows every part again")
	br.select(at.call("comet"))
	_check(br._open.is_visible_in_tree() and br._drawer.is_ancestor_of(br._open) and br._open.text == "Keep With 1 Key", "the drawer has the Key button")
	br.show_page()
	_check(br._open.is_visible_in_tree() and br._ident.is_ancestor_of(br._open), "so does the Voyager's own page")
	br.select(at.call("rivet"))
	_check(not br._open.visible and br._look == "rivet_first_light" and br._preview._skin == "rivet_first_light", "a Voyager of yours has no Key button and wears its skin")
	br.select(at.call("comet"))
	_check(br._open.text == "Keep With 1 Key", "a free one can be kept with a Key")
	br.select(at.call("epoch"))
	_check(br._open.visible and br._open.text == "Open With 1 Key" and br._mastery.text.begins_with("Mastery 1 Of 5"), "a locked one shows the Key button and your mastery")
	br._open.pressed.emit()
	_check(br._open.text == "Spend 1 Key On Epoch?", "the first press asks before it spends")
	br.select(at.call("rivet"))
	br.select(at.call("epoch"))
	_check(br._open.text == "Open With 1 Key", "changing Voyager forgets the question")
	# Room for every Voyager's name, tags and buttons in a small window.
	await _set_window(SIZES[0])
	var tight := []
	for i in br.champions().size():
		br.select(i)
		br._asked = true
		br._show_own()
		await get_tree().process_frame
		await get_tree().process_frame
		var side := br._ident.get_combined_minimum_size()
		if side.y > br._ident.get_parent().size.y or side.x > br._ident.custom_minimum_size.x + 0.5:
			tight.append("%s page %s" % [br.champion().display_name, side])
		# The skins under it stay in the window, whatever a look's text needs.
		for skin: String in [""] + AccountProgress.skins_of(AccountProgress.current(), AccountProgress.voyager_id(br.champion())):
			br.look_at_skin(skin)
			await get_tree().process_frame
			if br._page.get_combined_minimum_size().y > br.size.y + 0.5:
				tight.append("%s skins %s" % [SkinCard.look_name(skin), br._page.get_combined_minimum_size()])
		for slot in br._entries().size():
			br._show_slot(slot)
			if br._kit.get_combined_minimum_size().x > br._kit.custom_minimum_size.x + 0.5 or br._keys.get_combined_minimum_size().x > br._kit.custom_minimum_size.x - 20.0:
				tight.append("%s %s" % [br.champion().display_name, br.shown_entry().display_name])
		if br._drawer.get_combined_minimum_size().x + br._deed.get_combined_minimum_size().x > br._wall.size.x:
			tight.append("%s drawer %s" % [br.champion().display_name, br._drawer.get_combined_minimum_size()])
	_check(tight.is_empty(), "every Voyager fits the drawer and the page at 1280x720 (%s)" % ", ".join(tight))
	br._say("Could not reach the account service. Try again in a moment.")
	_check(br._status.is_visible_in_tree() and not br._skin_hint.visible and br._page.get_combined_minimum_size().y <= br.size.y + 0.5, "so does a message")
	br._status.hide()
	_check(br._skin_hint.visible and br._open.text == "Spend 1 Key?", "then the skin's text is back")
	br._say("Could not reach the account service. Try again in a moment.")
	br.look_at_skin("")
	_check(br._skin_hint.visible and not br._status.visible, "and another skin's text isn't hidden by an old message")
	await _set_window(SIZES[1])
	br._show_slot(0)
	br.select(at.call("epoch"))
	# A look being tried on stays on the model when the account answers.
	var look: String = VoyagerSkins.of("epoch")[0]
	br.look_at_skin(look)
	screen._show_state()
	_check(br._look == look and br._preview._skin == look and br._skin_action.disabled and br._skin_action.text == "Open With 500 Credits", "a skin you can't pay for stays on the model, with its price")
	AccountProgress.state.credits = 900.0
	screen._show_state()
	br._skin_action.pressed.emit()
	_check(br._skin_action.text == "Spend 500 Credits?", "with enough Credits the first press asks")
	br._skin_action.pressed.emit()
	# Windows takes over two seconds to say that nothing listens on a port.
	for i in 60:
		if not br._busy:
			break
		await _wait(0.1)
	_check(not br._busy and br._look == look and br._status.visible, "when the service doesn't answer it says so and keeps the look (%s)" % br._status.text)
	AccountProgress.state.skins.owned.append(look)
	AccountProgress.state.skins.worn["epoch"] = look
	screen._show_state()
	_check(br._skin_action.text == "Wearing" and br._skin_action.disabled and br._skin_cards.get_child_count() == 1 + VoyagerSkins.of("epoch").size(), "a skin you wear says so")
	screen.show_tab(CollectionScreen.SKINS)
	var skins: SkinsPage = screen.page(CollectionScreen.SKINS)
	screen._show_state()
	skins.set_filter(1)
	_check(skins._cards.filter(func(c: SkinCard) -> bool: return c.visible).size() == AccountProgress.state.skins.owned.size(), "the Owned filter shows the skins you have")
	skins.set_filter(3)
	_check(skins._cards.filter(func(c: SkinCard) -> bool: return c.visible).size() == 8, "the Season filter shows the eight season skins")
	# A Key spent: the Voyager moves to Owned and stays picked.
	AccountProgress.state.owned.append("epoch")
	AccountProgress.state.locked.erase("epoch")
	screen.show_tab(CollectionScreen.VOYAGERS)
	# With the Unowned chip on it is no longer listed, but its page stays.
	br.set_chip("own", "Unowned", true)
	br.select(at.call("beepis"))
	AccountProgress.state.owned.append("beepis")
	AccountProgress.state.locked.erase("beepis")
	screen._show_state()
	_check(br.on_page() and br.champion() == br.champions()[at.call("beepis")] and not br._shown.has(br._selected) and br._name.text == "Beepis", "a Voyager opened while only unowned ones are listed stays on show")
	await _key(KEY_RIGHT)
	_check(br._shown.has(br._selected), "Right goes on to one that is listed")
	br.clear_filters()
	br.select(at.call("epoch"))
	_check(br._part[at.call("epoch")] == "Owned" and br.champion() == br.champions()[at.call("epoch")] and not br._open.visible, "a Voyager you open moves to Owned and stays picked")
	# Trying a look on or asking to spend a Key counts as picking the Voyager
	# the screen opened with: an answer must not undo either.
	br._chosen = false
	br._selected = br._shown[0]
	screen._show_state()
	var first := AccountProgress.voyager_id(br.champion())
	br.look_at_skin(VoyagerSkins.of(first)[0])
	screen._show_state()
	_check(br._look == VoyagerSkins.of(first)[0], "an answer keeps a look tried on before picking anyone")
	br.set_chip("own", "Unowned", true)
	br._chosen = false
	br._on_open()
	screen._show_state()
	_check(br._asked and br._open.text.begins_with("Spend 1 Key"), "an answer keeps the Key question (%s)" % br._open.text)
	br.clear_filters()
	# Hidden pages leave Esc and the clock alone.
	screen.show_tab(CollectionScreen.ITEMS)
	(screen.page(CollectionScreen.ITEMS) as ItemsScreen).open_reactor()
	screen.show_tab(CollectionScreen.DRAFT)
	var draft: DraftTool = screen.page(CollectionScreen.DRAFT)
	draft.show_tab(2)
	screen.show_tab(CollectionScreen.VOYAGERS)
	var step := draft.mock_step
	for f in 5:
		draft._process(60.0)
	_check(draft.mock_step == step, "a hidden mock draft waits")
	_check(br.on_page(), "the page is as you left it after another tab")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	_check(not screen.visible, "a Reactor left open in Items And Builds doesn't take the Voyagers tab's Esc")
	AccountProgress.state.open.rotation_ends = Time.get_unix_time_from_system() + 2.5 * 86400.0
	_check(ChampionBrowser._next_free() == "New Ones In 3 Days", "the Free heading says when they change (%s)" % ChampionBrowser._next_free())
	OS.set_environment("RELAY_SESSION_TOKEN", "")
	OS.set_environment("RELAY_ACCOUNTS_URL", url)
	AccountSession._loaded = false
	AccountSession._claims = {}
	screen._show_state()
	_check(br._part.count("Owned") == br.champions().size() and not br._own_row.visible, "signed out every Voyager is open again")
