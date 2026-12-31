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
## Engine.time_scale, nothing is sent to a server, jumping back, ahead and
## off the end shows the same units, health and deaths the recording has there
## with sound and speed back to normal, and leaving stops the replay and
## resets the speed.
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
	get_tree().create_timer(120.0, true, false, true).timeout.connect(func() -> void:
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
	var teams := ReplayPlayer.lineups_in(msgs)
	_check(teams.size() >= 2 and teams.all(func(row): return not row.is_empty() and row.all(func(d): return d is ChampionData)),
		"its loading screen knows every team's Voyagers (%s)" % [teams.map(func(row): return row.size())])

	# Keep this test node alive across the scene change: change_scene frees
	# only the current scene.
	get_tree().current_scene = null
	DedicatedServer.instance(get_tree()).match_name = "Upper Final"
	var err := ReplayPlayer.play(get_tree(), path)
	if not _check(err == "", "ReplayPlayer starts (%s)" % err):
		_finish()
		return
	var net := DedicatedServer.instance(get_tree())
	_check(net.match_name.is_empty(), "a replay clears the previous live match name")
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
		var strip := player._bar.get_global_rect()
		_check(board.has_area() and strip.has_area() and board.end.y < strip.position.y,
			"scoreboard %s clears the playback controls %s" % [board, strip])
		_check(spectator._minimap.get_global_rect().end.y <= strip.position.y, "the minimap stays above them too")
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
	await _check_jumps(player)
	player.set_paused(false)
	player._process(player._length - player.time() + 1.0)
	_check(player.is_done() and is_equal_approx(player.time(), player._length), "the elapsed clock stops at the end of the recording")
	_check(Game.game_over, "the match is over at the end of the recording")
	player.set_paused(true)
	player.set_paused(false)
	await _until(func(): return player._landing < 0.0, 10.0)
	_check(not Game.game_over and player.time() < player._start + 5.0, "playing again at the end starts over (%.1f s)" % player.time())
	# Leaving in the middle of a jump while paused.
	player.set_paused(true)
	player.seek(player.length() * 0.6)
	var world := get_tree().current_scene as ClientWorld
	if world != null:
		world.leave_match()
	var back := await _until(func(): return get_tree().current_scene is MainMenu, 5.0)
	_check(back and Game.units.is_empty(), "Leaving the replay returns to the menu and unregisters its puppets")
	_check(not net.replaying and get_tree().root.get_node_or_null(ReplayPlayer.NODE_NAME) == null and Engine.time_scale == 1.0,
		"leaving stops the replay and resets the speed")
	_finish()


## Jumps around the recording and compares the units on screen with it.
func _check_jumps(player: ReplayPlayer) -> void:
	await _until(func(): return player._index.plays != null and player._index._keys.size() >= int(player._length / 10.0) - 1, 10.0)
	player.set_paused(false)
	player.set_speed(2)
	var start := player._start
	var end := player._length
	# Headless runs may start muted.
	var muted := AudioServer.is_bus_mute(0)
	var kept := _puppets().filter(func(u): return u is Champion)
	for t in [end * 0.8, start + 4.0, end * 0.5, end * 0.5 - 1.0, start - 5.0, end * 0.7]:
		player.seek(t)
		var used := {}
		for r in player._index.state_at(maxf(start, clampf(t, start, end) - ReplayPlayer.PRE_ROLL)).roster:
			used[r[0]] = r[11].keys()
		_check(kept.all(func(u): return u.seen_spells.keys() == used.get(u.get_meta("net_id"), [])), "only spells used by then are shown")
		var goal := clampf(t, start, end)
		_check(is_equal_approx(player.time(), goal), "a jump to %.1f s aims there (%.1f)" % [t, player.time()])
		# Paused the moment it lands, so the clock can't run on.
		await _until(func(): return player._landing < 0.0, 10.0)
		player.set_paused(true)
		_check(player._time >= goal and player._time < goal + 1.5, "it lands there (%.1f s)" % player._time)
		_check(AudioServer.is_bus_mute(0) == muted, "sound is back as it was")
		_compare(player, "at %.1f s" % player._time)
		player.set_paused(false)
		_check(Engine.time_scale == 1.0, "it plays on at normal speed")
	_check(_puppets().filter(func(u): return u is Champion) == kept, "the Voyagers stay the same ones through every jump")
	# A jump during a jump, and one while paused.
	player.set_paused(true)
	player.seek(end * 0.6)
	player.seek(end * 0.3)
	await _until(func(): return player._landing < 0.0, 10.0)
	_check(player.is_paused() and Engine.time_scale == 0.0 and absf(player._time - end * 0.3) < 1.5 and AudioServer.is_bus_mute(0) == muted,
		"a jump while paused stays paused there (%.1f s)" % player._time)
	_compare(player, "after two jumps in a row")
	_check(await _until(func(): return player._veil.modulate.a <= 0.0, 2.0), "the picture clears up while paused")
	var from := player.time()
	_press(KEY_J)
	_press(KEY_L)
	_check(absf(player.time() - clampf(maxf(start, from - ReplayPlayer.STEP) + ReplayPlayer.STEP, start, end)) < 0.01, "J and L in quick succession count from where the jump goes (%.1f, %.1f)" % [player.time(), from])
	await _until(func(): return player._landing < 0.0, 10.0)
	player.seek(end * 0.3)
	await _until(func(): return player._landing < 0.0, 10.0)
	_press(KEY_L)
	_check(absf(player.time() - end * 0.3 - ReplayPlayer.STEP) < 1.5 or player.time() == end, "L goes ten seconds ahead")
	_press(KEY_J)
	await _until(func(): return player._landing < 0.0, 10.0)
	_check(absf(player._time - end * 0.3) < 2.5, "J goes ten seconds back (%.1f s)" % player._time)


## The units in the world against the recording at this moment.
func _compare(player: ReplayPlayer, when: String) -> void:
	var world := get_tree().current_scene as ClientWorld
	var state := ReplayState.new()
	for i in player._next:
		state.apply(player.messages[i])
	var shown := {}
	for id in world._units:
		if is_instance_valid(world._units[id]) and not world._units[id].is_queued_for_deletion():
			shown[id] = world._units[id]
	var missing := state.units.keys().filter(func(id): return not shown.has(id))
	var extra := shown.keys().filter(func(id): return not state.units.has(id))
	_check(missing.is_empty() and extra.is_empty(), "%s the same %d units are there (missing %s, extra %s)" % [when, state.units.size(), missing, extra])
	var wrong := []
	for id in state.rows:
		var u = shown.get(id)
		if u == null or not state.units.has(id):
			continue
		var row: Array = state.rows[id]
		var alive := int(row[6]) & DedicatedServer.FLAG_ALIVE != 0
		if u.alive != alive or (alive and absf(u.hp - float(row[4])) > 1.0):
			wrong.append([id, u.name, u.alive, alive, u.hp, row[4]])
	_check(wrong.is_empty(), "%s health and deaths match (%s)" % [when, wrong.slice(0, 4)])
	_check(absf(Game.match_time - state.match_seconds) < 1.5, "%s the match clock matches (%.1f, %.1f)" % [when, Game.match_time, state.match_seconds])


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
