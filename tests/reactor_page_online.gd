extends Node
## Run against net/server.tscn -- --quick-draft --port=<port> with the same --port here.
var _net: DedicatedServer
var _roster: Array = []
var _failures := 0
var _sent := false
var _page := ReactorPage.empty_page()


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	_page.nodes["power_coil"] = 1
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	_net = DedicatedServer.instance(get_tree())
	_net.roster_received.connect(func(rows): _roster = rows)
	_net.welcomed.connect(func(_c, _t): _net.send_loaded())
	_net.draft_received.connect(func(state):
		if not state.is_empty() and not _sent:
			_sent = true
			_net.send_reactor_page(_page))
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	if not await _until(func(): return not _net.lobby.is_empty(), 10.0):
		_check(false, "received lobby")
		_finish()
		return
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	add_child(pilot)
	_net.send_ready(true)
	await _until(func(): return _net.my_champ_id != 0 and not _roster.is_empty(), 55.0)
	var own := false
	var enemy := false
	for row in _roster:
		if row.size() <= 16:
			continue
		if row[0] == _net.my_champ_id:
			own = row[16] == _page
		elif row[1] != _net.lobby.team:
			var data: ChampionData = load(row[2])
			enemy = row[16] == ReactorPage.recommended(data.champion_class) and row[16] != _page
			if not enemy:
				break
	_check(_sent and own, "server kept our custom page through draft and loading")
	_check(enemy, "enemy bots have public class recommendations even in fog")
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
