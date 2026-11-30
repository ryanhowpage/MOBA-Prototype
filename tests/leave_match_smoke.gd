extends Node
## Headless test for leaving a match from the Esc menu (ui/leave_prompt.gd):
##   godot --headless --path . res://tests/leave_match_smoke.tscn
## Add `-- --port=N` with a server running to check the same online:
##   godot --headless --path . res://net/server.tscn -- --port=N --quick-draft &
## Checks, offline and online: Esc opens the box with Leave Match, Quit to
## Desktop and Stay; Esc again closes it; when the main menu can't be loaded
## (the game's files were replaced mid-match), Leave Match keeps you in the
## match (still connected online, so you can keep playing) and the box says
## why, hides Leave Match and offers Quit to Desktop; clicking Leave Match
## normally goes back to the main menu (online: disconnected).
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _net: DedicatedServer


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().root.size = Vector2i(1600, 900)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	var port := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	await _run_offline()
	if port > 0:
		await _run_online(port)
	_finish()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(1)


func _click(b: Button) -> void:
	var c := b.get_global_rect().get_center()
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = c
		e.global_position = c
		e.button_mask = 1 if pressed else 0
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(1)


func _prompt(world: Node) -> LeavePrompt:
	if world == null or not is_instance_valid(world):
		return null
	for c in world.get_children():
		if c is LeavePrompt and not c.is_queued_for_deletion():
			return c
	return null


func _scene() -> String:
	var s = get_tree().current_scene
	return s.scene_file_path if s != null else ""


## The Esc box in `world`: buttons, closing, a failed leave, then a real one.
func _exercise(world: Node, label: String) -> void:
	await _key(KEY_ESCAPE)
	var p := _prompt(world)
	_check(p != null, "%s: Esc opens the leave box" % label)
	if p == null:
		return
	await _frames(2)
	var leave: Button = p.find_child("LeaveMatch", true, false)
	var quit: Button = p.find_child("QuitToDesktop", true, false)
	var stay: Button = p.find_child("Stay", true, false)
	_check(leave != null and quit != null and stay != null, "%s: it has Leave Match, Quit to Desktop and Stay" % label)
	await _key(KEY_ESCAPE)
	await _frames(1)
	_check(_prompt(world) == null, "%s: Esc closes it again" % label)

	# The build changed on disk: the menu can't be loaded.
	LeavePrompt.menu_path = "res://missing_menu_for_test.tscn"
	await _key(KEY_ESCAPE)
	p = _prompt(world)
	await _frames(2)
	await _click(p.find_child("LeaveMatch", true, false))
	await _frames(5)
	_check(is_instance_valid(world) and get_tree().current_scene == world, "%s: a menu that won't load keeps you in the match" % label)
	p = _prompt(world)
	_check(p != null and not (p.find_child("LeaveMatch", true, false) as Button).visible \
		and (p.find_child("QuitToDesktop", true, false) as Button).visible \
		and "Quit To Desktop" in p._label.text, "%s: the box says why and offers Quit to Desktop" % label)
	if _net != null:
		_check(_net.is_client(), "%s: you are still connected, so you can keep playing" % label)
	if p != null:
		await _key(KEY_ESCAPE)
	LeavePrompt.menu_path = "res://menu.tscn"

	await _key(KEY_ESCAPE)
	p = _prompt(world)
	await _frames(2)
	await _click(p.find_child("LeaveMatch", true, false))
	await _wait(0.5)
	_check(_scene() == "res://menu.tscn", "%s: Leave Match goes back to the main menu (%s)" % [label, _scene()])
	if _net != null:
		_check(not _net.is_client(), "%s: and disconnects from the server" % label)


func _run_offline() -> void:
	print("\n== Offline")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	await _exercise(get_tree().current_scene, "offline")


func _run_online(port: int) -> void:
	print("\n== Online")
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	add_child(pilot)
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	if _net.my_champ_id == 0:
		_check(false, "the server gave us a Voyager")
		return
	get_tree().change_scene_to_file("res://net/client.tscn")
	await _wait(1.5)
	await _exercise(get_tree().current_scene, "online")
