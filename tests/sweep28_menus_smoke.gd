extends Node
## Isolated menu and results regressions. No match or service needed.

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	_failures += int(not ok)


func _run() -> void:
	await _hover()
	await _report()
	await _drag()
	await _summary()
	await _payout()
	await _short_match()
	await _guest()
	await _offline()
	await _reset()
	get_tree().quit(_failures)


class HoverNet extends DedicatedServer:
	var hovers := []

	func send_hover(path: String) -> void:
		hovers.append(path)


func _hover() -> void:
	var net := HoverNet.new()
	var lobby := LobbyScreen.new()
	lobby.net = net
	net.voyager_locks = {"locked": true}
	net.draft_state = {"phase": Draft.PHASE_PICK}
	lobby._send_hover("open")
	lobby._send_hover("locked")
	net.draft_state.phase = Draft.PHASE_BAN
	lobby._send_hover("locked")
	_check(net.hovers == ["open", "", "locked"], "W23: locked selection clears the pick hover but can still be banned")
	lobby.free()
	net.free()


class InputWorld extends ClientWorld:
	func _ready() -> void:
		pass

	func _exit_tree() -> void:
		pass


func _report() -> void:
	var world := InputWorld.new()
	add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	var note := TextEdit.new()
	add_child(note)
	note.grab_focus()
	Game.game_over = true
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.keycode = KEY_R
	key.unicode = 114
	key.pressed = true
	get_viewport().push_input(key)
	_check(note.text == "r", "W24: Restart reaches the report text box")
	Game.game_over = false
	note.free()
	world.free()


func _drag() -> void:
	var cam := CameraRig.new()
	add_child(cam)
	var edit := LineEdit.new()
	add_child(edit)
	edit.grab_focus()
	var events := InputMap.action_get_events("camera_drag")
	InputMap.action_erase_events("camera_drag")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_K
	InputMap.action_add_event("camera_drag", key)
	Input.action_press("camera_drag")
	_check(cam._player_pan(0.01) == null and not cam._panning() and cam._drag_last == null, "W38: typing suppresses keyboard drag")
	edit.release_focus()
	_check(cam._player_pan(0.01) != null, "drag still works outside a text field")
	Input.action_release("camera_drag")
	InputMap.action_erase_events("camera_drag")
	for event in events:
		InputMap.action_add_event("camera_drag", event)
	edit.free()
	cam.free()


func _summary() -> void:
	var table := MatchTable.new()
	_check(table.has_method("_team_totals") and table.call("_team_totals", 1, 9.0, 1) == "1 kill   ·   9 gold   ·   1 tower takedown" and table.call("_team_totals", 0, 9.0, 2) == "0 kills   ·   9 gold   ·   2 tower takedowns", "W44: singular and plural team totals")
	table.free()


var _service := TCPServer.new()
var _socket: StreamPeerTCP
var _request := ""
var _answers := []


func _process(_delta: float) -> void:
	if _answers.is_empty():
		return
	if _socket == null and _service.is_connection_available():
		_socket = _service.take_connection()
		_request = ""
	if _socket == null:
		return
	_socket.poll()
	_request += _socket.get_utf8_string(_socket.get_available_bytes())
	if "\r\n\r\n" not in _request:
		return
	var body := JSON.stringify(_answers.pop_front()).to_utf8_buffer()
	var header := "HTTP/1.1 200 OK\r\nConnection: close\r\nContent-Length: %d\r\n\r\n" % body.size()
	_socket.put_data(header.to_utf8_buffer() + body)
	_socket = null


func _payout() -> void:
	_check(_service.listen(0, "127.0.0.1") == OK, "local progress fixture starts")
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:%d" % _service.get_local_port())
	preload("res://tests/voyager_unlock_screenshot.gd").sign_in()
	for id in ["A", "B"]:
		var reply := AccountProgress.current().duplicate(true)
		reply.last.match_id = id
		_answers.append(reply)
	var payout := await AccountProgress.after_match(self, "B")
	_check(payout.get("match_id") == "B", "W19: wait through A's late payout for match B")
	_answers.clear()
	_service.stop()
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")


func _short_match() -> void:
	var screen := PostGameScreen.new()
	add_child(screen)
	screen.match_seconds = 479
	screen.follow_account("short")
	_check(screen._xp_phase == "short", "W43: short matches explain XP immediately")
	screen.match_seconds = 480
	screen.follow_account("long")
	_check(screen._xp_phase == "wait", "W43: eligible results start by waiting")
	if "_xp_until" in screen:
		screen.set("_xp_until", 1)
	screen._process(0.1)
	_check(screen._xp_phase == "none", "W43: the wait message ends before results close")
	screen.free()


func _guest() -> void:
	AccountSession._token = ""
	var profile := ProfileScreen.new()
	add_child(profile)
	_check("when one is running" in profile._season.get_child(0).text, "W45: a guest is not promised an active season")
	profile.free()


func _offline() -> void:
	preload("res://tests/voyager_unlock_screenshot.gd").sign_in()
	var fresh := AccountProgress.current()
	_answers = [{}, {}, fresh, fresh]
	_check(_service.listen(0, "127.0.0.1") == OK, "retry fixture starts")
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:%d" % _service.get_local_port())
	AccountProgress.state = {}
	var profile := ProfileScreen.new()
	add_child(profile)
	var collection := CollectionScreen.new()
	add_child(collection)
	collection.open(CollectionScreen.STYLES)
	var styles := collection.page(CollectionScreen.STYLES) as StylesPage
	_check(not profile._level_row.visible and profile._missions.get_child(0).text == "Loading…" and styles._styles.get_child(0).text == "Loading…", "W41: loading without a fake level or sign-in prompts")
	await get_tree().create_timer(2.0).timeout
	var retry := "The account service didn't answer. Trying again…"
	_check(profile._missions.get_child(0).text == retry and styles._styles.get_child(0).text == retry, "W41: failed requests explain the retry")
	var sent := AccountProgress._sent
	await get_tree().create_timer(5.5).timeout
	_check(AccountProgress._sent >= sent + 2 and _answers.is_empty() and profile._level_row.visible, "W41: both visible screens retry")
	_service.stop()
	_answers.clear()
	collection.free()
	profile.free()


func _reset() -> void:
	preload("res://tests/voyager_unlock_screenshot.gd").sign_in()
	var state := AccountProgress.current()
	var boundary := Time.get_unix_time_from_system() + 1.5
	state.missions.day_ends = boundary
	state.season.chapters[2].opens = boundary
	var fresh := state.duplicate(true)
	fresh.missions.day_ends += 86400
	fresh.missions.daily[0].text = "New Daily"
	# The PC reaches reset slightly before the service. The first refresh
	# still returns yesterday's missions and the same expired deadline.
	_answers = [state, state, fresh]
	_check(_service.listen(0, "127.0.0.1") == OK, "profile fixture starts")
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:%d" % _service.get_local_port())
	var profile := ProfileScreen.new()
	profile._chapter = 2
	add_child(profile)
	await get_tree().create_timer(2.5).timeout
	_check(_answers.size() == 1, "W33: only one immediate refresh for simultaneous resets")
	await get_tree().create_timer(5.5).timeout
	_check(_answers.is_empty() and AccountProgress.current().missions.daily[0].text == "New Daily", "W33: retry a stale reset until the service catches up")
	_check("Opens in" not in profile._missions.get_child(2).get_child(3).text, "W33: newly open chapter")
	profile.free()
	_service.stop()
	_answers.clear()
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")
