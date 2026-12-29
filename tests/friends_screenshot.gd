extends Node
## Pictures of the friends list from made-up friends, no service needed: the
## main menu's button, the panel, a first-time player's panel, the pop-ups,
## the chat with a friend, the report window and the lobby. Needs a display, not --headless:
##   godot --path . --resolution 1600x900 res://tests/friends_screenshot.tscn -- /tmp/shots
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Service := preload("res://tests/fixtures/accounts/friends_service.gd")
const Account := preload("res://tests/voyager_unlock_screenshot.gd")


class TestLobby extends LobbyScreen:
	func _boot() -> void:
		pass


var _dir := "user://"
var _failures := 0
var _service := Service.new()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func _shot(file: String, frames := 6) -> void:
	for f in frames:
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var sz := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%dx%d.png" % [file, sz.x, sz.y]))


func _inside(c: Control) -> bool:
	return get_viewport().get_visible_rect().grow(1).encloses(c.get_global_rect())


func _look() -> void:
	while Social._busy:
		await get_tree().process_frame
	await Social.look()


func _run() -> void:
	Account.sign_in()
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")
	Social.stand_in = _service.answer
	Social.begin()
	Social.set_process(false)
	Social.messages.set_process(false)
	_service.fill()
	var invites := _service.invites
	_service.invites = []
	await _look()
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	add_child(menu)
	await _shot("menu", 40)
	_check(_inside(menu._friends) and not menu._friends.get_global_rect().intersects(menu._chip.get_global_rect()), "the Friends button is inside the window, clear of the chip")
	_check(not menu._friends.get_global_rect().intersects(menu._title.get_global_rect()), "and clear of the logo")
	_service.invites = invites
	await _look()
	await _shot("invite")
	_check(Social._toast != null and _inside(Social._toast), "the invite pop-up is inside the window")
	Social._toast.queue_free()
	Social.open_panel()
	await _look()
	await _shot("panel")
	var panel := Social._panel
	_check(_inside(panel._drawer) and _inside(panel._hide), "the panel fits the window")
	_check(panel._list.size.x <= panel._list.get_parent().get_parent().size.x, "and its rows fit the panel")
	panel._open["Recent Players"] = true
	panel._open["Blocked"] = true
	_service.discord.linked = true
	await _look()
	await get_tree().process_frame
	var scroll: ScrollContainer = panel._list.get_parent().get_parent()
	scroll.scroll_vertical = 9999
	await _shot("panel_bottom")
	scroll.scroll_vertical = 0
	await _chat()
	Social.close_panel()
	await get_tree().process_frame

	var first := Service.new()
	first.recent = _service.recent
	Social.stand_in = first.answer
	Social.open_panel()
	Social._panel._was_linked = false
	await _look()
	await _shot("panel_new")
	Social.close_panel()
	menu.queue_free()
	await get_tree().process_frame

	Social.stand_in = _service.answer
	await _lobby()
	print("RESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _chat() -> void:
	var me := AccountSession.account_id()
	_service.me = me
	var now := int(Time.get_unix_time_from_system())
	_service.say("a_2", me, "gg last night", now - 86400)
	_service.say(me, "a_2", "gg! that last fight was close", now - 86300)
	_service.say("a_2", me, "Want to try The Delta later? Quillon said they're in, so we'd only need three more for a full lobby.", now - 1500)
	_service.say(me, "a_2", "sure, 9?", now - 1400)
	_service.say("a_2", me, "perfect", now - 1390)
	_service.unread = {"a_1": 3}
	Social.messages._last = -1
	await Social.messages.look()
	var panel := Social._panel
	Social.open_chat("a_2")
	await _shot("chat", 12)
	var count: Label = null
	for l in panel._list.find_children("*", "Label", true, false):
		if l.z_index == 1:
			count = l
	_check(count != null and count.text == "3" and is_equal_approx(count.size.x, 20.0) and count.get_global_rect().intersects(count.get_parent().get_global_rect()), "the count sits on Nova Kest's chat button")
	_check(_inside(Social._chat), "the chat fits the window, beside the panel")
	_check(Social._chat._list.size.x <= Social._chat._scroll.size.x, "and its messages fit the chat")
	Social.open_report({"id": "a_2", "name": "Bix", "messages": true})
	await _shot("chat_report")
	_check(_inside(Social._report), "the report window is inside the window")
	Social.close_report()
	Social.open_chat("a_7")
	await _shot("chat_offline", 12)
	Social.close_chat()
	Social.close_panel()
	await get_tree().process_frame
	_service.say("a_2", me, "I'm in the lobby now, come over whenever you're ready and bring whoever is still awake")
	await Social.messages.look()
	await _shot("message_popup")
	_check(Social._toast != null and _inside(Social._toast), "the message pop-up is inside the window")
	Social._toast.queue_free()


func _lobby() -> void:
	var net := DedicatedServer.instance(get_tree())
	var rows := []
	for t in 2:
		rows.append([])
		for s in 5:
			var player: String = ["Ryan", "Orbit", "Kite Fan"][s] if t == 0 and s < 3 else ""
			rows[t].append({"held": false, "peer": s + 5 if player != "" else 0, "name": player, "ready": s == 1, "card": []})
	net.lobby = {"phase": "lobby", "map": "prime", "maps": MatchSetup.MAPS.duplicate(), "max_team_size": 5, "team_size": 5, "team_count": 2,
		"seats": rows, "leader": 5, "you": 5, "team": 0, "seat": 0, "countdown": -1.0, "spectators": [], "comp": {}}
	net._joined = "%s:7778" % MainMenu.BETA_SERVER
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", 7997)
	net.multiplayer.multiplayer_peer = peer
	var lobby := TestLobby.new()
	add_child(lobby)
	lobby.net = net
	lobby._refresh()
	await _shot("lobby")
	_check(lobby._friends_btn.visible and _inside(lobby._friends_btn), "the lobby has Invite Friends")
	_service.invites = []
	Social.open_panel()
	await _look()
	await _shot("lobby_panel")
	Social.close_panel()
	net.leave()
	lobby.queue_free()
	await get_tree().process_frame
