extends "res://tests/account_online_client.gd"
## An approved caster on a tournament server with a password and a spectator
## delay (tools/ci/run_tests.py, "caster_online"). With --no-password they get
## in all the same, but can't take a seat or start a match of bots. With the
## password they start one, and see it live, 15 times a second, with every unit
## there and moving.

var _ticks := {}
var _first_at := {}
var _moved := {}
var _match_from := 0
## Tower net id -> the tick its row last came, and the longest wait for one.
var _tower_at := {}
var _longest_wait := 0
var _no_password := "--no-password" in OS.get_cmdline_user_args()
var _tried := false


func _start() -> void:
	var net := DedicatedServer.instance(get_tree())
	net.join_password = "" if _no_password else "pw"
	await super()
	net.snapshot_received.connect(_on_snapshot)
	net.welcomed.connect(func(_id: int, _team: int) -> void: _match_from = Time.get_ticks_msec())


func _lobby(state: Dictionary) -> void:
	var net := DedicatedServer.instance(get_tree())
	if _no_password:
		if state.get("can_watch_bots", false):
			return _fail("no match of bots is offered without the password")
		if not _tried:
			_tried = true
			_try_to_play(net)
		return
	if state.phase == DedicatedServer.PHASE_LOBBY and state.get("can_watch_bots", false):
		if not state.get("caster", false):
			return _fail("the lobby says we are a caster")
		net.send_start()
	started = Time.get_ticks_msec() + 60000  # time for the draft and the match


## Everything a changed client could send to get off the bench.
func _try_to_play(net: DedicatedServer) -> void:
	if not net.lobby.get("caster", false):
		return _fail("the lobby says we are a caster")
	for order: Callable in [net.send_seat.bind(0, 0), net.send_spectate.bind(false), net.send_start]:
		order.call()
		await get_tree().create_timer(0.7).timeout
	if not net.lobby.get("spectator", false) or net.lobby.get("phase", "") != DedicatedServer.PHASE_LOBBY or net.lobby.get("countdown", -1.0) >= 0.0:
		return _fail("a caster without the password only watches (%s)" % net.lobby.get("phase", ""))
	_finish(true)


func _on_snapshot(tick: int, rows: Array, _me: Dictionary) -> void:
	_ticks[tick] = true
	for row in rows:
		if DedicatedServer.instance(get_tree()).known_units.get(row[0], {}).get("kind", "") == "tower":
			_longest_wait = maxi(_longest_wait, tick - _tower_at.get(row[0], tick))
			_tower_at[row[0]] = tick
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
	elif _tower_at.is_empty() or _longest_wait > DedicatedServer.FULL_EVERY + DedicatedServer.RECORD_EVERY:
		_fail("a unit that doesn't change still comes whole %d times a second (longest wait %d ticks)" % [60 / DedicatedServer.FULL_EVERY, _longest_wait])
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
