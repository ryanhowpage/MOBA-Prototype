extends Node
## Headless test for the main menu's Draft Tool (ui/draft_tool.gd):
##   godot --headless --path . res://tests/draft_tool_smoke.tscn
## Opens it from Collection, checks the planner follows the tournament draft
## order and fills steps in turn, saves and reloads a plan, builds and edits
## tier lists (move, reorder, unrank, share code round trip, read-only Sim
## Strength), has the Draft AI follow a tier list, plays a full mock draft
## with the AI, plays a Bo3 with team fearless locks, checks both window
## sizes fit and closes with Esc. Uses its own save file.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const SIZES := [Vector2i(1280, 720), Vector2i(1920, 1080)]
const SAVE := "user://draft_tool_smoke.json"

var _failures := 0


func _ready() -> void:
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(90.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	tree.change_scene_to_file("res://menu.tscn")
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _finish() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _set_window(size: Vector2i) -> void:
	get_tree().root.size = size
	get_tree().root.content_scale_size = Vector2i.ZERO
	for i in 4:
		await get_tree().process_frame


func _run() -> void:
	await _wait(0.5)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var menu = get_tree().current_scene
	_check(menu is MainMenu, "the game opens on the main menu")
	if not menu is MainMenu:
		_finish()
		return
	_check(menu.get_node_or_null("%DraftToolButton") != null or _find(menu, "DraftToolButton") != null, "Collection has a Draft Tool button")
	_steps_check()
	_ai_check()

	var store := DraftToolStore.new(SAVE)
	var tool := DraftTool.new(store)
	menu._cover_with(tool)
	await _wait(0.3)
	_check(tool.is_visible_in_tree() and not menu._art.visible, "Draft Tool opens over the menu")
	_check(tool.planner.steps.size() == 20, "the 5v5 planner has 20 steps (%d)" % tool.planner.steps.size())

	# --- planner
	var ids: Array = store.champions.map(func(c): return DraftToolStore.id_of(c))
	tool.plan_place(ids[0])
	tool.plan_place(ids[1])
	_check(tool.planner.fill[0] == ids[0] and tool.planner.fill[1] == ids[1] and tool.planner.cursor == 2, "clicking Voyagers fills steps in order")
	tool.planner.step_clicked.emit(0)
	tool.plan_place(ids[2])
	_check(tool.planner.fill[0] == ids[2] and tool.planner.cursor == 2, "clicking a step goes back and changes it")
	tool.plan_place(ids[1])
	_check(tool.planner.fill.count(ids[1]) == 1 and tool.planner.fill[2] == ids[1], "a Voyager used elsewhere moves instead of doubling")
	tool.plan_undo()
	_check(tool.planner.fill[1] == ids[1] and tool.planner.fill[2] == "", "Undo puts it back")
	for i in range(2, 8):
		tool.plan_place(ids[i + 2])
	_check(tool.planner.picks_of(0).size() == 1 and tool.planner.picks_of(1).size() == 1, "picks land in the right team columns")
	tool._plan_name.text = "Smoke Plan"
	tool._plan_notes.text = "Ban the engage first"
	tool.save_plan()
	var saved := tool.planner.fill.duplicate()
	tool.plan_reset()
	_check(tool.planner.fill.count("") == 20, "Reset clears the plan")
	var reloaded := DraftToolStore.new(SAVE)
	_check(reloaded.plan_names() == ["Smoke Plan"], "the plan is saved on this PC")
	tool.load_plan("Smoke Plan")
	_check(tool.planner.fill == saved and tool._plan_notes.text == "Ban the engage first", "loading the plan brings back its steps and notes")

	# --- planner series
	tool.set_plan_series(3)
	_check(tool._plan_games.size() == 3 and tool.planner.fill == saved, "Bo3 keeps game 1 and adds games 2 and 3")
	tool.set_plan_game(1)
	var blue_pick: String = saved[6]
	tool.planner.cursor = 6
	tool.plan_place(blue_pick)
	_check(tool.planner.fill[6] == "" and tool.planner.locks[0].has(blue_pick), "fearless stops Blue picking its game 1 Voyager in game 2")
	tool.planner.cursor = 7
	tool.plan_place(blue_pick)
	_check(tool.planner.fill[7] == blue_pick, "Red can still pick it (team fearless)")
	tool._plan_fearless_box.button_pressed = false
	tool.planner.cursor = 6
	tool.planner.fill[7] = ""
	tool.plan_place(blue_pick)
	_check(tool.planner.fill[6] == blue_pick, "with Fearless off it is free again")
	tool.set_plan_series(5)
	_check(tool._plan_games.size() == 5, "Bo5 has five games")
	tool._plan_fearless_box.button_pressed = true
	tool.set_plan_game(1)
	_check(tool.planner.fill[6] == "", "enabling Fearless clears later repeats")
	tool.plan_undo()
	_check(tool.planner.fill[6] == "", "undo cannot bring back an illegal pick")
	tool.planner.cursor = 6
	tool.plan_place(ids[12])
	tool.set_plan_game(0)
	tool.planner.cursor = 6
	tool.plan_place(ids[12])
	_check(tool.planner.fill[6] == blue_pick, "an earlier edit respects Blue's later picks")
	tool.planner.cursor = 0
	tool.plan_place(ids[12])
	_check(tool.planner.fill[0] == ids[12], "a later pick still permits an earlier ban")
	tool.save_plan()
	store.get_plan("Smoke Plan").games[1][6] = blue_pick
	tool.load_plan("Smoke Plan")
	tool.set_plan_game(1)
	_check(tool.planner.fill[6] == "" and tool._plan_games[0][6] == blue_pick, "old saves retain only the earliest duplicate")
	tool.set_plan_series(1)

	# --- tier lists
	tool.show_tab(1)
	await get_tree().process_frame
	_check(tool.open_list_name() == DraftToolStore.SIM_LIST and store.is_read_only(DraftToolStore.SIM_LIST), "Tier Lists opens on the read-only Sim Strength list")
	_check(not store.place(DraftToolStore.SIM_LIST, ids[0], 0), "Sim Strength can't be edited")
	tool.tier_new()
	var mine := tool.open_list_name()
	var l := store.get_list(mine)
	_check(mine != DraftToolStore.SIM_LIST and l.rows.size() == 5, "New List starts with S to D rows")
	var mover: String = l.rows[4].ids[0] if not l.rows[4].ids.is_empty() else ids[0]
	tool.tier_place(mover, 0, 0)
	_check(DraftToolStore.tier_of(l, mover) == Vector2i(0, 0), "dropping a Voyager first in S puts it at the top")
	var second: String = l.rows[0].ids[1]
	tool.tier_place(mover, 0, 2)
	_check(DraftToolStore.tier_of(l, mover) == Vector2i(0, 1) and l.rows[0].ids[0] == second, "dragging inside a row reorders it")
	tool.tier_place(mover, -1)
	_check(DraftToolStore.tier_of(l, mover).x == -1 and store.unranked(l).has(mover), "dropping on Unranked takes it out of the rows")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(tool._unranked.get_child_count() == store.unranked(l).size(), "the Unranked panel lists it")
	var tall := store.new_list("Long", true)
	for i in 9:
		store.add_row(tall.name)
	store.place(tall.name, mover, 13)
	var copy := store.import_code(store.share_code(tall.name))
	_check(store.get_list(copy).rows == tall.rows, "sharing retains all 14 rows and their assignments")
	store.delete_list(copy)
	store.delete_list(tall.name)
	var code := store.share_code(mine)
	var imported := store.import_code(code)
	_check(imported != "" and store.get_list(imported).rows == l.rows, "a share code makes an identical copy")
	_check(store.import_code("not a code") == "", "a bad code is refused")
	var bad := "RT1:" + Marshalls.utf8_to_base64(JSON.stringify({"name": "Bad", "rows": [{"label": "S", "ids": null}, {"label": "A", "ids": "kite"}]}))
	var bad_name := store.import_code(bad)
	_check(bad_name != "" and store.get_list(bad_name).rows.all(func(r): return r.ids.is_empty()), "a code with broken rows imports empty rows instead of crashing")
	store.delete_list(bad_name)
	tool.tier_place(mover, 0, 0)
	tool.tier_use_for_ai()
	_check(store.ai_list == mine and DraftToolStore.new(SAVE).ai_list == mine, "Use For Draft AI is saved")

	# --- mock draft against the AI
	tool.show_tab(2)
	tool.set_mock_format("t5")
	tool._mock_timers.button_pressed = false
	var guard := 0
	while tool.mock_step < tool.mock.steps.size() and guard < 200:
		guard += 1
		var s: Dictionary = tool.mock.steps[tool.mock_step]
		if s.team == tool.player_team:
			var free := tool.mock.free_ids(s.team, not s.ban)
			tool.mock_hover(free[free.size() - 1])
			tool.lock_in()
		else:
			tool.ai_lock()
	_check(tool.mock_step == 20 and tool.mock.fill.count("") == 0, "a full 5v5 mock draft finishes")
	var red_bans := tool.mock.bans_of(1)
	_check(red_bans.has(mover) or tool.mock.picks_of(1).has(mover), "the Draft AI goes for the top of its tier list first (%s)" % mover)
	var seen := {}
	var dupes := 0
	for id in tool.mock.fill:
		if seen.has(id):
			dupes += 1
		seen[id] = true
	_check(dupes == 0, "no Voyager is in the draft twice")

	# Bo3 fearless mock
	tool.set_mock_series(3)
	_check(not tool._next_game.visible, "Next Game waits for a finished draft")
	for game in 3:
		guard = 0
		while tool.mock_step < tool.mock.steps.size() and guard < 200:
			guard += 1
			tool.ai_lock()
		if game < 2:
			_check(tool._next_game.visible, "Next Game shows after game %d" % (game + 1))
			tool.next_mock_game()
	var g1: Array = tool._mock_games[0]
	var ok := true
	for t in 2:
		var before := {}
		for g in 2:
			var f: Array = tool._mock_games[g] if g < tool._mock_games.size() else tool.mock.fill
			for i in f.size():
				if tool.mock.steps[i].team == t and not tool.mock.steps[i].ban:
					if before.has(f[i]):
						ok = false
					before[f[i]] = true
		for i in tool.mock.fill.size():
			var s2: Dictionary = tool.mock.steps[i]
			if s2.team == t and not s2.ban and before.has(tool.mock.fill[i]):
				ok = false
	_check(ok and g1.size() == 20 and tool._mock_game == 2, "in a Bo3 no team picks a Voyager twice (team fearless)")
	_check(tool.mock_step == 20 and not tool._next_game.visible, "the series ends after game 3")
	tool.set_mock_series(1)

	# --- 3v3v3 formats
	tool.set_mock_format("delta")
	guard = 0
	while tool.mock_step < tool.mock.steps.size() and guard < 200:
		guard += 1
		tool.ai_lock()
	_check(tool.mock.steps.size() == DraftToolStore.steps_for("delta", store.champions).size() and tool.mock.picks_of(2).size() == 3, "a 3v3v3 mock draft fills all three teams")

	_check(tool.mock.team_subs[1].contains("First Pick") and not tool.mock.team_subs[0].contains("First Pick"), "3v3v3 marks Red as first pick")
	# Switching format while Green's AI is thinking keeps the shortlist panel.
	tool.restart_mock()
	while tool.mock_step < tool.mock.steps.size() and tool.mock.steps[tool.mock_step].team != 2:
		tool.ai_lock()
	tool._mock_reasons.button_pressed = true
	tool._think_refresh()
	_check(tool.mock.extra_team == 2, "the shortlist shows in Green's column on its turn")
	tool.set_mock_format("t5")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(is_instance_valid(tool.mock.extra_panel), "switching to 5v5 mid-turn keeps the shortlist panel")
	# Double-clicking a used Voyager never locks the one hovered before.
	tool.ai_lock()
	while tool.mock.steps[tool.mock_step].team != tool.player_team:
		tool.ai_lock()
	var free2 := tool.mock.free_ids(tool.player_team, true)
	tool.mock_hover(free2[0])
	var used: String = tool.mock.fill[0]
	_check(used != "", "a Voyager is already banned for the double-click check")
	var before_step := tool.mock_step
	tool.mock.voyager_activated.emit(used)
	_check(tool.mock_step == before_step and tool.mock.hover == free2[0], "double-clicking a banned Voyager doesn't lock the hovered one")

	# --- Watch AI Vs AI: both sides are Draft AIs with their own lists
	tool.set_mock_format("t5")
	tool.set_watching(true)
	_check(tool.watching and tool.player_team == -1 and tool._watch_pause.visible and not tool._mock_list.visible and tool._watch_lists[1].visible and not tool._watch_lists[2].visible, "Watch AI Vs AI shows per-side AI settings")
	_check(tool._mock_side.selected == tool._mock_side.item_count - 1 and tool._mock_side.get_item_text(tool._mock_side.selected) == "Watch AI Vs AI", "the side picker shows Watch AI Vs AI")
	tool.set_watch_list(0, mine)
	tool.set_watch_list(1, DraftToolStore.SIM_LIST)
	tool.set_watch_style(0, "follow")
	tool.set_watch_style(1, "counter")
	tool.team_ai[0].jitter = 0.0
	_check(tool.mock.team_titles[0] == mine and tool.mock.team_subs[1].contains("Counter-Pick"), "each side's column names its tier list and style")
	_check(tool._watch_lists[0].get_item_text(tool._watch_lists[0].selected) == mine, "the Blue list picker shows the list set")
	_check(tool.list_of(0) == mine and tool.list_of(1) == DraftToolStore.SIM_LIST and tool.ai_of(0) != tool.ai_of(1), "each side drafts with its own list and AI")
	tool._watch_speed = 2
	_check(not tool._mock_timers.visible, "Timers hide while watching")
	tool.show_tab(1)
	tool.open_tier_list(mine)
	tool.tier_rename(mine + " Renamed")
	_check(tool.team_list[0] == mine + " Renamed", "renaming a list keeps it on the side that uses it")
	tool.tier_rename(mine)
	_check(tool.team_list[0] == mine, "and back")
	# Editing Red's list on the Tier Lists tab re-ranks its pick on return.
	tool.show_tab(1)
	tool.show_tab(2)
	_check(tool._ai_cache_step == -1 or tool._ai_cache_step == tool.mock_step, "coming back to Mock Draft re-ranks the AI's pick")
	tool._watch_pause.button_pressed = true
	var paused_at := tool.mock_step
	for i in 30:
		tool._process(0.1)
	_check(tool.mock_step == paused_at, "Pause stops the AIs")
	tool._watch_pause.button_pressed = false
	guard = 0
	while tool.mock_step < tool.mock.steps.size() and guard < 400:
		guard += 1
		tool._process(0.1)
	_check(tool.mock_step == 20 and tool.mock.fill.count("") == 0, "the AIs finish a 5v5 draft on their own")
	_check(tool._mock_state.text.contains("Sim Data Favors"), "the finished draft says which side the sim data favors (%s)" % tool._mock_state.text)
	_check(tool.draft_scores().size() == 2, "a score for each side")
	_check(tool._play_button.visible and tool._play_as.item_count == 10, "Play This Draft and Play As show when the draft is done")
	var blue_picks := tool.mock.picks_of(0)
	var red_picks := tool.mock.picks_of(1)
	var m := tool.draft_match()
	_check(not m.is_empty() and m.map == MatchSetup.MAP_PRIME and m.size == 5 and DraftToolStore.id_of(m.lineups[0][0]) == blue_picks[0], "the match plays on Relay Prime as Blue's first pick")
	tool.player_team = 1
	tool._fill_play_as()
	_check(tool._play_rows[tool._play_as.selected] == [1, tool.mock.picks_of(1)[0]], "Play As defaults to Red's first pick")
	tool.player_team = -1
	tool._fill_play_as()
	var red_row := 7
	var want: String = tool._play_rows[red_row][1]
	m = tool.draft_match(red_row)
	var ids0: Array = m.lineups[0].map(func(d): return DraftToolStore.id_of(d))
	var ids1: Array = m.lineups[1].map(func(d): return DraftToolStore.id_of(d))
	_check(tool._play_rows[red_row][0] == 1 and ids0[0] == want and ids0.size() == 5 and red_picks.all(func(i): return ids0.has(i)) and blue_picks.all(func(i): return ids1.has(i)), "playing a Red pick puts Red's draft on your side")
	Game.picked_relics = ["x", "y", "z"]
	Game.picked_spells = ["a", "b"]
	Game.picked_reactor_page = ReactorPage.empty_page()
	Game.picked_reactor_page.nodes["power_coil"] = 1
	tool._play_as.select(red_row)
	_check(tool.play_draft(false) and Game.picked_champion != null and DraftToolStore.id_of(Game.picked_champion) == want and Game.picked_bot_champions[0][0] == null and Game.picked_team_size == 5, "Play This Draft sets up the bot game")
	var lineups: Array = load("res://data/match_setup.tres").match_lineups([0, 1], Game.picked_champion, 5, Game.picked_bot_champions, ChampionSelect.find_champions(), false)
	_check(lineups[0].map(func(d): return DraftToolStore.id_of(d)) == ids0 and lineups[1].map(func(d): return DraftToolStore.id_of(d)) == ids1, "the match lineups are exactly the draft")
	_check(Game.picked_reactor_page.is_empty(), "Play This Draft drops the previous match reactor page")
	_check(Game.picked_relics.is_empty() and Game.picked_spells.is_empty() and Game.has_meta(DraftTool.DRAFT_BOTS_META), "Play This Draft uses class-default relics and spells and marks the drafted bot seats")
	Game.picked_champion = null
	Game.picked_bot_champions = [[], [], []]
	Game.remove_meta(DraftTool.DRAFT_BOTS_META)
	tool.swap_mock_sides()
	_check(tool.list_of(1) == mine and tool.list_of(0) == DraftToolStore.SIM_LIST and tool.ai_of(1).style == "follow", "Swap Sides trades the AIs' lists and styles")
	tool.set_mock_format("delta")
	_check(tool.watching and tool._watch_lists[2].visible and tool._mock_side.item_count == 4, "3v3v3 watch has three AI sides")
	guard = 0
	while tool.mock_step < tool.mock.steps.size() and guard < 400:
		guard += 1
		tool._process(0.3)
	_check(tool.mock.picks_of(2).size() == 3 and tool.draft_scores().size() == 3, "a 3v3v3 watch draft finishes with three scores")
	var dm := tool.draft_match()
	_check(dm.three and dm.map == MatchSetup.MAP_DELTA and dm.lineups.size() == 3 and dm.lineups.all(func(r): return r.size() == 3), "a 3v3v3 draft plays on The Delta")
	tool.player_team = 2
	tool._fill_play_as()
	_check(tool._play_rows[tool._play_as.selected] == [2, tool.mock.picks_of(2)[0]], "Play As defaults to Green's first pick")
	tool.player_team = -1
	tool._fill_play_as()
	_check(tool.play_draft(false) and load("res://data/match_setup.tres").mode == MatchSetup.Mode.THREE_TEAMS, "Play This Draft picks the 3v3v3 mode")
	load("res://data/match_setup.tres").mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = null
	Game.picked_bot_champions = [[], [], []]
	tool.set_mock_format("t5")
	tool.set_watching(false)
	_check(not tool.watching and tool.player_team == 0 and tool._mock_list.visible and not tool._watch_lists[0].visible and tool.mock.team_titles[0] == "You", "leaving watch puts you back on Blue")
	_check(not tool._play_button.visible and not tool.play_draft(false), "Play This Draft waits for a finished draft")

	# --- fits at both sizes
	for sz in SIZES:
		await _set_window(sz)
		for t in 3:
			tool.show_tab(t)
			await get_tree().process_frame
			await get_tree().process_frame
			var page: Control = tool._pages[t]
			var r := page.get_global_rect()
			_check(Rect2(Vector2.ZERO, Vector2(sz)).grow(0.5).encloses(r), "tab %d fits %dx%d (%s)" % [t, sz.x, sz.y, r])

	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _wait(0.2)
	_check(not is_instance_valid(tool) or not tool.is_inside_tree(), "Esc closes the Draft Tool")
	await get_tree().process_frame
	_check(menu._art.visible, "the menu background comes back")
	_finish()


func _find(n: Node, nm: String) -> Node:
	if n.name == nm:
		return n
	for c in n.get_children():
		var f := _find(c, nm)
		if f != null:
			return f
	return null


func _steps_check() -> void:
	var champs := ChampionSelect.find_champions()
	var steps := DraftToolStore.steps_for("t5", champs)
	var kinds := ""
	for s in steps:
		kinds += ("b" if s.ban else "p") + str(s.team)
	_check(kinds == "b0b1b0b1b0b1p0p1p1p0p0p1b1b0b1b0p1p0p0p1", "5v5 follows the tournament order (%s)" % kinds)
	var d := DraftToolStore.steps_for("delta", champs)
	_check(d.filter(func(s): return not s.ban).size() == 9, "3v3v3 has 9 picks")


func _ai_check() -> void:
	var store := DraftToolStore.new("user://draft_tool_smoke_ai.json")
	var ids: Array = store.champions.map(func(c): return DraftToolStore.id_of(c))
	var list := {"name": "T", "rows": [{"label": "S", "color": "FF5A52", "ids": [ids[5], ids[3]]}, {"label": "A", "color": "FF8F3F", "ids": [ids[7]]}]}
	var ai := DraftAI.new(7)
	ai.style = "follow"
	ai.jitter = 0.0
	_check(ai.choose(ids, [], [], list, store.by_id, store.learned()) == ids[5], "Follow Tier List takes the first Voyager of the top row")
	_check(ai.choose(ids.filter(func(i): return i != ids[5]), [], [], list, store.by_id, store.learned()) == ids[3], "then the next one in that row")
	ai.style = "balanced"
	var r := ai.rank(ids, [ids[0]], [ids[1]], list, store.by_id, store.learned())
	_check(r.size() == ids.size() and r.all(func(x): return str(x.reason) != ""), "every AI choice has a reason")
	_check(DraftAI.tier_score(list, ids[5]) > DraftAI.tier_score(list, ids[3]) and DraftAI.tier_score(list, ids[3]) > DraftAI.tier_score(list, ids[7]) and DraftAI.tier_score(list, ids[9]) == 0.0, "tier scores fall row by row and left to right")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://draft_tool_smoke_ai.json"))
