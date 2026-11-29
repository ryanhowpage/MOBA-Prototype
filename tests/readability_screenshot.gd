extends Node
## Screenshots the in-match readability cases from QA review 1 (needs a
## display, not --headless):
##   godot --path . res://tests/readability_screenshot.tscn -- /tmp/shots
## Saves xray.png (your Voyager standing behind your own tower: a team-colored
## silhouette shows through it), crowd.png (minions bunched around Voyagers:
## Voyager name plates draw above minion bars) and zoomed_out.png (camera at
## its farthest zoom: plates grow to stay readable) into the folder given.

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	var main := get_tree().current_scene
	for n in main.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var me: Champion = Game.player
	# Behind (north of, away from the camera) the nearest blue tower.
	var tower = null
	for u in Game.units:
		if u is Tower and u.team == me.team and (tower == null or Game.flat_dist(u.global_position, me.global_position) < Game.flat_dist(tower.global_position, me.global_position)):
			tower = u
	_put(me, tower.global_position + Vector3(0, 0, -1.3))
	await _frames(12)
	await _shot("xray.png")
	# Let a wave spawn and walk, then bunch minions around two Voyagers.
	Engine.time_scale = 6.0
	await get_tree().create_timer(40.0 / 6.0, true, false, true).timeout
	Engine.time_scale = 1.0
	var spot := me.global_position + Vector3(6, 0, 0)
	var ally = null
	for u in Game.units:
		if u is Champion and u != me and u.team == me.team:
			ally = u
			break
	_put(me, spot)
	_put(ally, spot + Vector3(1.2, 0, 0.4))
	var placed := 0
	for u in Game.units:
		if u is Minion and u.alive and placed < 10:
			_put(u, spot + Vector3(-1.5 + (placed % 5) * 0.9, 0, 0.6 + (placed / 5) * 0.7))
			placed += 1
	Engine.time_scale = 0.0
	await _frames(6)
	await _shot("crowd.png")
	Game.camera.zoom = 1.5
	await _frames(6)
	await _shot("zoomed_out.png")
	Engine.time_scale = 1.0
	get_tree().quit()


func _put(u, at: Vector3) -> void:
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	if "_last_pos" in u:
		u._last_pos = u.global_position
	if "move_target" in u:
		u.move_target = null


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
