extends Node
## The unranked queue on the client, without an account service: its button and
## screen, the party in every state, the queue bar, bots in the Match Found
## box, invites anywhere in the menu, and the way back after a match.
##   godot --headless --path . res://tests/unranked_ui_smoke.tscn
## With a window, `-- --shots=DIR` saves a picture of each state.

const Ranked := preload("res://tests/ranked_ui_smoke.gd")
const RankedServer := preload("res://tests/ranked_server.gd")
const NOW := 1767200000

var _failures := 0
var _shots := ""
var _client: RankedClient
var _menu: MainMenu


## The service's answer with ranked off and unranked on.
static func answer(changes := {}, unranked := {}) -> Dictionary:
	var out := Ranked.answer({"open": false, "closed": "off"})
	out.unranked = {"open": true, "message": "", "searching": 3, "penalty": "", "penalty_until": 0, "party": 5, "bots_after": 180, "server_free": true}
	out.unranked.merge(unranked, true)
	out.merge(changes, true)
	return out


static func party(members: Array, leader: bool, invite := "") -> Dictionary:
	return {"friend": members[-1] if not members.is_empty() else "", "members": members, "leader": leader, "invite": invite}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.get_slice("=", 1)
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	AccountSession._loaded = false
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:9")
	OS.set_environment("RELAY_SESSION_TOKEN", RankedServer.session_token("a_alpha"))
	_client = RankedClient.instance(get_tree())
	_client.set_process(false)
	await _open_menu()
	_menu._show_list()
	_give(Ranked.answer({"open": false, "closed": "off"}))
	_check(not _menu._unranked_button.visible and _menu._online_button.text == "Online", "no Unranked button while its queue is switched off")
	_check(_client._pause() == INF, "and nothing to ask the service for")
	_give(answer())
	_check(_menu._unranked_button.visible and not _menu._ranked_button.visible and _menu._online_button.text == "Custom Match", "Unranked shows without Ranked")
	_check(_client._pause() == RankedClient.LOOK_MENU, "the menu listens for invites")
	await _shot("menu")

	var overlay: RankedOverlay = _client.get_child(0)
	_give(answer({"pair": party([], true, "Bravo Pilot")}))
	_check(overlay._bar.visible and overlay._bar_text.text == "Bravo Pilot Invites You To Their Party" and overlay._bar_button.text == "Join" and overlay._bar_decline.visible, "an invite shows over the menu")
	await _shot("invite")
	_give(answer())
	_check(not overlay._bar.visible, "and goes away")

	_menu._unranked_button.pressed.emit()
	await _frames(3)
	var screen: UnrankedScreen = _menu.get_node_or_null("UnrankedScreen")
	_check(screen != null and _client.watching, "it opens the Unranked screen")
	if screen == null:
		_finish()
		return
	_check(not screen._queue_button.disabled and screen._queue_button.text == "Find Match" and screen._status.text.begins_with("3 players"), "ready to queue (%s)" % screen._status.text)
	_check(screen.party._list.get_child_count() == 5 and screen.party._name.visible and not screen.party._leave.visible, "five seats, and a box to invite")
	await _shot("alone")
	_give(answer({"pair": party([], true, "Bravo Pilot")}))
	_check(screen.party._accept.visible and screen.party._leave.text == "Decline" and not overlay._bar.visible, "the screen answers invites itself")
	_give(answer({"pair": party(["Alpha Pilot", "Bravo Pilot", "Charlie Pilot"], true)}))
	_check(not screen._queue_button.disabled and screen.party._name.visible and screen.party._leave.visible, "the leader queues and invites")
	await _shot("party")
	_give(answer({"pair": party(["Bravo Pilot", "Alpha Pilot"], false)}))
	_check(screen._queue_button.disabled and not screen.party._name.visible and screen._status.text == "Bravo Pilot starts the queue for your party.", "a member waits for the leader")
	_give(answer({"pair": party(["Alpha Pilot", "B", "C", "D", "E"], true)}))
	_check(not screen.party._name.visible, "a full party has no invite box")
	_give(answer({}, {"penalty": "quit", "penalty_until": NOW + 290}))
	_check(screen._queue_button.disabled and screen._status.text == "You left a match, so you can queue again in 5 minutes.", "a leaver waits (%s)" % screen._status.text)

	var queued := {"state": "queued", "mode": "unranked", "since": NOW - 65, "searching": 4}
	_give(answer({"queue": queued}))
	_check(screen._queue_button.text == "Leave Queue" and screen._queue_text.text.begins_with("1:0") and screen._status.text.begins_with("4 players"), "the queue clock runs")
	await _shot("queued")
	_give(answer({"queue": queued}, {"server_free": false}))
	_check(screen._status.text.contains("server is busy"), "a busy server is no secret")
	_give(answer({"queue": queued}, {"server_free": false, "server_starting": true}))
	_check(screen._status.text.contains("another one is starting"), "players hear that an extra server is on its way (%s)" % screen._status.text)
	screen.close()
	await _frames(3)
	_check(overlay._bar.visible and overlay._bar_text.text.begins_with("In Unranked Queue 1:0") and not overlay._bar_decline.visible, "the queue bar shows elsewhere (%s)" % overlay._bar_text.text)
	await _browse_while_queued(overlay, queued)
	_give(answer({"queue": {"state": "found", "mode": "unranked", "since": NOW - 200, "searching": 0, "until": NOW + 17, "accepted": false, "count": 1, "needed": 4, "bots": 6}}))
	await _frames(2)
	_check(overlay._found.visible and overlay._found_text.text == "1 Of 4 Accepted  ·  6 Bots", "Match Found counts players and bots (%s)" % overlay._found_text.text)
	_check(overlay._pips.get_children().filter(func(p: Control) -> bool: return p.visible).size() == 4, "one mark per player")
	await _shot("found")
	_give(answer({"queue": {"state": "queued", "mode": "unranked", "since": NOW - 200, "searching": 3, "note": "kept"}}))
	_give(answer({"queue": {"state": "ready", "mode": "unranked", "match": "m", "address": "127.0.0.1:9"}}))
	_check(overlay._bar.visible and overlay._bar_text.text == "Your Unranked Match Is Still Running", "a running match can be rejoined")

	var row := {"port": 7778, "name": "Match 1", "phase": "match", "map": "prime", "team_size": 5, "players": 4, "max_players": 10, "protocol": DedicatedServer.PROTOCOL_VERSION, "event_match": "unranked"}
	_menu._directory._listed(HTTPRequest.RESULT_SUCCESS, 200, [], JSON.stringify({"matches": [row]}).to_utf8_buffer())
	var buttons := _menu._directory.rows.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	_check(buttons == ["Spectate"], "others can watch a queue match, not join it (%s)" % [buttons])

	# Back from a match, the menu opens the screen again.
	_give(answer())
	_client.open_screen = "unranked"
	_menu.free()
	await _open_menu()
	_check(_menu.get_node_or_null("UnrankedScreen") != null and _client.open_screen == "", "after a match the Unranked screen is back")
	_finish()


