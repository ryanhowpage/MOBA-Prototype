extends Node
## Screenshots the fog of war from above in a 5v5, to check that sight
## follows the terrain: walls and rocks cast shadows, static clouds stay
## fogged unless you stand in them. Needs a display (not --headless), e.g.:
##   xvfb-run -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 \
##     --resolution 1600x1000 res://tests/fog_screenshot.tscn -- /tmp/shots
## Saves fog_jungle.png (blue's west jungle) and fog_lane.png (the top lane
## wall and its cloud) into the folder given. Add `dark` after the folder to
## draw the fog nearly black, which makes the shadows easy to check.

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	var main := get_tree().current_scene
	for n in main.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
		elif n is CanvasLayer:
			n.visible = false
		elif n is FogOverlay and "dark" in OS.get_cmdline_user_args():
			n.fog_alpha = 0.95
	var me: Champion = Game.player
	var blues := []
	var reds := []
	for u in Game.units:
		if u is Champion:
			(blues if u.team == me.team else reds).append(u)
		if u is Minion:
			u.die(null)
	for u in Game.units:
		if u is Champion or u is Minion:
			u.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	cam.fov = 50.0
	main.add_child(cam)
	cam.make_current()

	# Jungle: you by a rock between camps, an ally at the corridor cloud,
	# enemies behind rocks and in clouds.
	_put(me, Vector3(-33.0, 0, -4.0))
	_put(blues[1], Vector3(-25.0, 0, -14.5))
	_put(blues[2], Vector3(-44.0, 0, 10.0))
	_put(reds[0], Vector3(-29.0, 0, -10.0))
	_put(reds[1], Vector3(-38.5, 0, 1.0))
	_put(reds[2], Vector3(-13.0, 0, -6.0))
	for i in range(3, blues.size()):
		_put(blues[i], Vector3(-55, 0, 55))
	for i in range(3, reds.size()):
		_put(reds[i], Vector3(55, 0, -55))
	cam.global_position = Vector3(-30.0, 34.0, 4.0)
	cam.look_at(Vector3(-30.0, 0, -4.0))
	await _frames(20)
	_shot("fog_jungle.png")

	# Top lane: you in the lane beside the wall, an enemy in the lane cloud
	# and one behind the wall in the jungle.
	_put(me, Vector3(-47.0, 0, -9.0))
	_put(blues[1], Vector3(-55, 0, 55))
	_put(blues[2], Vector3(-55, 0, 54))
	_put(reds[0], Vector3(-44.0, 0, -1.0))
	_put(reds[1], Vector3(-38.0, 0, -9.0))
	_put(reds[2], Vector3(55, 0, -54))
	cam.global_position = Vector3(-44.0, 26.0, 2.0)
	cam.look_at(Vector3(-44.0, 0, -6.0))
	await _frames(20)
	_shot("fog_lane.png")
	get_tree().quit()


func _put(u, at: Vector3) -> void:
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	if "_last_pos" in u:
		u._last_pos = u.global_position


func _shot(file: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var path := _dir.path_join(file)
	img.save_png(path)
	print("saved ", path)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
