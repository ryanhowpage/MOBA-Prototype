extends Node
## Tests for Manager Night team sheets, no network:
##   godot --headless --path . res://tests/team_sheet_draft_smoke.tscn
## Reading a sheet and a match file (core/bot_sheet.gd): the point budget and
## every rule that refuses one. The draft (net/draft.gd): bots ban in their
## sheet's order and pick from their seat's pool, leave it only when it is used
## up, and draft exactly as before when no sheet is set. The match server
## (net/dedicated_server.gd): what it refuses to start with.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const FIXTURE := "res://tests/fixtures/team_sheets.json"

var _failures := 0
var _rules: DraftRules
var _pool: Array


func _ready() -> void:
	_rules = load("res://data/draft_rules.tres")
	_pool = ChampionSelect.find_champions()
	_test_parse()
	_test_match_file()
	_test_sheet_draft()
	_test_pool_used_up()
	_test_teammates_pools()
	_test_bans_used_up()
	_test_no_sheet()
	_test_server_options()
	BotSheet.clear()
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


## A default sheet as parsed JSON, with these pools and bans.
func _raw(pools: Array = [], bans: Array = []) -> Dictionary:
	var players := []
	for seat in 5:
		players.append({"name": "Player %d" % seat, "lane": BotSheet.LANES[seat], "style": 3.0,
			"skills": {"farming": 3.0, "reactions": 3.0, "fight_sense": 3.0, "map_sense": 3.0},
			"pool": pools[seat] if seat < pools.size() else []})
	return {"version": 1.0, "players": players, "plan": {"group_up": 3.0, "objectives": 3.0, "towers": 3.0}, "bans": bans}


func _test_parse() -> void:
	var sheet := BotSheet.parse(_raw([["glass", "ion"]], ["quasar"]))
	_check(sheet != null and BotSheet.error == "", "a default sheet costs exactly the budget and is accepted")
	_check(sheet.lanes() == [0, MatchSetup.LANE_JUNGLE, 1, 2, 2], "seats play their fixed lanes")
	_check(sheet.pool_for(0) == PackedStringArray(["glass", "ion"]) and sheet.pool_for(1).is_empty() and sheet.pool_for(9).is_empty(), "each seat has its own pool")
	_check(sheet.players[0].skills.farming is int and sheet.plan.towers is int, "levels are whole numbers")
	var extra := _raw()
	extra["note"] = "x"
	_check(BotSheet.parse(extra) != null, "unknown keys are ignored")
	var bad := {
		"no version": func(s): s.erase("version"),
		"another version": func(s): s.version = 2.0,
		"four players": func(s): s.players.pop_back(),
		"no name": func(s): s.players[1].name = "",
		"a 17 letter name": func(s): s.players[1].name = "abcdefghijklmnopq",
		"a name with a newline": func(s): s.players[1].name = "Moth\n",
		"the same name twice": func(s): s.players[1].name = "Player 0",
		"swapped lanes": func(s): s.players[1].lane = "mid",
		"a skill of 0": func(s): s.players[2].skills.farming = 0.0,
		"a skill of 6": func(s): s.players[2].skills.farming = 6.0,
		"half a skill": func(s): s.players[2].skills.farming = 2.5,
		"a skill in words": func(s): s.players[2].skills.farming = "3",
		"a missing skill": func(s): s.players[2].skills.erase("map_sense"),
		"41 points": func(s):
			s.players[2].skills.farming = 5.0
			s.players[3].skills.farming = 1.0
			s.players[4].skills.farming = 2.0,
		"no style": func(s): s.players[0].erase("style"),
		"four in a pool": func(s): s.players[0].pool = ["glass", "ion", "comet", "keel"],
		"a repeat in a pool": func(s): s.players[0].pool = ["glass", "glass"],
		"a path in a pool": func(s): s.players[0].pool = ["../glass"],
		"no pool": func(s): s.players[0].erase("pool"),
		"a plan of 6": func(s): s.plan.towers = 6.0,
		"six bans": func(s): s.bans = ["glass", "ion", "comet", "keel", "umbra", "shear"],
		"a repeated ban": func(s): s.bans = ["glass", "glass"],
	}
	for what in bad:
		var raw := _raw()
		bad[what].call(raw)
		_check(BotSheet.parse(raw) == null and BotSheet.error != "", "refuses %s (%s)" % [what, BotSheet.error])
	_check(BotSheet.parse([]) == null and BotSheet.parse(null) == null, "refuses anything that isn't an object")
	var spent := _raw()
	spent.players[2].skills = {"farming": 5.0, "reactions": 3.0, "fight_sense": 1.0, "map_sense": 1.0}
	_check(BotSheet.parse(spent) != null, "moving points around within the budget is fine")


