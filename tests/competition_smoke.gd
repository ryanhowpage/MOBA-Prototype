extends Node
## Tests for the competition rules, no network:
##   godot --headless --path . res://tests/competition_smoke.tscn
## Tournament draft (net/draft.gd with tournament = true): the 5v5 turn order
## (bans A B A B A B, picks A BB AA B, bans B A B A, picks B AA B), that every
## team sees each ban as it lands, that a humans-and-bots draft finishes with
## every Voyager used once, and The Delta's three-team order. Competition
## (net/competition.gd): team names are cleaned up, passwords and the admin
## password, pause limits (per team count, the other team's wait, referee
## pauses, running out of pause time), best-of-3 series scoring, and the
## result file is written as JSON. First Selection (DedicatedServer): the
## holder takes a side or the order, the other team the other, sides swap
## to match, bots and timeouts choose on their own, and the series loser
## holds it next game.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

class ResultsServer extends DedicatedServer:
	var updates: Array = []

	func _admin_sender() -> int:
		return 7

	func _broadcast_lobby() -> void:
		updates.append(_lobby_state(7))


var _failures := 0
var _rules: DraftRules
var _pool: Array


func _ready() -> void:
	_rules = load("res://data/draft_rules.tres")
	_pool = ChampionSelect.find_champions()
	_test_disconnect_resume()
	_test_abandoned_tournament()
	_test_jammer_remake()
	_test_delayed_results()
	_test_drain_returns()
	_test_role_budget()
	_test_disconnect_banner()
	_test_order_5v5()
	_test_visible_bans()
	_test_full_draft(2, 5)
	_test_full_draft(3, 3)
	_test_order_delta()
	_test_names_and_passwords()
	_test_pauses()
	_test_series_and_results()
	_test_event_series()
	_test_integrity()
	_test_bug_remake()
	_test_delta_result()
	_test_first_selection()
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _new(teams: int, size: int) -> Draft:
	var d := Draft.new()
	d.tournament = true
	d.setup(_rules, teams, size, _pool, 0, 99)
	return d


## "bA bB ... pA pBB ..." for the draft's turns.
func _order_text(d: Draft) -> String:
	var parts: Array = []
	for turn in d.turns:
		var letters := ""
		for slot in turn.slots:
			letters += "ABC"[slot.team]
		parts.append(("b" if turn.phase == Draft.PHASE_BAN else "p") + letters)
	return " ".join(parts)


func _test_order_5v5() -> void:
	var d := _new(2, 5)
	var want := "bA bB bA bB bA bB pA pBB pAA pB bB bA bB bA pB pAA pB"
	_check(_order_text(d) == want, "5v5 tournament order: %s" % _order_text(d))
	_check(d.bans[0].size() == 5 and d.bans[1].size() == 5, "five bans each in 5v5")


func _test_visible_bans() -> void:
	var d := _new(2, 5)
	d.set_human(0, 0, true, 11, "A1")
	d.set_human(1, 0, true, 22, "B1")
	d.start()
	_check(d.phase == Draft.PHASE_BAN and d.active_slots().size() == 1 and d.active_slots()[0].team == 0,
		"the first turn is one ban, for team A")
	var st_b := d.state_for(1)
	_check(st_b.get("banning_team", -1) == 0 and st_b.active.size() == 1, "team B sees that team A is banning")
	var c: ChampionData = _pool[0]
	_check(d.lock(1, 0, c) != "", "team B can't ban on team A's turn")
	_check(d.lock(0, 0, c) == "", "team A bans")
	var shown: Array = d.state_for(1).bans[0]
	_check(shown[0] == c.resource_path, "team B sees team A's ban at once (%s)" % shown[0])
	_check(d.state_for(-1).bans[0][0] == c.resource_path, "spectators see it too")
	_check(d.active_slots().size() == 1 and d.active_slots()[0].team == 1, "then it is team B's ban")
	_check(d.lock(1, 0, c) != "", "a banned Voyager can't be banned again")


