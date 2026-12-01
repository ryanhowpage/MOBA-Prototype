extends Node
## Screenshots the in-game HUD at a given window size, to check nothing runs
## off the screen (needs a display, not --headless):
##   godot --path . --resolution 1280x720 res://tests/hud_screenshot.tscn -- /tmp/shots
## Saves hud_<width>x<height>.png, hud_<w>x<h>_collapsed.png with the controls
## folded away (F2), hud_<w>x<h>_portraits_<place>.png for each ally
## portrait position, and hud_<w>x<h>_shop.png with the shop open,
## into the folder given.

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	_start.call_deferred()


func _start() -> void:
	# Keep this node alive through the scene change.
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(30)
	for n in get_tree().root.find_children("*", "Hud", true, false):
		n._set_help_expanded(true)
	await _frames(5)
	var size := get_viewport().get_visible_rect().size
	var tag := "hud_%dx%d" % [int(size.x), int(size.y)]
	await _shot(tag + ".png")
	var hud: Hud = null
	for n in get_tree().root.find_children("*", "Hud", true, false):
		hud = n
	if hud != null:
		hud._set_help_expanded(false)
		await _frames(5)
		await _shot(tag + "_collapsed.png")
		# Each Settings > Camera > Portrait Position.
		var was := Display.portrait_place
		for place in Display.PORTRAIT_PLACES:
			Display.portrait_place = place
			Display.portrait_place_changed.emit(place)
			await _frames(5)
			await _shot(tag + "_portraits_%s.png" % place)
		Display.portrait_place = was
		Display.portrait_place_changed.emit(was)
		hud._set_help_expanded(true)
		hud._shop.show()
		await _frames(5)
		await _shot(tag + "_shop.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
