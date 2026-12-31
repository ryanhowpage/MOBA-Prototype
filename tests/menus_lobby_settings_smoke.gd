extends Node
## Smoke test for menu, lobby and Settings fixes (bug bucket 13):
##   python tools/ci/run_tests.py --only menus_lobby_settings_smoke
## Checks: the Settings panel fits (or scrolls) inside a 1280x720 window with
## the in-match row showing; the online lobby says "3v3v3" (not "3v3") on The
## Delta in its title and team-size picker; the Voyagers browser lists bonds
## for a Voyager loaded as a separate copy of the same resource; and Esc on
## Multiplayer > Replays goes back to Multiplayer.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

class TestConnection extends DedicatedServer:
	func start_client(_address: String, _server_port := DEFAULT_PORT) -> Error:
		return OK

	func leave() -> void:
		pass


## An online lobby that stays open without a server.
class TestLobby extends LobbyScreen:
	func _boot() -> void:
		pass


var _failures := 0


func _ready() -> void:
	if not preload("res://tests/scratch_data.gd").require_temp(get_tree()):
		return
	_run.call_deferred()


func _run() -> void:
	await _settings_fit()
	_display_persistence()
	_lobby_labels()
	await _online_bar_fits()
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
	var old_path := Display.settings_path
	var scratch := "user://video-controls-%d.cfg" % Time.get_ticks_usec()
	Display.settings_path = scratch
	var saved := [Display.fps_cap, Display.vsync, Display.render_scale, Display.shadow_quality, Display.ui_scale]
	panel._fps.item_selected.emit(Display.FPS_CAPS.find(144))
	panel._vsync.button_pressed = not Display.vsync
	panel._render_scale.value = 65
	panel._shadows.item_selected.emit(1)
	panel._ui_scale.item_selected.emit(Display.UI_SCALES.find(115))
	_check(Display.fps_cap == 144 and Display.vsync != saved[1] and Display.render_scale == 65 and Display.shadow_quality == 1 and Display.ui_scale == 115, "the video controls apply all five settings")
	if Display.enabled:
		_check(Engine.max_fps == 144 and is_equal_approx(get_window().scaling_3d_scale, 0.65) and is_equal_approx(get_window().content_scale_factor, 1.15), "the renderer and window pick up the selected values")
	Display.set_fps_cap(saved[0])
	Display.set_vsync(saved[1])
	Display.set_render_scale(saved[2])
	Display.set_shadow_quality(saved[3])
	Display.set_ui_scale(saved[4])
	Display.settings_path = old_path
	DirAccess.remove_absolute(scratch)
	# Simulate the in-match footer and exercise the largest UI scale at 720p.
	panel._leave_match.show()
	panel._surrender.show()
	var original_factor := get_window().content_scale_factor
	get_window().content_scale_factor = 1.3
	await _frames(2)
	panel._fit()
	await _frames(2)
	vp = get_viewport().get_visible_rect().size
	var r := panel._panel.get_global_rect()
	_check(Rect2(Vector2.ZERO, vp).encloses(r), "Settings fits at 130% in a 1280x720 window")
	_check(panel._tabs.get_tab_count() == 4 and panel._tabs.get_tab_title(0) == "Video" and panel._tabs.get_tab_title(1) == "Audio" and panel._tabs.get_tab_title(2) == "Gameplay" and panel._tabs.get_tab_title(3) == "Controls", "the four settings tabs are available")
	_check(panel._sliders.size() == 4 and not panel._sliders.has("Voice") and Audio.BUSES.has("Voice"), "the audio tab has four sliders and retains the Voice bus")
	# The panel keeps one size on every tab; the match actions stay inside it.
	var tab_sizes := {}
	for i in panel._tabs.get_tab_count():
		panel._tabs.current_tab = i
		await _frames(3)
		tab_sizes[panel._panel.size.round()] = true
		var page := panel._tabs.get_tab_control(i) as ScrollContainer
		var footer := panel._match_row.get_global_rect()
		page.scroll_vertical = int(page.get_v_scroll_bar().max_value)
		await _frames(1)
		var pr := panel._panel.get_global_rect()
		_check(Rect2(Vector2.ZERO, vp).encloses(pr) and pr.encloses(footer) and panel._match_row.get_global_rect() == footer, "%s keeps all match actions fixed inside the window" % page.name)
	_check(tab_sizes.size() == 1, "Settings keeps one size on every tab")
	panel._fill_key_summary()
	_check(panel._key_summary.get_child_count() > 2 * Keybinds.rows().filter(func(row): return row[3] != "spectate").size(), "Controls lists every match key binding")
	_check(get_tree().root.find_children("*", "KeybindMenu", true, false).is_empty(), "Controls doesn't pop up a window by itself")
	panel.open_keybinds()
	await _frames(1)
	var menu = get_tree().root.find_children("*", "KeybindMenu", true, false)
	_check(menu.size() == 1, "Edit Key Bindings opens Key Bindings")
	if not menu.is_empty():
		var cancel := InputEventAction.new()
		cancel.action = "ui_cancel"
		cancel.pressed = true
		get_viewport().push_input(cancel, true)
		await _frames(1)
		_check(not is_instance_valid(menu[0]) and panel.is_open(), "Controller cancel closes only Key Bindings")
	get_window().content_scale_factor = original_factor
	panel.set_open(false)
	panel.queue_free()
	# A tall window shows everything without needing to scroll.
	get_window().size = Vector2i(1920, 1200)
	await _frames(2)


