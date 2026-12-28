extends Node
## Smoke test for the main menu's Patch notes screen:
##   godot --headless --path . res://tests/patch_notes_smoke.tscn
## Checks data/patch_notes.json reads, every entry has a title and a date,
## player-facing titles say Voyager (never "champion" or a lowercase
## "voyager"), the menu has a "Patch notes" button that opens a scrolling
## list with the newest entry at the top, the list scrolls, and Esc closes
## it and shows the menu again. Add "-- --channel=dev" to check the DEV client. A BETA build (data/patch_notes_beta.json)
## must show its BETA entries first. With a display and a folder after
## "--", also saves patch_notes.png there.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(30.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_run()


func _run() -> void:
	var main := PatchNotesScreen.load_entries(PatchNotesScreen.MAIN_FILE)
	_check(main.size() >= 50, "data/patch_notes.json has the history (%d entries)" % main.size())
	var bad_title := ""
	var bad_date := ""
	for e in main:
		var t := str(e.get("title", ""))
		if t.to_lower().contains("champion") or t.contains("voyager"):
			bad_title = t
		if str(e.get("date", "")).length() != 10:
			bad_date = t
	_check(bad_title == "", "titles say Voyager, capital V %s" % bad_title)
	_check(bad_date == "", "every entry has a date %s" % bad_date)
	for i in range(1, main.size()):
		if str(main[i - 1]["date"]) < str(main[i]["date"]):
			_check(false, "entries are newest first")
			break
	# Patches are numbers only (0.01, 0.02, ...): every LIVE entry names the
	# patch it shipped in, and newer entries never have a lower patch.
	# See docs/ops/patch-numbers.md.
	var patch_re := RegEx.create_from_string("^\\d+\\.\\d{2}$")
	var bad_patch := ""
	for i in main.size():
		var p := str(main[i].get("patch", ""))
		if patch_re.search(p) == null:
			bad_patch = "%s (patch \"%s\")" % [main[i].get("title", ""), p]
			break
		if i > 0 and str(main[i - 1].get("patch", "")).to_float() < p.to_float():
			bad_patch = "%s is patch %s but comes after a lower one" % [main[i].get("title", ""), p]
			break
	_check(bad_patch == "", "every LIVE entry has a numeric patch like 0.15, newest highest %s" % bad_patch)
	_check(PatchNotesScreen.day_title("2026-12-14", [{"patch": "0.15"}]) == "Patch 0.15 · December 14, 2026",
		"day cards show the patch number")
	# Same-day entries without "pr" or "order" keep the order they were
	# written in (sort_custom alone isn't stable).
	var tmp := "user://patch_notes_sort_test.json"
	var written := []
	for i in 40:
		written.append({"date": "2026-12-02", "title": "Entry %d" % i})
	written.append({"date": "2026-12-03", "title": "Newest"})
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	f.store_string(JSON.stringify({"entries": written}))
	f.close()
	var got := PatchNotesScreen.load_entries(tmp)
	var titles := []
	for e in got:
		titles.append(e["title"])
	var want := ["Newest"]
	for i in 40:
		want.append("Entry %d" % i)
	_check(titles == want, "same-day entries keep their written order")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	_check(PatchNotesScreen.nice_date("2026-11-29") == "November 29, 2026", "dates read as November 29, 2026")

	get_tree().change_scene_to_file("res://menu.tscn")
	var on_menu: bool = await _until(func() -> bool: return get_tree().current_scene is MainMenu, 5.0)
	_check(on_menu, "menu opens")
	if not on_menu:
		_finish()
		return
	var menu: MainMenu = get_tree().current_scene
	await get_tree().process_frame
	var button := _find_button(menu, "Patch Notes")
	_check(button != null and button.is_visible_in_tree(), "menu has a \"Patch notes\" button")
	if button == null:
		_finish()
		return
	button.pressed.emit()
	var screen := menu.get_node_or_null("PatchNotes") as PatchNotesScreen
	_check(screen != null, "the button opens the patch notes screen")
	if screen == null:
		_finish()
		return
	for i in 4:
		await get_tree().process_frame
	var beta := PatchNotesScreen.load_entries(PatchNotesScreen.BETA_FILE) if BuildChannel.is_dev() else []
	await _check_day_panels(screen, beta, main)
	_check_sections(screen)
	# A small newest day may fit without scrolling. Open the largest day
	# before exercising the scrollbar.
	var longest: Dictionary = screen.shown[0]
	for card in screen.shown:
		if card.entries.size() > longest.entries.size():
			longest = card
	longest.header.button_pressed = true
	for i in 3:
		await get_tree().process_frame
	var bar := screen.scroll.get_v_scroll_bar()
	_check(bar.max_value > screen.scroll.size.y, "the list is longer than the screen and scrolls")
	screen.scroll.scroll_vertical = 600
	await get_tree().process_frame
	_check(screen.scroll.scroll_vertical > 0, "scrolling moves the list")
	screen.scroll.scroll_vertical = 0
	await _shot("patch_notes.png")
	var esc := InputEventAction.new()
	esc.action = "main_menu"
	esc.pressed = true
	Input.parse_input_event(esc)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(not is_instance_valid(screen) or screen.is_queued_for_deletion(), "Esc closes the patch notes")
	_check(_find_button(menu, "Patch Notes").is_visible_in_tree(), "the menu is back")
	_finish()


