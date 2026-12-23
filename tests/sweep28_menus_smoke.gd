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