func _test_full_draft(teams: int, size: int) -> void:
	var d := _new(teams, size)
	for team in teams:
		for seat in size:
			d.set_human(team, seat, true, 10 + team * size + seat)
	d.start()
	var t := 0.0
	while not d.is_done() and t < 2000.0:
		var act := d.active_slots()
		for slot in act:
			var seat: int = slot.ban % size if slot.ban >= 0 else slot.seat
			for c in _pool:
				if d.is_free(c) and d.lock(slot.team, seat, c) == "":
					break
		d.tick(0.5)
		t += 0.5
	_check(d.is_done(), "%d teams of %d: the tournament draft finishes" % [teams, size])
	var seen := {}
	var unique := true
	for row in d.picks():
		for c in row:
			if c == null or seen.has(c):
				unique = false
			seen[c] = true
	for row in d.bans:
		for c in row:
			if c != null and seen.has(c):
				unique = false
			if c != null:
				seen[c] = true
	_check(unique, "%d teams of %d: every pick and ban is a different Voyager" % [teams, size])


func _test_order_delta() -> void:
	var d := _new(3, 3)
	var want := "pB bA bB bC bC bB bA pA pCC pB pA pB pA pC"
	var got := _order_text(d)
	# Bans: 2 each for three Voyagers a team (1 per phase).
	_check(d.bans[0].size() == 2, "The Delta: two bans each")
	_check(got == want, "The Delta order: %s" % got)


func _test_names_and_passwords() -> void:
	_check(Competition.clean_name("  Team <Nebula>!!  ") == "Team Nebula", "team names are cleaned up")
	_check(Competition.clean_name("A Very Long Team Name Indeed 123").length() <= Competition.MAX_NAME_LENGTH, "team names are cut to %d letters" % Competition.MAX_NAME_LENGTH)
	var c := Competition.new()
	_check(c.check_password("") == "" and c.check_password("x") == "", "no password: anyone joins")
	c.password = "open sesame"
	c.admin_password = "ref"
	_check(c.check_password("nope") == "wrong" and c.check_password("") == "wrong", "a wrong password is refused")
	_check(c.check_password("open sesame") == "", "the right password lets you in")
	_check(c.check_password("ref") == "admin", "the admin password makes a referee")
	var baked := Competition.new()
	_check(not baked.is_admin_password("") and not baked.is_admin_password("x"), "no password, no referee")
	baked._admin_salt = "salt"
	baked._admin_hash = Competition.password_hash("ref", "salt")
	_check(baked.check_password("ref") == "admin", "the hash in the DEV server's build knows its password")
	_check(baked.check_password("nope") == "" and not baked.is_admin_password("") and not baked.is_admin_password(baked._admin_hash),
		"the hash itself, an empty and a wrong password make no referee")
	_check(c.set_rules({"team_names": ["Comets", "Void Eaters"], "draft": "tournament", "series": 3}), "rules change")
	_check(c.team_names[0] == "Comets" and c.draft_format == "tournament" and c.series_length == 3, "names, format and series are set")
	_check(not c.set_rules({"series": 4, "draft": "nonsense"}), "bad rules are ignored")


