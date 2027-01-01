extends Node
## The end of an online match and of its replay (visuals/match_ending.gd):
##   godot --headless --path . res://tests/quick_end_server.tscn -- --port=7798 --quick-draft --map=prime --team-size=2 --end-after=15 --by-surrender --record --replay-dir=/tmp/ending &
##   godot --headless --path . res://tests/match_ending_online.tscn -- --port=7798 --replay-dir=/tmp/ending
## Checks: red surrenders and its base falls though the server takes the
## buildings away; the winners stand there; the countdown runs on meanwhile;
## the results come up with the Top Plays tab; and the server saves the replay.
## In the replay it plays for a spectator, going back in the middle stops it
## and the base stands again, and a jump past the end shows only the results.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _net: DedicatedServer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	get_window().size = Vector2i(1280, 720)
	MatchEnding.enabled = true
	var port := 0
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--replay-dir="):
			dir = a.get_slice("=", 1)
	get_tree().create_timer(200.0, true, false, true).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	if await _live(port):
		await _replay(dir)
	_finish()


func _check(ok: bool, what: String) -> bool:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
	return ok


func _finish() -> void:
	DedicatedServer.instance(get_tree()).leave()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _until(done: Callable, limit := 20.0) -> bool:
	var end := Time.get_ticks_msec() + limit * 1000.0
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _live(port: int) -> bool:
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	if not _check(await _until(func() -> bool: return _net.my_champ_id != 0, 60.0), "the server gave us a Voyager"):
		return false
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	if not _check(await _until(func() -> bool: return Game.game_over, 90.0), "the match ends"):
		return false
	var e := MatchEnding.playing
	if not _check(e != null and e._fall_at != null and e._fall_at.x > 0.0, "the ending plays at red's base (%s, %s, results in %.0f s)" % [e, e._fall_at if e != null else null, _net.results_time]):
		return false
	var hud: Hud = world._hud
	_check(not hud.visible and hud._post_game == null, "the results wait")
	await _until(func() -> bool: return e._t > MatchEnding.CUT - 0.2)
	var down := get_tree().get_nodes_in_group("structure_debris").size()
	_check(down == e._gone.size() and down > 2, "red's base fell (%d buildings)" % down)
	await _until(func() -> bool: return e._t > MatchEnding.CUT + 0.5)
	_check(e._models.size() == 2 and not e._models.has(null), "both winners stand there")
	_check(await _until(func() -> bool: return hud._post_game != null, 10.0), "then the results")
	_check(hud._post_game.next_draft_in < _net.results_time - 5.0, "with the server's countdown, not a fresh one (%.0f of %.0f s)" % [hud._post_game.next_draft_in, _net.results_time])
	_check(hud._post_game.plays != null or not _net.top_plays_coming, "and the Top Plays tab")
	_check(Game.camera.current, "the match camera is back")
	pilot.queue_free()
	_net.leave()
	world.queue_free()
	Game.world = null
	await get_tree().process_frame
	return true


func _replay(dir: String) -> void:
	print("\n== Its replay")
	var path := [""]
	var over := [0.0]
	# Saved once the server is empty or goes back to its lobby.
	await _until(func() -> bool:
		for f in ReplayRecorder.list(dir):
			var data := ReplayRecorder.load_file(f.path)
			for m in data.get("messages", []):
				if m[1] == "_match_over":
					path[0] = f.path
					over[0] = float(m[0])
					return true
		return false, 45.0)
	if not _check(path[0] != "" and ReplayPlayer.play(get_tree(), path[0]) == "", "the replay opens"):
		return
	await _until(func() -> bool: return Game.world is ClientWorld and Game.world._started and not get_tree().root.get_node(ReplayPlayer.NODE_NAME).is_landing(), 60.0)
	var player: ReplayPlayer = get_tree().root.get_node(ReplayPlayer.NODE_NAME)
	var hud: SpectatorHud = Game.world._spec_hud
	player.seek(over[0] - 1.0)
	if not _check(await _until(func() -> bool: return MatchEnding.playing != null), "it plays there too"):
		return
	var e := MatchEnding.playing
	_check(hud.match_over() and hud._post_game == null and not hud.visible, "the spectator's results wait")
	await _until(func() -> bool: return e._t > 2.5)
	player.seek(over[0] - 4.0)
	await _until(func() -> bool: return not player.is_landing())
	_check(MatchEnding.playing == null and hud.visible and not hud.match_over() and hud._post_game == null and hud.cam.current, "going back stops it")
	var red := Game.units.filter(func(u) -> bool: return is_instance_valid(u) and u.is_structure and u.team == 1 and (u is Tower or u is CoreStructure))
	_check(not red.is_empty() and red.all(func(u) -> bool: return u.visible), "and red's base stands again (%d)" % red.size())
	_check(await _until(func() -> bool: return MatchEnding.playing != null), "it plays again when the replay gets there")
	player.seek(minf(over[0] + 3.0, player.length()))
	await _until(func() -> bool: return not player.is_landing())
	await get_tree().process_frame
	_check(MatchEnding.playing == null and hud._post_game != null and hud._post_game.is_visible_in_tree(), "a jump past the end shows the results at once")
