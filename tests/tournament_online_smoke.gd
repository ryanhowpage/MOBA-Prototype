extends Node
## Two-player tournament integration test. Run with tools/ci/run_tests.py
## --only tournament_online_smoke so the server and both clients share a port.
## The referee attempts to start before the second player joins, then tests
## disconnect, rejoin, pause, remake and the final JSON decision.

const PAUSE_BUDGET := 10.0  # --pause-seconds in tools/ci/run_tests.py

var _failures := 0
var _net: DedicatedServer
var _port := DedicatedServer.DEFAULT_PORT
var _results_dir := ""
var _orders_dir := ""
var _rejected := ""
var _drafts: Array = []
var _welcomes := 0
var _notices: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			_port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--check-orders="):
			_orders_dir = a.get_slice("=", 1)
		if a.begins_with("--results-dir="):
			_results_dir = a.get_slice("=", 1)
	get_tree().create_timer(395.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	_net.rejected.connect(func(reason): _rejected = reason)
	_net.draft_received.connect(func(st): if not st.is_empty(): _drafts.append(st))
	_net.welcomed.connect(func(_c, _t):
		_welcomes += 1
		_net.send_loaded())
	_net.notice_received.connect(func(message, _color): _notices.append(message))
	if "--partner" in OS.get_cmdline_user_args():
		_partner()
	else:
		_run()


func _partner() -> void:
	PlayerProfile._cached = "Second Player"
	_net.join_password = "pw"
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.press_start = false
	add_child(pilot)
	_net.start_client("127.0.0.1", _port)
	var long_pause := await _until(func(): return _net.lobby.get("comp", {}).get("pause_elapsed", 0.0) > PAUSE_BUDGET, 90.0)
	_check(long_pause and Game.paused and _net.lobby.comp.pause_budget == PAUSE_BUDGET, "official team pause stays frozen past the configured budget")
	_net.send_pause(false)
	_check(await _until(func(): return _notices.has("Only the pausing team or a referee can resume an official match."), 4.0), "opponent cannot resume an official pause")
	var held := await _until(func():
		for row in _net.lobby.get("seats", []):
			for seat in row:
				if seat.get("held", false) and seat.name == "Ref Player":
					return true
		return false, 100.0)
	_check(held and Game.paused, "disconnect holds the named seat and pauses the match")
	await _until(func(): return _net.winner_team >= 0, 60.0)
	# Keep the results session occupied while the referee reconnects as a spectator.
	await _until(func(): return "Results Spectator" in _net.lobby.get("spectators", []), 10.0)
	_finish()


func _run() -> void:
	_check_event_rules()
	PlayerProfile._cached = "Ref Player"
	# Keep the protocol and password valid; vary only the identity field.
	var fingerprint = preload("res://net/tournament_fingerprint.gd")
	var original: PackedStringArray = fingerprint.identity().duplicate()
	_net.join_password = "pw"
	for i in 2:
		fingerprint._identity = original.duplicate()
		fingerprint._identity[i] = "different"
		_net.want_spectate = i == 1
		_net.start_client("127.0.0.1", _port)
		await _until(func(): return _rejected != "", 8.0)
		_check(_rejected.contains("Tournament build") and _net.lobby.is_empty(), "tournament refuses mismatched player build or spectator data")
		_net.leave()
		await get_tree().create_timer(0.5).timeout
		_rejected = ""
	fingerprint._identity = original
	_net.want_spectate = false
	_net.join_password = "nope"
	_net.start_client("127.0.0.1", _port)
	await _until(func(): return _rejected != "", 8.0)
	_check(_rejected.contains("password"), "a wrong password is refused (%s)" % _rejected)
	_net.leave()
	await get_tree().create_timer(0.5).timeout
	_rejected = ""
	_net.join_password = "ref"
	_net.start_client("127.0.0.1", _port)
	if not await _until(func(): return not _net.lobby.is_empty(), 10.0):
		_check(false, "the server sent its lobby")
		_finish()
		return
	var l := _net.lobby
	var c: Dictionary = l.get("comp", {})
	_check(_rejected == "", "the admin password gets in")
	_check(l.get("admin", false) and l.get("referees", []).size() == 1, "we are the referee")
	_check(c.get("draft") == "tournament" and int(c.get("series")) == 3 and c.get("password") == true,
		"the lobby carries the tournament rules (%s, Bo%s)" % [c.get("draft"), c.get("series")])
	_net.send_lobby_rules({"team_names": ["Comets", "Void Eaters"]})
	await _until(func(): return _net.lobby.get("comp", {}).get("team_names", [""])[0] == "Comets", 5.0)
	_check(Game.team_name(0) == "Comets" and Game.team_name(1) == "Void Eaters", "team names reach the client (%s / %s)" % [Game.team_name(0), Game.team_name(1)])

	var old_side := int(_net.lobby.team)
	_net.send_lobby_rules({"swap_sides": true, "first_team": 1})
	_check(await _until(func(): return _net.lobby.team == 1 - old_side and _net.lobby.first_team == 1, 4.0),
		"referee swaps the seated player and selects Red to draft first")
	_net.send_lobby_rules({"swap_sides": true})
	_check(await _until(func(): return _net.lobby.team == old_side and Game.team_name(0) == "Comets", 4.0),
		"second swap restores sides and team names")
	_net.send_start()
	_check(await _until(func(): return _notices.has("Every seat must be filled for a tournament match"), 5.0), "empty seats refuse referee start")
	_net.leave()
	await get_tree().create_timer(0.5).timeout
	_net.join_password = "pw"
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.press_start = false
	add_child(pilot)
	_net.start_client("127.0.0.1", _port)
	await _until(func(): return not _net.lobby.is_empty(), 6.0)
	_net.send_lobby_rules({"swap_sides": true, "first_team": 0})
	if not await _until(func(): return _net.my_champ_id != 0, 120.0):
		_check(false, "the draft finished and gave us a Voyager")
		_finish()
		return
	var tour := not _drafts.is_empty() and _drafts.all(func(st): return st.get("tournament", false))
	_check(Game.team_name(0) == "Comets" and _net.lobby.first_team == 1, "ordinary players cannot change tournament selection")
	_check(not _drafts.is_empty() and _drafts[0].get("banning_team") == 1, "Red opens the tournament draft")
	_check(tour, "the draft was the tournament format")
	var one_ban_turns := false
	for st in _drafts:
		if st.get("phase", "") == Draft.PHASE_BAN and int(st.get("banning_team", -1)) >= 0:
			one_ban_turns = true
	_check(one_ban_turns, "bans came one team at a time")

	# Pause in the match.
	await get_tree().create_timer(4.0).timeout
	var me := int(_net.my_champ_id)
	_net.send_pause(true)
	var paused := await _until(func(): return _net.lobby.get("comp", {}).get("paused", false), 5.0)
	_check(paused and Game.paused, "the team pauses the official match")
	await get_tree().create_timer(0.5).timeout
	var before := _positions()
	var t0: float = _net._private_whole.get("match_time", 0.0)
	_net.send_move(Vector3(0, 0, 0))
	await get_tree().create_timer(2.0).timeout
	var after := _positions()
	var moved := 0
	for id in before:
		if after.has(id) and before[id].distance_to(after[id]) > 0.05:
			moved += 1
	_check(moved == 0, "nothing moves while paused (%d of %d units moved)" % [moved, before.size()])
	var t1: float = _net._private_whole.get("match_time", 0.0)
	_check(absf(t1 - t0) < 0.2, "the match clock stops (%.1f -> %.1f)" % [t0, t1])
	var past_budget := await _until(func(): return _net.lobby.comp.pause_elapsed >= PAUSE_BUDGET + 5.0, 45.0)
	_check(past_budget and _net.lobby.comp.pause_budget == PAUSE_BUDGET and Game.paused and _net.lobby.comp.resume_left < 0.0, "official pause has no automatic resume")
	_net.send_pause(false)
	var resumed := await _until(func(): return not _net.lobby.get("comp", {}).get("paused", true), 8.0)
	_check(resumed and not Game.paused, "resume counts down and play starts again")
	_net.send_move(Vector3.ZERO)
	await get_tree().create_timer(2.0).timeout
	var later := _positions()
	moved = 0
	for id in after:
		if later.has(id) and after[id].distance_to(later[id]) > 0.05:
			moved += 1
	_check(moved > 0, "units move again after the pause (%d)" % moved)
	_check(me != 0, "")

	_net.join_password = "ref"
	var original_team := _net.my_team
	var original_seat: int = _net.lobby.seat
	_net.leave()
	await get_tree().create_timer(2.0).timeout
	_net.start_client("127.0.0.1", _port)
	_check(await _until(func(): return _net.my_champ_id != 0, 10.0) and _net.my_champ_id == me and _net.my_team == original_team and _net.lobby.seat == original_seat, "rejoins the same Voyager and seat")
	_check(Game.paused, "rejoin keeps the referee pause")
	var welcomes := _welcomes
	var drafts := _drafts.size()
	_net.send_lobby_rules({"swap_sides": true, "first_team": 0})
	_net.rpc_remake.rpc_id(1)
	_check(await _until(func(): return _welcomes > welcomes, 10.0) and _drafts.size() == drafts and int(_net.lobby.comp.games) == 0, "remake starts the same matchup without draft or series credit")
	await get_tree().create_timer(1.5).timeout
	_check(Game.team_name(0) == "Comets" and _net.lobby.first_team == 1, "mid-match referee selection is refused")
	_net.rpc_set_winner.rpc_id(1, original_team)
	# The referee decision counts exactly once.
	if not await _until(func(): return _net.winner_team >= 0, 60.0):
		_check(false, "the match ended")
		_finish()
		return
	await _until(func(): return int(_net.lobby.get("comp", {}).get("games", 0)) >= 1, 5.0)
	var cs: Dictionary = _net.lobby.get("comp", {})
	_check(int(cs.get("games", 0)) == 1 and int(cs.series_wins[_net.winner_team]) == 1 and not cs.series_over,
		"game 1 of the best of 3 is counted (%s)" % [cs.get("series_wins")])
	if _results_dir != "":
		var files := DirAccess.get_files_at(_results_dir)
		_check(files.size() >= 1, "a result file is written (%d in %s)" % [files.size(), _results_dir])
		if files.size() >= 1:
			files.sort()
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(_results_dir + "/" + files[-1]))
			_check(parsed is Dictionary and parsed.get("decided_by") == "referee" and parsed.fearless and parsed.used_voyagers[original_team].has(pilot.locked) and parsed.teams[0].name == "Comets" and parsed.draft.format == "tournament"
				and parsed.teams[0].players.size() >= 1 and parsed.draft.picks.size() == int(_net.lobby.get("team_count", 2)) and parsed.teams.size() == parsed.draft.picks.size(),
				"it names the teams, the draft and every player")
	if _orders_dir != "":
		_check_orders()
	var duration := _net.final_match_seconds
	_check(duration > 0.0, "match result includes the elapsed game time")
	_net.leave()
	PlayerProfile._cached = "Results Spectator"
	_net.join_password = "pw"
	_net.want_spectate = true
	_net.start_client("127.0.0.1", _port)
	var received := await _until(func(): return _net.watch_ready and _net.winner_team >= 0, 8.0)
	_check(received and is_equal_approx(_net.final_match_seconds, duration),
		"a late spectator receives the same final duration as a player")
	if received:
		var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
		add_child(world)
		var shown := await _until(func(): return world._spec_hud != null and world._spec_hud._post_game != null, 3.0)
		_check(shown and is_equal_approx(world._spec_hud._post_game.match_seconds, duration),
			"the spectator results screen displays the completed match clock")
	_finish()


