extends Node
## Online check for the roadmap Voyagers' shared systems: a client plays
## Redshift, learns Slip and dashes. The server must spawn her afterimage
## (entities/afterimage.gd) as an "afterimage" unit for the client to puppet,
## send the "afterimage" passive event, and pop the image when it runs out.
## Start a server first, then run:
##   godot --headless --path . res://tests/first_pick_server.tscn -- --port=7777 --quick-draft --map=prime &
##   godot --headless --path . res://tests/roadmap_online_client.tscn -- --port=7777
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _known := {}
var _gone: Array = []
var _rows := {}
var _effects: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	_net = DedicatedServer.instance(get_tree())
	_net.units_spawned.connect(func(s): for d in s: _known[d.id] = d)
	_net.units_gone.connect(func(ids): for id in ids: _gone.append(id))
	_net.snapshot_received.connect(func(_t, rows, _me): for r in rows: _rows[r[0]] = r)
	_net.effects_received.connect(func(list: Array) -> void: _effects.append_array(list))
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.requested_map = MatchSetup.MAP_PRIME
	pilot.champion = "res://data/redshift.tres"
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


func _images() -> Array:
	return _known.keys().filter(func(id): return str(_known[id].get("kind", "")) == "afterimage")


func _saw_effect(name: String) -> bool:
	for e in _effects:
		# Each entry is an encoded FxDirector event ({"e": "passive", "pe": ...}).
		if e is Dictionary and (e.get("pe", "") == name or (e.get("fx") is Dictionary and e.fx.get("pe", "") == name)):
			return true
	return false


func _run() -> void:
	var t := 0.0
	while (_net.my_champ_id == 0 or not _rows.has(_net.my_champ_id)) and t < 60.0:
		await _wait(0.2)
		t += 0.2
	_check(_net.my_champ_id != 0, "we are given a Voyager")
	var me: Dictionary = _known.get(_net.my_champ_id, {})
	_check(str(me.get("data", me.get("path", ""))).contains("redshift") or str(me).contains("redshift"), "we play Redshift")
	_net.send_level_ability("Q")
	await _wait(0.5)
	# Slip toward the map center a few times until an image shows up.
	t = 0.0
	while _images().is_empty() and t < 20.0:
		var p := _pos(_net.my_champ_id)
		_net.send_cast("Q", p + (Vector3.ZERO - p).normalized() * 3.0 if p.length() > 0.5 else p + Vector3(3, 0, 0))
		await _wait(1.0)
		t += 1.0
	var imgs := _images()
	_check(not imgs.is_empty(), "the server sends Redshift's afterimage as an \"afterimage\" unit")
	if not imgs.is_empty():
		var d: Dictionary = _known[imgs[0]]
		_check(int(d.get("team", -1)) == _net.my_team, "the afterimage is on our team")
		_check(str(d).contains("redshift"), "the afterimage carries Redshift's data so it looks like her")
	_check(_saw_effect("afterimage"), "the server sends the afterimage passive event (%d effects)" % _effects.size())
	# Lag lasts 1.5 s; the image should be gone a little after that.
	await _wait(3.0)
	_check(imgs.is_empty() or imgs[0] in _gone, "the afterimage is removed when it runs out")
