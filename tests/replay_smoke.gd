extends Node
## Smoke test for replays. Record one first (a server with --record and a
## player), then play it back with this:
##   godot --headless --path . res://tests/quick_end_server.tscn -- --port=7777 --quick-draft --end-after=25 \
##     --record --replay-dir=/tmp/relay_replays &
##   godot --headless --path . res://tests/client_smoke.tscn -- --port=7777 --stay=30
##   godot --headless --path . res://tests/replay_smoke.tscn -- --replay-dir=/tmp/relay_replays
## It checks: the replays list finds the file; it loads with a header for
## this protocol and timed messages; ReplayPlayer opens the online match
## scene as a spectator (no Voyager of our own, the spectator HUD), puppets
## appear and move as the recording plays, speeding up changes
## Engine.time_scale, nothing is sent to a server, and leaving stops the
## replay and resets the speed.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _dir := "user://replays"


func _ready() -> void:
	var replay := ReplayPlayer.new()
	replay.net = DedicatedServer.new()
	replay.net.replaying = true
	replay.messages = [[0.001, "_welcome", [0, -1, 7]], [1.0, "_welcome", [0, -1, 8]]]
	replay._feed_start()
	_check(replay.net.load_round == 7 and replay._next == 1, "A late welcome loads before the client scene")
	replay.net.free()
	replay.free()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_start.call_deferred()


func _start() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--replay-dir="):
			_dir = a.get_slice("=", 1)
	get_tree().create_timer(60.0, true, false, true).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	var files := ReplayRecorder.list(_dir)
	files = files.filter(func(f): return int(f.bytes) > 0)
	if not _check(not files.is_empty(), "the replays list finds a recording (%d in %s; record one first with a --record server, see this file's header)" % [files.size(), _dir]):
		_finish()
		return
	# The server may already be writing the next match. Its header and
	# even complete chunks can be present before the result is recorded.
	var path := ""
	var data := {}
	for file in files:
		var candidate := ReplayRecorder.load_file(file.path)
		if candidate.get("messages", []).any(func(m): return m[1] == "_match_over"):
			path = file.path
			data = candidate
			break
	if not _check(not path.is_empty(), "found a finished recording"):
		_finish()
		return
	_check(not data.is_empty() and int(data.header.get("protocol", -1)) == DedicatedServer.PROTOCOL_VERSION,
		"it loads with this protocol's header")
	var msgs: Array = data.get("messages", [])
	_check(msgs.size() > 20 and float(msgs[-1][0]) > 5.0,
		"it holds timed messages (%d over %.0f s)" % [msgs.size(), float(msgs[-1][0]) if msgs.size() > 0 else 0.0])
	var methods := {}
	for m in msgs:
		methods[str(m[1])] = true
	_check(methods.has("_lobby") and methods.has("_welcome") and methods.has("_snapshot") and methods.has("_spawn"),
		"it has the lobby, welcome, spawns and snapshots (%s)" % ", ".join(methods.keys()))

	# Keep this test node alive across the scene change: change_scene frees
	# only the current scene.
	get_tree().current_scene = null
	var err := ReplayPlayer.play(get_tree(), path)
	if not _check(err == "", "ReplayPlayer starts (%s)" % err):
		_finish()
		return
	var net := DedicatedServer.instance(get_tree())
	await _until(func(): return get_tree().current_scene != null and get_tree().current_scene.scene_file_path == ReplayPlayer.CLIENT_SCENE, 5.0)
	var peer = net.multiplayer.multiplayer_peer
	_check(net.replaying and (peer == null or peer is OfflineMultiplayerPeer),
		"no connection is open while replaying")
	_check(Game.spectating and net.my_champ_id == 0, "we watch as a spectator with no Voyager")
	await _until(func(): return _puppets().size() > 4, 8.0)
	var ps := _puppets()
	_check(ps.size() > 4, "puppets appear (%d)" % ps.size())
	var hud := get_tree().root.find_children("*", "SpectatorHud", true, false)
	_check(not hud.is_empty(), "the spectator HUD is built")
	var before := {}
	var player: ReplayPlayer = get_tree().root.get_node_or_null(ReplayPlayer.NODE_NAME)
	if player != null and not hud.is_empty():
		var spectator: SpectatorHud = hud[0]
		await _until(func(): return spectator._board.size.y > 0.0, 2.0)
		var board := spectator._board.get_global_rect()
		var strip := player._strip.get_global_rect()
		_check(board.has_area() and strip.has_area() and board.end.y < strip.position.y,
			"scoreboard %s clears the playback controls %s" % [board, strip])
		_check(spectator._help.get_global_rect().end.y <= board.position.y, "spectator help %s stays above the scoreboard %s" % [spectator._help.get_global_rect(), board])
	_press(KEY_BRACKETRIGHT)
	_check(Engine.time_scale > 1.0, "] speeds up (%.1fx)" % Engine.time_scale)
	var moved := await _until(func():
		for u in _puppets():
			if not before.has(u):
				before[u] = u.global_position
			elif Game.flat_dist(u.global_position, before[u]) > 0.5:
				return true
		return false, 20.0)
	_check(moved, "a replay puppet moves from its first observed position")
	await _until(func(): return player != null and player._time > 2.0, 10.0)
	_check(player != null and player._time > 2.0, "the replay clock runs (%.1f s)" % (player._time if player else 0.0))
	_press(KEY_K)
	var t: float = player._time
	await get_tree().create_timer(0.6, true, false, true).timeout
	_check(is_equal_approx(player._time, t), "K pauses the replay")
	player.set_paused(false)
	player._process(player._length - player.time() + 1.0)
	_check(player.is_done() and is_equal_approx(player.time(), player._length), "the elapsed clock stops at the end of the recording")
	var world := get_tree().current_scene as ClientWorld
	if world != null:
		world.leave_match()
	var back := await _until(func(): return get_tree().current_scene is MainMenu, 5.0)
	_check(back and Game.units.is_empty(), "Leaving the replay returns to the menu and unregisters its puppets")
	_check(not net.replaying and get_tree().root.get_node_or_null(ReplayPlayer.NODE_NAME) == null and Engine.time_scale == 1.0,
		"leaving stops the replay and resets the speed")
	_finish()


func _puppets() -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.get("puppet") == true)


func _press(key: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = true
	var player := get_tree().root.get_node_or_null(ReplayPlayer.NODE_NAME)
	if player != null:
		player._unhandled_input(e)


func _until(cond: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func _check(ok: bool, what: String) -> bool:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	print("RESULT: %s (%d failures)" % ["PASS" if _failures == 0 else "FAIL", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
