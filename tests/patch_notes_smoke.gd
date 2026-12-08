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
	_check(screen.shown.size() == main.size() + beta.size(), "every entry is listed (%d)" % screen.shown.size())
	if not beta.is_empty():
		_check(screen.shown[0]["section"] == "beta", "the DEV client lists its DEV notes first")
	else:
		var sections := {}
		for row in screen.shown:
			sections[row["section"]] = true
		_check(sections.keys() == ["main"], "the main client shows no DEV notes (%s)" % [sections.keys()])
		_check(screen.shown[0]["entry"] == main[0], "the newest entry is at the top (#%d)" % int(main[0].get("pr", 0)))
	_check_day_panels(screen, beta, main)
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
	for entries in [beta, main]:
		var days := {}
		var groups := {}
		for entry in entries:
			var date := str(entry.get("date", ""))
			if not days.has(date):
				days[date] = ["DEV BUILD"] if is_same(entries, beta) else []
				groups[date] = ""
			var group := str(entry.get("group", ""))
			if group != "" and group != groups[date]:
				groups[date] = group
				days[date].append(group.to_upper())
			if str(entry.get("heading", "")) != "":
				days[date].append(str(entry["heading"]))
			var notes: Array = entry.get("notes", [])
			for note in ([entry["title"]] if notes.is_empty() else notes):
				days[date].append("•  " + str(note))
		expected.append_array(days.values())
	var actual := []
	for panel in screen.scroll.find_children("*", "PanelContainer", true, false):
		# Only the day panels in the list (the scroll also holds the _focus highlight).
		if panel.get_parent().name != "List":
			continue
		var rows := []
		for label in panel.find_children("*", "Label", true, false):
			rows.append(label.text)
		actual.append(rows)
	_check(actual == expected, "one panel per day in each section, with every bullet and tag in order")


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
