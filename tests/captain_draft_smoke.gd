extends Node
## Headless test for captain drafts (ui/captain_draft.gd,
## ui/captain_draft_screen.gd, core/captain_drafts.gd) against a stand-in for
## the account service:
##   godot --headless --path . res://tests/captain_draft_smoke.tscn
## Checks the service's turn order against the game's tournament draft, then
## plays a Bo3 through the real screens: create, ready, First Selection, bans
## and picks, saying who won, Fearless locks in game 2, a lost connection,
## saving a plan, leaving, joining with a code, and a friend's invite.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Service := preload("res://tests/fixtures/accounts/draft_service.gd")
const SAVE := "user://captain_draft_smoke.json"

var _failures := 0
var _service := Service.new()
var _tool: DraftTool
var _page: CaptainDraft


func _ready() -> void:
	get_tree().create_timer(60.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func _finish() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _look() -> void:
	while _page.drafts._busy:
		await get_tree().process_frame
	await _page.drafts.look()
	await _frames()


## Presses the visible button that says `text` under `from`.
func _press(from: Node, text: String) -> bool:
	for b: Button in from.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit()
			await _frames(6)
			return true
	_check(false, "there is a \"%s\" button to press" % text)
	return false


## The shown button with that text, or null.
func _button(from: Node, text: String) -> Button:
	for b: Button in from.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree():
			return b
	return null


func _says(from: Node, text: String) -> bool:
	return from.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.is_visible_in_tree() and l.text.contains(text))


