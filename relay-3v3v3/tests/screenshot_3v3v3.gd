extends Node
## Takes screenshots of the 3v3v3 triangle map for review (needs a display, not --headless):
##   godot --path . res://tests/screenshot_3v3v3.tscn -- /tmp/shots
## Saves base.png (start), lane.png (a lane fight) and overview.png (camera
## pulled far back over the whole triangle) into the folder given.

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	await _shot("base.png")
	Engine.time_scale = 6.0
	await get_tree().create_timer(30.0 / 6.0, true, false, true).timeout
	Engine.time_scale = 1.0
	var lane: Lane = Game.lanes[0]
	Game.player.global_position = lane.point_at(lane.length() * 0.5)
	Game.player._last_pos = Game.player.global_position
	await _frames(20)
	await _shot("lane.png")
	var cam: CameraRig = Game.camera
	cam.follow = null
	cam.locked = false
	cam.set_process(false)
	cam.look_at_from_position(Vector3(0, 165, 45), Vector3(0, 0, -2), Vector3.UP)
	cam.far = 500.0
	Game.vision = null
	await _frames(10)
	await _shot("overview.png")
	setup.mode = MatchSetup.Mode.CLASSIC
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
