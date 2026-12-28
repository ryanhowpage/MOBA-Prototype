extends Node
## Headless test for in-match text chat (core/chat.gd, ui/chat_box.gd).
## Offline, 5v5:
##   godot --headless --path . res://tests/chat_smoke.tscn
## Online, against a running server with a bot teammate:
##   godot --headless --path . res://net/server.tscn -- --port=7792 --team-size=2 --quick-draft &
##   godot --headless --path . res://tests/chat_smoke.tscn -- --port=7792
## Offline it checks the rules (cleaning, who gets a line in team / all chat
## on two and three teams, the spam limit, /mute commands) and drives the HUD
## chat box with real key events: Enter opens team chat, typing never casts
## an ability, Enter sends, Tab switches to All, Shift+Enter opens all chat,
## Esc cancels, quick chat buttons send their line, a muted player's lines
## are dropped, clicking a name mutes it, and lines fade once closed.
## Online it checks the server sends our team and all chat lines back with
## our name and Voyager, fills in quick lines itself, cleans the text, and
## refuses lines past the spam limit with a notice.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _net: DedicatedServer = null


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().root.size = Vector2i(1600, 900)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	var port := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	if port > 0:
		await _run_online(port)
	else:
		_run_rules()
		await _run_offline()
	_finish()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _key(k: Key, pressed: bool, shift := false, unicode := 0) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = pressed
	e.shift_pressed = shift
	if pressed:
		e.unicode = unicode
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _tap(k: Key, shift := false) -> void:
	_key(k, true, shift)
	await _frames(1)
	_key(k, false, shift)
	await _frames(1)


func _type(text: String) -> void:
	for ch in text:
		var c := ch.unicode_at(0)
		var k: Key = KEY_SPACE if ch == " " else (OS.find_keycode_from_string(ch.to_upper()) as Key)
		_key(k, true, false, c)
		_key(k, false)
	await _frames(1)


func _run_rules() -> void:
	print("\n== Rules")
	_check(Chat.clean_text("  hi \n\tthere   you  ") == "hi there you", "cleaning collapses spaces and control characters")
	_check(Chat.clean_text("x".repeat(400)).length() == Chat.MAX_TEXT, "a line is cut to %d characters" % Chat.MAX_TEXT)
	_check(Chat.clean_text(" \n ") == "", "a blank line sends nothing")
	var two := {10: Game.TEAM_BLUE, 11: Game.TEAM_BLUE, 20: Game.TEAM_RED}
	_check(Chat.recipients(Chat.TEAM, Game.TEAM_BLUE, two) == [10, 11], "team chat reaches only the sender's team")
	_check(Chat.recipients(Chat.ALL, Game.TEAM_BLUE, two).size() == 3, "all chat reaches every player")
	var three := {1: Game.TEAM_BLUE, 2: Game.TEAM_RED, 3: Game.TEAM_GREEN, 4: Game.TEAM_GREEN}
	_check(Chat.recipients(Chat.TEAM, Game.TEAM_GREEN, three) == [3, 4], "on The Delta team chat stays with one of three teams")
	_check(Chat.recipients(Chat.ALL, Game.TEAM_GREEN, three).size() == 4, "on The Delta all chat reaches all three teams")
	var bucket := {}
	var sent := 0
	for i in 8:
		if Chat.take_token(bucket, 100.0):
			sent += 1
	_check(sent == Chat.BURST, "the spam limit allows %d quick lines (%d)" % [Chat.BURST, sent])
	_check(not Chat.take_token(bucket, 100.0 + Chat.REFILL * 0.5), "the next line waits for the refill")
	_check(Chat.take_token(bucket, 100.0 + Chat.REFILL * 1.05), "one line comes back after %.1f s" % Chat.REFILL)
	_check(Chat.quick_line(0) == Chat.QUICK[0][1] and Chat.quick_line(-1) == "" and Chat.quick_line(99) == "", "quick lines by index, nothing out of range")
	_check(not Chat.valid_scope(5) and Chat.valid_scope(Chat.ALL), "only team and all scopes")
	_check(Chat.escape("[url=x]hi") == "[lb]url=x]hi", "player text can't open BBCode tags")
	Chat.muted.clear()
	_check(Chat.command("hello") == "", "plain text isn't a command")
	_check(Chat.command("/mute Bob") != "" and Chat.is_muted("Bob"), "/mute Name mutes")
	_check(Chat.command("/unmute Bob") != "" and not Chat.is_muted("Bob"), "/unmute Name unmutes")
	Chat.command("/mute all")
	_check(Chat.is_muted("Anyone"), "/mute all mutes everyone")
	Chat.command("/unmute rude", ["Rude", "Bob"])
	_check(not Chat.is_muted("Rude") and Chat.is_muted("Bob"), "individual unmute overrides mute all")
	Chat.command("/mute all")
	_check(Chat.is_muted("Rude"), "repeating mute all clears individual exceptions")
	Chat.command("/unmute all")
	_check(Chat.command("/mute Missing", ["Bob"]).begins_with("No Other Player") and not Chat.is_muted("Missing"), "unknown player is reported")
	Chat.command("/mute bob", ["Bob"])
	_check(Chat.is_muted("Bob"), "player name matching ignores case")
	Chat.command("/unmute Bob", ["Bob"])
	_check(not Chat.is_muted("Anyone") and Chat.muted.is_empty(), "/unmute all clears every mute")
	_check(Chat.command("/nope").begins_with("Unknown"), "an unknown command says so")
	for b in Chat.QUICK:
		var words: PackedStringArray = str(b[0]).split(" ")
		if not Array(words).all(func(w: String) -> bool: return w.left(1) == w.left(1).to_upper()):
			_check(false, "quick chat button \"%s\" is Title Case" % b[0])


