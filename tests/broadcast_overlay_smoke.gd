extends Node
## Headless test for the broadcast draft board (ui/broadcast_draft.gd), the
## stream overlay a spectator sees during Voyager select. Builds real drafts
## (net/draft.gd) and checks the board reads them: the Delta tournament order
## (first pick, bans, two pick rounds), the 5v5 order, which step is live,
## the phase line, team names from the competition state, the Spire is left
## to its own panel, and both layouts draw without errors at 1920x1080.
##   godot --headless --path . res://tests/broadcast_overlay_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

class MeasuredBoard extends BroadcastDraft:
	var fits := {}

	func _text(at: Vector2, s: String, px: int, col: Color, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT, heavy := false) -> void:
		if s == "FIRST PICK" or s == phase_line():
			var font := _heavy() if heavy else _font()
			fits[s] = w < 0 or font.get_string_size(s, al, -1, px).x <= w
		super._text(at, s, px, col, w, al, heavy)


var _failures := 0
var _rules: DraftRules
var _pool: Array


func _ready() -> void:
	_rules = load("res://data/draft_rules.tres")
	_pool = ChampionSelect.find_champions()
	_test_can_show()
	var orphans_before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_test_delta_order()
	_test_five_v_five()
	_test_names_and_clock()
	_check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == orphans_before, "detached draft board tests leave no new orphan nodes")
	_test_stream_bar()
	await _test_draws()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _draft(teams: int, size: int, tournament: bool) -> Draft:
	var d := Draft.new()
	d.tournament = tournament
	d.setup(_rules, teams, size, _pool, 0, 1234)
	for t in teams:
		d.set_human(t, 0, true, 10 + t, "Player %d" % t)
	d.start()
	return d


func _board(state: Dictionary) -> BroadcastDraft:
	var b := BroadcastDraft.new()
	b.by_path = {}
	for c in _pool:
		b.by_path[c.resource_path] = c
	b.set_state(state)
	return b


func _test_can_show() -> void:
	_check(not BroadcastDraft.can_show({}), "no draft: nothing to show")
	var d := _draft(2, 5, false)
	var st := d.state_for(-1)
	_check(st.has("order") and (st.order as Array).size() == st.turns, "the spectator state carries the whole turn order")
	_check(BroadcastDraft.can_show(st), "a 5v5 draft shows")
	var spire := st.duplicate()
	spire["spire"] = true
	_check(not BroadcastDraft.can_show(spire), "the Spire keeps its own panel")
	var old := st.duplicate()
	old.erase("order")
	_check(not BroadcastDraft.can_show(old), "an older server's draft (no order) is skipped")


func _test_delta_order() -> void:
	var d := _draft(3, 3, true)
	var b := _board(d.state_for(-1))
	var s := b.steps()
	var labels: Array = s.labels
	_check(labels.size() == 4 and labels[0][0] == "first" and labels[1][0] == "ban" and labels[2][0] == "pick" and labels[3][0] == "pick",
		"Delta order reads First pick, Bans, Picks, Picks (%s)" % [labels])
	var steps: Array = s.steps
	_check(steps.size() == 15, "15 steps in a 3v3v3 tournament draft (%d)" % steps.size())
	_check(steps[0][0] == 1 and steps[0][2] == "now" and steps.slice(1).all(func(x): return x[2] == "todo"),
		"the opening pick is Red's (slot B) and the only live step")
	_check(b.phase_line().begins_with(Game.team_name(1)), "phase line names the acting team (%s)" % b.phase_line())
	var a: Array = d.state_for(-1).active[0]
	_check(d.lock(a[0], a[1], _pool[0]) == "", "first pick locks")
	b.set_state(d.state_for(-1))
	s = b.steps()
	_check(s.steps[0][2] == "done" and s.steps[1][2] == "now" and s.steps[1][1] == "ban", "after the first pick the first ban is live")
	_check(b.phase_line().ends_with("Ban"), "phase line says ban (%s)" % b.phase_line())
	b.free()


