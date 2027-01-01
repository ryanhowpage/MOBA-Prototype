extends Node
## Smoke test for viewing other players' profiles: from the friends list and a
## lobby seat, a private one, and who may see your own, with a stand-in for the
## account service:
##   godot --headless --path . res://tests/player_profile_smoke.tscn
## With a display and a folder after "--" it saves pictures too:
##   ... --resolution 1600x900 res://tests/player_profile_smoke.tscn -- /tmp/shots
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Service := preload("res://tests/fixtures/accounts/friends_service.gd")
const Account := preload("res://tests/voyager_unlock_screenshot.gd")
const Titles := preload("res://tests/button_title_case_smoke.gd")


class TestLobby extends LobbyScreen:
	func _boot() -> void:
		pass


class TestProfile extends ProfileScreen:
	func _load() -> void:
		pass


var _dir := ""
var _failures := 0
var _service := Service.new()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_dir = args[0]
		DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func _frames(n := 6) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await _frames()
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%d.png" % [file, get_viewport().size.x]))


func _texts(root: Node) -> Array:
	return root.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text)


func _click(on: Control) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	on.gui_input.emit(press)


func _run() -> void:
	if _dir == "":
		get_tree().root.size = Vector2i(1280, 720)
	Social.open_profile({"id": "a_1", "name": "Nova Kest"})
	_check(Social._profile == null, "no profiles without a sign-in")
	Account.sign_in()
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")
	_service.fill()
	Social.stand_in = _service.answer
	Social.begin()
	Social.set_process(false)
	Social.messages.set_process(false)
	await Social.look()
	await Social.messages.look()
	await _check_panel()
	await _check_lobby()
	await _check_own()
	print("RESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check_panel() -> void:
	print("\n== Friends list")
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	add_child(menu)
	Social.open_panel()
	await _frames()
	var panel := Social._panel
	panel._drawer.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "…")[0].pressed.emit()
	_check(panel._menu.get_item_text(0) == "View Profile" and panel._menu.item_count == 4, "View Profile is first in a friend's menu")
	panel._menu.hide()
	panel._on_menu(panel._menu.get_item_id(0))
	await _shot("friend")
	var window := Social._profile
	var texts := _texts(window)
	_check("Nova Kest" in texts and "Dead Reckoner" in texts and "Level 14" in texts and "Founder" in texts, "the top says who they are")
	_check("41 Matches" in texts and "1 Match" in texts and "Mastery 4" in texts, "most played Voyagers, with mastery")
	_check("12 / 3 / 9" in texts and "2nd Place" in texts and "The Delta 3v3v3" in texts and "MVP" in texts and "31:08" in texts, "recent matches")
	_check(window._body.get_combined_minimum_size().y <= PlayerProfileWindow.SIZE.y - 2, "everything fits the window (%s)" % window._body.get_combined_minimum_size())
	_check(get_viewport().get_visible_rect().encloses(window._window.get_global_rect()), "the window fits the screen")
	var wrong := texts.filter(func(t: String) -> bool: return t != Social.title_case(t))
	_check(wrong.is_empty(), "all of it is in Title Case (%s)" % [wrong])
	window._open_menu()
	_check(window._menu.get_item_text(0) == "Remove Friend", "a friend can be removed there")
	window._menu.hide()
	var escape := InputEventAction.new()
	escape.action = "ui_cancel"
	escape.pressed = true
	get_viewport().push_input(escape)
	await _frames()
	_check(Social._profile == null and Social.panel_open(), "Esc closes the profile and leaves the friends list open")

	_service.closed = ["a_2"]
	Social.open_profile({"id": "a_2", "name": "Bix"})
	await _shot("private")
	texts = _texts(Social._profile)
	_check("This Profile Is Private" in texts and "Level 7" in texts and not "Recent Matches" in texts, "a private profile shows only the top")
	Social.open_profile({"id": "a_gone", "name": "Gone"})
	await _frames()
	_check(_texts(Social._profile).any(func(t: String) -> bool: return t.begins_with("No Player Has That Name")), "a player who is gone says so")
	Social.open_profile({"id": "a_20", "name": "Halcyon"})
	await _frames()
	window = Social._profile
	window._open_menu()
	_check(window._menu.get_item_text(0) == "Add Friend", "someone who isn't a friend can be added")
	window._menu.hide()
	await window._on_menu(1)
	window._open_menu()
	_check(window._menu.get_item_text(0) == "Request Sent" and window._menu.is_item_disabled(0), "once")
	window._menu.hide()
	_service.broken = {"code": 0, "data": null}
	window._on_menu(3)
	await _frames()
	_check(Social.NO_ANSWER in _texts(window), "a service that doesn't answer is told")
	window.load_profile()
	_check(PlayerProfileWindow.LOADING in _texts(window) or Social.NO_ANSWER in _texts(window), "an open profile says it is loading again")
	await _frames()
	_check(window._status.is_visible_in_tree() and window._status.text == Social.NO_ANSWER, "and that it couldn't")
	_check(window._body.get_combined_minimum_size().y <= PlayerProfileWindow.SIZE.y - 2, "which still fits the window (%s)" % window._body.get_combined_minimum_size())
	_service.broken = {}
	Social.close_profile()
	Social.close_panel()
	menu.queue_free()
	await _frames()


func _check_lobby() -> void:
	print("\n== Lobby")
	var net := DedicatedServer.instance(get_tree())
	var rows := []
	for t in 2:
		rows.append([])
		for s in 5:
			var player: String = ["Ryan", "Bix", "Guest"][s] if t == 0 and s < 3 else ""
			rows[t].append({"held": false, "peer": s + 5 if player != "" else 0, "name": player, "ready": s == 1, "card": [["", "", 7, "", ""], ["founder", "", 7, "space_cadet", ""], []][s] if player != "" else []})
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
	await _frames()
	_service.closed = []
	var seat := func(player: String) -> Control:
		for l: Label in lobby.find_children("*", "Label", true, false):
			if l.text == player and not l.is_queued_for_deletion():
				var box: Node = l
				while box != null and not box is PanelContainer:
					box = box.get_parent()
				return box
		return null
	_click(seat.call("Ryan (You)"))
	_click(seat.call("Guest"))
	_check(Social._profile == null, "your own seat and a guest's open nothing")
	_click(seat.call("Bix"))
	await _shot("lobby")
	_check(Social._profile != null and Social._profile.profile.get("id", "") == "a_2", "a player's seat opens their profile")
	net.lobby.phase = "draft"
	Social.clear_for_match()
	await _frames()
	_check(Social._profile == null, "it closes when the draft starts")
	Social.open_profile({"name": "Bix"})
	_check(Social._profile == null, "and none opens during one")
	net.leave()
	lobby.queue_free()
	await _frames()


func _check_own() -> void:
	print("\n== Your own profile")
	_service.who = "friends"
	var screen := TestProfile.new()
	add_child(screen)
	await _frames()
	_check(screen._who_box.visible and screen._who.friends.button_pressed, "it shows who may see your profile")
	screen._who.me.button_pressed = true
	screen._who.me.pressed.emit()
	await _frames()
	_check(_service.who == "me" and screen._who.me.button_pressed and not screen._who.me.disabled, "a click changes it")
	screen._dev_box.show()
	await _shot("own")
	var column: Control = screen._dev_box.get_parent()
	_check(column.get_combined_minimum_size().y <= 656.0, "it all fits 1280x720, DEV switches and five badges too (%s of 656)" % column.get_combined_minimum_size().y)
	screen.queue_free()
	await _frames()
