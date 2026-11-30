extends Node
## Takes screenshots of The Spire's rim wall for review (needs a display, not
## --headless):
##   godot --path . res://tests/spire_walls_capture.tscn -- C:/shots
## Saves overview.png (the whole, longer deck from high up), edge.png (the end
## of the map behind the blue fountain and the side wall) and rim_closeup.png
## (the side wall up close, with a Voyager pressed against it) and fountain.png
## (the red fountain pad inside the end wall) into the folder given.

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
	Game.picked_team_size = 3
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(30)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	Game.vision = null
	var hx: float = Game.map_half.x
	var hz: float = Game.map_half.y
	var cam: CameraRig = Game.camera
	cam.follow = null
	cam.locked = false
	cam.set_process(false)
	cam.far = 600.0

	cam.look_at_from_position(Vector3(0, 125, 34), Vector3(0, 0, -2), Vector3.UP)
	await _frames(10)
	await _shot("overview.png")

	# Walk the player off the side of the deck (it stops at the wall).
	var me: Champion = Game.player
	me.global_position = Vector3(-hx + 14.0, 0, hz - 6.0)
	me._last_pos = me.global_position
	me.order_move(Vector3(-hx + 14.0, 0, hz + 20.0))
	Engine.time_scale = 4.0
	await get_tree().create_timer(3.0 / 4.0, true, false, true).timeout
	Engine.time_scale = 1.0
	cam.look_at_from_position(Vector3(-hx + 26.0, 30, hz + 22.0), Vector3(-hx + 4.0, 0, 0.0), Vector3.UP)
	await _frames(10)
	await _shot("edge.png")
	var p := me.global_position
	cam.look_at_from_position(p + Vector3(-8.0, 5.0, -9.0), p + Vector3(1.0, 0.6, 1.5), Vector3.UP)
	await _frames(10)
	await _shot("rim_closeup.png")
	# The red fountain: its pad inside the end wall, the base plaza round it.
	var rf: Vector3 = Game.map_info[Game.TEAM_RED]["fountain"]
	cam.look_at_from_position(rf + Vector3(-16.0, 22.0, 18.0), rf + Vector3(1.0, 0, 0), Vector3.UP)
	await _frames(10)
	await _shot("fountain.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
