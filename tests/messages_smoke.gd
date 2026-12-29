extends Node
## Smoke test for private messages between friends in the game
## (core/friend_messages.gd, the chat window, the pop-up, the match's chat box
## and the report window), with a stand-in for the account service:
##   godot --headless --path . res://tests/messages_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Service := preload("res://tests/fixtures/accounts/friends_service.gd")
const Titles := preload("res://tests/button_title_case_smoke.gd")

var _failures := 0
var _service := Service.new()
var _m: FriendMessages


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _look() -> void:
	while _m._busy:
		await _frames(1)
	await _m.look()
	await _frames()


func _friends() -> void:
	while Social._busy:
		await _frames(1)
	await Social.look()
	await _frames()


func _calls(action: String) -> Array:
	return _service.calls.filter(func(c: Array) -> bool: return c[0].trim_prefix("/") == "v1/messages" + action or c[0] == "v1/messages" + action)


func _find(root: Node, text: String) -> Control:
	for n in root.find_children("*", "", true, false):
		if (n is Label or n is Button) and n.text == text:
			return n
	return null


func _tip(root: Node, tip: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if b.tooltip_text == tip:
			return b
	return null


func _server(phase: String, official := false) -> DedicatedServer:
	var net := DedicatedServer.instance(get_tree())
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", 7997)
	net.multiplayer.multiplayer_peer = peer
	net.replaying = false
	net._joined = "127.0.0.1:7777"
	net.lobby = {"phase": phase, "map": "prime", "team_size": 5, "team_count": 2, "seats": [], "comp": {"official": official}}
	return net


func _run() -> void:
	get_tree().root.size = Vector2i(1600, 900)
	_m = Social.messages
	AccountSession._loaded = true
	AccountSession._token = "x.y.z"
	AccountSession._claims = {"sub": "a_me", "name": "Ryan", "exp": Time.get_unix_time_from_system() + 9999.0}
	_service.fill()
	_service.invites = []
	_service.incoming = []
	Social.stand_in = _service.answer
	Social.begin()
	Social.set_process(false)
	_m.set_process(false)
	_text()
	await _check_old_service()
	await _check_window()
	await _check_popup()
	await _check_match()
	await _check_report()
	await _check_friends_again()
	await _check_profile()
	await _check_ended()
	print("RESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _text() -> void:
	print("\n== Days and times")
	var bias := int(Time.get_time_zone_from_system().bias) * 60
	var noon := int(Time.get_unix_time_from_datetime_string("2026-12-28T12:05:00")) - bias
	_check(FriendMessages.clock(noon) == "12:05 PM" and FriendMessages.clock(noon - 12 * 3600) == "12:05 AM" and FriendMessages.clock(noon + 3600) == "1:05 PM", "times read like a clock")
	_check(FriendMessages.day(noon, noon + 3600) == "Today" and FriendMessages.day(noon - 13 * 3600, noon) == "Yesterday", "today and yesterday")
	_check(FriendMessages.day(noon - 2 * 86400, noon) == "Saturday" and FriendMessages.day(noon - 14 * 86400, noon) == "December 14", "then the weekday, then the date")


func _check_old_service() -> void:
	print("\n== A service without messages")
	_service.has_messages = false
	await _friends()
	await _look()
	Social.open_panel()
	await _friends()
	_check(not _m.available and _tip(Social._panel, "Message Bix") == null, "no chat buttons")
	_service.has_messages = true
	_service.say("a_2", "a_me", "older")
	_service.unread = {"a_2": 1}
	await _look()
	_check(_m.available and _tip(Social._panel, "Message Bix") != null, "they come with the service")
	_check(Social.waiting_count() == 1 and Social._toast == null, "messages from before count, without a pop-up")
	_check(_find(_tip(Social._panel, "Message Bix"), "1") != null, "the friend's button shows how many")


func _check_window() -> void:
	print("\n== Chat window")
	for i in 60:
		_service.say("a_me" if i % 2 else "a_2", "a_2" if i % 2 else "a_me", "line %d" % i)
	_m._last = _service.messages.size()
	_tip(Social._panel, "Message Bix").pressed.emit()
	await _frames(8)
	var w := Social._chat
	_check(w != null and w.line.has_focus(), "the button opens the chat, ready to type")
	_check(get_viewport().get_visible_rect().encloses(w.get_global_rect()) and not w.get_global_rect().intersects(Social._panel._drawer.get_global_rect()), "inside the window, beside the friends list")
	_check(_m.chat("a_2").lines.size() == 50 and _find(w, "line 59") != null and _find(w, "line 5") == null, "the last 50 messages show")
	_check(Social.waiting_count() == 0 and not _calls("/seen").is_empty(), "and count as read")
	var bar := w._scroll.get_v_scroll_bar()
	_check(w._scroll.scroll_vertical >= bar.max_value - bar.page - 2, "it starts at the newest message")
	_find(w, "Show Earlier Messages").pressed.emit()
	await _frames(8)
	_check(_find(w, "older") != null and _find(w, "Show Earlier Messages") == null and w._scroll.scroll_vertical > 0, "earlier ones load above, without a jump")

	w.line.text = "  hi   there "
	w.send()
	await _frames(8)
	_check(_service.messages[-1].text == "hi there" and _service.messages[-1].to == "a_2" and w.line.text == "" and _find(w, "hi there") != null, "sending shows it and empties the field")
	_service.say("a_2", "a_me", "[b]yo[/b]")
	await _look()
	_check(_find(w, "[b]yo[/b]") != null and Social.waiting_count() == 0, "an answer shows as written, and is read at once")
	_service.say("a_1", "a_me", "psst")
	await _look()
	_check(Social.waiting_count() == 1 and Social._toast == null and _find(_tip(Social._panel, "Message Nova Kest"), "1") != null, "someone else's message is a count in the open friends list")
	await _look()
	_check(Social.waiting_count() == 1, "and counts once")

	_service.broken = {"code": 429, "data": {"error": "slow_down", "message": "You're sending messages too fast."}}
	w.line.text = "too fast"
	w.send()
	await _frames(8)
	_check(w.line.text == "too fast" and w._hint.text == "You're Sending Messages Too Fast.", "a refused message stays in the field, with the reason")
	_service.broken = {"code": 0, "data": null}
	w.send()
	await _frames(8)
	_check(w.line.text == "too fast" and w._hint.text == Social.NO_ANSWER, "so does one that got no answer")
	_service.broken = {}
	w.send()
	await _frames(8)
	_check(w.line.text == "" and not w._hint.visible, "and it goes the next time")

	w.line.text = "half a thou"
	Social.open_chat("a_7")
	await _frames(8)
	w = Social._chat
	_check(w.who.name == "Eve" and w.line.text == "" and w._hint.text == "Eve Is Offline And Sees This At Their Next Sign-In.", "another friend replaces it; an offline one says so")
	Social.open_chat("a_3")
	await _frames(8)
	_check(Social._chat._hint.text == "Quillon Is In A Match And May Answer Later.", "a friend in a match says so")
	Social.open_chat("a_2")
	await _frames(8)
	w = Social._chat
	_check(w.line.text == "half a thou", "what was typed is still there")
	var bad := []
	for n in w.find_children("*", "Control", true, false):
		if w._list.is_ancestor_of(n) or n == w.line:
			continue
		for t in [n.get("text"), n.tooltip_text]:
			if t is String and not Titles.lowercase_words(t, true).is_empty():
				bad.append(t)
	_check(bad.is_empty(), "every word starts with a capital %s" % [bad])
	w.line.text = ""
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames()
	_check(Social._chat == null and Social.panel_open() and _m.open_id == "", "Esc closes the chat first, not the list")
	Social.close_panel()
	await _frames()


func _check_popup() -> void:
	print("\n== Pop-up")
	_service.say("a_2", "a_me", "gg?")
	await _look()
	var toast := Social._toast
	_check(toast != null and toast.kind == "message" and _find(toast, "gg?") != null, "a message pops up")
	_find(toast, "Reply").pressed.emit()
	await _frames(8)
	_check(Social._toast == null and Social._chat != null and Social._chat.who.id == "a_2", "Reply opens the chat")
	_service.say("a_2", "a_me", "still there?")
	await _look()
	_check(Social._toast == null, "no pop-up for the open chat")
	Social.close_chat()
	await _frames()
	_service.invites = [Service.person("a_1", "Nova Kest").merged(Service.lobby())]
	await _friends()
	_service.say("a_2", "a_me", "look")
	await _look()
	_check(Social._toast != null and Social._toast.kind == "invite", "a message never replaces an invite")
	_service.invites = []
	await _friends()
	_check(Social._toast == null, "and the invite goes as before")


func _check_match() -> void:
	print("\n== During a match")
	var net := _server(DedicatedServer.PHASE_DRAFT)
	Social.open_chat("a_2")
	_check(Social._chat == null, "no chat window during Voyager select")
	_service.say("a_2", "a_me", "good luck")
	await _look()
	_check(Social._toast == null and _m._held.size() == 1, "a message waits")
	net.lobby.phase = DedicatedServer.PHASE_MATCH
	var box := ChatBox.new()
	add_child(box)
	await _frames()
	box.open(Chat.ALL)
	box._next_scope()
	_check(box.scope == Chat.TEAM, "Tab goes from All to Team while no friend wrote")
	box.close()
	_m.flush()
	_check(box.log_text().contains("[Friend] Bix") and box.log_text().contains("good luck"), "it shows in the match's chat")
	var sent := []
	box.send.connect(func(s: int, t: String, q: int) -> void: sent.append([s, t, q]))
	box.open(Chat.ALL)
	box._next_scope()
	_check(box.scope == Chat.FRIEND and box._scope_button.text == "To Bix", "Tab reaches the friend")
	_service.say("a_1", "a_me", "me too")
	await _look()
	_check(box.friend.id == "a_2" and box.log_text().contains("me too"), "an answer being typed stays with its friend")
	box.line.text = "thanks"
	box._submit()
	await _frames(8)
	_check(_service.messages[-1].text == "thanks" and _service.messages[-1].to == "a_2" and sent.is_empty(), "the answer goes to them, never to the match server")
	_check(box.log_text().contains("[Friend] To Bix") and not _m.unread.has("a_2"), "it shows, and theirs counts as read")
	Display.friend_messages = false
	_service.say("a_2", "a_me", "quiet one")
	await _look()
	_check(not box.log_text().contains("quiet one") and _m._held.size() == 1, "switched off in Settings, it waits")
	Display.friend_messages = true
	net.lobby.comp.official = true
	await _look()
	box.open(Chat.TEAM)
	box.set_scope(Chat.FRIEND)
	_check(not box.log_text().contains("quiet one") and box.scope == Chat.TEAM, "an official match shows none and sends none")
	net.lobby.phase = DedicatedServer.PHASE_RESULTS
	_m.flush()
	_check(box.log_text().contains("quiet one"), "until its results are up")
	box.free()
	net.leave()
	await _frames()


func _check_report() -> void:
	print("\n== Reports")
	Social.open_report({"id": "a_2", "name": "Bix", "messages": true})
	await _frames()
	var r := Social._report
	_check(r.reason == "chat" and r._messages.visible and r._messages.button_pressed, "from a chat: the messages go along")
	r.choose("cheating")
	_check(not r._messages.visible, "not with another reason")
	r.choose("chat")
	await r.send()
	_check(_service.calls.any(func(c: Array) -> bool: return c[1].get("reason", "") == "chat" and c[1].get("messages") == true), "and the service hears it")
	Social.open_report({"id": "a_20", "name": "Halcyon", "match": "m1"})
	await _frames()
	Social._report.choose("chat")
	_check(not Social._report._messages.visible, "a report from a match has no such box")
	Social.close_report()
	await _frames()


func _check_friends_again() -> void:
	print("\n== Friends again")
	Social.open_chat("a_2")
	await _frames()
	_check(not _m.chat("a_2").lines.is_empty(), "a chat with messages in it")
	Social.close_chat()
	await _frames()
	# Removed and added again: the service starts an empty chat.
	var kept := _service.messages
	_service.messages = []
	_m.unread["a_2"] = 1
	Social.open_chat("a_2")
	await _frames()
	_check(_m.chat("a_2").lines.is_empty() and not _m.unread.has("a_2"), "friends again starts an empty chat")
	Social._chat.line.release_focus()
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	get_viewport().push_input(esc)
	await _frames()
	_check(Social._chat == null, "Esc closes the chat on the menu, also after a click beside it")
	Social.close_chat()
	_service.messages = kept
	await _frames()


func _check_profile() -> void:
	print("\n== Profiles")
	Social.open_chat("a_2")
	await _frames()
	Social._chat._on_menu(2)
	await _frames(8)
	_check(Social._profile != null and not Social._chat.line.has_focus(), "View Profile opens over the chat")
	var talk := _find(Social._profile, "Message") as Button
	_check(talk != null, "a friend's profile has Message")
	Social.close_chat()
	await _frames()
	talk.pressed.emit()
	await _frames(8)
	_check(Social._profile == null and Social._chat != null and Social._chat.who.id == "a_2", "which opens the chat in its place")
	Social.close_chat()
	Social.open_profile({"id": "a_20", "name": "Halcyon"})
	await _frames(8)
	_check(_find(Social._profile, "Message") == null, "someone who isn't a friend has none")
	Social.close_profile()
	await _frames()


func _check_ended() -> void:
	print("\n== The end of a chat")
	Social.open_chat("a_2")
	await _frames(8)
	await Social.act("remove", {"id": "a_2"})
	await _frames(8)
	var w := Social._chat
	_check(w != null and not w.line.editable and w._hint.text == "This Chat Has Ended.", "removed as a friend: no more writing")
	_check(_m.shared_with("a_2") and not _m.shared_with("a_20"), "a report can still take their messages along, but not a stranger's")
	_check(_m.unread_count() == int(_m.unread.get("a_1", 0)), "and nothing of theirs counts")
	Social.set_process(true)
	_server(DedicatedServer.PHASE_DRAFT)
	await get_tree().create_timer(0.7).timeout
	_check(Social._chat == null, "the window goes when a draft starts")
	Social.set_process(false)