func _run_offline() -> void:
	print("\n== Offline 5v5 HUD")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	var main = get_tree().current_scene
	var hud: Hud = null
	for c in main.get_children():
		if c is Hud:
			hud = c
	var me = Game.player
	_check(me != null and hud != null, "Voyager and HUD are up")
	if me == null or hud == null:
		return
	var box: ChatBox = hud._chat
	_check(box != null and not box.is_open(), "the chat box is there, closed")
	var r := box.get_global_rect()
	var vp := get_viewport().get_visible_rect().size
	_check(r.position.x >= 0.0 and r.end.y <= vp.y and r.position.y >= 0.0, "it sits on screen, bottom left (%s)" % r)
	_check(box._log.mouse_filter == Control.MOUSE_FILTER_IGNORE, "closed, the log never takes clicks")

	# Enter opens team chat; typed letters go to the line, not the abilities.
	await _tap(KEY_ENTER)
	_check(box.is_open() and box.scope == Chat.TEAM and box.line.has_focus(), "Enter opens team chat with the cursor in the line")
	var cds_before: Dictionary = me.cooldowns.duplicate()
	await _type("qwer hi")
	await _frames(2)
	_check(box.line.text == "qwer hi", "typing fills the line (%s)" % box.line.text)
	var cast := false
	for k in ["Q", "W", "E", "R"]:
		if float(me.cooldowns.get(k, 0.0)) > float(cds_before.get(k, 0.0)) + 0.01:
			cast = true
	_check(not cast and hud._chat.is_open(), "typing Q W E R never casts while chat is open")
	await _tap(KEY_TAB)
	_check(box.scope == Chat.ALL and box.line.has_focus(), "Tab switches to all chat and keeps the cursor")
	await _tap(KEY_TAB)
	_check(box.scope == Chat.TEAM, "Tab again goes back to team")
	await _tap(KEY_ENTER)
	_check(not box.is_open(), "Enter sends and closes")
	_check(box.log_text().contains("[Team]") and box.log_text().contains("qwer hi"), "our line shows as team chat (%s)" % box.log_text().strip_edges())

	# Shift+Enter: all chat. Esc cancels without sending.
	await _tap(KEY_ENTER, true)
	_check(box.is_open() and box.scope == Chat.ALL, "Shift+Enter opens all chat")
	await _type("nope")
	_key(KEY_ESCAPE, true)
	await _frames(1)
	_key(KEY_ESCAPE, false)
	await _frames(2)
	_check(not box.is_open() and not box.log_text().contains("nope"), "Esc cancels without sending")
	_check(main.get("_leave") == null or not is_instance_valid(main._leave) or not main._leave.visible, "Esc doesn't open the leave prompt")

	# Quick chat.
	await _tap(KEY_ENTER, true)
	var btn: Button = box._quick.get_child(0)
	_check(btn.visible and btn.text == Chat.QUICK[0][0], "quick chat buttons show while open")
	btn.pressed.emit()
	await _frames(1)
	_check(not box.is_open() and box.log_text().contains("[All]") and box.log_text().contains(Chat.QUICK[0][1]), "a quick chat button sends its line to the open scope")

	# Commands and mutes.
	await _tap(KEY_ENTER)
	await _type("/help")
	await _tap(KEY_ENTER)
	_check(box.log_text().to_lower().contains("tab switches"), "/help answers in the log")
	box.add_message(Chat.ALL, Game.TEAM_RED, "Rude", "Ember", "first")
	_check(box.log_text().contains("Rude (Ember)") and box.log_text().contains("first"), "an enemy's all chat shows with name and Voyager")
	box._on_name_clicked("n%d" % box._names.find("Rude"))
	_check(Chat.is_muted("Rude"), "clicking a name mutes that player")
	box.add_message(Chat.ALL, Game.TEAM_RED, "Rude", "Ember", "second")
	_check(not box.log_text().contains("second"), "a muted player's lines are dropped")
	box._on_name_clicked("n%d" % box._names.find("Rude"))
	_check(not Chat.is_muted("Rude"), "clicking again unmutes")
	Chat.muted["*"] = true
	box.add_message(Chat.TEAM, me.team, box.my_name, "", "mine")
	_check(box.log_text().contains("mine"), "our own lines show even with /mute all")
	Chat.muted.clear()
	box.add_message(Chat.ALL, Game.TEAM_RED, "Sneaky", "", "[url=x]click[/url]")
	_check(box.log_text().contains("[url=x]click[/url]"), "BBCode in a message shows as plain text")

	# Closed, lines fade.
	_check(box._log.modulate.a > 0.9, "new lines show while closed")
	for l in box._lines:
		l.at -= ChatBox.SHOW_TIME + ChatBox.FADE_TIME + 1.0
	await _frames(2)
	_check(box._log.modulate.a < 0.01, "old lines fade away while closed")
	await _tap(KEY_ENTER)
	_check(box._log.modulate.a > 0.9 and box._log.mouse_filter == Control.MOUSE_FILTER_STOP, "opening shows the whole log again and takes clicks")
	await _tap(KEY_ENTER)
	_check(not box.is_open(), "an empty Enter just closes")

	# Open, the box counts as HUD: clicks on it never become world orders or pings.
	await _tap(KEY_ENTER)
	get_viewport().warp_mouse(box.line.get_global_rect().get_center())
	Input.warp_mouse(box.line.get_global_rect().get_center())
	await _frames(1)
	var over_mouse := get_viewport().get_mouse_position()
	_check(not box.get_global_rect().has_point(over_mouse) or hud.mouse_over_ui(), "the open chat box counts as HUD under the mouse")
	await _tap(KEY_ENTER)

	# Shift+Enter in the shop search stays in the search box.
	hud._shop.show()
	var search: LineEdit = hud._shop._search
	search.grab_focus()
	await _frames(1)
	await _tap(KEY_ENTER, true)
	_check(not box.is_open(), "Shift+Enter in the shop search doesn't open chat")
	search.release_focus()
	hud._shop.hide()

	# After the match: chat sits over the results and R types instead of restarting.
	Game.end_match(Game.TEAM_BLUE)
	await _frames(3)
	_check(hud._post_game != null and box.get_index() > hud._post_game.get_index(), "the chat box draws over the post-game screen")
	await _tap(KEY_ENTER)
	_check(box.is_open(), "chat opens after the match")
	await _type("rr")
	_check(box.line.text == "rr" and get_tree().current_scene == main, "R types into post-game chat, no restart (%s)" % box.line.text)
	await _tap(KEY_ENTER)


