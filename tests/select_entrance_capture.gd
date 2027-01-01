extends "res://tests/lobby_screenshot.gd"
## Films a Voyager's entrance as it is locked in online (VoyagerHero.enter), on
## the whole Voyager select screen. Needs a display, not --headless:
##   godot --path . --fixed-fps 30 --resolution 1280x720 res://tests/select_entrance_capture.tscn -- /tmp/film comet
## Saves film_000.jpg and on, 30 a second; prints PASS/FAIL and exits with 1 if
## the entrance didn't play.

const SECONDS := 2.9


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var id := args[1] if args.size() > 1 else "comet"
	VoyagerHero.entrances = true
	var lobby := _draft_fixture()
	var st: Dictionary = lobby.net.draft_state
	st.teams[0][0].hover = _path(id)
	lobby._selected = _path(id)
	lobby._on_draft(st)
	for f in 25:
		await get_tree().process_frame
	var n := 0
	for f in int(SECONDS * 30.0):
		if f == 8:
			st.teams[0][0].pick = _path(id)
			st.active = [[1, 2, -1]]
			st.picking_team = 1
			lobby._on_draft(st)
			_check(lobby._stage.hero.entering(), "%s makes an entrance" % id)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(_dir.path_join("film_%03d.jpg" % n), 0.92)
		n += 1
	_check(not lobby._stage.hero.entering(), "and it is over")
	lobby.net.free()
	print("DONE  %d failure(s)" % _failures)
	get_tree().quit(int(_failures > 0))
