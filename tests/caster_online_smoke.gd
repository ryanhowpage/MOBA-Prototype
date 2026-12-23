extends "res://tests/account_online_client.gd"
## An approved caster on a tournament server with a password and a spectator
## delay (tools/ci/run_tests.py, "caster_online"): they get in without the
## password, start a match of bots, and see it live, 15 times a second, with
## every unit there and moving.

var _ticks := {}
var _first_at := {}
var _moved := {}
var _match_from := 0


func _start() -> void:
	await super()
	var net := DedicatedServer.instance(get_tree())
	net.snapshot_received.connect(_on_snapshot)
	net.welcomed.connect(func(_id: int, _team: int) -> void: _match_from = Time.get_ticks_msec())


func _lobby(state: Dictionary) -> void:
	var net := DedicatedServer.instance(get_tree())
	if state.phase == DedicatedServer.PHASE_LOBBY and state.get("can_watch_bots", false):
		if not state.get("caster", false):
			return _fail("the lobby says we are a caster")
		net.send_start()
	started = Time.get_ticks_msec() + 60000  # time for the draft and the match


func _on_snapshot(tick: int, rows: Array, _me: Dictionary) -> void:
	_ticks[tick] = true
	for row in rows:
		var at := Vector2(row[1], row[2])
		if _first_at.get_or_add(row[0], at).distance_to(at) > 1.0:
			_moved[row[0]] = true
	if _ticks.size() < 90:
		return
	var net := DedicatedServer.instance(get_tree())
	var waited := (Time.get_ticks_msec() - _match_from) / 1000.0
	var looks: Array = _ticks.keys()
	var champions := net.known_units.values().filter(func(d: Dictionary) -> bool: return d.kind == "champion")
	if looks.any(func(t: int) -> bool: return t % DedicatedServer.RECORD_EVERY != 0):
		_fail("a caster is looked at only on every %dth tick" % DedicatedServer.RECORD_EVERY)
	elif waited > 25.0:
		_fail("a caster doesn't wait for the 30 s delay (%.1f s)" % waited)
	elif float(net.lobby.get("watch_delay", -1.0)) != 0.0 or net.display_spectator_delay != 0.0:
		_fail("their screen names no delay")
	elif champions.size() != 2 or _moved.is_empty():
		_fail("every Voyager is there and units move (%d Voyagers, %d moved)" % [champions.size(), _moved.size()])
	else:
		_finish(true)


func _fail(what: String) -> void:
	print("FAIL " + what)
	net_off()
	_finish(false)


func net_off() -> void:
	DedicatedServer.instance(get_tree()).snapshot_received.disconnect(_on_snapshot)