func _run_online(port: int) -> void:
	print("\n== Online")
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	if _net.my_champ_id == 0:
		_check(false, "the server gave us a Voyager")
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await _wait(2.0)
	var me = world.player
	_check(me != null, "our Voyager is up")
	if me == null:
		return
	var got: Array = []
	var notices: Array = []
	_net.chat_received.connect(func(scope, team, sender, voyager, text): got.append([scope, team, sender, voyager, text]))
	_net.notice_received.connect(func(text, _c): notices.append(text))
	_net.send_chat(Chat.TEAM, "  hello   team ")
	_net.send_chat(Chat.ALL, "hello all")
	_net.send_chat(Chat.TEAM, "", 6)
	t = 0.0
	while got.size() < 3 and t < 5.0:
		await _wait(0.1)
		t += 0.1
	_check(got.size() == 3, "the server sends our three lines back (%d)" % got.size())
	if got.size() == 3:
		_check(got[0][0] == Chat.TEAM and got[0][4] == "hello team", "team line, cleaned (%s)" % got[0][4])
		_check(got[1][0] == Chat.ALL and got[1][4] == "hello all", "all line")
		_check(got[2][4] == Chat.quick_line(6), "the server fills in the quick line (%s)" % got[2][4])
		_check(got[0][1] == me.team and got[0][3] == me.data.display_name and got[0][2] != "", "lines carry our team, name and Voyager (%s, %s)" % [got[0][2], got[0][3]])
		var log_text: String = world._hud._chat.log_text() if world._hud != null else ""
		_check(log_text.contains("hello team") and log_text.contains(Chat.quick_line(6)), "the HUD chat box shows them")
	# Spam: the burst is spent; more lines are refused with a notice.
	got.clear()
	for i in 4:
		_net.send_chat(Chat.TEAM, "spam %d" % i)
	await _wait(1.0)
	_check(got.size() < 4, "the spam limit refuses lines past the burst (%d of 4 went)" % got.size())
	_check(notices.any(func(n): return str(n).begins_with("Slow down")), "a refused line gets a notice")
	_net.leave()
