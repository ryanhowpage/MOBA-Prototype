extends Node
## Smoke test for the Relay Spectator's instant replay (net/instant_replay.gd,
## net/live_tape.gd). Start a server with nobody on it, then this:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --quick-draft --map=prime &
##   godot --headless --path . res://tests/instant_replay_smoke.tscn -- --port=7777 --spectator
## It watches a match of bots and checks: a moment plays again in the real
## match while the tape keeps recording; nothing live shows meanwhile; it goes
## back to live by itself and by button, with every unit where the server has it;
## a kill is marked and shown from the killer's view; the result ends a replay.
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
	get_tree().create_timer(170.0, true, false, true).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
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
	await _until(func() -> bool: return _hud() != null and _hud().voyagers().size() >= 2 and _hud().replay != null and _hud().replay.ready_to_play(), 60.0)
	var hud := _hud()
	if hud == null or hud.replay == null or not hud.replay.ready_to_play():
		_check(false, "a live match can be replayed")
		return _finish()
	await _until(func() -> bool: return hud.replay.live() - hud.replay.start() > 16.0, 25.0)
	await _recent(hud)
	await _kill(hud)
	await _pause(hud)
	await _result(hud)
	_finish()


func _recent(hud: SpectatorHud) -> void:
	var replay := hud.replay
	var control := hud.control
	var who = hud.voyagers()[1]
	hud.set_follow(who)
	await _key(hud, "recent")
	_check(control._sign.text().begins_with("Live, ") and not control._back.visible, "the Control Window says it is live (%s)" % control._sign.text())
	control._recent.pressed.emit()
	_check(is_equal_approx(replay.clip.to - replay.clip.from, 10.0), "Last 10 Seconds picks ten seconds")
	_check(not replay.on_air(), "picking a moment doesn't put it on the air")
	control._speeds[2].pressed.emit()
	var was := Game.match_time
	var history := hud.gold_history.duplicate(true)
	control._air.pressed.emit()
	_check(replay.on_air() and Game.match_time < was - 8.0, "the match goes back (%.1f to %.1f)" % [was, Game.match_time])
	await _until(func() -> bool: return replay._landing < 0.0, 5.0)
	_check(absf(Game.match_time - (was - 10.0)) < 1.5, "it lands on the picked moment (%.1f)" % Game.match_time)
	_check(is_equal_approx(Engine.time_scale, 1.0), "at the picked speed")
	control._speeds[0].pressed.emit()
	_check(is_equal_approx(Engine.time_scale, 0.25), "0.25x slows it down")
	control._speeds[2].pressed.emit()
	var kept := _net.tape.index.packed.size()
	await _wait(1.5)
	_check(not hud._board.visible and not hud._minimap.visible and hud._stream.visible, "viewers see the score bar and no panels")
	_check(_net.tape.index.packed.size() > kept + 10, "the match keeps recording")
	_check(Game.match_time < was - 5.0, "nothing live shows during a replay (%.1f)" % Game.match_time)
	_check(control._sign.text().begins_with("Replay, ") and control._sign.text().ends_with(" s behind live") and control._back.visible and control._pages[ControlWindow.REPLAY].visible,
		"the Control Window says so, and how far behind (%s)" % control._sign.text())
	await _until(func() -> bool: return not replay.on_air(), 20.0)
	_check(not replay.on_air(), "it goes back to live by itself")
	_check(not history.is_empty() and hud.gold_history.has(history.back()), "the live gold graph survives a replay")
	_live(hud, was)
	_check(hud.following == who, "with the camera where it was")
	await _wait(0.5)
	_check(hud._board.visible and hud._minimap.visible, "the panels come back")


## A key picks first, and plays only when it is pressed again soon.
func _key(hud: SpectatorHud, what: String) -> void:
	var replay := hud.replay
	replay.press_key(what)
	await _wait(0.3)
	_check(not replay.on_air() and replay.armed == what and hud.control._recent.text.begins_with("Press Again") and hud.control._pages[ControlWindow.REPLAY].visible,
		"one press of a key only picks (%s)" % hud.control._said.text)
	await _wait(InstantReplay.ARM_SECONDS)
	_check(replay.armed == "" and hud.control._recent.text.begins_with("Last 10 Seconds"), "and is forgotten after a few seconds")
	replay.press_key(what)
	hud.control._recent.pressed.emit()
	_check(replay.armed == "" and hud.control._said.text == "", "picking with the mouse forgets it too")
	replay.press_key(what)
	replay.press_key(what)
	_check(replay.on_air() and replay.armed == "" and hud.control._said.text == "", "a second press plays it")
	await _wait(0.5)
	var needs := hud.control.get_contents_minimum_size()
	_check(needs.x <= hud.control.min_size.x and needs.y <= hud.control.min_size.y, "the smallest window has room for all of it (%s)" % needs)
	replay.back_to_live()
	await _until(func() -> bool: return not replay.on_air(), 5.0)


