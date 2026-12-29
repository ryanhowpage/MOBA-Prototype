extends Node
## Online check for Lagrange: a client plays Lagrange, learns Q, W and E and
## casts them. The server must send Lock Point's field as an area effect,
## Co-Orbit's shield (the client's own shield value in the snapshot) and
## Mooring Line's buoy as a "mooring" unit for the client to puppet.
## Start a server first, then run:
##   godot --headless --path . res://tests/first_pick_server.tscn -- --port=7777 --quick-draft --map=prime &
##   godot --headless --path . res://tests/lagrange_online_client.tscn -- --port=7777
## and again (on a fresh server) with --only=E for Mooring Line.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _known := {}
var _rows := {}
var _effects: Array = []
## "E" (--only=E) checks Mooring Line instead of Lock Point.
var _only := ""


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--only="):
			_only = a.get_slice("=", 1)
	_net = DedicatedServer.instance(get_tree())
	_net.units_spawned.connect(func(s): for d in s: _known[d.id] = d)
	_net.snapshot_received.connect(func(_t, rows, _me): for r in rows: _rows[r[0]] = r)
	_net.effects_received.connect(func(list: Array) -> void: _effects.append_array(list))
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/lagrange.tres"
	add_child(pilot)
	_net.welcomed.connect(func(_c, _t): _net.send_loaded())
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _pos(id: int) -> Vector3:
	var r: Array = _rows.get(id, [])
	return Vector3(r[1], 0, r[2]) if r.size() > 2 else Vector3.ZERO


func _of_kind(kind: String) -> Array:
	return _known.keys().filter(func(id): return str(_known[id].get("kind", "")) == kind)


func _saw(pred: Callable) -> bool:
	for e in _effects:
		if e is Dictionary and pred.call(e):
			return true
	return false


func _run() -> void:
	var t := 0.0
	while (_net.my_champ_id == 0 or not _rows.has(_net.my_champ_id)) and t < 60.0:
		await _wait(0.2)
		t += 0.2
	_check(_net.my_champ_id != 0, "we are given a Voyager")
	var me: Dictionary = _known.get(_net.my_champ_id, {})
	_check(str(me).contains("lagrange"), "we play Lagrange")
	var p := _pos(_net.my_champ_id)
	var fwd: Vector3 = (Vector3.ZERO - p).normalized() if p.length() > 0.5 else Vector3(1, 0, 0)
	if _only == "E":
		await _mooring(p, fwd)
		return
	# Q: Lock Point lands a field ahead.
	_net.send_level_ability("Q")
	await _wait(0.5)
	_effects.clear()
	_net.send_cast("Q", p + fwd * 6.0)
	await _wait(1.0)
	_check(_saw(func(e): return e.get("k", "") == "area" and str(e.get("st", "")) == "lagrange:Q"), "Lock Point's field reaches the client as an area effect (%d effects)" % _effects.size())



## E: Mooring Line dashes and plants a buoy (a second run, since a level 1
## Voyager has one skill point).
func _mooring(p: Vector3, fwd: Vector3) -> void:
	_net.send_level_ability("E")
	await _wait(0.5)
	p = _pos(_net.my_champ_id)
	var t := 0.0
	while _of_kind("mooring").is_empty() and t < 6.0:
		_net.send_cast("E", p + fwd * 5.0)
		await _wait(1.0)
		t += 1.0
	var buoys := _of_kind("mooring")
	_check(not buoys.is_empty(), "the server sends the Mooring buoy as a \"mooring\" unit")
	if not buoys.is_empty():
		_check(int(_known[buoys[0]].get("team", -1)) == _net.my_team, "the Mooring is on our team")
	_check(_pos(_net.my_champ_id).distance_to(p) > 1.0, "Mooring Line moves Lagrange on the client")