func _check_day_panels(screen: PatchNotesScreen, beta: Array, main: Array) -> void:
	var expected := []
	for section in ["beta", "main"]:
		var dates := {}
		for entry in (beta if section == "beta" else main):
			dates[str(entry.date)] = true
		for date in dates:
			expected.append([section, date])
	var actual := []
	var lazy := true
	var dated := true
	for card in screen.shown:
		actual.append([card.section, card.date])
		dated = dated and card.title == PatchNotesScreen.day_title(card.date, card.entries) and card.header.tooltip_text == card.title
		if actual.size() > 1:
			lazy = lazy and not card.header.button_pressed and card.body.get_child_count() == 0
	_check(actual == expected and dated, "One dated card per day, newest first, in the correct channel")
	_check(screen.shown[0].body.visible and lazy, "Only the newest day is expanded and built")
	var older: Dictionary = screen.shown[1]
	older.header.button_pressed = true
	var count: int = older.body.get_child_count()
	older.header.button_pressed = false
	_check(count > 0 and not older.body.visible, "Older dates build on demand and collapse")
	older.header.button_pressed = true
	_check(older.body.get_child_count() == count, "Reopening a day preserves its contents")
	_check(not screen.shown[0].body.visible and not screen.shown[0].header.button_pressed, "Opening a day closes the one that was open")
	_check(screen._hero_title.text != "" and screen._hero_counts.get_child_count() > 0, "The hero banner shows the open day and its counts")
	screen.step_day(-1)
	await get_tree().process_frame
	_check(screen.shown[0].header.button_pressed and screen._open_card == screen.shown[0], "Up steps to the newer day")
	for action in ["ui_down", "ui_down", "ui_up"]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = true
		Input.parse_input_event(ev)
		await get_tree().process_frame
		var up := InputEventAction.new()
		up.action = action
		up.pressed = false
		Input.parse_input_event(up)
		await get_tree().process_frame
	_check(screen._open_card == screen.shown[1], "Real Down / Down / Up keys step the days (open %d)" % screen.shown.find(screen._open_card))
	var focus := get_viewport().gui_get_focus_owner()
	_check(focus == null or screen.is_ancestor_of(focus), "Arrow keys don't move focus to menu buttons behind the screen")
	for c in screen._hero_faces.get_children():
		_check(not c.is_queued_for_deletion(), "Switching days leaves only the new day's faces")
		break


func _check_sections(screen: PatchNotesScreen) -> void:
	var thrum := screen._subject_icon("Thrum")
	_check(thrum != null and screen._subject_icon("The Drone Druid") == thrum
			and screen._subject_icon("Drone Druid") == thrum, "historical headings keep Thrum's portrait")
	var legacy := screen._day_sections([{"notes": ["Drone Druid: Brood Shift changed."]}], true)
	_check(legacy.Voyagers.has("Drone Druid"), "older Thrum notes still group under Voyagers")
	var entries := [
		{"title": "Build #55", "group": "Systems", "notes": ["Menu opens. (#55)"]},
		{"title": "Build #54", "group": "Voyagers", "heading": "Umbra", "notes": ["Shield lasts longer."]},
		{"title": "Build #53", "group": "New Items", "heading": "Arcguard Blade", "notes": ["Now available."]},
		{"title": "Build #52", "group": "Items", "heading": "Iron Edge", "notes": ["Costs less."]},
		{"title": "Build #51", "notes": ["Umbra: Eclipse lasts longer.", "Menu opens."]},
		{"title": "Build #50", "notes": []},
	]
	var groups := screen._day_sections(entries, true)
	_check(groups.keys() == ["New", "Voyagers", "Items", "Systems"], "New comes first and Systems last")
	_check(groups.New.has("Arcguard Blade") and groups.Items.has("Iron Edge"), "New items and changed items retain their headings")
	_check(groups.Voyagers.Umbra == ["Shield lasts longer.", "Umbra: Eclipse lasts longer."], "Legacy and structured Voyager notes merge")
	_check(groups.Systems[""] == ["Menu opens."], "Identical lines deduplicate after removing PR numbers and build titles")
	var body := VBoxContainer.new()
	screen.add_child(body)
	screen._toggle_day(true, {"entries": entries, "section": "beta", "body": body, "sections": groups})
	var headers := []
	for child in body.find_children("*", "Label", true, false):
		if child.has_meta("pn_heading"):
			headers.append(child.text)
	_check(headers == ["New", "Arcguard Blade", "Voyagers", "Umbra", "Items", "Iron Edge", "Systems"], "Rendered headings distinguish new content, changed Voyagers, changed items and systems")
	var dev_entries := [{"notes": []}, {"notes": [" (#24) "]}, {"notes": ["A change."]}]
	_check(dev_entries.filter(screen._has_dev_notes) == [dev_entries[2]], "Bulletless DEV dates are omitted before cards are built")
	body.free()


func _shot(file: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0].path_join(file))


func _find_button(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text:
		return n
	for c in n.get_children():
		var found := _find_button(c, text)
		if found != null:
			return found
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
