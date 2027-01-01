extends Node
## Smoke test for what the Relay Spectator's stats graphics show, without a
## server: the numbers sent to spectators (net/watch_feed.gd, core/match_story.gd),
## a tournament's pages (core/event_feed.gd, from tests/fixtures/event_pages,
## which the real event service made) and the scenes drawn from them.
##   python tools/ci/run_tests.py --only stats_graphics_smoke
## With a display, `-- --shots=FOLDER` also saves a picture of each scene. The
## graphics over a match are checked by tests/broadcast_windows_smoke.gd.

const Held := preload("res://tests/held.gd")

class PortraitProbe extends VoyagerStatsBoard:
	var drawn := []

	func _portrait(voyager: String, r: Rect2) -> void:
		super._portrait(voyager, r)
		drawn.append(voyager)


var _failures := 0
var _pages := {}
var _shots := ""


func _ready() -> void:
	if not preload("res://tests/scratch_data.gd").require_temp(get_tree()):
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
	_pages = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/event_pages/pages.json"))
	_run.call_deferred()


func _run() -> void:
	_story()
	_leads()
	_wire()
	_addresses()
	_table()
	_stands()
	_bracket()
	_following()
	await _scenes()
	await _mechanics()
	print("ALL PASSED" if _failures == 0 else "%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _story() -> void:
	var s := MatchStory.new()
	for t in 26:
		s.tick(float(t), func(team: int) -> int: return 500 + team * 100 + t)
	_check(s.gold.size() == 3 and s.gold[0] == [500, 600, 0] and s.gold[2][1] == 620, "gold is kept every 10 seconds, for the teams in play (%s)" % [s.gold])
	s.on_tower(100.0, 1)
	s.on_tower(200.0, 0)
	s.on_objective(300.0, 0, "Relay Leviathan")
	for k in [[400.0, 0], [402.0, 0], [404.0, 1], [406.0, 0], [500.0, 1], [600.0, 0], [601.0, 1], [602.0, 0]]:
		s.on_kill(k[0], k[1])
	s.tick(700.0, func(_team: int) -> int: return 0)
	_check(s.towers == [1, 1, 0] and s.objectives == [1, 0, 0], "towers and objectives count once for the team")
	_check(s.moments == [[100, 1, "tower", 0, 0], [300, 0, "Relay Leviathan", 0, 0], [406, 0, "fight", 3, 1]],
		"the first tower, the Leviathan and a one-sided fight are worth naming; a trade isn't (%s)" % [s.moments])
	_check(BroadcastStats.best_moments({"moments": s.moments}).map(BroadcastStats.moment_text) == ["First Tower", "Leviathan", "3 For 1 Fight"], "and read well on the graph")
	s.on_rebuilt(300.4, 1, 450, 0.5, 675)
	s.on_ordnance(310.0, 0, "supply_pod")
	s.on_out(650.0, 2)
	_check(s.rebuilt == [300, 1, 450, 50, 675] and s.ordnance == [{"supply_pod": 310}, {}, {}] and s.out_at == [-1, -1, 650], "a tower bought back, Ordnance and a team going out are kept")
	Game.story = s


## Three teams' gold, with one of them out from 20 seconds on.
func _leads() -> void:
	var history := [[0, {0: 300, 1: 300, 2: 300}], [10, {0: 600, 1: 300, 2: 0}], [20, {0: 600, 1: 300, 2: 0}], [30, {0: 1000, 1: 600, 2: 0}]]
	var lines := SpectatorHud.leads(history, [0, 1, 2], [-1, -1, 20])
	_check(lines[2] == [0.0, -300.0, -300.0], "a team that is out has no line from then on (%s)" % [lines])
	_check(lines[0] == [0.0, 300.0, 300.0, 200.0] and lines[1] == [0.0, 0.0, 0.0, -200.0], "and the other two are compared with each other")
	_check(SpectatorHud.leads(history.slice(3), [0, 1, 2], [-1, -1, 20])[2].is_empty(), "nor any at all for whoever joins after that")
	var bar := BroadcastBar.new()
	bar.match_label = "Delta Cup US1"
	bar.comp = {"series": 3, "games": 1}
	_check(bar.label() == "Delta Cup US1 · Game 2 · Best Of 3" and bar.label_text() == "DELTA CUP US1 · GAME 2 · BEST OF 3", "a match's name stays as it was typed")
	bar.free()
	_check(SpectatorHud.leads(history, [0, 1, 2])[2].size() == 4 and SpectatorHud.leads(history, [0, 1])[0][-1] == 400.0, "nothing else changes")


## The real things a team does reach the story, and the explainers show them.
func _mechanics() -> void:
	var how := HowItWorks.instance(get_tree())
	for what in HowItWorks.TOPICS:
		how.press(what)
		_check(how.topic == what and how._board.is_visible_in_tree(), "%s comes up" % HowItWorks.TOPICS[what])
		await _draw(how._board, "how_%s" % what)
		_check(Keybinds.label(HowItWorks.action(what)) == ["F5", "F6", "F7", "F8", "F", "F"][HowItWorks.TOPICS.keys().find(what)], "with a key of its own")
	how.press("delta")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F8
	key.keycode = KEY_F8
	key.pressed = true
	get_viewport().push_input(key)
	_check(how.topic == "" and not how._board.visible, "the same key puts it away")
	how.press("nonsense")
	_check(how.topic == "", "there is nothing else to show")
	var menu := how.menu()
	add_child(menu)
	menu.get_popup().about_to_popup.emit()
	menu.get_popup().index_pressed.emit(1)
	_check(menu.get_popup().item_count == HowItWorks.TOPICS.size() and how.topic == "ordnance", "the list has them all")
	key = key.duplicate()
	key.physical_keycode = KEY_ESCAPE
	key.keycode = KEY_ESCAPE
	get_viewport().push_input(key)
	_check(how.topic == "", "Esc puts it away too")
	menu.free()
	_draft_format(how)
	await _voyager_stats(how)
	for b in TeamSystems.load_buffs():
		_check(HowItWorksBoard.ordnance_line(b) != b.description and not HowItWorksBoard.ordnance_line(b).contains("%"), "%s has a line for viewers" % b.display_name)


## The pick and ban graphic says what the tournament draft does.
func _draft_format(how: HowItWorks) -> void:
	var line := func(teams: int) -> String:
		return "".join(HowItWorksBoard.draft_steps(teams).map(func(s: Array) -> String:
			return "AaBbCc"[s[1] * 2 + int(s[0] == Draft.PHASE_BAN)]))
	_check(line.call(3) == "BabccbaACCBABAC", "The Delta's order, bans in small letters: " + line.call(3))
	_check(line.call(2) == "abababABBAABbabaBAAB", "5v5's order: " + line.call(2))
	var net := DedicatedServer.instance(get_tree())
	var before := net.lobby
	net.lobby = {"team_count": 3}
	_check(how.draft_topic() == "draft_delta", "F shows the draft of the match that is on")
	net.lobby = {"team_count": 2}
	_check(how.draft_topic() == "draft_five", "in 5v5 too")
	net.lobby = before


func _voyager_stats(how: HowItWorks) -> void:
	var feed := EventFeed.instance(get_tree())
	var had := feed.data
	feed.data = {}
	how.press(HowItWorks.VOYAGERS)
	_check(how.topic == "" and how.problem(HowItWorks.VOYAGERS) != "", "no tournament, no Voyager stats")
	feed.data = _pages.upper_final_done
	feed._on_voyagers(HTTPRequest.RESULT_SUCCESS, 404, [], "Not found".to_utf8_buffer())
	_check(how.problem(HowItWorks.VOYAGERS).contains("doesn't send"), "an older event service has none")
	var text := FileAccess.get_file_as_string("res://tests/fixtures/event_pages/voyagers.json")
	feed._on_voyagers(HTTPRequest.RESULT_SUCCESS, 200, [], text.to_utf8_buffer())
	how.press(HowItWorks.VOYAGERS)
	_check(how.topic == HowItWorks.VOYAGERS and how._voyagers.is_visible_in_tree() and not how._board.visible, "Voyager Stats come up")
	_check(Keybinds.label(HowItWorks.action(HowItWorks.VOYAGERS)) == "G", "on G")
	await _draw(how._voyagers, "voyagers")
	var rows := EventFeed.voyager_table(feed.voyagers)
	_check(rows.size() > 10 and rows[0].seen >= rows[1].seen and rows.all(func(r: Dictionary) -> bool: return r.seen <= 1.0 and r.won <= 1.0), "most picked or banned first")
	var absent := Held.ids().filter(Held.out).map(func(id: String) -> String: return id.capitalize())
	for row in rows:
		if row.name not in absent:
			_check(how._voyagers._known.has(row.name), "%s has its portrait" % row.name)
	var sample := {"games": 4.0, "voyagers": [
		{"name": "A", "picks": 2.0, "wins": 1.0, "bans": 1.0, "kills": 5.0, "deaths": 2.0, "assists": 8.0, "damage": 3000.0}]}
	var one: Dictionary = EventFeed.voyager_table(sample)[0]
	var probe := PortraitProbe.new()
	probe.feed = EventFeed.new()
	probe.feed.voyagers = sample
	add_child(probe)
	await _draw(probe, "voyagers_unknown")
	_check(not probe._known.has("A") and "A" in probe.drawn, "an unknown Voyager gets a row without a portrait")
	probe.feed.free()
	probe.free()
	_check([one.seen, one.picked, one.banned, one.won, one.kda, one.damage] == [0.75, 0.5, 0.25, 0.5, [2.5, 1.0, 4.0], 1500], "shares and averages add up")
	feed._on_voyagers(HTTPRequest.RESULT_SUCCESS, 200, [], '{"games": 1, "voyagers": [{"name": 5}]}'.to_utf8_buffer())
	feed._on_voyagers(HTTPRequest.RESULT_SUCCESS, 502, [], [])
	feed._on_voyagers(HTTPRequest.RESULT_TIMEOUT, 0, [], [])
	_check(feed.voyagers.get("games") == 48.0 and how.problem(HowItWorks.VOYAGERS) == "", "a hiccup or a broken page keeps the last numbers up")
	feed._on_voyagers(HTTPRequest.RESULT_SUCCESS, 404, [], [])
	_check(feed.voyagers.is_empty(), "a service without the page clears them")
	await _draw(how._voyagers, "voyagers_none")
	how.press("")
	_check(not how._voyagers.visible, "and goes away")
	feed.data = had


func _wire() -> void:
	var story := Game.story
	var have := {}
	var pieces := ceili(story.gold.size() / float(WatchFeed.GOLD_PIECE))
	_check(pieces > 1, "the gold needs more than one piece")
	for turn in range(5, 5 + pieces):
		have = WatchFeed.merge_stats(have, WatchFeed.stats({}, turn, [0, 0, 0], [0, 0, 0]))
	_check(have.samples.size() == story.gold.size() and have.samples[2] == story.gold[2], "whoever joins late gets all of it within a few looks")
	var state := ReplayState.new()
	for turn in pieces:
		state.apply([1.0, "_watch", [{"match_time": 700.0, "stats": WatchFeed.stats({}, turn, [0, 1, 0], [0, 0, 0])}]])
	state.apply([1.1, "_watch", [{"match_time": 700.1}]])
	_check(state.watch.stats.samples.size() == story.gold.size() and state.watch.stats.cores == [0, 1, 0], "and a jump in a replay keeps it")
	_check(WatchFeed.merge_stats({}, state.watch.stats).samples.size() == story.gold.size(), "which a spectator reads the same way")
	var stats := MatchStats.new()
	stats.note_gold("minion", 40.4)
	stats.note_gold("structure", 100.0)
	stats.note_gold("ruin", 33.0)
	var paid := WatchFeed.stats({7: {"stats": stats, "team": 1}, 8: {"stats": stats, "team": 1}, 9: {"stats": null, "team": 0}}, 0, [0, 0, 0], [0, 0, 0])
	_check(BroadcastStats.gold_sources(paid) == {0: [0, 0, 0, 0, 0, 0], 1: [80, 266, 0, 0, 0, 0]}, "each team's gold arrives by where it came from (%s)" % [BroadcastStats.gold_sources(paid)])
	_check(BroadcastStats.gold_sources({}).is_empty(), "and an older server's has none")
	var own := [[705.0, {0: 9, 1: 8}]]
	var history := BroadcastStats.gold_history(have, own)
	_check(history.size() == story.gold.size() + 1 and history[1][0] == 10.0 and history.back() == own[0], "the graph goes on from the server's gold to this client's")
	_check(have.rebuilt == story.rebuilt and have.ordnance == story.ordnance and have.out_at == story.out_at, "with the newest tower, the Ordnance and who is out")
	_check(BroadcastStats.gold_history({}, own) == own and BroadcastStats.damage({}).is_empty(), "a server that sends none of it is fine")


func _addresses() -> void:
	for pair in [["bracket.example.org", "https://bracket.example.org"], ["10.0.0.5:7798", "http://10.0.0.5:7798"], [" https://a.example.org/v1/event?x=1 ", "https://a.example.org"],
			["localhost:8000", "http://localhost:8000"], ["nonsense", ""], ["ftp://a.example.org", ""], ["user@a.example.org", ""], ["", ""]]:
		_check(EventFeed.clean_address(pair[0]) == pair[1], "address %s" % pair[0])


func _table() -> void:
	var page: Dictionary = _pages.round3_half
	var rows := EventFeed.table(page, "S1R3B")
	_check(rows.size() == 12 and rows.filter(func(r: Dictionary) -> bool: return r.hot).size() == 3, "twelve teams, the three that just played lit up")
	_check(rows.any(func(r: Dictionary) -> bool: return r.move != 0) and rows.reduce(func(sum: int, r: Dictionary) -> int: return sum + r.move, 0) == 0, "places gained and lost add up")
	var just := EventFeed.just_finished(page, "S1R3B")
	_check(just.title == "Round 3 · Lobby B" and just.rows.size() == 3 and just.rows[0].points == 2 + just.rows[0].bonus and just.rows[0].bonus > 0, "the lobby that just finished, with its bonus (%s)" % [just.rows])
	var next := EventFeed.up_next(page)
	_check(next.title == "Still To Play: Round 3" and next.rows.map(func(r: Array) -> String: return r[0]) == ["C", "D"] and not next.doubled, "the rest of the round is next")
	next = EventFeed.up_next(_pages.round3_done)
	_check(next.title == "Next: Round 4" and next.doubled and next.rows.size() == 4 and str(next.rows[0][1]).count(" · ") == 2, "then the round that counts double (%s)" % [next])
	_check(EventFeed.headline(page, "S1R3B") != "" and EventFeed.table(_pages.start, "").size() == 12 and EventFeed.headline(_pages.start, "") == "", "a headline once there is something to say (%s)" % EventFeed.headline(page, "S1R3B"))
	_check(not EventFeed.shows_bracket(_pages.stage1_done, "S1R4D") and EventFeed.shows_bracket(_pages.upper_final_live, "LR1b"), "the last table stays up until the bracket starts")
	_check(["1st", "2nd", "3rd", "4th", "11th", "12th", "21st"] == [1, 2, 3, 4, 11, 12, 21].map(EventFeed.ordinal), "places read well")


func _stands() -> void:
	var page: Dictionary = _pages.round4_live
	var names := ["Green Static", "Deep Field", "Pulse"]
	var t := EventFeed.as_it_stands(page, names, [0, 0, 1], [0, 1, 0], [], [10000, 20000, 15000])
	_check(t.round == 4 and t.rows.size() == 12, "the match on screen is found by its teams")
	var repeat := page.duplicate(true)
	repeat.rounds[0].lobbies.push_front({"status": "done", "teams": names.map(func(n): return {"name": n})})
	var projected := EventFeed.as_it_stands(repeat, names, [0, 0, 1], [0, 1, 0], [], [10000, 20000, 15000])
	_check(projected == t, "a finished meeting does not mask a live rematch")
	var points := func(table: Dictionary, team: String) -> int: return table.rows.filter(func(r: Dictionary) -> bool: return r.name == team)[0].points
	var was := func(team: String) -> int: return int(page.standings.filter(func(r: Dictionary) -> bool: return r.name == team)[0].points)
	_check(points.call(t, "Deep Field") == was.call("Deep Field") + 5 and points.call(t, "Pulse") == was.call("Pulse") + 3 and points.call(t, "Green Static") == was.call("Green Static"),
		"gold places the teams still standing; round 4 doubles places, not bonuses")
	t = EventFeed.as_it_stands(page, names, [0, 0, 1], [0, 0, 0], [1], [10000, 20000, 15000])
	_check(points.call(t, "Deep Field") == was.call("Deep Field"), "a knocked-out team is last whatever its gold")
	_check(t.rows.filter(func(r: Dictionary) -> bool: return r.side >= 0).map(func(r: Dictionary) -> String: return names[r.side]) == t.rows.filter(func(r: Dictionary) -> bool: return r.side >= 0).map(func(r: Dictionary) -> String: return r.name), "each side keeps its color")
	_check(EventFeed.as_it_stands(page, ["A", "B", "C"], [0, 0, 0], [0, 0, 0], [], [0, 0, 0]).is_empty() and EventFeed.as_it_stands(page, [], [], [], [], []).is_empty(), "another match has none")


func _bracket() -> void:
	var page: Dictionary = _pages.upper_final_done
	var won := EventFeed.winner(page, page.bracket.UF)
	_check(won != "" and EventFeed.headline(page, "UF") == won + " Reach The Grand Final", "the headline says what the win means")
	_check(EventFeed.sides(page, "GF") == [won, ""], "the finalist is named before the other one is known")
	_check(EventFeed.sides(page, "LF")[1] != "" and EventFeed.sides(page, "LF")[1] != won, "and who dropped down")
	_check(EventFeed.headline(_pages.over, "GF").ends_with(" Win Delta Cup"), "the cup has a winner")
	for id in EventFeed.MATCHES:
		if not StandingsBoard.PLACES.has(id) or not EventFeed.SLOTS.has(id) or not page.bracket.has(id):
			_check(false, "%s has a card" % id)


## What the app notices as pages come in.
func _following() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(EventFeed.SETTINGS))
	var feed := EventFeed.instance(get_tree())
	_check(not feed.has_event() and feed.address == "", "nothing until the caster gives the page")
	feed.take(_pages.start)
	_check(feed.last_done == "", "nothing has finished yet")
	feed.take(_pages.round3_half)
	_check(feed.last_done == "S1R3B" and feed.has_event(), "the newest finished match is noticed")
	feed.take(_pages.round3_half)
	_check(feed.last_done == "S1R3B", "the same page again changes nothing")
	var voided: Dictionary = _pages.start
	feed.take(voided)
	_check(feed.last_done == "", "a voided result isn't kept")
	_check(not EventFeed.usable({"standings": [1], "rounds": [], "bracket": {}}), "another kind of page isn't taken for one")
	feed._on_page(HTTPRequest.RESULT_SUCCESS, 200, [], "[1]".to_utf8_buffer())
	_check(feed.has_event() and "stopped answering" in feed.note, "a broken answer keeps the last results")