func _display_persistence() -> void:
	var isolated = load("res://core/display.gd").new()
	isolated.enabled = false
	isolated.settings_path = "user://settings-tabs-%d.cfg" % Time.get_ticks_usec()
	var old := ConfigFile.new()
	old.set_value("display", "brightness", 1.15)
	old.save(isolated.settings_path)
	isolated.load_settings()
	_check(is_equal_approx(isolated.brightness, 1.15) and isolated.fps_cap == 0 and isolated.vsync and isolated.render_scale == 100 and isolated.ui_scale == Display.UI_SCALE_AUTO and isolated.shadow_quality == 2, "older settings keep their brightness and get video defaults")
	isolated.set_fps_cap(144)
	isolated.set_vsync(false)
	isolated.set_render_scale(73)
	isolated.set_ui_scale(115)
	isolated.set_shadow_quality(1)
	var reloaded = load("res://core/display.gd").new()
	reloaded.settings_path = isolated.settings_path
	reloaded.load_settings()
	_check(reloaded.fps_cap == 144 and not reloaded.vsync and reloaded.render_scale == 73 and reloaded.ui_scale == 115 and reloaded.shadow_quality == 1, "all five video settings round-trip through the config file")
	DirAccess.remove_absolute(isolated.settings_path)
	reloaded.free()
	isolated.free()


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
	lobby._reactor_sent_for = "previous_pick"
	lobby._reactor_panel = ReactorPanel.new()
	lobby.add_child(lobby._reactor_panel)
	lobby._refresh()
	_check("3v3v3" in lobby._title.text and "The Delta" in lobby._title.text, "lobby title says 3v3v3 on The Delta (%s)" % lobby._title.text)
	_check(lobby._reactor_panel == null and lobby._reactor_sent_for == "", "leaving draft closes Reactor and allows the same pick to resend")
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
		browser.show_page()
		var shown := browser._bonds.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		_check(shown.any(func(t: String) -> bool: return t.begins_with(bond.display_name + "  ·  With ")), "bond '%s' shows for the copy (%s)" % [bond.display_name, shown])
	browser.queue_free()
	await _frames(1)


