extends Node
## Screenshots the Single player champion select screen at 1v1 and 5v5 and
## checks the Bots rows (Voyager cards and lane pickers) are on screen. Needs a
## display for PNGs. Headless runs just the layout checks:
##   godot --path . res://tests/select_screenshot.tscn -- /tmp/shots
## Add --resolution 1280x720 (before --) to check a small window; the file
## names get the window size. Saves select_1v1, select_5v5 and
## select_5v5_last PNGs (plus an open spell list and choosing for a bot)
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
	if DisplayServer.get_name() == "headless":
		return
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
	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	print("INFO  window %s, %d card columns" % [screen.size, select._voyagers.grid.columns])
	var right_lane: OptionButton = select._bot_controls[1][4]["lane"]
	_check(screen.encloses(_on_screen(select, right_lane)), "5v5: the last red lane picker is inside the window (%s)" % _on_screen(select, right_lane))
	_check(screen.encloses(_on_screen(select, select._stage.panel)), "the Voyager window is inside the window (%s)" % _on_screen(select, select._stage.panel))
	var start: Control = select.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Start"))[0]
	_check(screen.encloses(_on_screen(select, start)), "Start is inside the window (%s)" % _on_screen(select, start))
	var lane: OptionButton = select._bot_controls[1][0]["lane"]
	_check(lane.is_visible_in_tree(), "5v5: lane pickers are visible")
	_check(screen.encloses(_on_screen(select, lane)), "5v5: lane pickers are inside the window (%s in %s)" % [_on_screen(select, lane), screen])
	var bot: ArtCard = select._bot_controls[0][1]["card"]
	_check(screen.encloses(_on_screen(select, bot)), "5v5: the bots' cards are inside the window")
	var win: Rect2 = _on_screen(select, select._stage.panel)
	var board_width: float = select._stage.get_global_rect().size.x * select.scale.x
	_check(board_width <= screen.size.x + 1.0, "the layout fits the window width (%.0f of %.0f px)" % [board_width, screen.size.x])
	var last: Control = select._voyagers.tiles[-1]
	select._select(select._voyagers.tiles.size() - 1)
	for f in 3:
		await get_tree().process_frame
	win = _on_screen(select, select._stage.panel)
	_check(win.encloses(_on_screen(select, last)), "picking the last Voyager scrolls it into view")
	await _shot("select_5v5_last.png")
	# The dropdowns list icons with names: open a spell list.
	var spell_pick: OptionButton = select._spell_picker._slot_picks[0]
	_check(spell_pick.item_count == Spells.all().size() and spell_pick.get_item_icon(0) != null, "the D dropdown lists every spell with its icon")
	var relic_pick: OptionButton = select._relic_picks[0]
	_check(relic_pick.item_count == Relics.all().size() and relic_pick.get_item_icon(0) != null, "the relic dropdowns list every relic with an icon")
	spell_pick.show_popup()
	for f in 3:
		await get_tree().process_frame
	await _shot("select_5v5_spell_list.png")
	spell_pick.get_popup().hide()
	# A click on a bot's card lets the grid choose its Voyager.
	var other: ArtCard = select._bot_controls[1][2]["card"]
	other.pressed.emit()
	var free: Array = select._voyagers.tiles.filter(func(t: VoyagerTile) -> bool: return t.gone == "" and not t.on)
	select._voyagers.clicked.emit(free[0].voyager, false)
	for f in 4:
		await get_tree().process_frame
	_check(select.bot_champions[1][2] == free[0].voyager and other.title.text == free[0].voyager.display_name, "the picked Voyager goes to that bot, and its card shows it")
	await _shot("select_5v5_bot_picker.png")
	select._start.pressed.emit()
	# The Delta: three teams of three.
	for i in select._mode_pick.item_count:
		if int(select._mode_pick.get_item_metadata(i)) == ChampionSelect.MODE_DELTA:
			select._mode_pick.select(i)
			select._mode_pick.item_selected.emit(i)
	for f in 5:
		await get_tree().process_frame
	await _shot("select_delta.png")
	_check(select._stage.get_global_rect().size.x * select.scale.x <= screen.size.x + 1.0, "The Delta: the layout fits the window width")
	# The Spire: the personal pool of three big cards.
	select._mode_pick.select(0)
	select._mode_pick.item_selected.emit(0)
	for f in 3:
		await get_tree().process_frame
	for f in 8:
		await get_tree().process_frame
	await _shot("select_spire.png")
	_check(select._spire_panel._choices.get_child_count() > 0, "The Spire: the pool cards show")
	_check(select._stage.get_global_rect().size.x * select.scale.x <= screen.size.x + 1.0, "The Spire: the layout fits the window width")
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
