extends Node
## Smoke test for the friends list in the game (core/social.gd, the panel and
## the pop-ups), with a stand-in for the account service:
##   godot --headless --path . res://tests/friends_smoke.tscn
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Service := preload("res://tests/fixtures/accounts/friends_service.gd")
const Titles := preload("res://tests/button_title_case_smoke.gd")
const Unranked := preload("res://tests/unranked_ui_smoke.gd")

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


func _sign_in() -> void:
	AccountSession._loaded = true
	AccountSession._token = "x.y.z"
	AccountSession._claims = {"sub": "a_me", "name": "Ryan", "exp": Time.get_unix_time_from_system() + 9999.0}


func _look() -> void:
	while Social._busy:
		await _frames(1)
	await Social.look()
	await _frames()


func _texts(root: Node) -> Array:
	var out: Array = []
	for n in root.find_children("*", "", true, false):
		if n is Label or n is Button:
			out.append(n.text)
	return out


func _button(root: Node, text: String, nth := 0) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if b.text == text:
			if nth == 0:
				return b
			nth -= 1
	return null


func _calls(action: String) -> Array:
	return _service.calls.filter(func(c: Array) -> bool: return c[0] == action)


func _lobby(server: String, phase := "lobby") -> DedicatedServer:
	var net := DedicatedServer.instance(get_tree())
	# Nothing answers there; the game only needs a connection under way.
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", 7997)
	net.multiplayer.multiplayer_peer = peer
	net.replaying = false
	net._joined = server
	var rows := []
	for t in 2:
		rows.append([])
		for s in 5:
			rows[t].append({"peer": 7 if t == 0 and s < 2 else 0, "name": "x"})
	net.lobby = {"phase": phase, "map": "prime", "team_size": 5, "team_count": 2, "seats": rows}
	return net