func _kill(hud: SpectatorHud) -> void:
	var replay := hud.replay
	var a = hud.voyagers()[0]
	var b = hud.voyagers().filter(func(c) -> bool: return c.team != a.team)[0]
	var kills := replay.kills().size()
	_net._died(b.get_meta("net_id"), a.get_meta("net_id"), 0)
	_check(replay.kills().size() == kills + 1, "a kill is marked")
	hud.set_follow(null)
	hud.cam.look_at_point(Vector3(10, 0, 5))
	var spot := hud.cam.looking_at()
	await _wait(2.5)
	hud.control._last_kill.pressed.emit()
	var kill: Dictionary = replay.clip.kill
	_check(replay.kill_line(kill).begins_with("%s takes down %s at " % [a.unit_name, b.unit_name]), "it is named (%s)" % replay.kill_line(kill))
	var line := hud.control._timeline
	_check(line.kill_at(line.x_at(kill.at)) == kill, "a click on its mark picks it")
	_packing()
	replay.play()
	_check(hud.following == a, "the replay follows the killer")
	await _until(func() -> bool: return replay._landing < 0.0, 5.0)
	replay.pick_at(replay.start())
	await _wait(0.5)
	_check(replay.on_air() and replay._landing < 0.0 and replay.shown.kill == kill, "picking the next moment leaves this one on the air")
	var was := Game.match_time
	hud.control._back.pressed.emit()
	await _until(func() -> bool: return not replay.on_air(), 5.0)
	_check(not replay.on_air(), "Back To Live ends it early")
	_live(hud, was)
	_check(hud.following == null and hud.cam.looking_at().distance_to(spot) < 0.1, "the free camera is back where it was")


## Old messages are kept packed, and come back as they were.
func _packing() -> void:
	var tape := _net.tape.index.packed
	var packed := tape._recent_from
	var raw := 0
	for size in tape._sizes:
		raw += size
	var kept := 0
	for block in tape._blocks:
		kept += block.size()
	_check(packed > 100 and kept * 3 < raw, "old messages are packed (%d of %d, %d KB from %d KB in %.0f s)"
		% [packed, tape.size(), kept / 1024, raw / 1024, _net.tape.now()])
	var state := _net.tape.index.state_at(_net.tape.start + 1.0)
	_check(state.units.size() > 10 and state.rows.size() == state.units.size(), "and read back (%d units)" % state.units.size())


## Last 10 Seconds in a long pause shows the play before it.
func _pause(hud: SpectatorHud) -> void:
	var replay := hud.replay
	var info := _net.lobby.duplicate(true)
	info.get_or_add("comp", {})["paused"] = true
	_net._lobby(info)
	var at := _net.tape.now()
	await _wait(2.0)
	replay.pick_recent()
	_check(absf(replay.clip.to - at) < 0.3 and replay.live() > at + 1.5, "Last 10 Seconds ends where the pause began")
	info = info.duplicate(true)
	info.comp.paused = false
	_net._lobby(info)
	replay.pick_recent()
	_check(replay.clip.to > at + 1.5, "and at live once play goes on")


## Everything is where a client that never left would have it.
func _live(hud: SpectatorHud, was: float) -> void:
	_check(Game.match_time > was and Engine.time_scale == 1.0 and not Audio.hushed and hud.get_parent().fixed_rate == 0.0,
		"live again at normal speed (%.1f)" % Game.match_time)
	var state := _net.tape.index.state_at(_net.tape.now())
	var world: ClientWorld = hud.get_parent()
	var missing := state.units.keys().filter(func(id: int) -> bool: return world.unit(id) == null)
	var extra := world._units.keys().filter(func(id: int) -> bool: return is_instance_valid(world._units[id]) and not state.units.has(id))
	_check(missing.is_empty() and extra.is_empty(), "every unit is there and none is left over (%s, %s)" % [missing, extra])
	_check(absf(Game.match_time - state.match_seconds) < 1.5, "the clock is live (%.1f, %.1f)" % [Game.match_time, state.match_seconds])


func _result(hud: SpectatorHud) -> void:
	hud.replay.pick_recent()
	hud.replay.play()
	await _wait(1.0)
	_check(hud.replay.on_air(), "a last replay is on")
	_net._match_over(0, [], 30.0, Game.match_time)
	_check(not hud.replay.on_air() and Engine.time_scale == 1.0 and Game.game_over, "the result ends it at once")
	_check(not hud.replay.ready_to_play(), "and no new one can start")


## Real seconds, whatever the replay's speed.
func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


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
	Engine.time_scale = 1.0
	_net.leave()
	get_tree().quit(1 if _failures > 0 else 0)