func _write(text: String) -> String:
	var path := "user://team_sheets_test.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	return path


func _test_match_file() -> void:
	var sheets := BotSheet.load_match_file(FIXTURE)
	_check(sheets.keys() == ["Nova Nine", "Iron Comets"] and sheets["Nova Nine"] is BotSheet, "a match file holds one sheet per team name")
	var broken := _raw()
	broken.players[0].name = "Secret/Name"
	for text in ["", "{", "[]", '{"version": 1}', '{"version": 1, "teams": {}}', '{"version": 2, "teams": {"A": %s}}' % JSON.stringify(_raw()),
			JSON.stringify({"version": 1, "teams": {"A": _raw(), "B": broken}})]:
		_check(BotSheet.load_match_file(_write(text)).is_empty() and BotSheet.error != "" and not "Secret" in BotSheet.error,
			"refuses a bad match file (%s)" % BotSheet.error)
	_check(BotSheet.load_match_file("user://no_such_file.json").is_empty(), "refuses a missing match file")
	DirAccess.remove_absolute("user://team_sheets_test.json")


## An all-bot tournament draft played to the end. `sheets`: side -> raw sheet.
func _draft(sheets := {}, locks: Array = [], rng_seed := 7) -> Draft:
	BotSheet.clear()
	for team in sheets:
		var sheet := BotSheet.parse(sheets[team])
		_check(sheet != null, "test sheet is valid %s" % BotSheet.error)
		BotSheet.set_team(team, sheet)
	var d := Draft.new()
	d.tournament = true
	d.fearless = not locks.is_empty()
	d.team_locks = locks
	d.setup(_rules, 2, 5, _pool, 0, rng_seed)
	d.start()
	for i in 4000:
		if d.is_done():
			break
		d.tick(0.1)
	_check(d.is_done(), "the draft finishes by itself")
	var used := {}
	for list in d.picks() + d.bans:
		for c in list:
			if c != null:
				used[c] = int(used.get(c, 0)) + 1
	_check(used.values().all(func(n): return n == 1), "nothing is picked or banned twice")
	return d


func _ids(list: Array) -> Array:
	return list.map(func(c): return Draft._id(c) if c != null else "")


func _test_sheet_draft() -> void:
	var mine := [["glass", "ion"], ["corvid"], ["quasar"], ["strafe"], ["lumen"]]
	var theirs := [["keel"], ["umbra"], ["photon"], ["comet"], ["bloom"]]
	var d := _draft({0: _raw(mine, ["tachyon", "sable", "vigil", "wane", "rime"]), 1: _raw(theirs, ["zerus", "truss", "vela", "roche", "hush"])})
	_check(_ids(d.picks()[0]) == ["glass", "corvid", "quasar", "strafe", "lumen"], "every seat gets its first choice (%s)" % [_ids(d.picks()[0])])
	_check(_ids(d.picks()[1]) == ["keel", "umbra", "photon", "comet", "bloom"], "so does the other team (%s)" % [_ids(d.picks()[1])])
	_check(_ids(d.bans[0]) == ["tachyon", "sable", "vigil", "wane", "rime"] and _ids(d.bans[1]) == ["zerus", "truss", "vela", "roche", "hush"],
		"both teams ban in their own order")


func _test_pool_used_up() -> void:
	# Red bans glass, blue already played ion, so blue's first seat takes comet.
	var d := _draft({0: _raw([["glass", "ion", "comet"]]), 1: _raw([], ["glass"])}, [["res://data/ion.tres"], []])
	_check(_ids(d.picks()[0])[0] == "comet", "a banned and a used Voyager are passed over (%s)" % [_ids(d.picks()[0])])
	# A team can ban its own pool: not an error, the seat moves on.
	d = _draft({0: _raw([["glass", "ion"]], ["glass"])})
	_check(_ids(d.bans[0])[0] == "glass" and _ids(d.picks()[0])[0] == "ion", "a team may ban a Voyager from its own pool")
	# Nothing left at all: the seat still gets a legal Voyager.
	d = _draft({0: _raw([["glass", "ion"]], ["glass"]), 1: _raw([], ["ion"])}, [["res://data/comet.tres"], []])
	var got: String = _ids(d.picks()[0])[0]
	_check(got != "" and not got in ["glass", "ion", "comet"], "with its pool gone a bot picks something else that is allowed (%s)" % got)


