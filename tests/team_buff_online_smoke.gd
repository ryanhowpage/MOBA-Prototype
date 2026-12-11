extends Node
## Smoke test for team buffs and relics online. Start a server first, then run:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --map=prime --quick-draft &
##   godot --headless --path . res://tests/team_buff_online_smoke.tscn -- --port=7777
## Checks private calldown state, authoritative order validation and relic state.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _me: Dictionary = {}
var _notices: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	_net = DedicatedServer.instance(get_tree())
	_net.welcomed.connect(func(_c, _t): _net.send_loaded())
	_net.snapshot_received.connect(func(_t, _u, me): if not me.is_empty(): _me = me)
	_net.notice_received.connect(func(text, _c): _notices.append(text))
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	if not await _until(func(): return not _net.lobby.is_empty(), 10.0):
		_check(false, "the server sent its lobby")
		_finish()
		return
	_net.send_lobby_settings(MatchSetup.MAP_PRIME, 5)
	var ok := await _until(func(): return _net.lobby.get("map") == MatchSetup.MAP_PRIME and _net.lobby.get("team_size") == 5, 5.0)
	_check(ok, "the lobby is on Relay Prime")
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	add_child(pilot)
	_net.send_ready(true)
	ok = await _until(func(): return _net.my_champ_id != 0, 40.0)
	_check(ok, "the match starts")
	ok = await _until(func(): return _me.has("buffs") and _me.has("relic"), 10.0)
	_check(ok, "the private state carries the Ordnance and our relic")
	if not ok:
		_finish()
		return
	var buffs: Dictionary = _me.buffs
	_check(buffs.get("rows", []).size() == 4, "four Ordnance (%d)" % buffs.get("rows", []).size())
	if OS.get_cmdline_user_args().has("--expect-unlocked"):
		_check(buffs.unlocked and buffs.rows[0].state == "Ready", "server publishes the team unlock")
		_net.send_team_buff(0)
		ok = await _until(func(): return _me.buffs.rows[0].state == "Used", 5.0)
		_check(ok and _me.buffs.lockout > 0, "server replicates spent use and shared lockout")
		_notices.clear()
		_net.send_team_buff(0)
		ok = await _until(func(): return _notices.has("Used"), 5.0)
		_check(ok, "duplicate online order is refused")
		_finish()
		return
	_check(buffs.rows[0].cost == 300 and buffs.rows[0].state == "Locked", "Ordnance costs and lock state")
	_check(str(_me.relic.get("id", "?")) == "" and not _me.relic.get("pending", true), "no relic and no pick window at the start")

	_notices.clear()
	_net.send_team_buff(0)
	ok = await _until(func(): return not _notices.is_empty(), 5.0)
	_check(ok and _notices[0] == "Capture the enemy Jammer", "Locked order reaches the server: %s" % (_notices[0] if not _notices.is_empty() else "the buff is running"))

	_notices.clear()
	_net.send_team_buff(9)
	ok = await _until(func(): return not _notices.is_empty(), 5.0)
	_check(ok and _notices[0] == "Unknown Ordnance option", "a buff slot that doesn't exist is refused (%s)" % [_notices])

	_notices.clear()
	_net.send_relic_active()
	ok = await _until(func(): return not _notices.is_empty(), 5.0)
	_check(ok and str(_notices[0]).begins_with("No relic yet"), "a relic active without a relic gets the server's reason (%s)" % [_notices])

	_net.send_pick_relic(1)
	await get_tree().create_timer(1.0).timeout
	_check(str(_me.relic.get("id", "?")) == "", "a relic pick outside the pick window does nothing")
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
