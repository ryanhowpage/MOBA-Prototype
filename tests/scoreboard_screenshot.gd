extends Node
## Screenshots the Tab scoreboard and the top bar mid-match, to check the
## team gold totals and layout at a given window size (needs a display, not
## --headless):
##   godot --path . --resolution 1600x900 res://tests/scoreboard_screenshot.tscn -- /tmp/shots [size]
## `size` is champions per team (default 5, Relay Prime), or "3v3v3" for
## three teams on The Delta. Saves scoreboard_<mode>_<w>x<h>.png into the
## folder given.

var _dir := "user://"
var _size := 5
var _three := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	if args.size() > 1:
		_three = args[1] == "3v3v3"
		_size = 3 if _three else int(args[1])
	_start.call_deferred()


func _start() -> void:
	# Keep this node alive through the scene change.
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	setup.mode = MatchSetup.Mode.THREE_TEAMS if _three else MatchSetup.Mode.CLASSIC
	Game.picked_team_size = _size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	Engine.time_scale = 8.0
	await get_tree().create_timer(120.0 / 8.0, true, false, true).timeout
	Engine.time_scale = 1.0
	# Uneven gold and a few items, so totals and the lead have something to show.
	var i := 0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			u.gold += 350 + i * 517 + (1800 if u.team == Game.TEAM_GREEN else 0)
			# A kill streak bounty on a few rows, to check the badge fits.
			if i % 3 == 0:
				u.bounty = BountyRules.get_rules().bounty_for(2 + i)
			i += 1
	Input.action_press("scoreboard")
	await _frames(10)
	var vs := get_viewport().get_visible_rect().size
	var mode := "3v3v3" if _three else "%dv%d" % [_size, _size]
	await _shot("scoreboard_%s_%dx%d.png" % [mode, int(vs.x), int(vs.y)])
	Input.action_release("scoreboard")
	get_tree().quit()


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
