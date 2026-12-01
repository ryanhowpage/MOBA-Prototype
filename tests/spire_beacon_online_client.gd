extends Node
## Online check for the Spire Beacon. Start a Spire server first, then run:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --map=spire --team-size=1 --quick-draft &
##   godot --headless --path . res://tests/spire_beacon_online_client.tscn -- --port=7777
## It joins, readies up and checks that the server sends the Beacon's state
## in our private state: closed, opening at its time from data/spire_beacon.tres,
## and listed in the objective timers. Prints PASS/FAIL lines; exits 1 on
## any failure.

var _failures := 0
var _net: DedicatedServer
var _me: Dictionary = {}


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	_net = DedicatedServer.instance(get_tree())
	_net.welcomed.connect(func(_c, _t): _net.send_loaded())
	_net.snapshot_received.connect(func(_tick, _units, me): if me.has("reactor"): _me = me)
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	if not await _until(func(): return not _net.lobby.is_empty(), 10.0):
		_check(false, "the server sent its lobby")
		_finish()
		return
	_check(_net.lobby.get("map") == MatchSetup.MAP_SPIRE, "the lobby is on The Spire")
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	add_child(pilot)
	_net.send_ready(true)
	_check(await _until(func(): return _net.my_champ_id != 0, 40.0), "the match starts")
	await _until(func(): return not (_me.get("reactor", {}) as Dictionary).is_empty(), 10.0)
	var rs: Dictionary = _me.get("reactor", {})
	var rules: ReactorRules = load("res://data/spire_beacon.tres")
	_check(not rs.is_empty(), "the server sends the Beacon's state (%s)" % str(rs))
	_check(rs.get("s", "") == "closed" and is_equal_approx(float(rs.get("at", 0.0)), rules.open_seconds), "it is closed until %.0f s" % rules.open_seconds)
	var timers: Array = _me.get("objectives", [])
	_check(timers.any(func(e): return e.get("name", "") == "Spire Beacon"), "the objective timers list it")
	_finish()


func _until(cond: Callable, timeout: float) -> bool:
	var left := timeout
	while left > 0.0:
		if cond.call():
			return true
		await get_tree().process_frame
		left -= get_process_delta_time()
	return cond.call()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("ALL PASSED: 0 failure(s)" if _failures == 0 else "FAILED: %d failure(s)" % _failures)
	_net.leave()
	get_tree().quit(1 if _failures > 0 else 0)