func _run() -> void:
	get_tree().root.size = Vector2i(1600, 900)
	_check(not Social.is_on(), "off for a player who isn't signed in")
	Social.open_panel()
	_check(not Social.panel_open(), "no panel without a sign-in")
	_check(await Social.act("request", {"name": "Bix"}) != "", "no request without a sign-in")

	_sign_in()
	_service.fill()
	Social.stand_in = _service.answer
	Social.begin()
	Social.set_process(false)
	Social.messages.set_process(false)
	await _look()
	_check(Social.loaded and Social.friends.size() == 7 and Social.online_count() == 5, "the list arrives")
	_check(Social.friends[0].name == "Nova Kest" and Social.friends[-1].status == "offline", "joinable friends first, offline last")
	_check(_service.calls[-1][1].status == "menu" and not _service.calls[-1][1].has("server"), "on the menu it says so")
	_check(Social._toast != null and Social._toast.kind == "invite", "an invite pops up")
	_check(Social.waiting_count() == 2, "one invite and one request wait")
	var toast := Social._toast
	await _look()
	_check(Social._toast == toast, "the same invite pops up once")
	_service.invites = []
	await _look()
	_check(Social._toast == null, "the pop-up goes with the invite")
	_service.incoming.append(Service.person("a_12", "Wren"))
	await _look()
	_check(Social._toast != null and Social._toast.kind == "request" and Social._toast.who.name == "Wren", "a new request pops up")
	_button(Social._toast, "Accept").pressed.emit()
	await _frames(4)
	_check(Social._toast == null and not Social.find("a_12").is_empty(), "Accept makes a friend")

	await _check_panel()
	await _check_party()
	await _check_places()
	await _check_join()
	await _check_failures()
	print("RESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check_panel() -> void:
	print("\n== Panel")
	_service.fill()
	Social.open_panel()
	await _look()
	var panel := Social._panel
	_check(Social._toast == null, "no pop-up over the open panel")
	_check(_calls("")[-1][1].full, "the open panel asks for recent players")
	var texts := _texts(panel)
	for want in ["Lobby Invites · 1", "Friend Requests · 1", "Online · 5", "Offline · 2", "Sent Requests · 1", "Recent Players · 2", "Blocked · 1",
			"In A Lobby · Relay Prime 5v5 · 3/10", "In A Match · The Delta 3v3v3", "Picking Voyagers · The Spire 3v3", "In The Practice Range", "Online 2 Hours Ago", "Online 3 Days Ago"]:
		_check(want in texts, "shows \"%s\"" % want)
	_check(not "Halcyon" in texts and not "Loudmouth" in texts, "recent and blocked players start folded")
	_button(panel, "Recent Players · 2").pressed.emit()
	_button(panel, "Blocked · 1").pressed.emit()
	await _frames()
	texts = _texts(panel)
	_check("Halcyon" in texts and "Loudmouth" in texts and "Your Teammate" in texts, "and open with a click")
	_check(_button(panel, "Join", 1) != null and _button(panel, "Invite") == null, "Join shows; Invite needs a lobby")
	var bad := []
	for n in panel.find_children("*", "Control", true, false):
		for t in [n.get("text"), n.tooltip_text, n.get("placeholder_text")]:
			if t is String and not Titles.lowercase_words(t, true).is_empty():
				bad.append(t)
	_check(bad.is_empty(), "every word starts with a capital %s" % [bad])

	panel._name.text = "Nobody"
	panel._add.disabled = false
	await panel._on_add()
	_check(panel._note.visible and panel._note.text.begins_with("No Player Has That Name"), "an unknown name says so")
	_check(panel._name.text == "Nobody", "and stays to be fixed")
	panel._name.text = " Zephyr "
	panel._add.disabled = false
	await panel._on_add()
	_check(_calls("request")[-1][1].name == "Zephyr" and panel._note.text == "Request Sent To Zephyr." and panel._name.text == "", "adding by name sends a request")
	_button(panel, "Decline").pressed.emit()
	await _frames(4)
	_check(Social.incoming.is_empty() and not "Friend Requests · 1" in _texts(panel), "Decline drops the request")
	panel._menu_for = Social.find("a_2")
	panel._on_menu(0)
	await _frames(4)
	_check(Social.find("a_2").is_empty(), "Remove Friend")
	panel._menu_for = Social.find("a_7")
	panel._on_menu(1)
	await _frames(4)
	_check(Social.find("a_7").is_empty() and Social.is_blocked_name("eve") and not Social.is_blocked_name("Bix"), "Block Player hides their chat")
	panel._hide.button_pressed = true
	await _frames(4)
	_check(_service.hidden and Social.appear_offline, "Appear Offline")
	panel._hide.button_pressed = false
	await _frames(4)

	_check(panel._discord.visible and not panel._discord_line.visible, "Find Discord Friends shows")
	await panel._on_discord()
	_check(not _calls("discord").is_empty() and Social._discord_until > 0.0, "it asks the service and looks more often")
	_service.discord.linked = true
	await _look()
	_check(not panel._discord.visible and panel._discord_line.visible and panel._note.text.begins_with("Discord Friends"), "linked: the button goes")
	_button(panel, "Turn Off").pressed.emit()
	await _frames(4)
	_check(panel._discord.visible, "Turn Off brings it back")
	_service.discord.available = false
	await _look()
	_check(not panel._discord.visible, "hidden while the service can't do it")

	var drawn := panel._list.get_child(0)
	await _look()
	_check(is_instance_valid(drawn) and drawn.get_parent() == panel._list, "an unchanged list isn't redrawn")
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames(3)
	_check(not Social.panel_open(), "Esc closes the panel")


func _check_party() -> void:
	print("\n== Parties for the queue")
	_service.fill()
	_service.invites = []
	await _look()
	var client := RankedClient.instance(get_tree())
	client.set_process(false)
	client._owner = "a_me"
	client.apply(Unranked.answer({}, {"open": false}))
	var bix := Social.find("a_2")
	_check(not Social.can_party(bix), "no party while the queues are switched off")
	client.apply(Unranked.answer())
	_check(Social.can_party(bix) and not Social.can_party(Social.find("a_5")) and not Social.can_party(Social.find("a_6")), "only a friend on the main menu can be asked")
	Social.open_panel()
	await _look()
	_check(_button(Social._panel, "Invite") != null and _button(Social._panel, "Invite", 1) == null, "the panel shows Invite for that friend")
	client.apply(Unranked.answer({"pair": Unranked.party(["Ryan", "Bix"], true)}))
	_check(not Social.can_party(bix), "not for someone in the party")
	client.apply(Unranked.answer({"pair": Unranked.party(["Wren", "Ryan"], false)}))
	_check(not Social.can_party(bix), "only the leader asks")
	client.apply(Unranked.answer({"pair": Unranked.party(["Ryan", "A", "B", "C", "D"], true)}))
	_check(not Social.can_party(bix), "not into a full party")
	client.apply(Unranked.answer({"queue": {"state": "queued", "mode": "unranked", "since": 0, "searching": 1}}))
	await _look()
	_check(_calls("")[-1][1].status == "queue" and not Social.can_party(bix), "friends hear about the queue")
	_check(Social.status_text(Service.friend("a_8", "Q", "queue")) == "In Queue", "and read In Queue")
	Social.close_panel()
	client.free()
	await _frames()


func _check_places() -> void:
	print("\n== What friends see")
	_service.fill()
	_service.invites = []
	var public := "%s:7778" % MainMenu.BETA_SERVER
	var net := _lobby(public)
	var here := Social.doing()
	_check(here.status == "lobby" and here.server == public and here.open and here.players == 2 and here.seats == 10 and here.size == 5, "a lobby on the DEV server is open to friends")
	Social.open_panel()
	await _look()
	_check(_button(Social._panel, "Invite") != null, "Invite shows in a lobby")
	_check(_texts(Social._panel).any(func(x: String) -> bool: return x.begins_with("In This Lobby")) and _button(Social._panel, "Join") == null, "a friend in the same lobby has neither button")
	_service.calls.clear()
	Social._told = {}
	_button(Social._panel, "Invite").pressed.emit()
	await _frames(8)
	_check(_service.calls.size() >= 2 and _service.calls[0][0] == "" and _service.calls[0][1].status == "lobby" and _calls("invite")[0][1].id == "a_2", "the service hears about the lobby before the invite")
	Social.close_panel()
	await _frames()
	net.join_password = "x"
	_check(not Social.doing().open, "not open with a password")
	_check(Social.invite_problem().contains("Password"), "and nobody can be invited to it")
	net.join_password = ""
	net.lobby.ranked = "m1"
	here = Social.doing()
	_check(here.status == "match" and not here.has("server") and Social.invite_problem() != "", "a ranked match can't be joined or invited to while it fills up")
	_lobby("100.90.1.2:7777")
	here = Social.doing()
	_check(here.has("server") and not here.open and Social.invite_problem() == "", "a private server takes an invite")
	_lobby("127.0.0.1:7777")
	_check(not Social.doing().has("server") and Social.invite_problem() != "", "nobody can be invited to this computer's own address")
	_service.invites = [Service.person("a_1", "Nova Kest").merged(Service.lobby({"server": "192.0.2.7:7777"}))]
	await _look()
	var popped := Social._toast != null
	Social.open_panel()
	await _frames()
	Social.set_process(true)
	await get_tree().create_timer(0.6).timeout
	_check(popped and Social._toast != null and Social.panel_open(), "in the lobby the pop-up and the panel stay")
	_lobby(public, DedicatedServer.PHASE_DRAFT)
	_check(Social.doing().status == "draft", "draft")
	await get_tree().create_timer(0.6).timeout
	_check(Social._toast == null and not Social.panel_open(), "both go when the draft starts")
	Social.set_process(false)
	_lobby(public, DedicatedServer.PHASE_MATCH)
	_check(Social.doing().status == "match" and not Social.doing().open and Social.invite_problem() != "", "match")
	_service.invites = [Service.person("a_1", "Nova Kest").merged(Service.lobby())]
	await _look()
	_check(Social._toast == null, "nothing pops up during a match")
	_check(Social.join(Social.invites[0]) != "", "and joining waits for its end")
	net.spectating = true
	_check(Social.doing().status == "watching", "watching")
	net.leave()
	await _look()
	_check(Social.doing().status == "menu" and Social._toast != null, "the invite pops up after the match")
	Social._toast.queue_free()
	await _frames()


func _check_join() -> void:
	print("\n== Joining")
	var who: Dictionary = Service.friend("a_9", "Old", "lobby", Service.lobby({"protocol": 1.0}))
	_check(Social.join(who) != "" and not Social.joinable(who), "a friend on another version can't be joined")
	# Straight from an offline game to the friend's lobby, through the menu.
	get_parent().remove_child.call_deferred(self)
	await get_tree().process_frame
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(self)
	tree.current_scene = null
	tree.change_scene_to_file("res://menu.tscn")
	await _frames(8)
	var menu := tree.current_scene as MainMenu
	_check(menu != null and menu._friends.visible and menu._friends.text == "Friends · 5", "the menu has the Friends button")
	_check(menu._friends._count.text == "2", "with a count of what waits")
	# Nothing answers there: only the first step matters here.
	_check(Social.join(Service.friend("a_1", "Nova Kest", "lobby", Service.lobby({"server": "127.0.0.1:7999"}))) == "", "Join starts")
	await _frames(2)
	_check(menu._connect_target == "127.0.0.1:7999" and menu._join_box.visible and menu._status.text.begins_with("Connecting To"), "the menu connects to the friend's server")
	_check(menu._port.value != 7999, "the player's own server address stays")
	menu._cancel_connect()
	menu.open_profile()
	await _frames(2)
	_check(menu.is_covered(), "the Profile covers the menu")
	Social.join(Service.friend("a_1", "Nova Kest", "lobby", Service.lobby({"server": "127.0.0.1:7998"})))
	await _frames(10)
	var fresh := tree.current_scene as MainMenu
	_check(fresh != null and fresh != menu and fresh._connect_target == "127.0.0.1:7998", "joining from a screen over the menu works too")
	fresh._cancel_connect()


func _check_failures() -> void:
	print("\n== Trouble")
	Social.open_panel()
	_service.broken = {"code": 0, "data": null}
	await _look()
	_check(Social.unreachable and Social.friends.size() == 7, "an outage keeps the last list")
	_check(_texts(Social._panel).any(func(t: String) -> bool: return t.begins_with("Can't Reach")), "and says so")
	_check(await Social.act("remove", {"id": "a_2"}) == Social.NO_ANSWER, "a change that didn't go through says so")
	_service.broken = {"code": 200, "data": {"friends": [{"id": 4}]}}
	await _look()
	_check(Social.friends.size() == 7, "a broken answer is ignored")
	_service.broken = {}
	await _look()
	_check(not Social.unreachable, "back again")
	Social.close_panel()
	await _frames()