func _test_pauses() -> void:
	var c := Competition.new()
	_check(c.try_pause(0, "A", false) != "", "standard draft: players can't pause")
	_check(c.try_pause(-1, "Ref", true) == "", "a referee can always pause")
	_check(c.try_resume(0, false) != "", "only a referee resumes a referee's pause")
	_check(c.try_resume(-1, true) == "", "the referee resumes")
	_tick(c, Competition.RESUME_COUNTDOWN + 0.2)
	_check(not c.paused, "play resumes after the countdown")
	c.draft_format = Competition.FORMAT_TOURNAMENT
	c.on_match_start()
	_check(c.try_pause(0, "A", false) == "", "tournament: team A pauses")
	_check(c.try_pause(1, "B", false) != "", "no pausing a paused match")
	_tick(c, 5.0)
	_check(c.try_resume(1, false) != "", "team B must wait %d s to resume" % int(c.pause_min))
	_check(c.try_resume(0, false) == "", "team A resumes at once")
	_tick(c, Competition.RESUME_COUNTDOWN + 0.2)
	_check(not c.paused and absf(c.pause_seconds_used[0] - 5.0) < 0.6, "team A used about 5 s (%.1f)" % c.pause_seconds_used[0])
	for i in c.pauses_per_team - 1:
		c.try_pause(0, "A", false)
		c.try_resume(0, false)
		_tick(c, Competition.RESUME_COUNTDOWN + 0.2)
	_check(c.try_pause(0, "A", false) != "", "a team has %d pauses a game" % c.pauses_per_team)
	c.on_match_start()
	c.set_rules({"official": false})
	c.pause_budget = 10.0
	c.try_pause(1, "B", false)
	var said := ""
	for i in 30:
		var w := c.tick(0.5)
		if w != "":
			said = w if said == "" else said
	_check(said == "out_of_time" and not c.paused, "a team out of pause time is resumed")


