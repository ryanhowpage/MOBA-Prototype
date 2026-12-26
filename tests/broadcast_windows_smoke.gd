extends Node
## Smoke test for the Relay Spectator's Broadcast and Control windows
## (ui/spectator_hud.gd, ui/control_window.gd). Start a server with nobody on
## it, then this:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/broadcast_windows_smoke.tscn -- --port=7777 --spectator
## It watches a match of bots and checks: the broadcast carries no hints or
## messages, only the one bar; the server sends every Voyager's cooldowns and
## the objectives; the Control Window follows players, moves to saved cameras
## and saves new ones, passes its keys on, and finds a fight.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ShotFinder.PATH))
	_feed()
	_net = DedicatedServer.instance(get_tree())
	_net.want_spectate = true
	_net.start_client("127.0.0.1", port)
	if not await _until(func() -> bool: return _net.lobby.get("can_watch_bots", false), 15.0):
		_check(false, "the server offers a match of bots")
		return _finish()
	# The welcome swaps the scene: this node has to outlive it.
	reparent(get_tree().root)
	get_tree().current_scene = null
	_net.welcomed.connect(func(_id: int, _team: int) -> void:
		get_tree().change_scene_to_file.call_deferred("res://net/client.tscn"), CONNECT_ONE_SHOT)
	_net.send_start()
	await _until(func() -> bool: return _hud() != null and _hud().voyagers().size() >= 2, 60.0)
	var hud := _hud()
	if hud == null or hud.control == null:
		_check(false, "the match opens with a Control Window")
		return _finish()
	await _windows(hud)
	_finish()


## What goes over the wire comes back as it was.
func _feed() -> void:
	var sent := PackedInt32Array([7, 0, 250, 1200, WatchFeed.UNLEARNED])
	var row: Dictionary = WatchFeed.read_cooldowns(sent, 60.0)[7]
	_check(FollowPanel.cooldown_text(row, "Q", 60.0) == "" and FollowPanel.cooldown_text(row, "W", 60.0) == "3"
		and FollowPanel.cooldown_text(row, "E", 71.5) == "0.5" and FollowPanel.cooldown_text(row, "R", 60.0) == null,
		"ready, waiting and unlearned abilities read right")
	_check(FollowPanel.cooldown_text({}, "Q", 60.0) == null, "an ability nothing is known about doesn't read as ready")
	var state := ReplayState.new()
	state.apply([1.0, "_watch", [{"match_time": 60.0, "cooldowns": sent, "objectives": [["Salvage Drones", 90.0]]}]])
	state.apply([1.1, "_watch", [{"match_time": 60.2}]])
	_check(state.watch.match_time == 60.2 and state.watch.get("cooldowns_at", 0.0) == 60.0 and state.watch.get("cooldowns") == sent
		and state.watch.get("objectives", []).size() == 1, "a jump in a replay keeps the newest cooldowns and objectives")
	_check(ObjectiveBoard.state_text(["Salvage Drones", 0.0], 50.0) == "Up" and ObjectiveBoard.state_text(["Relay Leviathan", 125.0], 60.0) == "1:05",
		"an objective is up or counts down")


func _windows(hud: SpectatorHud) -> void:
	var world: ClientWorld = hud.get_parent()
	_check(not hud._help.visible and not hud._status.visible and not hud._top.visible and hud._stream is BroadcastBar,
		"the broadcast has one bar and no hints")
	_check(await _until(func() -> bool: return world.watch_cooldowns.size() == hud.voyagers().size(), 10.0),
		"every Voyager's cooldowns arrive (%d)" % world.watch_cooldowns.size())
	var row: Dictionary = world.watch_cooldowns.get(hud.voyagers()[0].get_meta("net_id"), {})
	_check(row.size() == 4 and (row.R != WatchFeed.UNLEARNED) == hud.voyagers()[0].data.free_ult_rank, "the ultimate matches its starting rank (%s)" % [row])
	_check(world.watch_objectives.size() >= 2, "the objectives arrive (%s)" % [world.watch_objectives])

	var control := hud.control
	hud.notice("Only for the caster")
	_check(control._said.text == "Only for the caster", "messages go to the Control Window")
	await _until(func() -> bool: return control._rows.size() >= 2, 5.0)
	control._rows[1].pressed.emit()
	_check(hud.following == hud.voyagers()[1], "a click on a player follows them")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(hud._follow_panel.visible and hud._follow_panel.champ == hud.following, "their panel shows")

	var cameras := ShotFinder.cameras()
	_check(cameras.size() == ShotFinder.COUNT, "the map has four cameras (%s)" % ", ".join(cameras.map(func(c: Dictionary) -> String: return c.name)))
	_key(control, KEY_F3)
	_check(hud.following == null and hud.cam.looking_at().distance_to(Game.clamp_to_map(cameras[2].at)) < 0.1, "F3 in the Control Window goes to the third camera")
	control._save.button_pressed = true
	control._cameras[0].pressed.emit()
	control._cameras[1].pressed.emit()
	control._cameras[0].pressed.emit()
	_check(hud.cam.looking_at().distance_to(Game.clamp_to_map(cameras[2].at)) < 0.1, "a view saved over the first camera comes back")
	_key(control, KEY_O)
	_check(hud.director, "O turns the auto camera on from there")

	var fighters := hud.voyagers()
	var a = fighters[0]
	var b = fighters.filter(func(c) -> bool: return c.team != a.team)[0]
	for c in [a, b]:
		c.global_position = Vector3.ZERO
	var fight := ShotFinder.fight([a, b])
	_check(str(fight.get("text", "")).ends_with(", 1 vs 1"), "a fight is named by its place and sides (%s)" % fight.get("text", ""))
	control.close_requested.emit()
	_check(not control.visible, "closing the Control Window leaves the broadcast")
	_push(get_tree().root, KEY_C)
	_check(control.visible, "C opens it again")


func _key(window: Window, code: Key) -> void:
	window.window_input.emit(_event(code))


func _push(window: Window, code: Key) -> void:
	window.push_input(_event(code))


func _event(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	return event


func _hud() -> SpectatorHud:
	var found := get_tree().root.find_children("*", "SpectatorHud", true, false)
	return found[0] if not found.is_empty() else null


func _until(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("ALL PASSED" if _failures == 0 else "%d FAILURE(S)" % _failures)
	_net.leave()
	get_tree().quit(1 if _failures > 0 else 0)
