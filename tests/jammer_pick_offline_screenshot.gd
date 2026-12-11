extends Node
## Screenshots the offline Jammer pick (ui/champion_select.gd +
## ui/jammer_pick_panel.gd): 5v5 Relay Prime, Start opens the pick, a spot is
## chosen, Back returns to the grid, and a timed-out pick lands on a random
## spot. Needs a display, not --headless:
##   godot --path . --resolution 1600x900 res://tests/jammer_pick_offline_screenshot.tscn -- /tmp/shots
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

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
	for f in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))


func _run() -> void:
	reparent(get_tree().root)
	Game.picked_champion = null
	Game.picked_team_size = 0
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 10:
		await get_tree().process_frame
	var select: ChampionSelect = get_tree().root.find_children("*", "ChampionSelect", true, false)[0]
	var five := -1
	for i in select._mode_pick.item_count:
		if int(select._mode_pick.get_item_metadata(i)) == 5:
			five = i
	select._mode_pick.select(five)
	select._mode_pick.item_selected.emit(five)
	for f in 3:
		await get_tree().process_frame
	select.jammer_forced = true
	_check(select._jammer_applies(), "5v5 Relay Prime runs the Jammer pick")
	var fired := [false, -1]
	select.confirmed.connect(func(_c, _n):
		fired[0] = true
		fired[1] = select.jammer_spots[0])
	select._confirm()
	_check(select._jammer_on and select._jammer.visible and not select._grid_scroll.visible, "Start opens the Jammer pick in the grid's place")
	_check(select._start.disabled, "Place Jammer waits for a spot")
	_check(not fired[0], "the match doesn't start yet")
	select._jammer.spot_chosen.emit(2)
	_check(select.jammer_spots[0] == 2 and not select._start.disabled, "choosing spot 3 enables Place Jammer")
	_check(select.jammer_spots[1] >= 0, "red's bots pick a spot")
	await _shot("jammer_offline")
	var win := get_viewport().get_visible_rect()
	var r := select._back.get_global_rect()
	_check(win.encloses(Rect2(r.position * select.scale, r.size * select.scale)), "Back stays inside the window")
	select._back_pressed()
	_check(not select._jammer_on and select._grid_scroll.visible, "Back returns to the Voyager grid")
	select._confirm()
	select._jammer_left = 0.01
	for f in 4:
		await get_tree().process_frame
	_check(fired[0], "a timed-out pick starts the match")
	_check(int(fired[1]) >= 0, "a timed-out pick lands on a random spot (%d)" % fired[1])
	print("DONE  %d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
