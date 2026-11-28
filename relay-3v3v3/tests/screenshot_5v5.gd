extends Node
## Takes screenshots of the 5v5 map for review (needs a display, not --headless):
##   godot --path . res://tests/screenshot_5v5.tscn -- /tmp/shots
## Saves base.png (start), lane.png (first lane fight), jungle.png (a camp)
## and overview.png (camera pulled far back) into the folder given.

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
	await _frames(20)
	await _shot("base.png")
	Engine.time_scale = 6.0
	await get_tree().create_timer(40.0 / 6.0, true, false, true).timeout
	Engine.time_scale = 1.0
	# Follow a blue bot in the middle lane.
	var mid: Lane = Game.lanes[1]
	for u in Game.units:
		if is_instance_valid(u) and u is Minion and u.team == Game.TEAM_BLUE and u.lane == mid:
			Game.player.global_position = u.global_position
			Game.player._last_pos = u.global_position
			break
	await _frames(20)
	await _shot("lane.png")
	Engine.time_scale = 6.0
	await get_tree().create_timer(55.0 / 6.0, true, false, true).timeout
	Engine.time_scale = 1.0
	var camp: JungleCamp = Game.map_info["camps"][6]
	Game.player.global_position = camp.global_position + Vector3(3, 0, 3)
	Game.player._last_pos = Game.player.global_position
	await _frames(20)
	await _shot("jungle.png")
	# The Relay gate in its pit, then a fight in the arena.
	var ts: TeamSystems = Game.team_systems
	ts.drone_packs_spawned = 2
	Game.player.global_position = ts.gate_exit_point(Game.TEAM_BLUE)
	Game.player._last_pos = Game.player.global_position
	await _frames(20)
	await _shot("relay_gate.png")
	Game.pool.gold[Game.TEAM_BLUE] = 1000.0
	ts._finish_enter(Game.player)
	await _frames(40)
	await _shot("arena.png")
	var cam: CameraRig = Game.camera
	cam.follow = null
	cam.locked = false
	cam._focus = Vector3.ZERO
	cam.zoom = 1.0
	cam.position = Vector3(0, 150, 60)
	cam.set_process(false)
	cam.look_at_from_position(Vector3(0, 150, 60), Vector3.ZERO, Vector3.UP)
	cam.far = 500.0
	Game.vision = null
	await _frames(10)
	await _shot("overview.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
