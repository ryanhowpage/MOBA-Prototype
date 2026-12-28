extends Node
## Smoke test for the Relay Spectator's Delta Cup page (ui/cup_page.gd), from
## tests/fixtures/event_pages, against a server that wants a password:
##   godot --headless --path . res://net/server.tscn -- --port=7777 --team-size=1 --password=pw &
##   godot --headless --path . res://tests/cup_page_smoke.tscn -- --port=7777 --spectator
## It checks: the page opens on the round being played, names every match, only
## opens matches with a caster code, stops sending a refused code, and Watch Live
## gets in without typing a password and comes back to the page.
## With --shots=FOLDER and a display it also saves pictures there.

var _failures := 0
var _port := 0
var _shots := ""
var _pages := {}


func _ready() -> void:
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			_port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
	tree.create_timer(100.0, true, false, true).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_pages = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/event_pages/pages.json"))
	_run()


func _run() -> void:
	SpectatorHome.match_host = "127.0.0.1"
	SpectatorHome.replay_host = ""
	var feed := EventFeed.instance(get_tree())
	feed.set_process(false)
	feed.set_address("")
	get_tree().change_scene_to_file("res://ui/spectator_home.tscn")
	if not await _until(func() -> bool: return _home() != null, 10.0):
		_check(false, "the home screen opens")
		_finish()
		return
	var home := _home()
	var cup := home._cup
	_check(not cup.visible and home._pages[SpectatorHome.LIVE].visible, "the app opens on the live matches")
	home._tabs[SpectatorHome.CUP].pressed.emit()
	_check(cup.visible and not home._pages[SpectatorHome.LIVE].visible and cup._form.visible and home._tabs[SpectatorHome.CUP].button_pressed, "Delta Cup opens the page, asking for the address first")
	cup._address.text = "not an address"
	cup._use()
	_check(feed.address == "" and home._status.text.contains("isn't a web address"), "a wrong address says so")
	cup._address.text = "127.0.0.1:9"
	cup._code.text = " my-code\n"
	cup._use()
	_check(feed.code == "my-code" and not cup._form.visible, "the address and code are kept (%s)" % feed.code)
	var saved := ConfigFile.new()
	saved.load(EventFeed.SETTINGS)
	_check(saved.get_value("event", "code", "") == "my-code", "also for the next start")

	feed._with_code = true
	feed._on_page(HTTPRequest.RESULT_SUCCESS, 401, [], PackedByteArray())
	_check(feed.code_refused and cup._note.text.contains("wasn't accepted"), "a wrong code says so and isn't sent again")
	feed.take(_pages.upper_final_live)
	cup.set_up(true)
	cup._address.text = "other.example.org"
	cup._address.text_changed.emit(cup._address.text)
	_check(cup._code.text == "", "another page never gets this page's code")
	cup._address.text = "127.0.0.1:9"
	cup._address.text_changed.emit(cup._address.text)
	_check(cup._code.text == "my-code", "going back to the page brings its code back")
	_check(_picked(cup) == "Play-In And Upper" and cup.rows.find_children("*", "Button", true, false).size() == 4, "the page opens on the round being played")
	_check(_ready_buttons(cup).is_empty() and not _text(cup.rows).contains("127.0.0.1"), "without a code nothing can be opened, and no address shows")

	var page: Dictionary = _pages.upper_final_caster.duplicate(true)
	page.connect.UF.port = _port
	cup._address.text = "127.0.0.1:9"
	cup._code.text = "right"
	cup._use()
	feed.take(page)
	var words := _text(cup.rows)
	_check(words.contains("Pulse vs Deep Field") and words.contains("Live, 1 to 0") and words.contains("127.0.0.1:%d" % _port), "the match being played has its teams, score and address (%s)" % words)
	_check(words.contains("Saturday, March 13") and words.contains("5:45 PM EST") and words.contains("Pulse won 2 to 1"), "and planned starts and winners show")
	_check(not words.contains("pw") and cup._note.text.contains("needs no password"), "the password never shows")
	_check(_ready_buttons(cup).size() == 1, "only the match being played can be opened")
	var row := cup.rows.get_child(0)
	feed.take(page.duplicate(true))
	_check(cup.rows.get_child(0) == row, "an unchanged page isn't rebuilt")
	for status in [429, 404, 500]:
		feed._with_code = true
		feed._on_page(HTTPRequest.RESULT_SUCCESS, status, [], PackedByteArray())
	_check(feed.code == "right" and not feed.code_refused and _ready_buttons(cup).size() == 1, "a page that is busy or stumbles doesn't lose the code or Watch Live")
	feed.take(page.duplicate(true))
	await _shot("cup-upper.png")
	cup._pick("Lower Bracket")
	words = _text(cup.rows)
	_check(words.contains("Lower Semifinal") and words.contains("Lower Round 2 winner"), "teams not known yet say where they come from (%s)" % words)
	await _shot("cup-lower.png")
	cup._pick("Round 4")
	_check(_text(cup.rows).contains("Round 4, Lobby A") and cup.rows.find_children("*", "Button", true, false).size() == 4, "a round shows its four lobbies")
	await _shot("cup-round.png")
	for name in _pages:
		feed.take(_pages[name])
		var list := CupPage.matches(_pages[name])
		_check(list.size() == 27, "every match is on the page '%s' (%d)" % [name, list.size()])
	_check(CupPage.current_tab(CupPage.matches(_pages.start)) == "Round 1" and CupPage.current_tab(CupPage.matches(_pages.over)) == "Grand Final", "it starts on Round 1 and ends on the Grand Final")
	feed.take({"event": "x", "standings": [], "rounds": [], "bracket": {}})
	_check(cup._empty.visible and cup._empty.text.contains("older version"), "an older Cup page says so")
	cup._picked = ""
	feed.take(page)

	_ready_buttons(cup)[0].pressed.emit()
	_check(home.is_busy() and _ready_buttons(cup)[0].disabled, "one match at a time")
	if not await _until(func() -> bool: return get_tree().current_scene != null and not get_tree().current_scene is SpectatorHome, 30.0):
		_check(false, "Watch Live gets into the match (%s)" % (_home()._status.text if _home() != null else "?"))
		_finish()
		return
	_check(DedicatedServer.instance(get_tree()).want_spectate, "as a spectator")
	DedicatedServer.instance(get_tree()).leave()
	get_tree().change_scene_to_file("res://ui/spectator_home.tscn")
	_check(await _until(func() -> bool: return _home() != null and _home()._cup.visible, 10.0), "coming back opens the Delta Cup page again")
	feed.set_address("")
	_finish()


func _home() -> SpectatorHome:
	return get_tree().current_scene as SpectatorHome


func _picked(cup: CupPage) -> String:
	for b: Button in cup._tabs.get_children():
		if b.button_pressed:
			return b.text
	return ""


func _ready_buttons(cup: CupPage) -> Array:
	return cup.rows.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.get_meta("ready"))


func _text(root: Node) -> String:
	return " | ".join(root.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))


func _shot(file: String) -> void:
	if _shots == "":
		return
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join(file))


func _until(done: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _check(ok: bool, what: String) -> void:
	print(("ok: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("ALL PASSED" if _failures == 0 else "%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
