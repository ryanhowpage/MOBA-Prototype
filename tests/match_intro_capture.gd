extends Node
## Films the start of a match (visuals/match_intro.gd). Needs a window:
##   xvfb-run godot --path . --audio-driver Dummy --fixed-fps 30 res://tests/match_intro_capture.tscn -- out=/tmp/intro map=prime
## Options: map=prime|delta|spire, every=N (save every Nth frame, default 1),
## tail=FRAMES of the match afterwards (default 15), from=SECONDS into the intro
## (the match itself is then only as old as the film).

var _out := "/tmp/intro"
var _map := MatchSetup.MAP_PRIME
var _every := 1
var _tail := 15
var _skip := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"out": _out = v
			"map": _map = v
			"every": _every = v.to_int()
			"from": _skip = v.to_float()
			"tail": _tail = v.to_int()
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null
	MatchIntro.enabled = true
	Game.picked_map = _map
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS if _map == MatchSetup.MAP_DELTA else MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 3 if _map == MatchSetup.MAP_DELTA else 1 if _map == MatchSetup.MAP_SPIRE else 5
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	while MatchIntro.playing == null:
		await get_tree().process_frame
	MatchIntro.playing._t = _skip
	var n := 0
	while _tail > 0:
		if MatchIntro.playing == null:
			_tail -= 1
		if n % _every == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [_out, n], 0.92)
		else:
			await get_tree().process_frame
		n += 1
	print("frames: ", n)
	# A software renderer can hang while the game closes.
	OS.kill(OS.get_process_id())
