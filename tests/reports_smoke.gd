extends Node
## Smoke test for Report A Player: the flags on the scoreboard and the
## post-game screen, the report window and the friends panel's entry, with a
## stand-in for the account service:
##   godot --headless --path . res://tests/reports_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Service := preload("res://tests/fixtures/accounts/friends_service.gd")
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
	Social.open_report({"name": "Bix"})
	_check(_window() == null, "no report window without a sign-in")
	AccountSession._loaded = true
	AccountSession._token = "x.y.z"
	AccountSession._claims = {"sub": "a_me", "name": "Ryan", "exp": Time.get_unix_time_from_system() + 9999.0}
	_service.fill()
	Social.stand_in = _service.answer
	Social.begin()
	Social.set_process(false)
	_check(not Reports.available(null), "no flags outside an online match")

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
	for u in others:
		Reports.note_player(u)
	others[1].player_name = ""
	await _check_scoreboard(hud, others)
	await _check_window(hud)
	await _check_post_game(others)
	await _check_panel()
	print("RESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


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
	var names := board._flag_boxes.map(func(f: Array) -> String: return f[1])
	names.sort()
	_check(names == ["Bix", "Halcyon", "Leaver"], "a flag for each other player, one who left too, and no bot (%s)" % [names])
	_check(board._flag_boxes.all(func(f: Array) -> bool: return Rect2(Vector2.ZERO, board.size).encloses(f[0])), "inside the panel")
	_check(board._flag_boxes.all(func(f: Array) -> bool: return board._item_boxes.all(func(b: Array) -> bool: return not b[0].intersects(f[0]))), "clear of the items")
	_click(board, Vector2(100, 200))
	_check(_window() == null, "a click elsewhere opens nothing")
	var flag: Array = board._flag_boxes.filter(func(f: Array) -> bool: return f[1] == "Bix")[0]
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
	_check(not Reports.was_sent("Bix"), "and isn't marked as sent")
	_service.broken = {}
	_service.calls.clear()
	w._block.button_pressed = true
	w.send()
	await _frames(8)
	var call: Dictionary = _reports()[0][1]
	_check(call.name == "Bix" and call.reason == "chat" and call.note == "Rude" and call.when == "match", "sends the player, reason and note (%s)" % [call])
	_check(_service.calls.any(func(c: Array) -> bool: return c[0] == "block" and c[1].name == "Bix"), "and blocks them when asked")
	_check(Reports.was_sent("bix") and w._status.text.contains("Is Blocked"), "marked as reported")
	await get_tree().create_timer(ReportWindow.THANKS + 0.3).timeout
	_check(_window() == null, "it closes by itself")
	Social.open_report({"name": "Halcyon", "match": true})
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
			if is_instance_valid(u) and u.is_champion and u.get_instance_id() == r.id:
				r.player = Reports.player_of(u)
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
	_check(_reports()[-1][1].when == "after", "and it is tied to the match that just ended")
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
	_check(_reports()[-1][1].when == "" and not Reports.was_sent("Pike"), "without a match")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames()
	_check(_window() == null and Social.panel_open(), "Esc closes only the window")
	Social.close_panel()
	await _frames()