func _test_teammates_pools() -> void:
	# Both want glass: the earlier seat gets it, the later one its second choice.
	var d := _draft({0: _raw([["glass"], [], ["glass", "ion"]])})
	_check(_ids(d.picks()[0])[0] == "glass" and _ids(d.picks()[0])[2] == "ion", "a shared favorite goes to the seat that picks first")
	# A free choice stays out of teammates' open pools, whatever the dice say.
	var kept := true
	for rng_seed in range(1, 25):
		BotSheet.clear()
		BotSheet.set_team(0, BotSheet.parse(_raw([[], ["corvid", "umbra", "shear"], ["quasar", "photon", "ion"], ["strafe", "comet"], ["lumen", "bloom"]])))
		var few := _pool.filter(func(c): return Draft._id(c) in ["corvid", "umbra", "shear", "quasar", "photon", "ion", "strafe", "comet", "lumen", "bloom", "keel"])
		var bare := Draft.new()
		bare.tournament = true
		bare.setup(_rules, 2, 5, few, 0, rng_seed)
		kept = kept and Draft._id(bare._bot_choice(0, 0)) == "keel"
		if rng_seed == 1:
			few.erase(few.filter(func(c): return Draft._id(c) == "keel")[0])
			bare.setup(_rules, 2, 5, few, 0, rng_seed)
			_check(bare._bot_choice(0, 0) != null, "with nothing else free a teammate's Voyager is still a pick")
	_check(kept, "a bot without a pool leaves its teammates' Voyagers alone")


func _test_bans_used_up() -> void:
	var strongest := _pool.duplicate()
	var learned := LearnedDraft.load_from(_rules.bot_draft_weights)
	strongest.sort_custom(func(a, b): return learned.score(a, [], []) > learned.score(b, [], []))
	# The team's own pools hold the very Voyagers a bot would ban first.
	var pools := []
	for seat in 5:
		pools.append(_ids(strongest.slice(seat, seat + 1)))
	var clean := true
	for rng_seed in range(1, 9):
		var d := _draft({0: _raw(pools, ["wane"])}, [], rng_seed)
		clean = clean and _ids(d.bans[0])[0] == "wane" and not _ids(d.bans[0]).has("")
		for id in _ids(d.bans[0]):
			clean = clean and not [id] in pools
	_check(clean, "after its list a team bans as usual, but never from its own pools")
	# A listed Voyager that is already gone is passed over.
	var d := _draft({0: _raw([], ["wane", "rime"]), 1: _raw([], ["wane", "vigil"])})
	_check(_ids(d.bans[0]).slice(0, 2) == ["wane", "rime"] and _ids(d.bans[1])[0] == "vigil", "a ban already made moves the list on")
	_check(not "" in _ids(_draft({0: _raw([], ["no_such_voyager"])}).bans[0]), "an unknown name in the list is passed over")


## The same dice give the same draft whether sheets exist or were cleared.
func _test_no_sheet() -> void:
	var before := _draft()
	_draft({0: _raw([["glass"]], ["ion"]), 1: _raw()})
	var after := _draft()
	_check(_ids(before.picks()[0] + before.picks()[1] + before.bans[0] + before.bans[1]) == _ids(after.picks()[0] + after.picks()[1] + after.bans[0] + after.bans[1]),
		"without a sheet the bots draft as they always did")


func _test_server_options() -> void:
	var cases := {
		"": func(_s): pass,
		"a standard draft": func(s): s.comp.draft_format = "standard",
		"a series of 3": func(s): s.comp.series_length = 3,
		"The Delta": func(s): s.map_id = MatchSetup.MAP_DELTA,
		"3 a side": func(s): s.team_size = 3,
		"a team without a sheet": func(s): s.comp.team_names[1] = "Green Static",
		"the same team twice": func(s): s.comp.team_names[1] = "Nova Nine",
		"a missing file": func(s): s._sheets_path = "user://no_such_file.json",
	}
	for what in cases:
		var server := DedicatedServer.new()
		server.map_id = MatchSetup.MAP_PRIME
		server.team_size = 5
		server.comp.draft_format = "tournament"
		server.comp.team_names = ["Nova Nine", "Iron Comets", ""]
		server._sheets_path = FIXTURE
		cases[what].call(server)
		_check(server._load_team_sheets() == (what == "") and server._sheets.is_empty() == (what != ""),
			"the server starts with two sheets" if what == "" else "the server refuses sheets with " + what)
		server.free()
