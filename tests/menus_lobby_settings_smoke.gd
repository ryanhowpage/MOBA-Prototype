extends Node
## Smoke test for menu, lobby and Settings fixes (bug bucket 13):
##   godot --headless --path . res://tests/menus_lobby_settings_smoke.tscn
## Checks: the Settings panel fits (or scrolls) inside a 1280x720 window with
## the in-match row showing; the online lobby says "3v3v3" (not "3v3") on The
## Delta in its title and team-size picker; the Voyagers browser lists bonds
## for a Voyager loaded as a separate copy of the same resource; and Esc on
## Multiplayer > Replays goes back to Multiplayer.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _settings_fit()
	_lobby_labels()
	await _browser_bonds()
	await _replays_esc()
	print("menus_lobby_settings_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## N54: Settings at 1280x720, with the Match row (Resume / Leave / Quit) shown.
func _settings_fit() -> void:
	get_window().size = Vector2i(1280, 720)
	await _frames(2)
	var vp := get_viewport().get_visible_rect().size
	_check(is_equal_approx(vp.y, 720.0), "window is 720 px tall (got %s)" % vp)
	var panel: AudioSettings = load("res://ui/audio_settings.gd").new()
	add_child(panel)
	await _frames(1)
	panel.set_open(true)
	# Show the in-match row as a match would (set_open hides it outside a
	# match), then size and center the panel again as set_open does.
	panel._match_heading.visible = true
	panel._match_row.visible = true
	await _frames(1)
	panel._fit()
	await _frames(2)
	var r: Rect2 = panel._panel.get_global_rect()
	_check(r.position.y >= 0.0 and r.end.y <= vp.y + 0.5, "Settings panel fits inside 720 px (top %.0f, bottom %.0f)" % [r.position.y, r.end.y])
	_check(r.position.x >= 0.0 and r.end.x <= vp.x + 0.5, "Settings panel fits inside 1280 px wide")
	var scrolls := panel._panel.find_children("*", "ScrollContainer", true, false)
	_check(not scrolls.is_empty(), "Settings content sits in a scroll box")
	if not scrolls.is_empty():
		var sc: ScrollContainer = scrolls[0]
		var bar := sc.get_v_scroll_bar()
		sc.scroll_vertical = int(bar.max_value)
		await _frames(3)
		var leave: Control = panel._leave_match
		var lr := leave.get_global_rect()
		_check(lr.position.y >= r.position.y - 0.5 and lr.end.y <= r.end.y + 0.5, "Leave Match is reachable by scrolling to the bottom")
	panel.set_open(false)
	panel.queue_free()
	# A tall window shows everything without needing to scroll.
	get_window().size = Vector2i(1920, 1200)
	await _frames(2)


## N56: lobby title and team-size picker on The Delta.
func _lobby_labels() -> void:
	_check(MatchSetup.size_label(3, MatchSetup.MAP_DELTA) == "3v3v3", "size label on The Delta is 3v3v3")
	_check(MatchSetup.size_label(2, MatchSetup.MAP_DELTA) == "2v2v2", "size label 2 on The Delta is 2v2v2")
	_check(MatchSetup.size_label(5, MatchSetup.MAP_PRIME) == "5v5", "size label on Relay Prime is 5v5")
	_check(MatchSetup.size_label(3, MatchSetup.MAP_SPIRE) == "3v3", "size label on The Spire is 3v3")
	var lobby: LobbyScreen = load("res://ui/lobby_screen.gd").new()
	lobby._champions = ChampionSelect.find_champions()
	lobby._build()
	var net := DedicatedServer.new()
	net.lobby = {"phase": DedicatedServer.PHASE_LOBBY, "map": MatchSetup.MAP_DELTA, "team_size": 3,
		"team_count": 3, "seats": [[], [], []], "you": 1, "leader": 1}
	lobby.net = net
	lobby._refresh()
	_check("3v3v3" in lobby._title.text and "The Delta" in lobby._title.text, "lobby title says 3v3v3 on The Delta (%s)" % lobby._title.text)
	var shown := ""
	for i in lobby._size_pick.item_count:
		if lobby._size_pick.get_item_metadata(i) == 3:
			shown = lobby._size_pick.get_item_text(i)
	_check(shown == "3v3v3", "team-size picker says 3v3v3 on The Delta (%s)" % shown)
	net.lobby.map = MatchSetup.MAP_PRIME
	net.lobby.team_size = 5
	net.lobby.team_count = 2
	net.lobby.seats = [[], []]
	lobby._refresh()
	_check("5v5" in lobby._title.text and not "5v5v5" in lobby._title.text, "lobby title says 5v5 on Relay Prime (%s)" % lobby._title.text)
	lobby.free()
	net.free()


## N75: bonds show for a Voyager that is a separate copy of the resource.
func _browser_bonds() -> void:
	var browser: ChampionBrowser = load("res://ui/champion_browser.gd").new()
	add_child(browser)
	await _frames(1)
	var bond: SynergyData = null
	for b in browser._all_bonds:
		if b.champion_a != null and b.champion_b != null:
			bond = b
			break
	_check(bond != null, "found a bond to test with")
	if bond == null:
		browser.queue_free()
		return
	var i := -1
	for k in browser._champions.size():
		if browser._champions[k].resource_path == bond.champion_a.resource_path:
			i = k
	_check(i >= 0, "the bond's Voyager is in the browser")
	if i >= 0:
		# A separate instance with the same resource_path (as from another load).
		var copy: ChampionData = ResourceLoader.load(bond.champion_a.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
		_check(copy.resource_path == bond.champion_a.resource_path, "the copy keeps the resource path (%s)" % copy.resource_path)
		_check(copy != bond.champion_a, "the copy is a different object")
		browser._champions[i] = copy
		browser.select(i)
		_check(bond.display_name in browser._bonds.text, "bond '%s' shows for the copy (%s)" % [bond.display_name, browser._bonds.text])
	browser.queue_free()
	await _frames(1)


## N79: Esc on Multiplayer > Replays goes back to Multiplayer.
func _replays_esc() -> void:
	var menu = load("res://menu.tscn").instantiate()
	add_child(menu)
	await _frames(2)
	menu._show_join()
	menu._show_replays()
	await _frames(1)
	_check(menu._replay_box.visible, "Replays screen is open")
	var esc := InputEventAction.new()
	esc.action = "main_menu"
	esc.pressed = true
	menu._unhandled_input(esc)
	await _frames(1)
	_check(not menu._replay_box.visible and menu._join_box.visible, "Esc on Replays goes back to Multiplayer")
	menu._unhandled_input(esc)
	await _frames(1)
	_check(menu._main_box.visible, "Esc again goes back to the main menu")
	menu.queue_free()
	await _frames(1)
