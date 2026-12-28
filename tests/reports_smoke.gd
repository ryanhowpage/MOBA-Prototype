extends Node
## Smoke test for Report A Player: the flags on the scoreboard and the
## post-game screen, the report window and the friends panel's entry, with a
## stand-in for the account service:
##   godot --headless --path . res://tests/reports_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Service := preload("res://tests/fixtures/accounts/friends_service.gd")
const MATCH := "00000000-0000-4000-8000-000000000001"
const Titles := preload("res://tests/button_title_case_smoke.gd")

var _failures := 0
var _service := Service.new()


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func _frames(n := 3) -> void:
	for i in n:
		await get_tree().process_frame


func _reports() -> Array:
	return _service.calls.filter(func(c: Array) -> bool: return c[0] == "v1/reports")


func _click(on: Control, at: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	on._gui_input(press)


func _window() -> ReportWindow:
	return Social._report if is_instance_valid(Social._report) else null


func _pick(id: String) -> void:
	_window().find_child("Reason_" + id, true, false).button_pressed = true


func _run() -> void:
	get_tree().root.size = Vector2i(1280, 720)
	Social.open_report({"id": "a_2", "name": "Bix"})
	_check(_window() == null, "no report window without a sign-in")
	AccountSession._loaded = true
	AccountSession._token = "x.y.z"
	AccountSession._claims = {"sub": "a_me", "name": "Ryan", "exp": Time.get_unix_time_from_system() + 9999.0}
	_service.fill()
	Social.stand_in = _service.answer
	Social.begin()
	Social.set_process(false)
	_check(not Reports.look(null), "no flags outside an online match")

	get_tree().current_scene = null
	Game.picked_champion = load("res://data/match_setup.tres").blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(12)
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	var others := Game.units.filter(func(u) -> bool: return is_instance_valid(u) and u.is_champion and u != hud.champ)
	hud.champ.player_name = "Ryan"
	others[0].player_name = "Bix"
	others[1].player_name = "Leaver"
	others[2].player_name = "Halcyon"
	others[1].player_name = ""
	others[3].player_name = "Guest"
	Reports.known = {"match": MATCH, "people": {}}
	for i in 3:
		others[i].set_meta("net_id", 100 + i)
		Reports.known.people[100 + i] = [["a_b", "Bix"], ["a_l", "Leaver"], ["a_h", "Halcyon"]][i]
	others[3].set_meta("net_id", 103)
	_check_server()
	await _check_scoreboard(hud, others)
	await _check_window(hud)
	await _check_post_game(others)
	await _check_panel()
	print("RESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


## What the game server tells whom.
func _check_server() -> void:
	print("\n== Game server")
	var net := DedicatedServer.new()
	net.phase = DedicatedServer.PHASE_MATCH
	net._match_id = MATCH
	var seats := []
	for i in 2:
		seats.append(Champion.new())
		seats[i].set_meta("net_id", 7 + i)
	net._note_person({"name": "Ada", "account": "a_1"}, seats[0])
	net._note_person({"name": "Bix", "account": "a_2"}, seats[1])
	net._peers = {5: {"account": "a_1"}, 6: {}}
	_check(net._report_state(5) == {"match": MATCH, "people": {7: ["a_1", "Ada"], 8: ["a_2", "Bix"]}}, "a signed-in player hears who else is (%s)" % [net._report_state(5)])
	_check(net._report_state(6).is_empty() and net._report_state(99).is_empty(), "a guest or spectator doesn't")
	net._peers = {}
	net._note_person({"name": "Bix"}, seats[1])
	var guest := {"id": 8}
	var bot := {"id": 9}
	net._mark_report_row(guest)
	net._mark_report_row(bot)
	_check(guest == {"id": 8, "human": false, "left": true}, "a departed guest counts without identifying them")
	_check(bot == {"id": 9, "human": false}, "a bot-only seat never counts as a leaver")
	net._peers = {5: {"account": "a_1"}}
	_check(net._report_state(5).people.keys() == [7] and net._match_people[1].gone, "a guest in a leaver's seat isn't taken for them")
	net._peers = {}
	net._note_person({"name": "Bix", "account": "a_2"}, seats[1])
	net._peers = {5: {"account": "a_1"}}
	_check(net._report_state(5).people[8] == ["a_2", "Bix"] and net._match_people.size() == 2, "back in their seat they are there once")
	net.phase = DedicatedServer.PHASE_LOBBY
	_check(net._report_state(5).is_empty(), "nothing in the lobby")
	for c in seats:
		c.free()
	net.free()


func _board(hud: Hud, reporting: bool) -> Scoreboard:
	var board := Scoreboard.new()
	board.champ = hud.champ
	board.reporting = reporting
	hud.add_child(board)
	return board


func _check_scoreboard(hud: Hud, others: Array) -> void:
	print("\n== Scoreboard")
	var plain := _board(hud, false)
	await _frames(4)
	_check(plain._flag_boxes.is_empty() and plain.size.x == Scoreboard.WIDTH, "no flags and no extra room offline")
	plain.queue_free()
	var board := _board(hud, true)
	await _frames(4)
	var names := board._flag_boxes.map(func(f: Array) -> String: return f[1].name)
	names.sort()
	_check(names == ["Bix", "Halcyon", "Leaver"], "a flag for each other signed-in player, one who left too, and no bot or guest (%s)" % [names])
	_check(board._flag_boxes.all(func(f: Array) -> bool: return Rect2(Vector2.ZERO, board.size).encloses(f[0])), "inside the panel")
	_check(board._flag_boxes.all(func(f: Array) -> bool: return board._item_boxes.all(func(b: Array) -> bool: return not b[0].intersects(f[0]))), "clear of the items")
	_click(board, Vector2(100, 200))
	_check(_window() == null, "a click elsewhere opens nothing")
	var flag: Array = board._flag_boxes.filter(func(f: Array) -> bool: return f[1].name == "Bix")[0]
	_check(board._get_tooltip(flag[0].get_center()) == "Report Bix", "the flag says what it does")
	_click(board, flag[0].get_center())
	_check(_window() != null and _window().who.name == "Bix" and _window().who.voyager == others[0].data, "the flag opens the window for that player")
	board.queue_free()


func _check_window(hud: Hud) -> void:
	print("\n== Report window")
	await _frames()
	var w := _window()
	_check(get_viewport().get_visible_rect().encloses(w.get_global_rect()), "fits 1280 x 720 (%s)" % w.get_global_rect())
	_check(not hud.get_viewport().gui_get_focus_owner() is TextEdit, "opening it leaves the keys with the match")
	var bad := []
	for n in w.find_children("*", "Control", true, false):
		for t in [n.get("text"), n.tooltip_text, n.get("placeholder_text")]:
			if t is String and not Titles.lowercase_words(t, true).is_empty():
				bad.append(t)
	_check(bad.is_empty(), "every word starts with a capital %s" % [bad])
	_check(w._send.disabled, "a reason is needed")
	await w.send()
	_check(_reports().is_empty(), "nothing goes without one")
	_pick("chat")
	_check(not w._send.disabled, "a reason is enough")
	w._note.text = "é".repeat(400)
	w._on_note()
	_check(w._note.text.length() == ReportWindow.MAX_NOTE, "the note is cut to its limit")
	w._note.text = " Rude \n"
	_service.broken = {"code": 429, "data": {"error": "too_many", "message": "You've sent a lot of reports today."}}
	await w.send()
	_check(w._status.text == "You've Sent A Lot Of Reports Today." and not w._send.disabled and w._note.text == " Rude \n", "a refusal says why and keeps the note")
	var bix := {"id": "a_b"}
	_check(not Reports.was_sent(bix), "and isn't marked as sent")
	_service.broken = {}
	_service.calls.clear()
	w._block.button_pressed = true
	w.send()
	await _frames(8)
	var call: Dictionary = _reports()[0][1]
	_check(call.id == "a_b" and call.reason == "chat" and call.note == "Rude" and call.match == MATCH, "sends the player, reason and note (%s)" % [call])
	_check(_service.calls.any(func(c: Array) -> bool: return c[0] == "block" and c[1].id == "a_b"), "and blocks them when asked")
	_check(Reports.was_sent(bix) and w._status.text.contains("Is Blocked"), "marked as reported")
	await get_tree().create_timer(ReportWindow.THANKS + 0.3).timeout
	_check(_window() == null, "it closes by itself")
	_service.calls.clear()
	Social.open_report({"id": "a_h", "name": "Halcyon"})
	_pick("chat")
	_window()._block.button_pressed = true
	_window().send()
	_window().close()
	await _frames(8)
	_check(_window() == null and _service.calls.any(func(c: Array) -> bool: return c[0] == "block" and c[1].id == "a_h"), "closing it early still blocks them")
	Social.open_report({"id": "a_h", "name": "Halcyon", "match": MATCH})
	await _frames()
	_window()._note.grab_focus()
	var away := InputEventMouseButton.new()
	away.pressed = true
	away.button_index = MOUSE_BUTTON_RIGHT
	away.position = Vector2(5, 5)
	_window()._input(away)
	_check(not _window()._note.has_focus(), "a click on the match gives the keys back")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames()
	_check(_window() == null, "Esc closes it")


func _check_post_game(others: Array) -> void:
	print("\n== Post-game screen")
	var rows := MatchStats.summary_rows(0)
	for r: Dictionary in rows:
		r.player = ""
		for u in Game.units:
			if is_instance_valid(u) and u.is_champion and u.get_meta("net_id", u.get_instance_id()) == r.id:
				r.player = Reports.player_of(u)
				r.person = Reports.person_on(u)
				r.left = u.player_name == ""
	var pg := PostGameScreen.new()
	pg.online = true
	pg.me_id = Game.player.get_instance_id()
	pg.reporting = true
	add_child(pg)
	pg.set_rows(rows)
	await _frames(4)
	_check(get_viewport().get_visible_rect().encloses(pg.get_global_rect()), "fits 1280 x 720 with the flags")
	var names := pg._flag_rects.map(func(f: Array) -> String: return f[1].player)
	names.sort()
	_check(names == ["Bix", "Halcyon", "Leaver"], "the same players have a flag (%s)" % [names])
	for f in pg._flag_rects:
		if f[1].player == "Bix":
			_click(pg, f[0].get_center())
			_check(_window() == null and pg._get_tooltip(f[0].get_center()) == "You Reported Bix", "not twice in a match")
	for f in pg._flag_rects:
		if f[1].player == "Leaver":
			_click(pg, f[0].get_center())
	_check(_window() != null and _window().who.voyager == others[1].data, "someone who left can be reported")
	Game.game_over = true
	_pick("away")
	_window().send()
	await _frames(6)
	_check(_reports()[-1][1].match == MATCH and _reports()[-1][1].id == "a_l", "and the report names the match that just ended")
	Social.close_report()
	pg.queue_free()


func _check_panel() -> void:
	print("\n== Friends panel")
	Social.open_panel()
	await _frames()
	Social._panel._menu_for = Service.person("a_21", "Pike")
	Social._panel._on_menu(2)
	await _frames()
	_check(_window() != null and _window().who.name == "Pike", "Report Player opens the window")
	_pick("name")
	_window().send()
	await _frames(6)
	_check(_reports()[-1][1].match == "" and _reports()[-1][1].id == "a_21" and not Reports.was_sent({"id": "a_21"}), "without a match")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames()
	_check(_window() == null and Social.panel_open(), "Esc closes only the window")
	Social.close_panel()
	await _frames()