## N79: Esc on Multiplayer > Replays goes back to Multiplayer.
func _replays_esc() -> void:
	var menu = load("res://menu.tscn").instantiate()
	add_child(menu)
	await _frames(2)
	var old_factor := get_window().content_scale_factor
	get_window().size = Vector2i(1280, 720)
	get_window().content_scale_factor = 1.3
	await _frames(3)
	var menu_scroll: ScrollContainer = menu._menu_center
	var bar := menu_scroll.get_v_scroll_bar()
	# The six-button menu may fit at 130%; if it doesn't, it must scroll.
	var overflows: bool = bar.max_value > bar.page
	_check(menu_scroll.get_rect().size.y <= get_viewport().get_visible_rect().size.y + 1, "The main menu fits the window or scrolls at 130%")
	menu_scroll.scroll_vertical = 10000
	await _frames(1)
	_check(menu_scroll.scroll_vertical > 0 if overflows else get_viewport().get_visible_rect().encloses(menu._main_box.get_global_rect()), "Lower menu actions remain reachable")
	get_window().content_scale_factor = old_factor
	menu._show_join()
	var saved := ConfigFile.new()
	var had_config := saved.load(menu.CONFIG_PATH) == OK
	menu._direct_toggle.button_pressed = false
	await _frames(1)
	var default_host = menu.BETA_SERVER if BuildChannel.is_dev() else menu.LIVE_SERVER
	_check(menu._directory.host == default_host and not menu._address.is_visible_in_tree(), "the directory opens on the channel server with direct controls folded")
	_check(menu._name.is_visible_in_tree() and menu._directory.is_visible_in_tree(), "name and directory are on the front screen")
	menu._direct_toggle.button_pressed = true
	_check(menu._host_record.is_visible_in_tree() and menu._host.is_visible_in_tree(), "direct connection and recording controls expand together")
	var cfg := ConfigFile.new()
	cfg.load(menu.CONFIG_PATH)
	_check(cfg.get_value("join", "direct_open", false), "opening LAN controls saves the preference")
	menu._address.text = "localhost"
	menu._address.text_changed.emit(menu._address.text)
	_check(menu._directory.host == "localhost", "expanded LAN controls can browse a custom directory")
	menu._direct_toggle.button_pressed = false
	_check(menu._directory.host == default_host and menu._address.text == "localhost", "folding restores the public listing and retains the direct address")
	var real_connection = menu._net
	var fake := TestConnection.new()
	menu._net = fake
	menu._password.text = "test-only"
	menu._directory.selected.emit(7790, "Test listing", false)
	_check(fake.join_password.is_empty(), "a public directory join ignores the hidden LAN password")
	menu._process(menu.CONNECT_TIMEOUT + 1)
	_check(menu._status.text.begins_with("Couldn't Reach %s:7790." % default_host), "directory timeout names the selected match endpoint")
	menu._address.text = default_host
	menu._directory.selected.emit(7791, "Public spectate", true)
	_check(fake.join_password.is_empty(), "matching the saved address still keeps a hidden password private")
	menu._process(menu.CONNECT_TIMEOUT + 1)
	menu._direct_toggle.button_pressed = true
	menu._directory.selected.emit(7792, "Private match", true)
	_check(fake.join_password == "test-only", "the expanded direct directory uses its password for spectating")
	menu._process(menu.CONNECT_TIMEOUT + 1)
	menu._direct_toggle.button_pressed = false
	menu._net = real_connection
	fake.free()
	menu._directory.notice.emit("Directory Test")
	_check(menu._status.text == "Directory Test" and menu._status.is_visible_in_tree(), "directory status stays visible")
	var footer = menu._join_box.get_child(-1)
	var screen := get_viewport().get_visible_rect()
	_check(footer.get_child(0).text == "Replays" and screen.encloses(footer.get_global_rect()), "Replays is in the visible 1280x720 footer")
	var short_h: float = menu._join_scroll.custom_minimum_size.y
	var matches := []
	for i in 12:
		matches.append({"port": 7801 + i, "name": "Match %d" % i, "phase": "lobby", "map": MatchSetup.MAP_PRIME, "team_size": 5,
			"players": 1, "max_players": 10, "protocol": DedicatedServer.PROTOCOL_VERSION})
	menu._directory._listed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), JSON.stringify({"matches": matches}).to_utf8_buffer())
	await _frames(2)
	_check(is_equal_approx(menu._join_scroll.custom_minimum_size.y, menu._join_list_height()), "a long match list grows the Online panel to its limit")
	_check(screen.encloses(footer.get_global_rect()), "the footer stays on screen under a long match list")
	menu._show_replays()
	menu._show_join()
	_check(menu._join_scroll.custom_minimum_size.y <= short_h + 1.0, "the Online panel starts small again on the next visit")
	menu._show_replays()
	await _frames(1)
	_check(menu._replay_box.visible, "Replays screen is open")
	_check(not menu._replay_delete_all.visible, "with no replays there is no Delete All")
	DirAccess.make_dir_recursive_absolute(menu.REPLAY_DIR)
	for i in 3:
		FileAccess.open("%s/replay_2026-12-0%dT10-00-00_prime.rrep" % [menu.REPLAY_DIR, i + 1], FileAccess.WRITE).store_string("junk")
	menu._show_replays()
	await _frames(2)
	_check(screen.encloses(menu._replay_delete_all.get_parent().get_global_rect()), "the Replays footer fits with Delete All")
	menu._replay_list.get_child(0).get_child(1).pressed.emit()
	menu.get_node("DeletePrompt").find_child("Delete", true, false).pressed.emit()
	await _frames(2)
	_check(not FileAccess.file_exists(menu.REPLAY_DIR + "/replay_2026-12-03T10-00-00_prime.rrep") and menu._replay_list.get_child_count() == 2,
		"Delete removes that replay only")
	menu._replay_delete_all.pressed.emit()
	menu.get_node("DeletePrompt").find_child("DeleteAll", true, false).pressed.emit()
	await _frames(2)
	_check(ReplayRecorder.list(menu.REPLAY_DIR).is_empty() and menu._status.text == "2 Replays Deleted.", "Delete All removes the rest")
	var esc := InputEventAction.new()
	esc.action = "main_menu"
	esc.pressed = true
	menu._unhandled_input(esc)
	await _frames(1)
	_check(not menu._replay_box.visible and menu._join_box.visible, "Esc on Replays goes back to Multiplayer")
	menu._unhandled_input(esc)
	await _frames(1)
	_check(menu._play_box.visible, "Esc from Online returns to Play")
	menu._unhandled_input(esc)
	_check(menu._main_box.visible and menu._play_button.has_focus(), "Esc from Play returns focus to Play")
	menu._direct_toggle.button_pressed = true
	remove_child(menu)
	await _frames(2)
	_check(not menu.is_inside_tree(), "opening direct connection can be followed immediately by leaving the menu")
	if had_config:
		saved.save(menu.CONFIG_PATH)
	else:
		DirAccess.remove_absolute(menu.CONFIG_PATH)
	menu.free()


