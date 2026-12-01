extends Node
## Takes screenshots of The Spire's flank camps and cover blocks for review
## (needs a display, not --headless):
##   godot --path . res://tests/spire_camps_capture.tscn -- C:/shots
## Saves camp_north.png (the north camp's drift jellies up close, with the
## cover blocks behind), flanks.png (the middle of the map from above: both
## camps, the Beacon and the eight cover blocks) and camp_fight.png (a
## Voyager fighting the jellies) into the folder given.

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
	var cam: CameraRig = Game.camera
	cam.follow = null
	cam.locked = false
	cam.set_process(false)
	cam.far = 600.0
	var camps: Array = Game.map_info["camps"]
	for c in camps:
		c._spawn()
	await _frames(20)
	var north: Vector3 = camps[1].global_position if camps[1].global_position.z > 0.0 else camps[0].global_position
	cam.look_at_from_position(north + Vector3(-5.0, 4.5, -6.5), north + Vector3(0, 0.6, 0), Vector3.UP)
	await _frames(10)
	await _shot("camp_north.png")
	cam.look_at_from_position(Vector3(0, 48, 22), Vector3(0, 0, 0), Vector3.UP)
	await _frames(10)
	await _shot("flanks.png")
	var me: Champion = Game.player
	me.global_position = north + Vector3(-2.5, 0, -1.5)
	me._last_pos = me.global_position
	var target = null
	for c in camps:
		if c.global_position.is_equal_approx(north):
			target = c.monsters[0]
	if target != null:
		me.order_attack(target)
	await get_tree().create_timer(2.5).timeout
	cam.look_at_from_position(north + Vector3(-7.0, 6.0, -8.0), north + Vector3(-1.0, 0.6, -0.5), Vector3.UP)
	await _frames(4)
	await _shot("camp_fight.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
