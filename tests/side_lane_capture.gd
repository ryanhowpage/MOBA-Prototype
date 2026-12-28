extends Node
## Screenshots of The Delta's side lane for review (needs a display, not --headless):
##   godot --path . res://tests/side_lane_capture.tscn -- /tmp/shots
## Knocks red out and saves overview.png (the whole triangle), base.png (the
## waves meeting in red's base) and minimap.png.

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
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(2)
	var red_core = Game.map_info[Game.TEAM_RED]["core"]
	var spot: Vector3 = red_core.global_position
	red_core.die(Game.player)
	# Two waves already close to red's base, so they meet there at once.
	var side := Game.side_lane()
	var main := get_tree().current_scene
	for li in 3:
		if Game.lanes[li] != side:
			continue
		for t in [Game.TEAM_BLUE, Game.TEAM_GREEN]:
			if Game.map_info[t]["minion_spawns"][li] == null:
				continue
			for i in 6:
				main._spawn_minion("melee" if i < 3 else "caster", t, li)
				var m = Game.units.back()
				m.global_position = side.team_point(t, side.length() * 0.5 - 5.0 - i * 1.3) + Vector3(0, 0, m.lane_z)
	await _frames(40)
	Game.vision = null
	var cam: CameraRig = Game.camera
	cam.follow = null
	cam.locked = false
	cam.set_process(false)
	cam.far = 500.0
	cam.look_at_from_position(spot + Vector3(-4, 34, 22), spot + Vector3(-4, 0, -2), Vector3.UP)
	await _frames(6)
	await _shot("base.png")
	var map: Minimap = get_tree().root.find_children("*", "Minimap", true, false)[0]
	var r := map.get_global_rect()
	get_viewport().get_texture().get_image().get_region(Rect2i(r)).save_png(_dir.path_join("minimap.png"))
	cam.look_at_from_position(Vector3(0, 165, 45), Vector3(0, 0, -2), Vector3.UP)
	await _frames(6)
	await _shot("overview.png")
	setup.mode = MatchSetup.Mode.CLASSIC
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("saved ", file)