func _tick(c: Competition, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		c.tick(0.1)
		t += 0.1


func _test_series_and_results() -> void:
	var series := Competition.new()
	series.read_arg("series", "3")
	series.read_arg("tournament", "")
	_check(series.fearless and series.official, "tournament series defaults")
	series.on_match_won(0, [[_pool[0]], [_pool[1]]])
	_check(series.used_voyagers[0] == [_pool[0].resource_path], "finished picks belong to their team slot")
	series.reset_series()
	_check(series.used_voyagers == [[], [], []], "a fresh series clears every lock")
	series.read_arg("no-fearless", "")
	_check(not series.fearless and series.set_rules({"fearless": true}) and series.fearless, "server and referee fearless overrides")
	var c := Competition.new()
	c.series_length = 3
	c.team_names = ["Comets", "Void Eaters", ""]
	_check(c.on_match_won(0).begins_with("Series"), "game 1 counts")
	_check(not c.series_over, "1-0 is not over in a best of 3")
	var line := c.on_match_won(0)
	_check(c.series_over and line.begins_with("Comets wins the series"), "2-0 wins it: %s" % line)
	c.selection_team = 1
	c.on_draft_start()
	_check(c.selection_team == 1, "New series honors the lobby's First Selection")
	_check(c.series_wins[0] == 0 and not c.series_over, "the next draft starts a new series")
	c.results_dir = "user://test_results"
	var path := c.write_result({"winner": 0, "teams": []})
	_check(path != "" and FileAccess.file_exists(path), "the result file is written (%s)" % path)
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(parsed is Dictionary and int(parsed.winner) == 0, "and reads back as JSON")
	DirAccess.remove_absolute(path)


func _test_bug_remake() -> void:
	_check(Competition.remake_allowed(179.9, false, "") and not Competition.remake_allowed(180.0, false, ""), "early remake ends at three minutes")
	_check(not Competition.remake_allowed(1.0, true, "") and Competition.remake_allowed(900.0, true, "bug"), "only a bug reason permits a late remake")
	var c := Competition.new()
	c.results_dir = "user://test_bug_remake_%d" % Time.get_ticks_usec()
	var info := {"finished_at": "test", "duration_seconds": 900.0, "winner": -1}
	_check(c.write_bug_remake(info, "Ref"), "bug remake writes its result and audit entry")
	var audit = JSON.parse_string(FileAccess.get_file_as_string(c.results_dir.path_join("remakes.jsonl")))
	if audit is Dictionary:
		var result = JSON.parse_string(FileAccess.get_file_as_string(c.results_dir.path_join(audit.result)))
		_check(audit.reason == "bug" and audit.referee == "Ref" and result.remake_reason == "bug" and result.winner == null and c.games_played == 0, "bug remake has an audit trail and no scored game")
	for file in DirAccess.get_files_at(c.results_dir):
		DirAccess.remove_absolute(c.results_dir.path_join(file))
	DirAccess.remove_absolute(c.results_dir)


func _test_delta_result() -> void:
	var server := DedicatedServer.new()
	server.map_id = MatchSetup.MAP_DELTA
	server._structure_damage = [{}, {0: 20.0, 2: 80.0}, {0: 75.0, 1: 25.0}]
	server._reactor_captures = [2, 0, 1]
	Game.eliminated = [1, 2]
	var result := server._result_info(0, [])
	_check(result.placement == [0, 2, 1], "first eliminated places last on The Delta")
	_check(result.teams[2].cores_credited == 1 and result.teams[0].cores_credited == 1 and result.teams[1].cores_credited == 0, "each core belongs to the highest structure damage team")
	_check(result.teams[0].reactor_captures == 2 and result.teams[2].reactor_captures == 1, "Delta results preserve reactor counts")
	Game.eliminated.clear()
	server.free()


func _test_integrity() -> void:
	var fingerprint = preload("res://net/tournament_fingerprint.gd")
	var report = preload("res://net/tournament_integrity_report.gd")
	var expected: PackedStringArray = fingerprint.identity()
	_check(fingerprint.matches(expected, expected[0], expected[1]), "matching tournament identity is accepted")
	_check(not fingerprint.matches(expected, "", expected[1]) and not fingerprint.matches(expected, expected[0], "bad"), "missing build and wrong data are rejected")
	var root := "user://integrity-smoke-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(root)
	var data_path := root.path_join("rules.json")
	var f := FileAccess.open(data_path, FileAccess.WRITE)
	f.store_string("one\n")
	f.close()
	var before: String = fingerprint.data_digest(root)
	f = FileAccess.open(data_path, FileAccess.WRITE)
	f.store_string("one\r\n")
	f.close()
	_check(before.length() == 64 and before == fingerprint.data_digest(root), "data fingerprints normalize checkout line endings")
	f = FileAccess.open(data_path, FileAccess.WRITE)
	f.store_string("two\n")
	f.close()
	_check(before != fingerprint.data_digest(root), "changed gameplay data changes the fingerprint")
	var log_path := root.path_join("game.orders.jsonl")
	f = FileAccess.open(log_path, FileAccess.WRITE)
	f.store_line(JSON.stringify({"type":"header","version":1,"replay":"game.rrep"}))
	for i in 23:
		var row := {"type":"order","seq":i+1,"t_ms":i*10,"match_s":1,"peer":11,"seat":0,"team":0,
				"order":"attack","args":{"target_id":7}}
		if i == 0:
			row.target_visible = false
		if i == 1:
			row.target_visible = true
			row.target_visible_ms = 40
		if i == 2:
			row.team = 1
		f.store_line(JSON.stringify(row))
	f.close()
	report.write_report(log_path)
	var report_path := root.path_join("game.integrity.json")
	var summary = JSON.parse_string(FileAccess.get_file_as_string(report_path))
	_check(summary is Dictionary and summary.seats.size() == 2, "private integrity report separates seats across teams")
	if summary is Dictionary and summary.seats.size() == 2:
		var flags: Dictionary = summary.seats[0].findings
		_check(flags.get("apm_burst", {}).get("count") == 1 and flags.get("fast_target", {}).get("count") == 1 and flags.get("fogged_target", {}).get("count") == 1, "burst, reaction and fog evidence counted independently")
		_check(summary.seats[1].findings.is_empty(), "unknown target visibility supplies no reaction or fog evidence")
	# The event copy uses the actual scored filename, independent of the replay stem.
	var server := _selection_server(0)
	server.comp.results_dir = root.path_join("results")
	server.comp.event_match = "cup:S1R1A"
	server._seats[0][0] = 11
	server._peers[11] = {"name": "Test Ref Seat", "ready": true}
	server._orders = PlayerOrderLog.new()
	var header := {"protocol": DedicatedServer.PROTOCOL_VERSION, "map": "delta", "started_at": "test"}
	var replay_path := root.path_join("event.rrep")
	_check(server._orders.open(replay_path, header, server.comp.event_match), "event order log opens")
	server._orders.record(11, 0, 0, "attack", {"target_id":7}, 123.4, false)
	var result := server.comp.write_result({"event_match":server.comp.event_match})
	server._finish_order_log(result)
	var copy_path := server.comp.results_dir.path_join("integrity_" + result.get_file())
	var copied = JSON.parse_string(FileAccess.get_file_as_string(copy_path))
	_check(copied is Dictionary and copied.event_match == server.comp.event_match and copied.seats[0].player == "Test Ref Seat" and copied.seats[0].findings.fogged_target.count == 1, "server copies a named seat report beside its exact result")
	_check(not FileAccess.get_file_as_string(result).contains("Test Ref Seat") and not FileAccess.get_file_as_string(root.path_join("event.integrity.json")).contains("Test Ref Seat"), "private seat names stay outside result and replay sidecar")
	if "--emit-test-integrity" in OS.get_cmdline_user_args():
		print("TEST_INTEGRITY ", JSON.stringify({"game":result.get_file(), "file":copy_path.get_file(), "report":copied}))
	for path in [copy_path, result, server.comp.results_dir, root.path_join("event.orders.jsonl"), root.path_join("event.integrity.json")]:
		DirAccess.remove_absolute(path)
	server.free()
	for path in [report_path, log_path, data_path, root]:
		DirAccess.remove_absolute(path)


func _selection_server(holder: int) -> DedicatedServer:
	var server := DedicatedServer.new()
	server.map_id = MatchSetup.MAP_PRIME
	server.comp.draft_format = Competition.FORMAT_TOURNAMENT
	server.comp.team_names = ["Wolves", "Kings", ""]
	server.comp.selection_team = holder
	server._seats = [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]
	return server


func _test_event_series() -> void:
	var server := _selection_server(0)
	var c := server.comp
	server.idle_timeout = 300
	c.series_over = true
	_check(server._idle_exit_seconds() == 300, "finished custom lobbies keep their timeout")
	c.series_over = false
	c.read_arg("series-wins", "1,0")
	c.read_arg("start-wins", "1,0")
	c.read_arg("event-match", "cup:GF")
	c.read_arg("series", "5")
	_check(c.restore_event_series(2) and c.series_wins == [1, 0, 0] and c.state().games == 0, "Grand Final starts at 1-0 in game one")
	_check(server._idle_exit_seconds() == 300, "unfinished events keep their timeout")
	c.on_match_won(0)
	_check(not c.series_over, "upper winner still needs one game")
	server._swap_sides()
	_check(c.on_match_won(1) == "Wolves wins the series 3-0" and c.series_over and c.games_played == 2, "side swap carries the lead to Red and ends the final in two games")
	_check(server._idle_exit_seconds() == 60, "empty finished event exits after one minute")
	for connections in [server._peers, server._referees, server._spectators, server._held_seats, server._pending]:
		connections[10] = true
		_check(server._idle_exit_seconds() == 0, "occupied event cannot exit")
		connections.clear()
	c.reset_series()
	_check(c.series_wins == [0, 1, 0] and c.games_played == 0 and not c.series_over, "referee reset retains only the head start on its current side")
	server.free()

	server = _selection_server(1)
	c = server.comp
	c.read_arg("event-match", "cup:GF")
	c.read_arg("series", "5")
	c.read_arg("series-wins", "1,2")
	c.read_arg("start-wins", "0,1")
	_check(c.restore_event_series(2) and c.games_played == 2, "a recreated final excludes the awarded win from the game number")
	c.reset_series()
	_check(c.series_wins == [0, 1, 0] and c.games_played == 0, "reset removes played wins but keeps the final advantage")
	server.free()

	server = _selection_server(1)
	c = server.comp
	c.read_arg("event-match", "cup:US1")
	c.read_arg("series", "3")
	c.read_arg("series-wins", "1,1")
	c.read_arg("used-voyagers", "torque,glass:vigil,keel")
	_check(c.restore_event_series(2) and c.state().games == 2 and c.series_wins == [1, 1, 0], "recreate resumes game three at 1-1")
	server._swap_sides()
	_check(c.used_voyagers == [["res://data/vigil.tres", "res://data/keel.tres"], ["res://data/torque.tres", "res://data/glass.tres"], []], "fearless locks follow both teams")
	_check(c.on_match_won(1) == "Wolves wins the series 2-1", "winner's score is first")
	c.reset_series()
	_check(c.used_voyagers == [[], [], []] and c.series_wins == [0, 0, 0], "a fresh best of three clears games and locks")
	for invalid in ["-1,1", "1.5,1", "1", "2,1"]:
		c.read_arg("series-wins", invalid)
		_check(not c.restore_event_series(2), "reject bad series score " + invalid)
	c.read_arg("series-wins", "1,1")
	c.read_arg("used-voyagers", "../glass:keel")
	_check(not c.restore_event_series(2) and c.series_wins == [0, 0, 0], "malformed locks cannot partially restore a score")
	server.free()


func _test_first_selection() -> void:
	var server := _selection_server(0)
	_check(server._needs_selection(), "a two-team tournament with no fixed order opens with First Selection")
	server._begin_selection(true)
	_check(server.phase == DedicatedServer.PHASE_SELECTION and server._selection_chooser() == 0, "the holder chooses first")
	_check(server._selection_options() == ["blue", "red", "first", "second"], "the holder may take a side or an order")
	_check(not server._choose_selection(1, "blue"), "the other team can't choose for the holder")
	_check(server._choose_selection(0, "red"), "the holder takes Red side")
	_check(server._selection_chooser() == 1 and server._selection_options() == ["first", "second"], "then the other team picks the draft order")
	_check(server._choose_selection(1, "first"), "the other team chooses to draft first")
	_check(server.comp.team_names[1] == "Wolves" and server.comp.team_names[0] == "Kings", "sides swap so the holder plays Red")
	_check(server._draft_first_team() == 0 and server.phase == DedicatedServer.PHASE_DRAFT, "Kings (now Blue) draft first and the draft starts")
	server.draft = null
	server.free()

	server = _selection_server(1)
	server._begin_selection(true)
	server._choose_selection(1, "second")
	_check(server._selection_options() == ["blue", "red"], "after an order choice the other team picks a side")
	server._choose_selection(0, "red")
	_check(server.comp.team_names[0] == "Kings" and server._draft_first_team() == 1, "Wolves take Red: sides swap, and Wolves (holder chose second) draft first")
	server.draft = null
	server.free()

	server = _selection_server(0)
	server._begin_selection(true)
	server._selection_process(DedicatedServer.SELECTION_BOT_DELAY + 0.1)
	_check(server._selection.get("first", "") == "first", "a team of bots chooses on its own after a moment (draft first)")
	server._selection_process(DedicatedServer.SELECTION_BOT_DELAY + 0.1)
	_check(server.comp.team_names[0] == "Wolves" and server._draft_first_team() == 0, "the bots' defaults keep sides and the holder drafts first")
	server.draft = null
	server.free()

	server = _selection_server(-1)
	server.comp.first_team = 1
	_check(not server._needs_selection(), "a fixed draft order (referee or event service) skips First Selection")
	server.free()

	var c := Competition.new()
	c.draft_format = Competition.FORMAT_TOURNAMENT
	c.series_length = 3
	c.on_match_won(0)
	_check(c.selection_team == 1, "the series loser holds First Selection next game")


func _test_disconnect_resume() -> void:
	var server := DedicatedServer.new()
	server._leader = 12
	server.comp.draft_format = Competition.FORMAT_TOURNAMENT
	server.comp.try_pause(1, "Red", false)
	_check(server._request_resume(12, 0) != "" and server.comp.resume_left < 0.0, "The opposing leader cannot resume an official team pause")
	server.comp.on_match_start()
	server.comp.draft_format = Competition.FORMAT_STANDARD
	server.comp.pauses_always = true
	server.comp.try_pause(1, "Red", false)
	_check(server._request_resume(12, 0) != "", "The opposing leader must wait in an unofficial match")
	server.comp.pause_elapsed = server.comp.pause_min
	_check(server._request_resume(12, 0) == "", "The opposing leader can resume after the wait")
	server.comp.on_match_start()
	server.comp.try_pause(-1, "Disconnected", true)
	_check(server._request_resume(13, 1) != "", "A teammate cannot lift a disconnect pause")
	server._referees[15] = true
	_check(server._request_resume(12, 0) != "", "A present referee keeps control")
	server._referees.clear()
	_check(server._request_resume(12, 0) == "" and server.comp.resume_left > 0.0, "Leader resumes without a referee")
	server.free()


func _test_abandoned_tournament() -> void:
	var server := DedicatedServer.new()
	server._held_seats["Bob"] = [1, 0]
	server._occupied_ms = 100
	var end := 100 + DedicatedServer.EMPTY_TOURNAMENT_GRACE_MS
	_check(not server._abandoned_tournament(end - 1), "Hold seats during reconnect grace")
	_check(server._abandoned_tournament(end), "Release an abandoned tournament after grace")
	server._spectators[42] = {}
	_check(not server._abandoned_tournament(end), "A viewer keeps the tournament alive")
	server._spectators.clear()
	server._peers[12] = {}
	_check(not server._abandoned_tournament(end), "A player keeps the tournament alive")
	server.free()


func _test_jammer_remake() -> void:
	var server := DedicatedServer.new()
	server._match_jammers = {0: 1, 1: 3}
	var first := server._drafted_setup()
	first.jammer_spot.clear()
	_check(server._drafted_setup().jammer_spot == {0: 1, 1: 3}, "Remake keeps both Jammer placements")
	server.free()


func _test_delayed_results() -> void:
	var server := ResultsServer.new()
	server.spectator_delay = 60.0
	_check(server._results_wait(10.0) == 10.0, "No viewer needs a delay")
	server._spectators[42] = {}
	_check(server._results_wait(10.0) >= 65.0, "Delayed viewers receive the result before the lobby")
	server._referees[42] = true
	_check(server._results_wait(10.0) == 10.0, "Referees watch live")
	_check(not server._is_delayed(42) and not server._is_delayed(7), "Only delayed viewers get a shorter countdown")
	server._referees.clear()
	server.draft_rules = DraftRules.new()
	server.is_server = true
	server.phase = DedicatedServer.PHASE_RESULTS
	server._restart_left = server._results_wait(server.draft_rules.results_time)
	server._spectators.clear()
	server._referees[7] = true
	server.rpc_lobby_rules({"spectator_delay": 120.0})
	_check(server.spectator_delay == 60.0, "A referee cannot move queued results past the lobby deadline")
	server.updates.clear()
	server._server_tick(0.1)
	var panel := PostGameScreen.new()
	var client := DedicatedServer.new()
	client.results_time = 65.0
	panel.next_draft_in = client.results_time
	if panel.has_method("follow_results"):
		panel.call("follow_results", client)
	for update in server.updates:
		client._lobby(update)
	_check(is_equal_approx(panel.next_draft_in, server._restart_left) and is_equal_approx(client.results_time, server._restart_left), "Open and loading results screens get the shorter wait")
	panel.free()
	client.free()
	server.phase = DedicatedServer.PHASE_LOBBY
	server.rpc_lobby_rules({"spectator_delay": 120.0})
	_check(server.spectator_delay == 120.0, "Delay can change again in the lobby")
	_check(server._restart_left <= server.draft_rules.results_time, "The countdown shortens when delayed viewers leave")
	server.free()


func _test_drain_returns() -> void:
	var server := DedicatedServer.new()
	server.phase = DedicatedServer.PHASE_MATCH
	server._seats = [[0], [0]]
	server._remember_departure({"team": 1, "seat": 0, "account": "a", "name": "Ana"}, false)
	server._remember_departure({"name": "Viewer"}, true)
	_check(server._return_seat("account:a") == [1, 0], "A returning account gets its old seat")
	_check(server._return_seat("guest:ana").is_empty(), "A matching name cannot take an account seat")
	_check(server._return_watchers.has("guest:viewer") and not server._return_watchers.has("guest:new"), "Only previous viewers can return")
	server._peers[3] = {"team": -1, "seat": -1}
	server._take_seat(3, 1, 0)
	_check(server._return_seats.is_empty(), "Reusing a seat cancels its old return")
	server._seats = [[0, 0], [0]]
	server._remember_departure({"team": 0, "seat": 0, "asked": "Ana", "name": "Ana"}, false)
	server._remember_departure({"team": 0, "seat": 1, "asked": "Ana", "name": "Ana 2"}, false)
	_check(server._return_seat("guest:ana") == [0, 0], "The first of two same-named guests gets a seat")
	server._forget_return_seat([0, 0])
	_check(server._return_seat("guest:ana") == [0, 1], "A guest whose name got a number can return")
	server._forget_return_seat([0, 1])
	_check(server._return_seat("guest:ana").is_empty(), "A returned player leaves no seat for a stranger")
	server._remember_departure({"team": 0, "seat": 1, "asked": "", "name": "Player 4"}, false)
	_check(server._return_seat(DedicatedServer._return_key("", "")) == [0, 1], "A guest with no name can return")
	server.free()


class QuietLobby extends DedicatedServer:
	func _broadcast_lobby() -> void:
		pass


func _test_role_budget() -> void:
	var lobby := QuietLobby.new()
	add_child(lobby)
	lobby.is_server = true
	lobby.phase = DedicatedServer.PHASE_LOBBY
	lobby._seats = [[0], [0]]
	# Local RPC calls use sender zero.
	lobby._spectators[0] = lobby._new_spectator("Viewer", 0.0)
	lobby._spectators[0].tokens = 2.5
	lobby.rpc_lobby_seat(0, 0)
	_check(lobby._peers.get(0, {}).get("tokens") == 1.5, "Taking a seat preserves the remaining budget")
	lobby.rpc_lobby_spectate(true)
	_check(lobby._spectators.get(0, {}).get("tokens") == 0.5, "Spectating preserves the remaining budget")
	lobby.rpc_lobby_spectate(false)
	_check(lobby._spectators.has(0), "Switching back waits for a token")
	lobby.is_server = false
	lobby.free()
	var entry := {"tokens": 1.5}
	_check(DedicatedServer._spend_lobby_token(entry) and entry.tokens == 0.5, "Lobby switches spend one token")
	_check(not DedicatedServer._spend_lobby_token(entry) and entry.tokens == 0.5, "No switch with less than one token")


func _test_disconnect_banner() -> void:
	var server := DedicatedServer.new()
	server._pause_for_disconnect("Ana")
	server.lobby = {"comp": server.comp.state()}
	var banner := PauseBanner.new()
	banner.net = server
	add_child(banner)
	banner._process(0.0)
	_check(banner._sub.text.begins_with("Ana Disconnected (") and not banner._sub.text.contains("Referee Ana"), "Disconnect has its own banner line")
	banner.free()
	server.free()
	Game.paused = false
