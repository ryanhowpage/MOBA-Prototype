extends Node
## Takes screenshots of the Spire Beacon for review (needs a display, not
## --headless):
##   godot --path . res://tests/spire_beacon_capture.tscn -- C:/shots
## Saves beacon_closed.png (before it opens), beacon_charging.png (blue in
## the ring, charging it) and beacon_held.png (blue holds it: the light beam)
## into the folder given, from the game camera's angle.

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(30)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	Game.world.set_physics_process(false)
	Game.vision = null
	var b := Game.reactor()
	var cam: CameraRig = Game.camera
	cam.follow = null
	cam.locked = false
	cam.set_process(false)
	var me: Champion = Game.player
	me.global_position = b.global_position + Vector3(-9.0, 0, 3.0)
	cam.look_at_from_position(b.global_position + Vector3(0, 19, 13), b.global_position + Vector3(0, 1.5, 0), Vector3.UP)
	await _frames(10)
	await _shot("beacon_closed.png")
	Game.match_time = b.rules.open_seconds + 0.1
	b.tick(0.1)
	me.global_position = b.global_position + Vector3(-1.5, 0, 1.0)
	for i in 30:
		Game.match_time += 0.2
		b.tick(0.2)
	await _frames(20)
	await _shot("beacon_charging.png")
	for i in 60:
		Game.match_time += 0.25
		b.tick(0.25)
	cam.look_at_from_position(b.global_position + Vector3(0, 22, 20), b.global_position + Vector3(0, 5, 0), Vector3.UP)
	await _frames(20)
	await _shot("beacon_held.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
