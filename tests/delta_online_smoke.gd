extends Node
## Smoke test for The Delta (3v3v3) online. Start a server first, then run:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --map=delta --quick-draft &
##   godot --headless --path . res://tests/delta_online_smoke.tscn -- --port=7777
## It joins as the lobby leader and checks: the lobby has three teams of
## three on The Delta; switching to Relay Prime 5v5 makes it two teams of
## five and back to The Delta three teams again; The Delta refuses more than
## three a team; and the match starts on the triangle with all three teams'
## towers and cores, our champion (with our player name), and both enemy
## teams' champions sent to the scoreboard as bots.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _known := {}
var _roster: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	_check(MatchSetup.teams_on(MatchSetup.MAP_DELTA) == 3 and MatchSetup.teams_on(MatchSetup.MAP_PRIME) == 2, "The Delta has three teams, the others two")
	_check(MatchSetup.MAP_DELTA in MatchSetup.MAPS, "The Delta is in the map list")
	_net = DedicatedServer.instance(get_tree())
	_net.units_spawned.connect(func(s): for d in s: _known[d.id] = d)
	_net.roster_received.connect(func(rows): _roster = rows)
	_net.welcomed.connect(func(_c, _t): _net.send_loaded())
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	if not await _until(func(): return not _net.lobby.is_empty(), 10.0):
		_check(false, "the server sent its lobby")
		_finish()
		return
	var l := _net.lobby
	_check(l.get("map") == MatchSetup.MAP_DELTA, "the lobby is on The Delta")
	_check(int(l.get("team_count")) == 3 and l.seats.size() == 3, "three teams (%s)" % l.get("team_count"))
	_check(int(l.get("team_size")) == 3 and l.seats[2].size() == 3, "three seats a team by default (%s)" % l.get("team_size"))

	_net.send_lobby_settings(MatchSetup.MAP_DELTA, 5)
	await get_tree().create_timer(0.6).timeout
	_check(int(_net.lobby.get("team_size")) == 3, "The Delta refuses five a team")

	_net.send_lobby_settings(MatchSetup.MAP_PRIME, 5)
	var ok := await _until(func(): return _net.lobby.get("map") == MatchSetup.MAP_PRIME, 5.0)
	_check(ok and int(_net.lobby.team_count) == 2 and _net.lobby.seats.size() == 2 and _net.lobby.seats[0].size() == 5,
		"switching to Relay Prime 5v5 makes two teams of five")
	_check(_net.lobby.get("team", -1) >= 0 and _net.lobby.get("team", -1) < 2, "we still have a seat (team %s)" % _net.lobby.get("team"))
	_net.send_lobby_settings(MatchSetup.MAP_DELTA, 3)
	ok = await _until(func(): return _net.lobby.get("map") == MatchSetup.MAP_DELTA, 5.0)
	_check(ok and int(_net.lobby.team_count) == 3 and _net.lobby.seats.size() == 3, "and back to The Delta: three teams again")

	var pilot := DraftAutopilot.new()
	pilot.net = _net
	add_child(pilot)
	_net.send_ready(true)
	ok = await _until(func(): return _net.my_champ_id != 0, 40.0)
	_check(ok, "the match starts")
	await _until(func(): return not _roster.is_empty(), 5.0)
	await get_tree().create_timer(1.0).timeout
	var teams := {}
	var cores := 0
	for d in _known.values():
		if d.kind == "tower" or d.kind == "core":
			teams[int(d.team)] = true
			if d.kind == "core":
				cores += 1
	_check(teams.size() == 3 and cores == 3, "all three teams' towers and cores are there (%d cores)" % cores)
	_check(_known.has(_net.my_champ_id), "our champion is drawn")
	_check(_roster.size() == 9, "the scoreboard lists all nine champions (%d)" % _roster.size())
	# Player names on the triangle: ours comes back, the eight bots carry none.
	var mine: Dictionary = _known.get(_net.my_champ_id, {})
	_check(str(mine.get("ign", "")).begins_with(PlayerProfile.player_name()), "our champion carries our player name (%s)" % mine.get("ign", "?"))
	var bots := 0
	for r in _roster:
		if r.size() > 14 and r[0] != _net.my_champ_id and str(r[14]) == "":
			bots += 1
	_check(bots == 8, "the other eight champions are listed as bots (%d)" % bots)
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