func _check_orders() -> void:
	var saw_move := false
	var saw_pause := false
	var paired := false
	for file in DirAccess.get_files_at(_orders_dir):
		if not file.ends_with(".orders.jsonl"):
			continue
		var rows := FileAccess.get_file_as_string(_orders_dir.path_join(file)).strip_edges().split("\n")
		var header = JSON.parse_string(rows[0])
		# The replay keeps its .part name until the server closes it (ReplayRecorder.publish).
		paired = header is Dictionary and header.get("type") == "header" and (FileAccess.file_exists(_orders_dir.path_join(header.replay))
			or FileAccess.file_exists(_orders_dir.path_join(header.replay + ".part")))
		for i in range(1, rows.size()):
			var row = JSON.parse_string(rows[i])
			if row is Dictionary and int(row.get("seq", -1)) == i:
				saw_move = saw_move or (row.order == "move" and row.args.get("pos") == [0.0, 0.0])
				saw_pause = saw_pause or (row.order == "pause" and row.args.get("on") == true)
	_check(paired and saw_move and saw_pause, "paired server order log captures the player's movement and pause requests")


func _check_event_rules() -> void:
	var server := DedicatedServer.new()
	server.map_id = MatchSetup.MAP_PRIME
	server.comp.read_arg("tournament", "")
	server.comp.read_arg("event-match", "delta-cup-2027:US1")
	server.comp.read_arg("first-team", "1")
	server.comp.on_draft_start()
	_check(server._draft_first_team() == 1, "launch flag selects Red")
	server.comp.on_match_won(1)
	server.comp.on_draft_start()
	_check(server._draft_first_team() == 1, "launch selection persists across games")
	server._build_seats()
	server._held_seats["held"] = [1, 0]
	server.comp.series_wins = [2, 1, 0]
	server.comp.used_voyagers = [["A"], ["B"], []]
	server.comp.pauses_used = [2, 1, 0]
	server.comp.pause_seconds_used = [55.0, 20.0, 0.0]
	server._swap_sides()
	_check(server._held_seats.held == [0, 0] and server.comp.series_wins == [1, 2, 0]
		and server.comp.used_voyagers == [["B"], ["A"], []] and server.comp.pauses_used == [1, 2, 0]
		and server.comp.pause_seconds_used == [20.0, 55.0, 0.0], "held seats, scores, fearless locks and pause counters move together")
	server.map_id = MatchSetup.MAP_DELTA
	_check(server._draft_first_team() == 0, "Delta always drafts Blue first")
	server._on_team_eliminated(2, 0)
	var result := server._result_info(0, [])
	_check(result.event_match == "delta-cup-2027:US1" and result.teams[0].eliminated_at == null
		and result.teams[2].eliminated_at == Game.match_time, "Delta result identifies its event match and elimination time")
	server.free()


func _positions() -> Dictionary:
	var out := {}
	for id in _net._snap_rows:
		var r: Array = _net._snap_rows[id]
		out[id] = Vector2(r[1], r[2])
	return out


func _until(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while not cond.call() and t < timeout:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	return cond.call()


func _check(ok: bool, what: String) -> void:
	if what == "":
		return
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
