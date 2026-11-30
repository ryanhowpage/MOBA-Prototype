extends Node
## Takes screenshots of the 3v3v3 triangle map for review (needs a display, not --headless):
##   godot --path . res://tests/screenshot_3v3v3.tscn -- /tmp/shots
## Saves select.png (champion select in 3v3v3), base.png (start), lane.png (a
## lane fight), scoreboard.png (Tab), jungle.png (blue's jungle), reactor.png
## (charging the center reactor) and overview.png (camera pulled far back
## over the whole triangle) into the folder given.

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	# Start in the two-team game and pick 3v3v3 with the select screen's button.
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = null
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(30)
	var select: ChampionSelect = get_tree().root.find_children("*", "ChampionSelect", true, false)[0]
	select._set_three_teams()
	await _frames(5)
	await _shot("select.png")
	select._confirm()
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
	Input.action_press("scoreboard")
	await _frames(5)
	await _shot("scoreboard.png")
	Input.action_release("scoreboard")
	# Blue's jungle (blocks, brush and camps) and the reactor at the center, open.
	Game.player.global_position = Game.map_info["camps"][1].global_position + Vector3(2, 0, 2)
	Game.player._last_pos = Game.player.global_position
	await _frames(20)
	await _shot("jungle.png")
	var ts = Game.team_systems
	if ts != null and ts.reactor != null:
		Game.match_time = ts.reactor.rules.open_seconds + 1.0
		Game.player.global_position = ts.reactor.global_position + Vector3(2, 0, 3)
		Game.player._last_pos = Game.player.global_position
		await _frames(90)
		await _shot("reactor.png")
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
