extends Node
## Screenshots the Single player champion select screen at 1v1 and 5v5 and
## checks the Bots rows (champion and lane pickers) are on screen. Needs a
## display, not --headless:
##   godot --path . res://tests/select_screenshot.tscn -- /tmp/shots
## Saves select_1v1.png and select_5v5.png into the folder given, prints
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
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))


func _run() -> void:
	reparent(get_tree().root)
	Game.picked_champion = null
	Game.picked_team_size = 0
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 10:
		await get_tree().process_frame
	var select: ChampionSelect = get_tree().root.find_children("*", "ChampionSelect", true, false)[0]
	select._size_buttons[0].pressed.emit()
	for f in 5:
		await get_tree().process_frame
	await _shot("select_1v1.png")
	select._size_buttons[select._size_buttons.size() - 1].pressed.emit()
	for f in 5:
		await get_tree().process_frame
	await _shot("select_5v5.png")
	var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	var lane: OptionButton = select._bot_controls[1][0]["lane"]
	_check(lane.is_visible_in_tree(), "5v5: lane pickers are visible")
	_check(screen.encloses(lane.get_global_rect()), "5v5: lane pickers are inside the window (%s in %s)" % [lane.get_global_rect(), screen])
	var champ: OptionButton = select._bot_controls[0][1]["champ"]
	_check(screen.encloses(champ.get_global_rect()), "5v5: bot champion pickers are inside the window")
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
