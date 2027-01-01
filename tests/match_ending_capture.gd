extends Node
## Films the end of a match (visuals/match_ending.gd). Needs a window:
##   xvfb-run godot --path . --audio-driver Dummy --fixed-fps 30 res://tests/match_ending_capture.tscn -- out=/tmp/end map=prime winner=0
## Options: map=prime|delta|spire, winner=TEAM, how=core|surrender,
## every=N (save every Nth frame, default 1), tail=SECONDS of results, off=1 (no ending, to compare).

var _out := "/tmp/end"
var _map := MatchSetup.MAP_PRIME
var _winner := 0
var _how := "core"
var _every := 1
var _tail := 1.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"out": _out = v
			"map": _map = v
			"winner": _winner = v.to_int()
			"how": _how = v
			"every": _every = v.to_int()
			"tail": _tail = v.to_float()
			"off": MatchEnding.enabled = false
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


func _run() -> void:
	get_tree().current_scene = null
	Game.picked_map = _map
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS if _map == MatchSetup.MAP_DELTA else MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 3 if _map == MatchSetup.MAP_DELTA else 1 if _map == MatchSetup.MAP_SPIRE else 5
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 3000:
		await get_tree().process_frame
		if Game.player != null and Game.world != null and Game.world.get("_started"):
			break
	if Game.player == null:
		print("CAPTURE FAIL: the match did not start")
		get_tree().quit(1)
		return
	# Nothing is saved until the end. Needs --fixed-fps.
	RenderingServer.render_loop_enabled = false
	for i in 40:
		await get_tree().process_frame
	var losers := Game.teams().filter(func(t: int) -> bool: return t != _winner)
	# The player stands by the core that falls, as they would.
	var last := _core(losers[-1])
	Game.player.global_position = last.global_position + Vector3(-5 * signf(last.global_position.x), 0, 4)
	for i in 5:
		await get_tree().process_frame
	for t in losers:
		if _how == "surrender" and t == losers[-1]:
			Game.eliminate_team(t, _winner)
		else:
			for u in Game.units.duplicate():
				if is_instance_valid(u) and u is Tower and u.team == t:
					u.die(null)
			await get_tree().process_frame
			_core(t).die(_first(_winner))
	RenderingServer.render_loop_enabled = true
	print("ended: ", Game.game_over, "  ending: ", MatchEnding.playing)
	var n := 0
	var left := roundi(_tail * 30.0)
	while left > 0:
		if MatchEnding.playing == null:
			left -= 1
		RenderingServer.render_loop_enabled = n % _every == 0
		if n % _every == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [_out, n], 0.92)
		else:
			await get_tree().process_frame
		n += 1
	RenderingServer.render_loop_enabled = true
	print("frames: ", n)
	# A software renderer can hang while the game closes.
	OS.kill(OS.get_process_id())


func _core(t: int) -> CoreStructure:
	for u in Game.units:
		if is_instance_valid(u) and u is CoreStructure and u.team == t:
			return u
	return null


func _first(t: int):
	for u in Game.units:
		if is_instance_valid(u) and u is Champion and u.team == t:
			return u
	return null
