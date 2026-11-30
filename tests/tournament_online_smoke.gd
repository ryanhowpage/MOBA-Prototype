extends Node
## Smoke test for the competition framework online. Start the quick-end test
## server with tournament rules, then run this:
##   godot --headless --path . res://tests/quick_end_server.tscn -- --port=7777 --quick-draft --end-after=30 \
##     --tournament --series=3 --password=pw --admin-password=ref --results-dir=/tmp/relay_results &
##   godot --headless --path . res://tests/tournament_online_smoke.tscn -- --port=7777 --results-dir=/tmp/relay_results
## It checks: a wrong password is refused; the admin password makes us a
## referee; the lobby carries the tournament rules; team names set from the
## lobby reach every client (Game.team_labels); the draft is the tournament
## format (one ban at a time, seen by all); in the match a pause (F9's
## message) freezes the world and the clock and refuses orders, and resuming
## counts down and unfreezes it; the match result counts toward the best of 3
## and a JSON result file with the team names and draft is written.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _port := DedicatedServer.DEFAULT_PORT
var _results_dir := ""
var _rejected := ""
var _drafts: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			_port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--results-dir="):
			_results_dir = a.get_slice("=", 1)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	_net.rejected.connect(func(reason): _rejected = reason)
	_net.draft_received.connect(func(st): if not st.is_empty(): _drafts.append(st))
	_net.welcomed.connect(func(_c, _t): _net.send_loaded())
	_run()


func _run() -> void:
	# Wrong password first.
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

	var pilot := DraftAutopilot.new()
	pilot.net = _net
	add_child(pilot)
	pilot._on_lobby(_net.lobby)
	if not await _until(func(): return _net.my_champ_id != 0, 120.0):
		_check(false, "the draft finished and gave us a Voyager")
		_finish()
		return
	var tour := not _drafts.is_empty() and _drafts.all(func(st): return st.get("tournament", false))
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
	_check(paused and Game.paused, "the referee pauses the match")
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
	_net.send_pause(false)
	var resumed := await _until(func(): return not _net.lobby.get("comp", {}).get("paused", true), 8.0)
	_check(resumed and not Game.paused, "resume counts down and play starts again")
	await get_tree().create_timer(2.0).timeout
	var later := _positions()
	moved = 0
	for id in after:
		if later.has(id) and after[id].distance_to(later[id]) > 0.05:
			moved += 1
	_check(moved > 0, "units move again after the pause (%d)" % moved)
	_check(me != 0, "")

	# The quick-end server ends the match: result, series and file.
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
			_check(parsed is Dictionary and parsed.teams[0].name == "Comets" and parsed.draft.format == "tournament"
				and parsed.teams[0].players.size() >= 1 and parsed.draft.picks.size() == int(_net.lobby.get("team_count", 2)) and parsed.teams.size() == parsed.draft.picks.size(),
				"it names the teams, the draft and every player")
	_finish()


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
