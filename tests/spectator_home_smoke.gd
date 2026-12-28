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
## list, which then has its length and winner; Delete and Delete All ask, then
## remove the files here and nothing else; Watch Live opens that server as a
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
	await _pages()
	await _replay()
	if _home() != null:
		await _delete()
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


func _pages() -> void:
	var home := _home()
	_check(home._tabs[SpectatorHome.LIVE].text == "Live Matches (1)", "the tab counts the matches (%s)" % home._tabs[SpectatorHome.LIVE].text)
	home._set_up.pressed.emit()
	_check(home._obs_on.is_visible_in_tree() and not home._matches.is_visible_in_tree(), "Change Setup opens the OBS and tournament settings")
	home._tabs[SpectatorHome.REPLAYS].pressed.emit()
	_check(home._replays.is_visible_in_tree() and not home._obs_on.is_visible_in_tree(), "Replays has a tab")
	await get_tree().process_frame
	await get_tree().process_frame
	var key := PacketPeerUDP.new()
	key.set_dest_address(CasterDeck.HOST, CasterDeck.port)
	_check(home._ready_deck.note.text.begins_with("Not found"), "no Stream Deck yet")
	key.put_packet("{}".to_utf8_buffer())
	await get_tree().create_timer(0.3).timeout
	_check(home._ready_deck.note.text == "Connected", "a Stream Deck that asks is found")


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
	_check(_row_button(home, "Play") != null, "the downloaded replay is ready to play")
	if _shots != "":
		home.show_matches([{"port": _port, "name": "Match 1", "phase": "match", "map": "prime", "team_size": 5, "players": 1,
			"max_players": 10, "protocol": DedicatedServer.PROTOCOL_VERSION}, {"port": 7783, "name": "Match 2", "phase": "draft", "map": "delta", "team_size": 3,
			"players": 6, "max_players": 9, "protocol": DedicatedServer.PROTOCOL_VERSION}])
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shots.path_join("home.png"))


## Deletes the replay that _replay downloaded, then a pile of them.
func _delete() -> void:
	var home := _home()
	var dir := SpectatorHome.REPLAY_DIR
	var files := ReplayRecorder.list(dir)
	_check(files.size() == 1 and home._delete_all.visible, "one replay is saved here")
	await _until(func() -> bool: return not home._shared.is_empty(), 8.0)
	var bytes := FileAccess.get_file_as_bytes(files[0].path)
	_row_button(home, "Delete").pressed.emit()
	var prompt := home.get_node_or_null("DeletePrompt") as DeleteReplaysPrompt
	_check(prompt != null and prompt.message.contains("download it again"), "deleting asks first and says the server has it too")
	await _shoot("delete_one.png")
	prompt.find_child("Keep", true, false).pressed.emit()
	await get_tree().process_frame
	_check(home.get_node_or_null("DeletePrompt") == null and FileAccess.file_exists(files[0].path), "Keep changes nothing")
	_row_button(home, "Delete").pressed.emit()
	home.get_node("DeletePrompt").find_child("Delete", true, false).pressed.emit()
	await get_tree().process_frame
	_check(not FileAccess.file_exists(files[0].path) and home._status.text == "Replay deleted.", "Delete removes the file (%s)" % home._status.text)
	_check(_row_button(home, "Download And Play") != null and _row_button(home, "Delete") == null and not home._delete_all.visible,
		"what the server has is offered again, with nothing left to delete")
	# More than the list shows, one of them unreadable, while they're being read.
	var names: Array = range(SpectatorHome.MAX_REPLAYS + 3).map(func(i: int) -> String: return "replay_2026-12-01T10-00-%02d_prime.rrep" % i)
	for n in names:
		var f := FileAccess.open(dir.path_join(n), FileAccess.WRITE)
		f.store_buffer(bytes if n != names[1] else "junk junk junk".to_utf8_buffer())
		f.close()
	FileAccess.open(dir.path_join("notes.txt"), FileAccess.WRITE).store_string("mine")
	home._look_for_replays()
	home._delete_all.pressed.emit()
	prompt = home.get_node_or_null("DeletePrompt")
	_check(prompt != null and prompt.message.contains("all %d replays" % names.size()), "Delete All says how many")
	await _shoot("delete_all.png")
	prompt.find_child("DeleteAll", true, false).pressed.emit()
	_check(prompt._label.text.begins_with("Deleting"), "a long delete says it's working")
	await _until(func() -> bool: return home.get_node_or_null("DeletePrompt") == null, 20.0)
	_check(ReplayRecorder.list(dir).is_empty() and home._status.text.begins_with("%d replays" % names.size()), "Delete All removes every one (%s)" % home._status.text)
	_check(FileAccess.file_exists(dir.path_join("notes.txt")), "other files in the folder stay")
	_check(not ReplayRecorder.move_to_trash(dir.path_join("notes.txt")), "only replay files can be deleted")
	_check(ReplayRecorder.move_to_trash(dir.path_join("gone.rrep")), "a replay that is already gone counts as deleted")
	home._ask([{"path": dir.path_join("notes.txt"), "name": "notes.txt", "bytes": 1}], "?")
	home.get_node("DeletePrompt").find_child("Delete", true, false).pressed.emit()
	await get_tree().process_frame
	_check(home._status.text.contains("couldn't be deleted"), "a file that won't go is explained")
	DirAccess.remove_absolute(dir.path_join("notes.txt"))


func _row_button(home: SpectatorHome, text: String) -> Button:
	for b: Button in home._replays.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func _shoot(file: String) -> void:
	if _shots == "":
		return
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join(file))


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
