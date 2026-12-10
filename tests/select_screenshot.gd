extends Node
## Screenshots the Single player champion select screen at 1v1 and 5v5 and
## checks the Bots rows (champion and lane pickers) are on screen. Needs a
## display, not --headless:
##   godot --path . res://tests/select_screenshot.tscn -- /tmp/shots
## Add --resolution 1280x720 (before --) to check a small window; the file
## names get the window size. Saves select_1v1, select_5v5 and
## select_5v5_scrolled PNGs (plus an open spell list and bot champion list)
## into the folder given, prints
## PASS/FAIL lines and exits with code 1 if anything failed.

var _dir := "user://"
var _failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var sz := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%dx%d.png" % [file.get_basename(), sz.x, sz.y]))


## A control's rect in window pixels (the select screen's layer is scaled).
func _on_screen(select: CanvasLayer, c: Control) -> Rect2:
	var r := c.get_global_rect()
	return Rect2(r.position * select.scale, r.size * select.scale)


func _run() -> void:
	reparent(get_tree().root)
	Game.picked_champion = null
	Game.picked_team_size = 0
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 10:
		await get_tree().process_frame
	var select: ChampionSelect = get_tree().root.find_children("*", "ChampionSelect", true, false)[0]
	select._mode_pick.select(0)
	select._mode_pick.item_selected.emit(0)
	for f in 5:
		await get_tree().process_frame
	await _shot("select_1v1.png")
	var last_mode := 0
	for i in select._mode_pick.item_count:
		if int(select._mode_pick.get_item_metadata(i)) == select.setup.max_team_size():
			last_mode = i
	select._mode_pick.select(last_mode)
	select._mode_pick.item_selected.emit(last_mode)
	for f in 5:
		await get_tree().process_frame
	await _shot("select_5v5.png")
	for f in 5:
		await get_tree().process_frame
	await _shot("select_5v5.png")
	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	print("INFO  window %s, %d card columns, %d rows shown" % [screen.size, select._grid.columns, select._visible_rows])
	var right_lane: OptionButton = select._bot_controls[1][4]["lane"]
	_check(screen.encloses(_on_screen(select, right_lane)), "5v5: the last red lane picker is inside the window (%s)" % _on_screen(select, right_lane))
	_check(screen.encloses(_on_screen(select, select._grid_scroll)), "the Voyager window is inside the window (%s)" % _on_screen(select, select._grid_scroll))
	var start: Control = select.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Start"))[0]
	_check(screen.encloses(_on_screen(select, start)), "Start is inside the window (%s)" % _on_screen(select, start))
	var lane: OptionButton = select._bot_controls[1][0]["lane"]
	_check(lane.is_visible_in_tree(), "5v5: lane pickers are visible")
	_check(screen.encloses(_on_screen(select, lane)), "5v5: lane pickers are inside the window (%s in %s)" % [_on_screen(select, lane), screen])
	var champ: OptionButton = select._bot_controls[0][1]["champ"]
	_check(screen.encloses(_on_screen(select, champ)), "5v5: bot Voyager pickers are inside the window")
	var win: Rect2 = _on_screen(select, select._grid_scroll)
	var board_width: float = select._root.size.x * select.scale.x
	_check(board_width <= screen.size.x + 1.0, "the layout fits the window width (%.0f of %.0f px)" % [board_width, screen.size.x])
	var last: Control = select._cards[select._cards.size() - 1]
	select._select(select._cards.size() - 1)
	for f in 3:
		await get_tree().process_frame
	win = _on_screen(select, select._grid_scroll)
	_check(win.encloses(_on_screen(select, last)), "picking the last Voyager scrolls it into view")
	await _shot("select_5v5_scrolled.png")
	# The dropdowns list icons with names: open a spell list and a bot's champion list.
	var spell_pick: OptionButton = select._spell_picker._slot_picks[0]
	_check(spell_pick.item_count == Spells.all().size() and spell_pick.get_item_icon(0) != null, "the D dropdown lists every spell with its icon")
	var relic_pick: OptionButton = select._relic_picks[0]
	_check(relic_pick.item_count == Relics.all().size() and relic_pick.get_item_icon(0) != null, "the relic dropdowns list every relic with an icon")
	var bot_pick: OptionButton = select._bot_controls[1][2]["champ"]
	_check(bot_pick.get_item_icon(1) != null and bot_pick.get_item_icon(0) != null, "bot Voyager dropdowns show portraits")
	spell_pick.show_popup()
	for f in 3:
		await get_tree().process_frame
	await _shot("select_5v5_spell_list.png")
	spell_pick.get_popup().hide()
	# A bot seat's Voyager button opens the centered picker window, not a list.
	bot_pick.show_popup()
	for f in 4:
		await get_tree().process_frame
	_check(not bot_pick.get_popup().visible, "the bot Voyager button doesn't open the long dropdown list")
	var picker: Control = select._bot_picker
	_check(picker != null, "the bot Voyager button opens the picker window")
	if picker != null:
		var panel: Control = picker.get_child(1).get_child(0)
		var pr := _on_screen(select, panel)
		_check(screen.encloses(pr), "the bot picker window is inside the window (%s)" % pr)
		_check(absf(pr.get_center().x - screen.get_center().x) < 4.0 and absf(pr.get_center().y - screen.get_center().y) < 4.0, "the bot picker window is centered")
		_check(picker._cards.size() == select._cards.size(), "the bot picker shows every Voyager card")
		await _shot("select_5v5_bot_picker.png")
		var free := -1
		for i in picker._cards.size():
			if not picker._taken[i]:
				free = i
		picker.pick(free)
		for f in 3:
			await get_tree().process_frame
		_check(select._bot_picker == null, "picking a Voyager closes the window")
		_check(select.bot_champions[1][2] == select._champions[free], "the picked Voyager goes to that bot")
		_check(bot_pick.text.contains(select._champions[free].display_name), "the seat button shows the picked Voyager")
	# The Delta: three teams of three.
	for i in select._mode_pick.item_count:
		if int(select._mode_pick.get_item_metadata(i)) == ChampionSelect.MODE_DELTA:
			select._mode_pick.select(i)
			select._mode_pick.item_selected.emit(i)
	for f in 5:
		await get_tree().process_frame
	await _shot("select_delta.png")
	_check(select._root.size.x * select.scale.x <= screen.size.x + 1.0, "The Delta: the layout fits the window width")
	# The Spire: the personal pool of three big cards.
	select._mode_pick.select(0)
	select._mode_pick.item_selected.emit(0)
	for f in 3:
		await get_tree().process_frame
	select._open_spire()
	for f in 8:
		await get_tree().process_frame
	await _shot("select_spire.png")
	_check(select._spire_panel._choices.get_child_count() > 0, "The Spire: the pool cards show")
	_check(select._root.size.x * select.scale.x <= screen.size.x + 1.0, "The Spire: the layout fits the window width")
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
