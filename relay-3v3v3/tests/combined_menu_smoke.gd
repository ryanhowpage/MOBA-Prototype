extends Node
## Smoke test for the combined client's menu:
##   godot --headless --path . res://tests/combined_menu_smoke.tscn
## Presses "Single player: The Delta (3v3v3)" and checks champion select opens with three
## teams of three, then goes back to the menu, presses "Single player: Relay Prime (5v5)" and
## checks the select is back to two teams.
## With a display and a folder after "--", also saves menu.png and
## select_3v3v3.png / select_5v5.png there.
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
	for pass_mode in [MatchSetup.Mode.THREE_TEAMS, MatchSetup.Mode.CLASSIC]:
		get_tree().change_scene_to_file("res://menu.tscn")
		var on_menu: bool = await _until(func() -> bool: return get_tree().current_scene is MainMenu, 5.0)
		_check(on_menu, "menu opens")
		if not on_menu:
			break
		var menu: MainMenu = get_tree().current_scene
		await _shot("menu.png")
		var label := "Single player: The Delta (3v3v3)" if pass_mode == MatchSetup.Mode.THREE_TEAMS else "Single player: Relay Prime (5v5)"
		var button := _find_button(menu, label)
		_check(button != null, "menu has a \"%s\" button" % label)
		if button == null:
			continue
		button.pressed.emit()
		var opened: bool = await _until(func() -> bool: return _find_select(get_tree().root) != null, 5.0)
		_check(opened, "%s opens champion select" % label)
		if not opened:
			continue
		await get_tree().process_frame
		var select := _find_select(get_tree().root)
		await _shot("select_3v3v3.png" if pass_mode == MatchSetup.Mode.THREE_TEAMS else "select_5v5.png")
		if pass_mode == MatchSetup.Mode.THREE_TEAMS:
			_check(select._three() and select._teams().size() == 3 and select._team_size == 3,
				"3v3v3: select shows three teams of three")
			_check(select._three_button.button_pressed, "3v3v3: the 3v3v3 toggle is on")
		else:
			_check(not select._three() and select._teams().size() == 2 and select._team_size == 5,
				"5v5: select shows two teams of five (size %d)" % select._team_size)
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
