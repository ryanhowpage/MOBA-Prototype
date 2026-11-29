extends Node
## Headless test: each champion plays at most once per match, across all
## teams. Run from the project folder:
##   godot --headless --path . res://tests/unique_champions_smoke.tscn
## Checks MatchSetup.match_lineups() (single player: your pick, bot picks and
## Auto bots), the select screen's Bots rows (taken champions grayed out, a
## clashing bot pick going back to Auto), that a single player 5v5 spawns ten
## different champions, and that the online draft refuses a champion the
## other team already picked. Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Game.picked_champion = null
	Game.picked_team_size = 0
	Game.picked_bot_champions = [[], []]
	Game.picked_bot_lanes = [[], []]
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _names(list: Array) -> String:
	return ", ".join(list.map(func(d): return d.display_name if d != null else "-"))


## True if no champion appears twice across `lists`.
func _unique(lists: Array) -> bool:
	var seen: Array = []
	for list in lists:
		for d in list:
			if d == null or MatchSetup._find(seen, d) >= 0:
				return false
			seen.append(d)
	return true


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var champions := ChampionSelect.find_champions()

	print("\n== Single player lineups")
	var both := setup.match_lineups(null, 5, [], champions)
	_check(both[0].size() == 5 and both[1].size() == 5 and _unique(both), "default 5v5 rosters come out unique (%s | %s)" % [_names(both[0]), _names(both[1])])
	var all_ok := true
	for size in range(1, 6):
		for d in champions:
			var l := setup.match_lineups(d, size, [], champions)
			if l[0][0] != d or l[0].size() != size or l[1].size() != size or not _unique(l):
				all_ok = false
				print("  clash: %s %dv%d -> %s | %s" % [d.display_name, size, size, _names(l[0]), _names(l[1])])
	_check(all_ok, "every champion as your pick, 1v1 to 5v5: no champion twice in the match")
	var foe: ChampionData = setup.red_team[0]
	var l2 := setup.match_lineups(foe, 5, [], champions)
	_check(l2[0][0] == foe and MatchSetup._find(l2[1], foe) < 0, "picking red's usual champion takes it off red (%s)" % _names(l2[1]))
	var me: ChampionData = setup.blue_team[0]
	var l3 := setup.match_lineups(me, 5, [[], [null, me]], champions)
	_check(_unique(l3) and l3[0][0] == me, "a red bot can't take your champion (%s)" % _names(l3[1]))
	var x: ChampionData = null
	for d in champions:
		if MatchSetup._find(both[0] + both[1], d) < 0:
			x = d
			break
	var l4 := setup.match_lineups(me, 5, [[null, x], [null, x]], champions)
	_check(l4[0][1] == x and l4[1][1] != x and _unique(l4), "blue's bot pick wins over red's for the same champion")
	var clean := setup.allowed_overrides(me, [[null, x], [null, x, me]], 5)
	_check(clean[0][1] == x and clean[1][1] == null and clean[1][2] == null, "allowed_overrides sends clashing picks back to Auto")
	var hidden := setup.allowed_overrides(me, [[null, null, null, null, x], [x]], 2)
	_check(hidden[0][4] == x and hidden[1][0] == x, "a pick in a slot past the team size doesn't block a visible one")

	print("\n== Select screen")
	Game.picked_bot_champions = [[], []]
	Game.picked_bot_lanes = [[], []]
	Game.picked_team_size = 5
	var select := ChampionSelect.new()
	select.setup = setup
	add_child(select)
	await get_tree().process_frame
	select._set_team_size(5)
	await get_tree().process_frame
	var you: ChampionData = champions[select._selected]
	var yi := champions.find(you) + 1
	var red_btn: OptionButton = select._bot_controls[1][1]["champ"]
	_check(red_btn.is_item_disabled(yi) and red_btn.get_item_text(yi).ends_with("(taken)"), "your champion is grayed out for red's bots")
	var xi := champions.find(x) + 1
	var blue_btn: OptionButton = select._bot_controls[0][2]["champ"]
	blue_btn.select(xi)
	blue_btn.item_selected.emit(xi)
	_check(select.bot_champions[0][2] == x, "a blue bot picks %s" % x.display_name)
	_check(red_btn.is_item_disabled(xi), "that champion is then grayed out for red's bots")
	_check(not blue_btn.is_item_disabled(xi), "but not for the slot that picked it")
	var lineup := select.setup.match_lineups(you, 5, select.bot_champions, champions)
	_check(_unique(lineup), "the screen's lineup has no champion twice (%s | %s)" % [_names(lineup[0]), _names(lineup[1])])
	# A pick carried over from an earlier screen that now clashes goes back to Auto.
	select.bot_champions[1][3] = x
	select._refresh()
	_check(select.bot_champions[1][3] == null, "a red pick of a champion blue already has goes back to Auto")
	select._select(champions.find(x))
	_check(select.bot_champions[0][2] == null, "picking a bot's champion for yourself sends that bot to Auto")
	select.queue_free()
	await get_tree().process_frame

	print("\n== Online draft")
	var d := Draft.new()
	var rules := DraftRules.new()
	rules.bans_by_team_size = PackedInt32Array([0, 0, 0, 0, 0, 0])
	rules.bot_pick_delay = 0.0
	d.setup(rules, 2, 5, champions, 0, 7)
	d.set_human(0, 0, true, 1, "Blue")
	d.set_human(1, 0, true, 2, "Red")
	d.start()
	var a: ChampionData = champions[0]
	_check(d.lock(0, 0, a) == "", "blue picks %s" % a.display_name)
	_check(d.phase == Draft.PHASE_PICK and d.turns[d.turn].team == 1, "red's turn")
	_check(d.lock(1, 0, a) != "", "red can't pick the champion blue picked")
	d.hover(1, 0, a)
	for i in 200:
		d.tick(1.0)
	var picks := d.picks()
	_check(d.is_done() and _unique(picks), "a 5v5 draft with a timed-out hover of a taken champion still ends unique")

	print("\n== Single player 5v5 match")
	Game.picked_champion = foe
	Game.picked_team_size = 5
	Game.picked_bot_champions = [[], [null, foe]]
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame
	var spawned: Array = []
	for n in get_tree().root.find_children("*", "", true, false):
		if n is Champion and n.data != null:
			spawned.append(n.data)
	_check(spawned.size() == 10 and _unique([spawned]), "ten different champions spawn (%s)" % _names(spawned))
