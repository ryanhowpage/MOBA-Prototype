extends Node
## Smoke test for Watch Bots: a spectator alone on a server starts a match
## where every seat is a bot, sees the whole draft, then watches the match.
## Start a server with nobody on it, then this:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/watch_bots_smoke.tscn -- --port=7777
## Checks:
##   - joined as a spectator to an empty lobby, Watch Bots is offered and
##     nothing starts on its own;
##   - Start (the lobby screen's Watch Bots button) runs a draft with every
##     seat a bot, which the spectator receives;
##   - the match welcomes the spectator with no Voyager, every seat filled by
##     a bot Voyager.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _draft_states: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	_net.rejected.connect(func(reason): _check(false, "server rejected us: " + reason))
	_net.draft_received.connect(func(st): _draft_states.append(st))
	_net.want_spectate = true
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts (%d)" % port)
	_run()


func _run() -> void:
	if not await _until(func(): return not _net.lobby.is_empty(), 10.0):
		_check(false, "the server sent its lobby (this test needs an empty server, see this file's header)")
		_finish()
		return
	var l := _net.lobby
	_check(l.get("spectator", false) and _net.spectating, "the server has us as a spectator")
	var players := 0
	for row in l.get("seats", []):
		for s in row:
			if int(s.peer) != 0:
				players += 1
	_check(players == 0, "no player is seated")
	_check(bool(l.get("can_watch_bots", false)), "Watch Bots is offered to a spectator in an empty lobby")
	await get_tree().create_timer(1.5).timeout
	_check(_net.lobby.get("phase", "") == DedicatedServer.PHASE_LOBBY, "nothing starts until someone asks")

	_net.send_start()
	if not await _until(func(): return not _draft_states.is_empty(), 15.0):
		_check(false, "Watch Bots starts the draft")
		_finish()
		return
	_check(true, "Watch Bots starts the draft")
	var all_bots := true
	for row in _draft_states[0].get("teams", []):
		for s in row:
			if bool(s.get("human", false)):
				all_bots = false
	_check(all_bots, "every draft seat is a bot")

	if not await _until(func(): return _net.watch_ready, 90.0):
		_check(false, "the match welcomed us as a spectator")
		_finish()
		return
	_check(_net.my_champ_id == 0 and _net.my_team == -1, "welcomed with no Voyager and no team")
	await get_tree().create_timer(1.5).timeout
	var teams := int(_net.lobby.get("team_count", 2))
	var size := int(_net.lobby.get("team_size", 1))
	var champs := 0
	for d in _net.known_units.values():
		if d.kind == "champion":
			champs += 1
	_check(champs == teams * size, "every seat's bot Voyager is in the match (%d of %d)" % [champs, teams * size])
	_check(not bool(_net.lobby.get("can_watch_bots", true)), "Watch Bots isn't offered during the match")
	_finish()


func _until(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while not cond.call() and t < timeout:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	return cond.call()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