func _scenes() -> void:
	var feed := EventFeed.instance(get_tree())
	var board := StandingsBoard.new()
	board.feed = feed
	board.hide()
	add_child(board)
	_check(ObsLink.moment(null) == ObsLink.WAITING, "OBS waits")
	board.show()
	_check(ObsLink.moment(null) == ObsLink.STANDINGS, "OBS goes to Standings while they are up")
	for name in _pages:
		feed.data = {}
		feed.take(_pages[name])
		if name == "upper_final_done":
			feed.last_done = "UF"
		await _draw(board, "standings_%s" % name)
	feed.data = {}
	await _draw(board, "standings_none")
	board.hide()
	_check(StandingsBoard.showing == 0 and ObsLink.moment(null) == ObsLink.WAITING, "and back when they go")
	board.show()
	board.free()
	_check(StandingsBoard.showing == 0, "also when the match they were over closes")

	Game.team_count = 3
	var stands := StandsPanel.new()
	stands.size = StandsPanel.SIZE
	stands.table = EventFeed.as_it_stands(_pages.round4_live, ["Green Static", "Deep Field", "Pulse"], [0, 0, 1], [0, 1, 0], [], [1, 3, 2])
	add_child(stands)
	await _draw(stands, "as_it_stands")
	stands.free()
	Game.team_count = 2

	var player := MatchPlayerBoard.new()
	player.row = {"team": 0, "name": "Salvor", "kills": 7, "deaths": 2, "assists": 11, "part": 0.86, "damage_to_champions": [14000, 9000, 1600], "gold_earned": 14200}
	player.player = "Longline"
	player.team_name = "Deep Field"
	player.title = "Delta Cup"
	player.under = "Upper Final · Game 3"
	player.line = "In on 18 of Deep Field's 21 kills"
	player.art = AbilityIcons.splash(load("res://data/salvor.tres"))
	add_child(player)
	await _draw(player, "player_of_the_match")
	player.free()


func _draw(board: Control, name: String) -> void:
	if not board is StandsPanel:
		BroadcastGraphics.fit(board, get_viewport().get_visible_rect().size)
	await get_tree().process_frame
	await get_tree().process_frame
	if _shots != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shots.path_join(name + ".png"))


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