## The service's order has to be the tournament draft's, whoever drafts first.
func _check_order(champs: Array) -> void:
	for format in ["t5", "t4", "t3"]:
		for first in 2:
			var draft := Draft.new()
			draft.tournament = true
			draft.setup(load("res://data/draft_rules.tres"), 2, DraftToolStore.format_size(format), champs, first, 1)
			var want: Array = []
			for t in draft.turns:
				for slot in t.slots:
					want.append([float(slot.team), float(t.phase == Draft.PHASE_BAN)])
			_check(Service.order(format, first) == want, "%s: the service drafts in the tournament order (team %d first)" % [format, first])
	var rules: DraftRules = load("res://data/draft_rules.tres")
	_check([rules.tournament_ban_time, rules.tournament_pick_time, rules.tournament_reserve] == [30.0, 65.0, 60.0], "and with its times (drafts.go draftTimers)")


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	var store := DraftToolStore.new(SAVE)
	_check_order(store.champions)
	_tool = DraftTool.new(store)
	add_child(_tool)
	_page = _tool.captain
	_page.drafts.stand_in = _service.answer
	_service.rows = [
		{"code": "K7RQ4M", "opponent": "Driftwood", "format": "t5", "best": 5.0, "fearless": true, "phase": "draft", "game": 2.0, "wins": [1.0, 0.0], "your_turn": true, "done": false, "at": 0.0},
		{"code": "ABCDEF", "opponent": "Kestrel77", "format": "t5", "best": 1.0, "fearless": false, "phase": "done", "game": 1.0, "wins": [1.0, 0.0], "your_turn": false, "done": true, "at": Time.get_unix_time_from_system() - 100000.0}]
	_tool.show_tab(3)
	await _frames(8)
	_check(_page.visible and _says(_page, "Vs Driftwood") and _says(_page, "Bo5 Fearless · Game 2 · You lead 1-0") and _says(_page, "Single Game · Yesterday"), "Your Drafts lists them")
	_check(_page._fearless.disabled, "Fearless needs a series")

	# --- the waiting room
	await _press(_page, "Bo3")
	await _press(_page, "No Timer")
	await _press(_page, "3v3")
	_check(not _page._fearless.disabled, "Bo3 allows Fearless")
	await _press(_page, "Create Draft")
	var screen := _page.screen
	_check(screen != null and _service.calls.any(func(c: Array) -> bool: return c == ["", {"format": "t3", "best": 3, "fearless": true, "timer": "none"}]), "Create Draft sends what was picked")
	if screen == null:
		_finish()
		return
	_check(_says(screen, "K7RQ4M") and screen.room_text().begins_with("Give your code"), "the waiting room shows the code")
	_check(CaptainDrafts.current == _page.drafts and not CaptainDrafts.playing(), "invites can still pop up here")
	var invite := Button.new()
	screen._room.add_child(invite)
	screen._open_friends(invite)
	var popups := screen.find_children("*", "PopupMenu", true, false).filter(func(p): return p.visible)
	_service.foe_joins()
	await _look()
	_check(_says(screen, "Driftwood") and _says(screen, "Not Ready"), "the other captain shows up")
	_check(not popups.is_empty() and is_instance_valid(popups[0]) and popups[0].visible, "D62 invitation survives a room update")
	if not popups.is_empty() and is_instance_valid(popups[0]):
		popups[0].hide()
	_service.state.captains[1].ready = true
	await _look()
	await _press(screen, "Ready")
	_check(screen._selection.visible and screen._selection._who.text.contains("Ryan") and screen._selection._clock.text == "", "First Selection opens with the captains' names")
	_check(Social._playing(), "nothing pops up over the draft")
	await _press(screen._selection, "Red Side")
	_check(_service.state.choice == "red" and screen._selection._prompt.text.contains("Driftwood is choosing"), "then Driftwood gets the draft order")
	_service.choose("first")
	await _look()

	# --- the board, as Red, drafting second
	var ids: Array = store.champions.map(func(c: ChampionData) -> String: return DraftToolStore.id_of(c))
	_check(screen._live.visible and not screen._selection.visible and screen.board.steps.size() == 10 and screen.board.steps[0].team == 0, "the board starts with Blue's ban")
	_check(screen.board.team_titles[1] == "Ryan (You)" and screen.board.team_subs[1] == Game.side_name(1) + " · Drafts Second", "your side has your name")
	_check(screen._turn_line.text == "Driftwood Is Banning" and screen._lock.disabled, "it's Driftwood's turn")
	screen.board.voyager_clicked.emit(ids[5])
	_check(_page.drafts.hover == "", "clicking a Voyager in their turn does nothing")
	_service.lock(ids[0])
	await _look()
	_check(screen.board.used_as(ids[0]) == "ban" and screen._turn_line.text == "Your Turn To Ban", "their ban shows and it's your turn")
	screen.board.voyager_clicked.emit(ids[1])
	await _look()
	_check(_service.calls[-1] == ["/K7RQ4M", {"hover": ids[1]}] and screen._lock.text.begins_with("Ban ") and not screen._lock.disabled, "the service hears what you look at")
	_check(screen.board.steps[1].team == 1 and screen.board.hover == ids[1], "and your step shows it")
	var overlay := RankedClient.instance(get_tree()).overlay
	overlay._bar.show()
	_check(screen._fit.position.y >= overlay.menu_room(), "D59 score clears queue bar")
	overlay._bar.hide()
	screen.board._search.grab_focus()
	var enter := InputEventKey.new()
	enter.pressed = true
	enter.keycode = KEY_ENTER
	screen._input(enter)
	_check(screen.board._search.has_focus() and not screen._lock.disabled, "D57 search Enter leaves the choice unlocked")
	screen.board._search.release_focus()
	_service.slow = 12
	_service.overlaps.clear()
	await _press(screen, screen._lock.text)
	_check(screen._lock.disabled, "Lock In waits for the service")
	screen.lock_in()
	await _frames(40)
	_service.slow = 1
	_check(_service.calls.filter(func(c: Array) -> bool: return c[0].ends_with("/lock")).size() == 1 and screen._notice == "", "so a second press sends nothing and shows no error")
	_check(not "/K7RQ4M" in _service.overlaps, "and no look overtakes it")
	_check(_service.state.games[0].steps == [ids[0], ids[1]] and _page.drafts.hover == "", "the ban is locked in")
	_service.lock(ids[2])
	await _look()
	screen.board.voyager_clicked.emit(ids[3])
	_check(screen.board._cols[1].picks[0].cls.text == "Not Locked In Yet", "a pick waits in your column until it is locked in")
	screen.board.voyager_activated.emit(ids[3])
	await _frames(6)
	_check(_service.state.games[0].picks[0] == [ids[3]], "a double click locks it in")

	# --- a plan beside the board
	store.save_plan("Red Plan", "t3", [ids[20], ids[21], ids[22], ids[23], ids[24], ids[25], ids[26], ids[27], ids[28], ids[0]], "Stay safe", {"team": 1, "series": 1})
	store.save_plan("Other Size", "t5", [], "")
	screen._fill_plans()
	_check(screen._plans.item_count == 2, "only plans for this format are offered")
	screen.open_plan("Red Plan")
	_check(screen.board.extra_team == 1 and _says(screen._plan_panel, "Stay safe"), "the plan opens in your column")
	screen._fill_plans()
	_check(screen._plans.get_item_text(screen._plans.selected) == "Red Plan", "D61 active plan stays selected")
	screen._seen_turn = -1
	screen._draw_live()
	_check(screen._plan_panel.is_visible_in_tree(), "D60 plan visible on first refresh of turn")
	screen.open_plan("")
	_check(screen._plan_panel == null, "and closes")

	# --- lost connection
	_service.state.captains[1].here = false
	await _look()
	_check(screen._over_kind == "lost" and _says(screen, "Driftwood Lost Connection") and _says(screen, "There is no timer"), "a missing captain is announced")
	_service.state.timer = "tournament"
	_service.state.captains[1].pause = 95.0
	await _look()
	await _frames()
	_check(screen._over_text.text.contains("paused for up to 1:3"), "with how long the timer waits")
	await _press(screen, "Keep Waiting")
	_check(screen._over_kind == "", "Keep Waiting goes back to the board")
	_service.state.captains[1].here = true
	_service.state.timer = "none"
	await _look()

	# --- the rest of the game
	for i in range(30, 30 + 10 - _service.state.games[0].steps.size()):
		_service.lock(ids[i])
	await _look()
	_check(screen._after.visible and _says(screen, "Game 1 Draft Complete") and _says(screen, "Bot Sims") and _says(screen, "Series · First To 2"), "the draft is complete")
	# Three ways to settle it (docs/guides/draft-tool.md).
	_check(_says(screen, "Play It Yourselves") and _says(screen, "these six Voyagers") and _button(screen, "Load Into Custom Match") != null and _button(screen, "Watch Bots Play It") != null, "play it, watch bots play it, or say who won")
	_service.state["match"] = {"by": 1.0, "bots": false, "playing": false}
	await _look()
	_check(_says(screen, "Driftwood opened the custom match.") and _button(screen, "Join The Lobby") != null and _button(screen, "Watch Bots Play It").disabled, "the other captain's lobby can be joined, and only that one")
	_service.state["match"].playing = true
	await _look()
	_check(_says(screen, "The match is being played.") and _button(screen, "Join The Match") != null, "a running match says so")
	_service.state["match"] = {"by": 0.0, "bots": true, "playing": false}
	await _look()
	_check(_says(screen, "You opened it. The bots start when one of you presses Watch Bots.") and _button(screen, "Load Into Custom Match").disabled, "so does a bot match")
	_service.state.you = -1.0
	await _look()
	_check(_button(screen, "Watch The Match") != null and _button(screen, "Say Who Won") == null, "someone watching can watch the match but settles nothing")
	_service.state.you = 0.0
	_service.state["match"] = null
	await _look()
	_check(_button(screen, "Load Into Custom Match") != null and not _button(screen, "Load Into Custom Match").disabled, "a closed lobby opens both ways again")

	await _press(screen, "Say Who Won")
	await _press(screen, "Driftwood Won")
	_check(_says(screen, "You said Driftwood won. Waiting for Driftwood to agree."), "you say who won")
	_service.state.claim = {"by": 1.0, "winner": 0.0}
	await _look()
	_check(_says(screen, "Driftwood says you won."), "or they do")
	await _press(screen, "Agree")
	_check(_service.state.phase == "next" and _says(screen, "Ryan Won") and _says(screen, "Next: Driftwood chooses a side or the draft order."), "both agree: the loser chooses next")
	await _press(screen, "Save As Plan")
	var plan := store.get_plan("Vs Driftwood Game 1 (K7RQ4M)")
	_check(not plan.is_empty() and plan.steps == _service.state.games[0].steps and plan.team == 1, "the draft is saved as a plan")

	# --- game 2, Fearless
	_service.begin(1)
	_service.choose("red")
	_service.choose("first")
	await _look()
	_check(screen._live.visible and screen.board.locks[0].has(ids[3]) and not screen.board.locks[1].has(ids[3]), "game 2 locks what you played, on your new side")
	_check(screen.board.lock_text(ids[3]) == "Game 1" and screen.board._cols[0].used.visible, "and marks it")
	screen.board.voyager_clicked.emit(ids[3])
	_check(_page.drafts.hover == ids[3], "you can still ban it")
	for i in 2:
		_service.lock(ids[40 + i])
	await _look()
	_check(screen._turn_line.text == "Your Turn To Pick", "your pick")
	screen.board.voyager_clicked.emit(ids[3])
	_check(_page.drafts.hover == "" and screen._turn_sub.text.begins_with("You Already Played"), "you can't pick it again")

	# --- leaving
	screen.ask_to_leave()
	_check(screen._over_kind == "leave", "leaving a running draft asks first")
	await _press(screen, "Stay")
	_check(screen._over_kind == "" and _page.screen == screen, "Stay stays")
	screen.ask_to_leave()
	_service.slow = 8
	_service.overlaps.clear()
	_page.drafts.look()
	await _press(screen, "Save And Leave")
	_page.drafts.look_up()
	await _frames(60)
	_service.slow = 1
	_check(_service.overlaps.is_empty() and _service.calls.slice(-3).map(func(c: Array) -> String: return c[0]).has("/K7RQ4M/leave"), "a leave waits for the last look, and what comes next waits for the leave")
	_check(_page.screen == null and _service.calls.any(func(c: Array) -> bool: return c[0] == "/K7RQ4M/leave") and CaptainDrafts.current == null, "leaving goes back to the tab")

	# --- joining with a code
	_page._code.text = " k7-rq4 m9"
	_page._show_code()
	_check(_page._code.text == "K7RQ4M" and _page._boxes[5].text == "M" and not _page._join.disabled, "the code is cleaned up")
	_service.broken = {"code": 404, "data": {"error": "no_draft", "message": "No draft has that code. Check it, or ask for a new one."}}
	await _press(_page, "Join Draft")
	_check(_page.screen == null and _page._join_status.text.begins_with("No Draft Has That Code"), "a wrong code says so")
	_service.broken = {}
	_service.state.you = -1.0
	await _press(_page, "Join Draft")
	_check(_page.screen != null and _page.screen._live.visible and not _page.screen._lock.visible and not _page.screen._plans.visible, "someone watching gets the board without the buttons")
	_check(not CaptainDrafts.playing(), "and still gets invites")
	_service.broken = {"code": 0, "data": null}
	await _look()
	_check(_page.screen._offline.visible, "no answer: it says so and keeps the board")
	_service.broken = {"code": 404, "data": {"error": "no_draft", "message": "No draft has that code."}}
	await _look()
	_check(_page.screen == null and _page._join_status.text != "", "a draft that is gone closes")

	# --- a friend's invite
	_service.broken = {}
	Social.begin()
	Social._take({"friends": [], "incoming": [], "outgoing": [], "blocked": [], "invites": [], "discord": {}, "drafts": [{"id": "a_1", "name": "Nova Kest", "code": "K7RQ4M"}]})
	_check(Social.waiting_count() == 1 and Social.draft_invites[0].code == "K7RQ4M", "a captain draft invite counts as waiting")
	_check(Social.join_draft(Social.draft_invites[0]) != "", "and needs the main menu")
	if Social._toast != null:
		_check(Social._toast._line.text == "Invites You To A Captain Draft", "the pop-up says what it is")
	_finish()
