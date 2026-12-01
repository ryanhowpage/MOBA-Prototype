extends Node
## Takes screenshots of Relay Prime's boundary wall and the Relay gate arena
## for review (needs a display, not --headless):
##   godot --path . res://tests/relay_prime_walls_capture.tscn -- C:/shots
## Saves overview.png (the whole deck from high up), edge.png (a corner of the
## map edge), rim_closeup.png (the rim wall up close, with a Voyager pressed
## against it), relay_pit.png (the Relay gate pit on the map) and arena.png
## (the Relay gate arena's floor and edge) into the folder given.

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(30)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	Game.vision = null
	var h: float = Game.map_half.x
	var cam: CameraRig = Game.camera
	cam.follow = null
	cam.locked = false
	cam.set_process(false)
	cam.far = 600.0

	cam.look_at_from_position(Vector3(0, 190, 60), Vector3(0, 0, -4), Vector3.UP)
	await _frames(10)
	await _shot("overview.png")

	# Walk the player off the side of the map, past the bottom lane (it stops at the wall).
	var me: Champion = Game.player
	me.global_position = Vector3(h - 8.0, 0, 8.0)
	me._last_pos = me.global_position
	me.order_move(Vector3(h + 20.0, 0, 10.0))
	Engine.time_scale = 4.0
	await get_tree().create_timer(3.0 / 4.0, true, false, true).timeout
	Engine.time_scale = 1.0
	cam.look_at_from_position(Vector3(h - 30.0, 30, 34.0), Vector3(h - 2.0, 0, 8.0), Vector3.UP)
	await _frames(10)
	await _shot("edge.png")
	var p := me.global_position
	cam.look_at_from_position(p + Vector3(-9.0, 5.0, 8.0), p + Vector3(1.5, 0.6, -0.5), Vector3.UP)
	await _frames(10)
	await _shot("rim_closeup.png")

	var relay: Vector3 = Game.map_info["pits"]["relay"]
	cam.look_at_from_position(relay + Vector3(0, 20, 15), relay, Vector3.UP)
	await _frames(10)
	await _shot("relay_pit.png")

	var ts: TeamSystems = Game.team_systems
	if ts != null and ts.arena != null:
		var c: Vector3 = ts.arena.center
		ts.drone_packs_spawned = 2
		Game.pool.gold[Game.TEAM_BLUE] = 1000.0
		ts._finish_enter(me)
		await _frames(20)
		cam.look_at_from_position(c + Vector3(0, 30, 24), c, Vector3.UP)
		await _frames(10)
		await _shot("arena.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
