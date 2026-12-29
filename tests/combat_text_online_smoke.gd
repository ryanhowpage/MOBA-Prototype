extends Node
## Online check for floating combat text (visuals/combat_text.gd): a client's
## Voyager walks to the nearest enemy minion and attacks until the server
## has sent it its own damage numbers and a "+N gold" last-hit event. Start a
## server first, then run:
##   godot --headless --path . res://tests/first_pick_server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/combat_text_online_smoke.tscn -- --port=7777
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _known := {}
var _rows := {}
var _events: Array = []  ## [kind, target id, amount]


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	_net = DedicatedServer.instance(get_tree())
	_net.units_spawned.connect(func(s): for d in s: _known[d.id] = d)
	_net.units_gone.connect(func(ids): for id in ids: _known.erase(id))
	_net.snapshot_received.connect(func(_t, rows, _me): for r in rows: _rows[r[0]] = r)
	_net.combat_text_received.connect(func(data: PackedInt32Array) -> void:
		var i := 0
		while i + 3 < data.size():
			_events.append([data[i] & 0xF, data[i + 1], data[i + 2]])
			i += 4)
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/flashpoint.tres"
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


func _pos(id: int) -> Vector2:
	var r: Array = _rows.get(id, [])
	return Vector2(r[1], r[2]) if r.size() > 2 else Vector2.INF


func _nearest_enemy_minion() -> int:
	var me := _pos(_net.my_champ_id)
	var best := 0
	var best_d := INF
	for id in _known:
		var d: Dictionary = _known[id]
		if str(d.get("kind", "")) != "minion" or int(d.get("team", -1)) == _net.my_team:
			continue
		var dist := me.distance_to(_pos(id))
		if dist < best_d:
			best_d = dist
			best = id
	return best


func _run() -> void:
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.2)
		t += 0.2
	_check(_net.my_champ_id != 0, "we are given a Voyager")
	t = 0.0
	var got_damage := false
	var got_gold := false
	while t < 150.0 and not (got_damage and got_gold):
		var target := _nearest_enemy_minion()
		if target != 0:
			_net.send_attack(target)
		else:
			_net.send_move(Vector3(0, 0, 0))
		await _wait(0.4)
		t += 0.4
		for e in _events:
			got_damage = got_damage or (e[0] == CombatText.KIND_DAMAGE and e[2] > 0 and e[1] != _net.my_champ_id)
			got_gold = got_gold or (e[0] == CombatText.KIND_GOLD and e[2] > 0)
	_check(got_damage, "the server sends our own damage numbers (%d events in %.0f s)" % [_events.size(), t])
	_check(got_gold, "the server sends \"+N gold\" for our last hit")
	var others := _events.filter(func(e): return e[0] == CombatText.KIND_DAMAGE and e[1] != _net.my_champ_id and _known.has(e[1]) and int(_known[e[1]].get("team", -1)) == _net.my_team)
	_check(others.is_empty(), "no numbers for fights we're not in (%d)" % others.size())