func _test_five_v_five() -> void:
	var d := _draft(2, 5, true)
	var b := _board(d.state_for(-1))
	var s := b.steps()
	_check(s.labels.map(func(l): return l[0]) == ["ban", "pick", "ban", "pick"], "5v5 order reads Bans, Picks, Bans, Picks (%s)" % [s.labels])
	_check(s.labels[0][0] == "ban" and s.steps.size() == (d.turns as Array).reduce(func(a, t): return a + t.slots.size(), 0),
		"5v5 tournament draft opens on bans with one chip per slot")
	b.free()
	var plain := _board(_draft(2, 5, false).state_for(-1))
	_check(plain.steps().labels[0][0] == "ban", "a standard draft opens on bans too (%s)" % [plain.steps().labels])
	var live: Array = plain.steps().steps.filter(func(x): return x[1] == "ban").map(func(x): return x[2])
	_check(not live.is_empty() and live.all(func(x): return x == "now"),
		"a standard draft's simultaneous ban turn is all live (%s)" % [live])
	plain.free()
	# A tournament ban clock running out never shows the pick reserve draining.
	var ban := _board(d.state_for(-1))
	var t0: int = int(ban.state.get("banning_team", -1))
	ban._since = float(ban.state.time_left) + 5.0
	_check(ban.state.phase == Draft.PHASE_BAN and is_equal_approx(ban.reserve_now(t0), float(ban.state.reserve[t0])),
		"a ban that runs out leaves the reserve alone (%.1f)" % ban.reserve_now(t0))
	ban.free()


func _test_names_and_clock() -> void:
	var b := _board(_draft(2, 5, true).state_for(-1))
	_check(b.team_name(0) == Game.team_name(0), "no competition names: team colors")
	b.comp = {"team_names": ["Nebula Nine", "Static Wolves", ""]}
	_check(b.team_name(0) == "Nebula Nine" and b.team_name(1) == "Static Wolves", "competition team names show")
	_check(BroadcastDraft.clock(65.0) == "1:05" and BroadcastDraft.clock(0.2) == "0:01", "clock reads m:ss")
	_check(b.time_now() > 0.0 and b.time_now() <= _rules.tournament_ban_time + 0.01, "timer starts at the ban time")
	b.free()


func _test_stream_bar() -> void:
	_check(not StreamBar.wanted({}) and not StreamBar.wanted({"series": 1, "team_names": ["", "", ""]}),
		"stream bar starts off in an ordinary lobby")
	_check(StreamBar.wanted({"series": 3}) and StreamBar.wanted({"team_names": ["Nebula Nine", "", ""]}),
		"stream bar starts on with a series or team names")
	var bar := StreamBar.new()
	bar.comp = {"series": 3, "series_wins": [1, 1, 0], "games": 2, "team_names": ["Nebula Drift Esports Plus", "Static Wolves", ""]}
	_check(bar.center_lines() == ["1 – 1", "GAME 3 · BO3"], "series score and game line (%s)" % [bar.center_lines()])
	_check(bar.team_name(0) == "Nebula Drift Esports" and bar.team_name(1) == "Static Wolves", "names cut to 20 characters")
	bar.comp = {"series": 3, "series_wins": [2, 1, 0], "games": 3}
	_check(bar.center_lines()[1] == "GAME 3 · BO3", "after the deciding game the line stays on the last game")
	bar.comp = {}
	_check(bar.center_lines() == ["VS", "BO1"], "single game: VS · BO1")
	bar.teams = [0, 1, 2]
	bar.match_label = "Round 2 Lobby B"
	_check(bar.center_lines() == ["ROUND 2 LOBBY B", "BO1"], "Delta center shows the match name (%s)" % [bar.center_lines()])
	_check(StreamBar.bar_size(3).x > StreamBar.bar_size(2).x, "three-team bar is wider")
	bar.free()


func _test_draws() -> void:
	var board := MeasuredBoard.new()
	board.size = BroadcastDraft.CANVAS
	board.comp = {"team_names": ["Nebula Drift Esports", "Nebula Drift Esports", "Nebula Drift Esports"]}
	board.set_state(_draft(3, 3, true).state_for(-1))
	add_child(board)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(board.fits.get("FIRST PICK", false), "opening pick label fits")
	_check(board.fits.get(board.phase_line(), false), "full Delta turn fits with a 20-character team name")
	board.queue_free()
	for spec in [[2, 5], [3, 3]]:
		var d := _draft(spec[0], spec[1], true)
		for i in 6:
			d.tick(40.0)
		var b := _board(d.state_for(-1))
		b.comp = {"series": 3, "series_wins": [1, 0, 0], "games": 1, "team_names": ["Nebula Nine", "Static Wolves", "Ion Drift"]}
		b.subtitle = "TEST"
		# The lobby adds an unsized board to an already laid-out parent.
		var host := Control.new()
		host.size = Vector2(1920, 1080)
		add_child(host)
		host.add_child(b)
		b.show_hint("B: lobby view")
		await get_tree().process_frame
		await get_tree().process_frame
		_check(b.is_inside_tree() and not b.steps().steps.is_empty(), "%dv%d board draws mid-draft" % [spec[1], spec[1]])
		_check(b.get_rect() == Rect2(Vector2.ZERO, host.size), "Draft board fills its parent")
		host.size = Vector2(1280, 720)
		_check(b.get_rect() == Rect2(Vector2.ZERO, host.size), "Draft board follows a resized parent")
		host.queue_free()
