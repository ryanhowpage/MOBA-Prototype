extends Node
## Checks the Display settings (core/display.gd) and how single player
## champion select fits windowed sizes. Needs a display, not --headless:
##   godot --path . res://tests/display_fit_screenshot.tscn -- /tmp/shots
## Toggles fullscreen with the F11 and Alt+Enter actions and through the
## Settings panel, checks the choice is saved, then opens champion select at
## 1280x720 and 1600x900 in 1v1 and 5v5, checks Start match can be reached,
## prints NOTE lines on how it fits, and saves fit_*.png and settings.png
## into the folder given. Prints PASS/FAIL lines and exits with code 1 on any failure.
## Leaves the saved display mode as it found it.

const SIZES := [Vector2i(1280, 720), Vector2i(1600, 900)]

var _dir := "user://"
var _failures := 0
var _saved_mode := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(90.0).timeout.connect(func() -> void:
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


func _until(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while not cond.call() and t < timeout:
		await _wait(0.1)
		t += 0.1
	return cond.call()


func _finish() -> void:
	Display.set_fullscreen(_saved_mode == Display.MODE_FULLSCREEN)
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _shot(file: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("wrote ", _dir.path_join(file))


func _press(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await _wait(0.1)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _wait(0.4)


func _saved_on_disk() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(Display.SETTINGS_PATH) != OK:
		return -1
	return int(cfg.get_value("display", "mode", -1))


func _set_window(size: Vector2i) -> void:
	Display.set_fullscreen(false)
	await _wait(0.3)
	get_tree().root.size = size
	var ok: bool = await _until(func() -> bool: return Vector2i(get_viewport().get_visible_rect().size) == size, 3.0)
	_check(ok, "the window resizes to %dx%d (it is %s)" % [size.x, size.y, get_viewport().get_visible_rect().size])
	await _wait(0.4)


func _find(n: Node, type_name: String) -> Node:
	for c in n.find_children("*", type_name, true, false):
		return c
	return null


func _run() -> void:
	await _wait(0.5)
	_saved_mode = Display.mode
	var menu = get_tree().current_scene
	_check(menu is MainMenu, "the game opens on the main menu")
	if not menu is MainMenu:
		_finish()
		return

	# 1. Fullscreen: hotkeys, the setting and saving it.
	Display.set_fullscreen(false)
	await _wait(0.3)
	_check(InputMap.has_action("toggle_fullscreen"), "a toggle_fullscreen action exists")
	var keys := PackedStringArray()
	for ev in InputMap.action_get_events("toggle_fullscreen"):
		keys.append(ev.as_text())
	_check(keys.size() == 2, "F11 and Alt+Enter both toggle fullscreen (%s)" % ", ".join(keys))
	await _press("toggle_fullscreen")
	_check(Display.mode == Display.MODE_FULLSCREEN, "the hotkey switches to fullscreen")
	_check(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN, "the window is borderless fullscreen")
	_check(_saved_on_disk() == Display.MODE_FULLSCREEN, "fullscreen is saved to %s" % Display.SETTINGS_PATH)
	await _press("toggle_fullscreen")
	_check(Display.mode == Display.MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED, "pressing it again goes back to a window")
	_check(_saved_on_disk() == Display.MODE_WINDOWED, "windowed is saved")

	# The Settings panel's Display picker does the same.
	var panel = Audio._settings_panel
	_check(panel != null, "the Settings panel exists")
	if panel != null:
		await _set_window(SIZES[0])
		Audio.open_settings()
		await _wait(0.3)
		_check(panel.is_open(), "the main menu's Settings button opens the panel")
		var picker: OptionButton = panel._display_mode
		_check(picker != null and picker.selected == Display.MODE_WINDOWED, "the panel shows Windowed")
		await _shot("settings.png")
		picker.select(Display.MODE_FULLSCREEN)
		picker.item_selected.emit(Display.MODE_FULLSCREEN)
		await _wait(0.4)
		_check(Display.mode == Display.MODE_FULLSCREEN, "picking Fullscreen in the panel goes fullscreen")
		await _press("toggle_fullscreen")
		_check(picker.selected == Display.MODE_WINDOWED, "the panel follows the hotkey")
		panel.set_open(false)

	# 2. Champion select at each window size.
	menu._on_single_player()
	var opened: bool = await _until(func() -> bool: return _find(get_tree().root, "ChampionSelect") != null, 5.0)
	_check(opened, "Single player opens Voyager select")
	if not opened:
		_finish()
		return
	var sel: ChampionSelect = _find(get_tree().root, "ChampionSelect")
	var scroll: ScrollContainer = sel._voyagers.scroll
	var grid: GridContainer = sel._voyagers.grid
	var start: Button = null
	for b in sel.find_children("*", "Button", true, false):
		if b.text.begins_with("Start Match") or b == sel._start:
			start = b
	_check(scroll != null and grid != null and start != null, "Voyager select has its scroll area, card grid and Start button")
	if scroll == null or grid == null or start == null:
		_finish()
		return
	# Keep the mouse off the cards so no tooltip covers the screenshots.
	get_viewport().warp_mouse(Vector2(4, 4))
	for size in SIZES:
		await _set_window(size)
		for team_size in [1, 5]:
			sel._set_team_size(team_size)
			scroll.scroll_vertical = 0
			await _wait(0.4)
			var view := get_viewport().get_visible_rect()
			var tag := "%dx%d %dv%d" % [size.x, size.y, team_size, team_size]
			var g := _scaled(sel, grid.get_global_rect())
			print("NOTE  %s: Start %s at the top, cards span x %d to %d" % [
				tag, "on screen" if view.encloses(_scaled(sel, start.get_global_rect())) else "below the fold", g.position.x, g.end.x])
			await _shot("fit_%dx%d_%dv%d.png" % [size.x, size.y, team_size, team_size])
			scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
			await _wait(0.3)
			_check(view.encloses(_scaled(sel, start.get_global_rect())), "%s: Start match can be reached (scrolling if needed)" % tag)
			await _shot("fit_%dx%d_%dv%d_bottom.png" % [size.x, size.y, team_size, team_size])
	_finish()


## A rect in window pixels: the Voyager select's layer is scaled to the window.
func _scaled(sel: CanvasLayer, r: Rect2) -> Rect2:
	return Rect2(r.position * sel.scale, r.size * sel.scale)