## The online draft and lobby keep every bottom bar button inside the window,
## and nothing in the bar overlaps, at small windows and large UI scales.
func _online_bar_fits() -> void:
	var old_size := get_window().size
	var old_factor := get_window().content_scale_factor
	var lobby := TestLobby.new()
	add_child(lobby)
	lobby._spell_picker.show_ids(["jump_drive", "field_medkit"])
	lobby._reactor_tile.icon = AbilityIcons.reactor(ReactorPage.rules().find("kite_jets"))
	lobby._reactor_tile.text = "Reactor  ·  2/10/10"
	lobby._skin_drop.add_item("Five To Midnight")
	lobby._lock_btn.text = "Lock In Drone Druid  (Enter)"
	lobby._loadout_summary.text = "Relics: Singularity Lens, Resonance Prism, Gravity Anchor    Bonded: Courier's Rhythm"
	var leave: Button = lobby.find_children("*", "Button", true, false).filter(func(b): return b.text == "Leave  (Esc)")[0]
	for window in [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080)]:
		for factor in [1.0, 1.3, 1.5, 2.0]:
			get_window().size = window
			get_window().content_scale_factor = factor
			for state in ["draft", "paused draft", "paused draft with relics", "lobby"]:
				var draft: bool = state != "lobby"
				lobby._loadout_box.visible = draft
				lobby._skin_drop.visible = draft
				lobby._lock_btn.visible = draft
				lobby._resume_draft.visible = "paused" in state
				lobby._loadout_summary.visible = "relics" in state
				for b in [lobby._ready_btn, lobby._start_btn, lobby._spectate_btn, lobby._friends_btn]:
					b.visible = not draft
				await _frames(6)
				var view := get_viewport().get_visible_rect().grow(1.0)
				var rects: Array[Rect2] = []
				var outside := PackedStringArray()
				for c: Control in [lobby._spell_picker, lobby._reactor_tile, lobby._skin_drop, lobby._loadout_summary, lobby._ready_btn,
						lobby._start_btn, lobby._lock_btn, lobby._resume_draft, lobby._spectate_btn, lobby._friends_btn, leave]:
					if c.is_visible_in_tree():
						var rect := c.get_global_rect()
						if not view.encloses(rect) or rects.any(func(o: Rect2) -> bool: return o.intersects(rect)):
							outside.append("%s %s" % [c.name, rect])
						rects.append(rect)
				_check(outside.is_empty(), "%s bar fits at %dx%d, %d%% UI scale %s" % [state, window.x, window.y, roundi(factor * 100), ", ".join(outside)])
	lobby.queue_free()
	get_window().size = old_size
	get_window().content_scale_factor = old_factor
	await _frames(2)
