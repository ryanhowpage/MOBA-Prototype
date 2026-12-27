extends Node
## Smoke test for a Manager Night match server (docs/events/manager-night.md).
## Run with tools/ci/run_tests.py --only team_sheets_online, which starts the
## server with tests/fixtures/team_sheets.json and passes its results folder.
## Checks:
##   - a player is told that bots play every seat; a spectator (a referee here,
##     who may do the most) gets in but can't take a seat, change the match or
##     start it early;
##   - the tournament draft starts by itself, bans in each sheet's order and
##     gives every seat a Voyager from its pool;
##   - viewers see the sheets' player names once the match starts, and nothing
##     else from the sheets, ever;
##   - the game goes on after everyone has left, and its result file has the
##     `managers` block.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const FIXTURE := "res://tests/fixtures/team_sheets.json"

var _failures := 0
var _net: DedicatedServer
var _rejected := ""
var _notices: Array = []
var _draft := {}
## Everything the server sent us that carries words.
var _heard := ""


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	var results := ""
	var replays := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--results-dir="):
			results = a.get_slice("=", 1)
		elif a.begins_with("--replay-dir="):
			replays = a.get_slice("=", 1)
	get_tree().create_timer(170.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	_net.rejected.connect(func(reason): _rejected = reason)
	_net.notice_received.connect(func(text, _color):
		_notices.append(text)
		_heard += text)
	_net.lobby_received.connect(func(state): _heard += var_to_str(state))
	_net.draft_received.connect(func(state):
		_heard += var_to_str(state)
		if not state.is_empty():
			_draft = state)
	_net.join_password = "ref"

	_net.start_client("127.0.0.1", port)
	await _until(func(): return _rejected != "", 10.0)
	_check(_rejected == DedicatedServer.BOTS_ONLY, "a player is told to spectate (%s)" % _rejected)
	_net.leave()
	await get_tree().create_timer(0.5).timeout

	_net.want_spectate = true
	_net.start_client("127.0.0.1", port)
	if not await _until(func(): return not _net.lobby.is_empty(), 10.0):
		_check(false, "the server let a spectator in")
		_finish()
		return
	_check(_net.lobby.spectator and _net.lobby.referee and _net.lobby.phase == DedicatedServer.PHASE_LOBBY, "a referee watches the lobby")
	_check(_net.lobby.countdown > 0.0 and not _net.lobby.can_watch_bots, "the draft is counting down and nobody can hurry it")
	_net.send_seat(0, 0)
	await get_tree().create_timer(0.3).timeout
	_net.send_spectate(false)
	await get_tree().create_timer(0.3).timeout
	_net.send_start()
	_net.send_series_reset()
	_net.send_lobby_settings("spire", 1)
	_net.send_lobby_rules({"draft": "standard", "series": 3, "team_names": ["Other", "Names"], "swap_sides": true})
	await get_tree().create_timer(1.0).timeout
	var comp: Dictionary = _net.lobby.comp
	_check(_net.spectating and _notices.count(DedicatedServer.BOTS_ONLY) == 2, "a spectator can't take a seat")
	_check(comp.draft == "tournament" and comp.series == 1 and comp.team_names[0] == "Nova Nine" and _net.lobby.map == "prime" and _net.lobby.team_size == 5
		and _net.lobby.phase == DedicatedServer.PHASE_LOBBY, "not even a referee can change the match")

	if not await _until(func(): return not _draft.is_empty(), 25.0):
		_check(false, "the draft starts by itself")
		_finish()
		return
	_check(_draft.tournament and _draft.teams.all(func(row): return row.all(func(seat): return not seat.human)), "the draft starts by itself, every seat a bot")
	if not await _until(func(): return _net.watch_ready, 60.0):
		_check(false, "the match welcomed us")
		_finish()
		return
	var picks: Array = _draft.teams.map(func(row): return row.map(func(seat): return _id(seat.pick)))
	var bans: Array = _draft.bans.map(func(row): return row.map(_id))
	var sheets := BotSheet.load_match_file(FIXTURE)
	var names := ["Nova Nine", "Iron Comets"]
	# Blue's glass falls first; red wanted it banned too and moves on.
	_check(bans[0].slice(0, 2) == ["glass", "sable"] and bans[1].slice(0, 2) == ["tachyon", "bulkhead"], "both teams ban by their sheets (%s)" % [bans])
	var gone: Array = bans[0] + bans[1]
	for t in 2:
		for seat in 5:
			var pool := Array(sheets[names[t]].pool_for(seat))
			if pool.any(func(id): return not id in gone and not id in picks[1 - t]):
				_check(picks[t][seat] in pool, "%s seat %d plays from its pool (%s)" % [names[t], seat, picks[t][seat]])
	_check(not "Zz " in _heard, "no player is named before the match")
	await get_tree().create_timer(3.0).timeout
	_heard += var_to_str([_net.known_units, _net.last_roster, _net.last_props, _net.last_watch_state])
	_check(_heard.length() > 1000 and _quiet(_heard), "nothing else the server sends comes from a sheet")
	var shown: Array = _net.last_roster.map(func(row): return str(row))
	for t in 2:
		for p in sheets[names[t]].players:
			_check(shown.any(func(row): return p.name in row), "viewers see %s's %s" % [names[t], p.name])

	# The referee pauses and leaves. Nobody is left to watch; the bots play on.
	_net.send_pause(true)
	_check(await _until(func(): return _net.lobby.comp.paused, 5.0), "the referee can pause")
	_net.leave()
	var file := ""
	for i in 900:
		await get_tree().create_timer(0.1).timeout
		var files := Array(DirAccess.get_files_at(results)).filter(func(f): return f.begins_with("match_")) if DirAccess.dir_exists_absolute(results) else []
		if not files.is_empty():
			file = results.path_join(files[0])
			break
	await get_tree().create_timer(0.5).timeout
	var result = JSON.parse_string(FileAccess.get_file_as_string(file)) if file != "" else null
	_check(result is Dictionary, "the game went on to its result with nobody watching")
	if result is Dictionary:
		var block: Dictionary = result.get("managers", {})
		_check(result.event_match == "ci:R1A" and result.teams[0].name == "Nova Nine" and result.series.over, "the result is the event's (%s)" % result.get("event_match"))
		_check(result.duration_seconds > 15.0, "the pause ended when the referee left (%.0f s played)" % result.duration_seconds)
		_check(block.get("version") == 1.0 and block.gold.size() >= 1 and block.players.size() == 2, "the result has the managers block")
		for t in 2:
			var rows: Array = block.players[t]
			_check(rows.map(func(r): return r.voyager) == picks[t] and rows.map(func(r): return r.lane) == BotSheet.LANES
				and rows[0].name == sheets[names[t]].players[0].name, "%s's rows match its draft and sheet" % names[t])
		_check(not "fight_sense" in JSON.stringify(result), "the result holds no settings")
	var said: Array = []
	for replay in ReplayRecorder.list(replays):
		said.append_array(ReplayRecorder.load_file(replay.path).get("messages", []))
	_check(said.size() > 100 and _quiet(var_to_str(said)), "nothing in the replay comes from a sheet (%d messages)" % said.size())
	_finish()


## No setting's name.
static func _quiet(text: String) -> bool:
	return ["skills", "fight_sense", "map_sense", "group_up", "\"pool\"", "\"plan\"", "\"style\"", "managers"].all(
		func(word: String) -> bool: return not word in text)


static func _id(path: String) -> String:
	return path.get_file().get_basename()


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
