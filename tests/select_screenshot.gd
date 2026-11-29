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
	print("INFO  window %s, %d card columns, %d rows shown, bot pickers %s" % [screen.size, select._grid.columns, select._visible_rows, "stacked" if select._bots_stacked else "side by side"])
	var right_lane: OptionButton = select._bot_controls[1][4]["lane"]
	_check(screen.encloses(right_lane.get_global_rect()), "5v5: the last red lane picker is inside the window (%s)" % right_lane.get_global_rect())
	_check(screen.encloses(select._grid_scroll.get_global_rect()), "the champion window is inside the window (%s)" % select._grid_scroll.get_global_rect())
	var start: Control = select.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Start"))[0]
	_check(screen.encloses(start.get_global_rect()), "Start is inside the window (%s)" % start.get_global_rect())
	var lane: OptionButton = select._bot_controls[1][0]["lane"]
	_check(lane.is_visible_in_tree(), "5v5: lane pickers are visible")
	_check(screen.encloses(lane.get_global_rect()), "5v5: lane pickers are inside the window (%s in %s)" % [lane.get_global_rect(), screen])
	var champ: OptionButton = select._bot_controls[0][1]["champ"]
	_check(screen.encloses(champ.get_global_rect()), "5v5: bot champion pickers are inside the window")
	var win: Rect2 = select._grid_scroll.get_global_rect()
	_check(win.size.y < 300.0, "the champion window is compact (%.0f px tall)" % win.size.y)
	var last: Control = select._cards[select._cards.size() - 1]
	select._select(select._cards.size() - 1)
	for f in 3:
		await get_tree().process_frame
	win = select._grid_scroll.get_global_rect()
	_check(win.encloses(last.get_global_rect()), "picking the last champion scrolls it into view")
	await _shot("select_5v5_scrolled.png")
	# The dropdowns list icons with names: open a spell list and a bot's champion list.
	var spell_pick: OptionButton = select._spell_picker._slot_picks[0]
	_check(spell_pick.item_count == Spells.all().size() and spell_pick.get_item_icon(0) != null, "the D dropdown lists every spell with its icon")
	var relic_pick: OptionButton = select._relic_picks[0]
	_check(relic_pick.item_count == Relics.all().size() and relic_pick.get_item_icon(0) != null, "the relic dropdowns list every relic with an icon")
	var bot_pick: OptionButton = select._bot_controls[1][2]["champ"]
	_check(bot_pick.get_item_icon(1) != null and bot_pick.get_item_icon(0) != null, "bot champion dropdowns show portraits")
	spell_pick.show_popup()
	for f in 3:
		await get_tree().process_frame
	await _shot("select_5v5_spell_list.png")
	spell_pick.get_popup().hide()
	bot_pick.show_popup()
	for f in 3:
		await get_tree().process_frame
	await _shot("select_5v5_bot_list.png")
	bot_pick.get_popup().hide()
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
