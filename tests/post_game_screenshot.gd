extends Node
## Screenshots the post-game screen after a short bot match (needs a display,
## not --headless):
##   godot --path . --resolution 1280x720 res://tests/post_game_screenshot.tscn -- /tmp/shots 5 90
## Arguments: output folder, champions per team (default 5), match seconds the
## bots play at 4x speed before the match is ended (default 90). Saves
## post_game_<size>v<size>.png and post_game_<size>v<size>_tab.png (Tab held).

var _dir := "user://"
var _size := 5
var _seconds := 90.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	if args.size() > 1:
		_size = args[1].to_int()
	if args.size() > 2:
		_seconds = args[2].to_float()
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = _size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	Engine.time_scale = 4.0
	while Game.match_time < _seconds:
		await _frames(10)
	Engine.time_scale = 1.0
	Game.end_match(Game.TEAM_BLUE)
	await _frames(10)
	var tag := "post_game_%dv%d" % [_size, _size]
	await _shot(tag + ".png")
	Input.action_press("scoreboard")
	await _frames(5)
	await _shot(tag + "_tab.png")
	Input.action_release("scoreboard")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
