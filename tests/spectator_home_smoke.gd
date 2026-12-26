extends Node
## Smoke test for the Spectator app's home screen (ui/spectator_home.gd),
## against a server that has just recorded a match and shares it:
##   godot --headless --path . res://tests/quick_end_server.tscn -- --port=7777 --quick-draft --end-after=20 \
##     --record --replay-dir=/tmp/relay_share --replay-share &
##   godot --headless --path . res://tests/client_smoke.tscn -- --port=7777 --stay=25
##   godot --headless --path . res://tests/spectator_home_smoke.tscn -- --port=7777 --spectator
## It checks: the menu opens the home screen; the match list leaves out ranked
## matches and won't offer another version's; the server's replay is listed with
## its map, downloads, plays as a spectator and leaving it comes back to the
## list, which then has its length and winner; Watch Live opens that server as a
## spectator; a server that isn't there says so.
## With --shots=FOLDER and a display it also saves home.png there.

var _failures := 0
var _port := 0
var _shots := ""


func _ready() -> void:
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			_port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
	tree.create_timer(150.0, true, false, true).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_run()


func _run() -> void:
	_check(SpectatorApp.on(), "--spectator turns the Spectator app on")
	SpectatorHome.match_host = "127.0.0.1"
	SpectatorHome.replay_host = "127.0.0.1"
	SpectatorHome.replay_port = _port
	get_tree().change_scene_to_file("res://menu.tscn")
	if not await _until(func() -> bool: return _home() != null, 10.0):
		_check(false, "the menu opens the Spectator home")
		_finish()
		return
	await _match_list()
	await _replay()
	await _live()
	_finish()


func _match_list() -> void:
	var home := _home()
	var ours := {"port": _port, "name": "Match 1", "phase": "match", "map": "prime", "team_size": 5, "players": 1,
		"max_players": 10, "spectators": 0, "protocol": DedicatedServer.PROTOCOL_VERSION, "event_match": ""}
	home._http.cancel_request()
	home._next_look = 1000.0
	home.show_matches([ours, ours.merged({"port": 7781, "name": "Old", "protocol": 1}, true),
		ours.merged({"port": 7782, "event_match": RankedMatch.RANKED}, true),
		ours.merged({"port": 7783, "map": "delta", "team_size": 3, "phase": "draft", "event_match": RankedMatch.UNRANKED}, true), {"port": 1}, "x"])
	var buttons := home._matches.find_children("*", "Button", true, false)
	_check(buttons.size() == 3, "ranked matches and broken rows are left out (%d shown)" % buttons.size())
	_check(buttons[0].text == "Watch Live" and not buttons[0].disabled, "a match on this version can be watched")
	_check(buttons[1].disabled, "a match on another version can't")
	_check(_text(home._matches).contains("shown 3 minutes late"), "a queue match says how late it is")
	home.show_matches(null)
	_check(home._matches.get_child_count() == 0 and home._matches_note.text.contains("isn't answering"), "a silent match list says so")
	home.show_matches([ours])
	_check(SpectatorHome.local_time("2026-12-23T21-44-31").contains(":44 ") and SpectatorHome.local_time("nonsense") == "", "replay dates read well")


func _replay() -> void:
	var home := _home()
	if not await _until(func() -> bool: return not home._shared.is_empty(), 8.0):
		_check(false, "the server's replays are listed")
		return
	_check(int(home._shared[0].get("protocol", 0)) == DedicatedServer.PROTOCOL_VERSION and home._shared[0].get("map", "") != "",
		"the server says which version recorded a replay")
	home._shared.append({"name": "replay_2026-01-01T00-00-00_prime.rrep", "bytes": 5, "protocol": 1})
	_check(not home.replay_rows().any(func(r: Dictionary) -> bool: return r.name.contains("2026-01-01")), "replays from another version aren't offered for download")
	var get_it: Button = home._replays.find_children("*", "Button", true, false)[0]
	_check(get_it.text == "Download And Play", "a replay only the server has can be downloaded")
	get_it.pressed.emit()
	_check(home.is_busy() and get_it.disabled, "one download at a time")
	var playing := func() -> bool:
		var world := get_tree().current_scene as ClientWorld
		return world != null and world.net != null and world.net.replaying
	if not await _until(playing, 40.0):
		_check(false, "the replay plays (%s)" % (_home()._status.text if _home() != null else "no home"))
		return
	_check(Game.player == null, "the replay opens as a spectator")
	await get_tree().create_timer(1.0).timeout
	get_tree().current_scene._back_to_menu("")
	if not await _until(func() -> bool: return _home() != null, 20.0):
		_check(false, "leaving a replay comes back to the home screen")
		return
	home = _home()
	_check(await _until(func() -> bool: return _text(home._replays).contains(" won "), 10.0), "the list shows who won (%s)" % _text(home._replays))
	_check(home._replays.find_children("*", "Button", true, false)[0].text == "Play", "the downloaded replay is ready to play")
	if _shots != "":
		home.show_matches([{"port": _port, "name": "Match 1", "phase": "match", "map": "prime", "team_size": 5, "players": 1,
			"max_players": 10, "protocol": DedicatedServer.PROTOCOL_VERSION}, {"port": 7783, "name": "Match 2", "phase": "draft", "map": "delta", "team_size": 3,
			"players": 6, "max_players": 9, "protocol": DedicatedServer.PROTOCOL_VERSION}])
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shots.path_join("home.png"))


func _live() -> void:
	var home := _home()
	home._address.text = "nonsense"
	home._watch_address()
	_check(not home.is_busy() and home._status.text.contains("address and port"), "a bad address is explained")
	home._watch("127.0.0.1", 9, "Nobody")
	_check(home.is_busy() and home._cancel.visible, "connecting can be cancelled")
	home._connect_left = 0.01
	_check(await _until(func() -> bool: return not home.is_busy(), 3.0) and home._status.text.contains("Nobody"), "a server that isn't there says so")
	home._address.text = "127.0.0.1:%d" % _port
	home._watch_address()
	var net := DedicatedServer.instance(get_tree())
	_check(await _until(func() -> bool: return get_tree().current_scene is LobbyScreen or get_tree().current_scene is ClientWorld, 30.0),
		"Watch Live opens the match (%s)" % (home._status.text if is_instance_valid(home) else ""))
	_check(net.spectating, "as a spectator")
	get_tree().current_scene._back_to_menu("Lost Connection To The Server.")
	_check(await _until(func() -> bool: return _home() != null, 20.0) and _home()._status.text.contains("Lost Connection"),
		"leaving it comes back to the home screen, with the reason")


func _home() -> SpectatorHome:
	return get_tree().current_scene as SpectatorHome


func _text(root: Node) -> String:
	return " | ".join(root.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))


func _until(done: Callable, seconds: float) -> bool:
	var until := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < until:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	DedicatedServer.instance(get_tree()).leave()
	get_tree().quit(1 if _failures > 0 else 0)