## The Collection and the Profile stay usable under the queue's bar, and Match
## Found keeps the keys away from them.
func _browse_while_queued(overlay: RankedOverlay, queued: Dictionary) -> void:
	get_window().size = Vector2i(1280, 720)
	_give(answer())
	_menu.open_collection()
	await _frames(3)
	var collection: CollectionScreen = _menu._collection
	var top := collection._margin.position.y
	var buttons: Array = [collection.find_child("BackButton", true, false), collection.find_child("ProfileButton", true, false)] + collection._tab_buttons
	_give(answer({"queue": queued}))
	await _frames(3)
	_check(overlay._bar.visible and _clear_of(overlay._bar, buttons), "the queue bar covers none of the Collection's buttons")
	_check(get_viewport().get_visible_rect().encloses(collection._margin.get_global_rect()), "and the Collection still fits the window")
	await _shot("queued-collection")
	collection.show_tab(CollectionScreen.VOYAGERS)
	var browser: ChampionBrowser = collection.page(CollectionScreen.VOYAGERS)
	browser.show_page()
	await _frames(3)
	await _shot("queued-page")
	var shown := browser._selected
	_give(answer({"queue": {"state": "found", "mode": "unranked", "since": NOW - 200, "searching": 0, "until": NOW + 17, "accepted": false, "count": 1, "needed": 10}}))
	await _press(KEY_RIGHT)
	_check(browser._selected == shown, "the arrow keys wait while Match Found is up")
	_give(answer({"queue": queued}))
	await _press(KEY_RIGHT)
	_check(browser._selected != shown, "and work again after it")
	_menu.open_profile()
	await _frames(3)
	var profile: ProfileScreen = _menu.get_children().filter(func(c: Node) -> bool: return c is ProfileScreen)[0]
	_check(_clear_of(overlay._bar, profile.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree())), "nor any of the Profile's")
	await _shot("queued-profile")
	profile.close()
	_give(answer())
	await _frames(3)
	_check(collection._margin.position.y == top, "the room closes again when the bar goes")
	_menu.close_collection()
	_give(answer({"queue": queued}))
	await _frames(2)


func _clear_of(bar: Control, buttons: Array) -> bool:
	return buttons.all(func(b: Control) -> bool: return not bar.get_global_rect().intersects(b.get_global_rect()))


func _press(key: Key) -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _open_menu() -> void:
	_menu = load("res://menu.tscn").instantiate()
	get_tree().root.add_child(_menu)
	get_tree().current_scene = _menu
	await _frames(4)


func _give(data: Dictionary) -> void:
	_client.apply(data)
	_client._owner = AccountSession.account_id()
	_client.changed.emit()


func _shot(title: String) -> void:
	if _shots == "" or DisplayServer.get_name() == "headless":
		return
	await _frames(12)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_shots, title])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _finish() -> void:
	print("Unranked UI smoke: %s" % ("all passed" if _failures == 0 else "%d failed" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)
