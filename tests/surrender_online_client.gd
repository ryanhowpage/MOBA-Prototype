extends Node
## Online surrender vote (core/surrender_vote.gd through net/dedicated_server.gd):
##   godot --headless --path . res://tests/surrender_online_server.tscn -- --port=7795 --quick-draft --team-size=2 &
##   godot --headless --path . res://tests/surrender_online_client.tscn -- --port=7795
## One player with a bot teammate (bots don't vote). Checks: voting no with
## no vote running is refused with a notice, starting a vote before the
## server's earliest time is refused with the time, and once it opens Ctrl+F
## (the surrender key, through ClientWorld) ends the match at once with the
## other team as the winner. Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _net: DedicatedServer = null
var _notices: Array = []
## Set at the end of _run, so a script error that stops it early fails.
var _ran_to_end := false


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	var port := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	if port <= 0:
		print("Needs --port= (run against tests/surrender_online_server.tscn)")
		get_tree().quit(1)
		return
	await _run(port)
	_check(_ran_to_end, "the test ran to the end")
	_finish()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	if _net != null:
		_net.leave()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _wait_notice(part: String, limit := 5.0) -> bool:
	var t := 0.0
	while t < limit:
		for n in _notices:
			if str(n).contains(part):
				return true
		await _wait(0.1)
		t += 0.1
	return false


func _run(port: int) -> void:
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	_net.notice_received.connect(func(text: String, _c: Color) -> void: _notices.append(text))
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	if _net.my_champ_id == 0:
		_check(false, "the server gave us a Voyager")
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await _wait(2.0)
	_check(world.can_surrender(), "Settings offers Surrender in the match")
	var won := [-2]
	_net.match_over.connect(func(team: int) -> void: won[0] = team)

	_net.send_surrender(false)
	_check(await _wait_notice("No surrender vote is running"), "voting no with no vote running is refused")
	_notices.clear()
	world.surrender()
	_check(await _wait_notice("You can surrender from 0:"), "a vote before the earliest time is refused with the time")
	_check(won[0] == -2 and not Game.game_over, "the match goes on")

	# Votes open --surrender-after seconds in: press Ctrl+F until one passes.
	t = 0.0
	while won[0] == -2 and t < 40.0:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F
		ev.keycode = KEY_F
		ev.ctrl_pressed = true
		ev.pressed = true
		Input.parse_input_event(ev)
		Input.flush_buffered_events()
		await _wait(2.0)
		t += 2.0
	var mine := _net.my_team
	_check(won[0] >= 0 and won[0] != mine, "Ctrl+F surrenders once votes open: the other team wins (winner %d, us %d)" % [won[0], mine])
	_check(await _wait_notice("team surrendered"), "everyone is told the team surrendered")
	_ran_to_end = true
