extends Node
## Smoke test for choosing the map online. Start a server first, then run:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --map=spire --team-size=5 --quick-draft &
##   godot --headless --path . res://tests/map_choice_smoke.tscn -- --port=7777 --expect-map=spire --expect-size=5
## It joins as the lobby leader and checks: the lobby reports the map and
## team size the server was started with; bad settings are ignored; changing
## the map and team size updates the lobby, clears Ready and keeps our team;
## stepping through every map works; and the match then starts on the chosen
## map (Relay Prime has more towers than The Spire's six structures).
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _known := {}


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	var expect_map := ""
	var expect_size := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--expect-map="):
			expect_map = a.get_slice("=", 1)
		elif a.begins_with("--expect-size="):
			expect_size = a.get_slice("=", 1).to_int()
	# Offline helpers first.
	_check(MatchSetup.default_map(5) == MatchSetup.MAP_PRIME and MatchSetup.default_map(2) == MatchSetup.MAP_SPIRE,
		"5v5 defaults to Relay Prime, smaller matches to The Spire")
	_check(MatchSetup.checked_map("spire", 5) == MatchSetup.MAP_SPIRE and MatchSetup.checked_map("bogus", 5) == MatchSetup.MAP_PRIME,
		"a chosen map wins over the team size; an unknown one falls back")
	_check(MatchSetup.two_team_map(5, MatchSetup.MAP_SPIRE) == MatchSetup.MAP_SPIRE
		and MatchSetup.two_team_map(5) == MatchSetup.MAP_PRIME and MatchSetup.two_team_map(3, MatchSetup.MAP_PRIME) == MatchSetup.MAP_SPIRE,
		"single player: The Spire can be picked at 5v5; otherwise the size picks the map")
	var seen := {}
	var m := MatchSetup.MAPS[0]
	for i in MatchSetup.MAPS.size():
		seen[m] = true
		m = MatchSetup.next_map(m)
	_check(seen.size() == MatchSetup.MAPS.size() and m == MatchSetup.MAPS[0], "next_map steps through every map and wraps")

	_net = DedicatedServer.instance(get_tree())
	_net.units_spawned.connect(func(s): for d in s: _known[d.id] = d)
	_net.welcomed.connect(func(_c, _t): _net.send_loaded())
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	if not await _until(func(): return not _net.lobby.is_empty(), 10.0):
		_check(false, "the server sent its lobby")
		_finish()
		return
	var l := _net.lobby
	_check(l.get("leader") == l.get("you"), "we are the lobby leader")
	if expect_map != "":
		_check(l.get("map") == expect_map, "the lobby is on the map the server started with (%s)" % l.get("map"))
	if expect_size > 0:
		_check(int(l.get("team_size")) == expect_size, "the lobby has the team size the server started with (%s)" % l.get("team_size"))
	_check(l.get("maps", []) == MatchSetup.MAPS, "the lobby lists every map (%s)" % [l.get("maps")])
	var team: int = l.get("team", -1)

	# Bad settings change nothing.
	var before := [l.get("map"), l.get("team_size")]
	_net.send_lobby_settings("nowhere", 2)
	_net.send_lobby_settings(MatchSetup.MAP_PRIME, 0)
	_net.send_lobby_settings(MatchSetup.MAP_PRIME, 9)
	await get_tree().create_timer(0.6).timeout
	_check([_net.lobby.get("map"), _net.lobby.get("team_size")] == before, "unknown maps and impossible team sizes are ignored")

	# Ready up, then change the map and size: Ready clears, we keep our team.
	_net.send_ready(true)
	await _until(func(): return _my_seat().get("ready", false), 5.0)
	_net.send_lobby_settings(MatchSetup.MAP_PRIME, 2)
	var ok := await _until(func(): return _net.lobby.get("map") == MatchSetup.MAP_PRIME and int(_net.lobby.get("team_size")) == 2, 5.0)
	_check(ok, "the leader switches the next match to 2v2 on Relay Prime")
	_check(_net.lobby.get("seats", []).size() == 2 and _net.lobby.seats[0].size() == 2, "the seats follow the new team size")
	_check(_net.lobby.get("team") == team and _net.lobby.get("seat", -1) >= 0, "we keep our team")
	_check(not _my_seat().get("ready", true), "changing the settings clears Ready")

	# Step through every map (what M does in the lobby) and back to Relay Prime.
	var steps := 0
	var map: String = _net.lobby.get("map")
	for i in MatchSetup.MAPS.size():
		var next := MatchSetup.next_map(map)
		_net.send_lobby_settings(next, 2)
		if await _until(func(): return _net.lobby.get("map") == next, 5.0):
			steps += 1
		map = next
	_check(steps == MatchSetup.MAPS.size() and map == MatchSetup.MAP_PRIME, "stepping through the maps visits each one (%d)" % steps)

	# Play it: the match is built on Relay Prime.
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	add_child(pilot)
	_net.send_ready(true)
	ok = await _until(func(): return _net.my_champ_id != 0, 40.0)
	_check(ok, "the match starts")
	await _until(func(): return _structures() > 0, 5.0)
	await get_tree().create_timer(1.0).timeout
	_check(_structures() > 6, "the match is on Relay Prime (%d towers and cores)" % _structures())
	_finish()


func _structures() -> int:
	var n := 0
	for d in _known.values():
		if d.kind == "tower" or d.kind == "core":
			n += 1
	return n


func _my_seat() -> Dictionary:
	var l := _net.lobby
	var t: int = l.get("team", -1)
	var s: int = l.get("seat", -1)
	if t < 0 or s < 0 or t >= l.get("seats", []).size() or s >= l.seats[t].size():
		return {}
	return l.seats[t][s]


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
