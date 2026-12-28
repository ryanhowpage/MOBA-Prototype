extends Node
## One-time check: plays a bot match in a published build and writes what
## happened. Autoloaded through an override.cfg next to the exe. Settings come
## from the environment: PLAY_OUT (folder), PLAY_MINUTES.

var _out := OS.get_environment("PLAY_OUT")
var _minutes := maxf(0.2, OS.get_environment("PLAY_MINUTES").to_float())
var _started := 0
var _slow := 0
var _frames := 0
var _worst := 0.0
var _measuring := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _process(delta: float) -> void:
	if _measuring:
		_frames += 1
		_worst = maxf(_worst, delta)
		if delta > 0.034:
			_slow += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(label + ".png"))


func _run() -> void:
	var tree := get_tree()
	while tree.current_scene == null or not tree.current_scene.is_node_ready():
		await tree.process_frame
	await _wait(6.0)
	await _shot("1-menu")
	# By path and by node only: this file isn't part of the game.
	var game := tree.root.get_node("Game")
	var setup = load("res://data/match_setup.tres")
	game.picked_champion = setup.blue_team[0]
	game.picked_team_size = 5
	tree.change_scene_to_file("res://main.tscn")
	await tree.process_frame
	await tree.process_frame
	if game.player == null or game.world == null:
		print("PLAY CHECK FAIL: the match did not start")
		tree.quit(1)
		return
	game.world.add_child(game.world._new_bot(game.player, 0))
	await _wait(12.0)
	await _shot("2-match-start")
	_measuring = true
	_started = Time.get_ticks_msec()
	var next := 60.0
	while Time.get_ticks_msec() - _started < _minutes * 60000.0:
		await _wait(1.0)
		var seconds := (Time.get_ticks_msec() - _started) / 1000.0
		if seconds >= next:
			next += 60.0
			_measuring = false
			await _shot("3-match-%d-min" % roundi(seconds / 60.0))
			await tree.process_frame
			_measuring = true
	_measuring = false
	var elapsed := (Time.get_ticks_msec() - _started) / 1000.0
	var kills := 0
	var levels := []
	for u in game.units:
		if is_instance_valid(u) and "kills" in u:
			levels.append(u.level)
			kills += int(u.kills)
	print("PLAY CHECK OK: match time %.0f s, %d units, levels %s, kills %d, %.0f frames per second, %d of %d frames over 34 ms, longest %.0f ms, renderer %s on %s, %.0f MB memory" % [
		game.match_time, game.units.size(), levels, kills, _frames / elapsed, _slow, _frames, _worst * 1000.0,
		RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name(), OS.get_static_memory_usage() / 1.0e6])
	tree.quit(0)
