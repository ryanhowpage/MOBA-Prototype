extends Node
## Exercise the real menu callbacks without connecting or starting a match.
class SelectionHost extends "res://core/main.gd":
	func _ready() -> void:
		pass

	func _start_match() -> void:
		pass


var failed := 0


func _check(ok: bool, message: String) -> void:
	if not ok:
		failed += 1
	print("PASS " if ok else "FAIL ", message)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var select := ChampionSelect.new()
	select.setup = load("res://data/match_setup.tres").duplicate()
	select.reactor_saves = false
	add_child(select)
	var first := FirstMatchSelect.new()
	add_child(first)
	var overlay := RankedClient.instance(get_tree()).overlay
	var previous := overlay.client.state
	overlay.client.state = {"pair": {"invite": "Test"}}
	overlay._show_state()
	_check(overlay._bar.position.y == RankedOverlay.TOP_MENU, "The queue bar moves above Voyager select")
	_check(select.offset.y == overlay.menu_room() and first.offset.y == overlay.menu_room() and select.offset.y > 0,
			"Both Voyager selects reserve the queue bar")
	overlay.client.state = previous
	overlay._show_state()
	_check(select.offset.y == 0 and first.offset.y == 0, "Hiding the queue bar restores the full window")
	first.queue_free()
	select._set_three_teams()
	var green: ChampionData = select._champions[(select._selected + 1) % select._champions.size()]
	select.bot_champions[2][0] = green
	select._set_team_size(5)
	select._choose_for(Vector2i(1, 0))
	_check(select._voyagers.by_path[green.resource_path].gone == "", "Inactive Green seats do not reserve Voyagers")
	select._choose_for(ChampionSelect.YOU)
	select._confirm()
	var bot: Dictionary = select._bot_controls[0][1]
	select._refresh()
	_check(select._mode_pick.disabled and not select._random_box.is_visible_in_tree() and bot.card.disabled
			and bot.lane.disabled and select._start.disabled, "Jammer locks setup through refresh")
	select._close_jammer()
	_check(not select._mode_pick.disabled and not bot.lane.disabled and not bot.card.disabled and select._random_box.is_visible_in_tree(),
			"Back restores setup controls")
	select._set_team_size(3)
	_check(not select._jammer.visible and not select._voyagers.visible and select._spire != null,
			"Switching from Prime to Spire replaces the grid immediately")
	var cover := MatchLoading.new()
	add_child(cover)
	var remaining := select._spire.time_left
	select._process(2.0)
	_check(select._spire.time_left == remaining, "The loading cover holds the Spire clock")
	cover.free()
	select._process(1.0)
	_check(select._spire.time_left == remaining - 1.0, "The visible Spire clock runs")
	select.queue_free()
	await get_tree().process_frame
	_spire_page()
	_spells()
	await _rows()
	_bot_lanes()
	_notices()
	_maps()
	_titles()
	_bad_saves()
	_hud_key()
	_draft_focus()
	_queue_seats()
	_lesson_cover()
	_menu_brightness()
	_feedback_pending()
	_tower_count()
	_build_selection()
	_shop_and_results_keys()
	_meter_tip()
	_loading()
	await get_tree().process_frame
	await get_tree().process_frame
	print("MENU REGRESSIONS: ", failed)
	get_tree().quit(1 if failed else 0)


func _spire_page() -> void:
	var select := ChampionSelect.new()
	select.setup = load("res://data/match_setup.tres").duplicate()
	select.reactor_saves = false
	add_child(select)
	select._set_team_size(3)
	var pick: ChampionData = select._spire.choices(0, 0)[0]
	for i in select._champions.size():
		if select._champions[i].champion_class != pick.champion_class:
			select._selected = i
			break
	select._refresh()
	select._spells_custom = false
	select.spell_ids = []
	select._spell_picker.show_ids(Spells.default_ids("Marksman"))
	select._spire.lock(0, 0, pick)
	_check(select.spell_ids == Spells.default_ids(pick.champion_class) and select._spell_picker.ids == select.spell_ids,
			"Spire shows the locked Voyager's suggested spells")
	select._on_spells_changed(["jump_drive", "field_medkit"])
	select._display_spire()
	_check(select._spell_picker.ids == ["jump_drive", "field_medkit"], "Spire preserves custom spells")
	select.open_reactor()
	_check(select._reactor_panel.voyager == pick, "Spire edits the draft pick")
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	select._reactor_panel._unhandled_input(cancel)
	_check(select._reactor_panel == null and select._spire_panel.visible, "Esc closes Reactor before leaving the pool")
	var result := []
	select.confirmed.connect(func(chosen, _size): result.append([chosen, select.reactor_page]))
	for i in 60:
		if not result.is_empty():
			break
		select._spire.tick(5.0)
	_check(not result.is_empty() and result[0][1] == ReactorPage.recommended(result[0][0].champion_class),
			"Spire confirms the drafted class page")
	select.queue_free()


func _spells() -> void:
	var host := SelectionHost.new()
	add_child(host)
	for custom in [false, true]:
		var select := ChampionSelect.new()
		select.setup = load("res://data/match_setup.tres").duplicate()
		add_child(select)
		select.spell_ids = Spells.default_ids("Marksman")
		select._spells_custom = custom
		host._on_champion_confirmed(select._champions[0], 5, select)
		_check(Game.picked_spells == (select.spell_ids if custom else []), "Remember only custom spells")
	host.queue_free()


func _rows() -> void:
	var tool := DraftTool.new(DraftToolStore.new("user://menu_rows_test.json"))
	add_child(tool)
	tool.show_tab(1)
	for idx in [1, 0]:
		tool.tier_new()
		await get_tree().process_frame
		var edit: LineEdit = tool._rows_box.get_child(1).find_children("*", "LineEdit", true, false)[0]
		edit.grab_focus()
		edit.text = "Mid"
		for button in tool._rows_box.get_child(idx).find_children("*", "Button", true, false):
			if button.text == "Remove":
				button.pressed.emit()
				break
		await get_tree().process_frame
		var rows: Array = tool.store.get_list(tool._tier_list).rows
		_check(rows.size() == 4 and rows[1].label == "B" and rows[0].label == ("S" if idx == 1 else "Mid"),
				"Row edits stay with their original row")
	tool.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://menu_rows_test.json"))


func _bot_lanes() -> void:
	var host := SelectionHost.new()
	add_child(host)
	var setup: MatchSetup = host.SETUP
	var previous := setup.mode
	for size in [5, 3]:
		var select := ChampionSelect.new()
		select.setup = host.SETUP
		add_child(select)
		select._set_team_size(5)
		select.bot_lanes[0][1] = MatchSetup.LANE_JUNGLE
		if size == 3:
			select._set_three_teams()
		host._on_champion_confirmed(select._champions[0], size, select)
		_check(Game.picked_bot_lanes[0].is_empty() if size == 3 else Game.picked_bot_lanes[0][1] == MatchSetup.LANE_JUNGLE,
				"Only Relay Prime sends bot lanes")
	setup.mode = previous
	host.queue_free()


class DraftLobby extends LobbyScreen:
	func _boot() -> void:
		pass


func _notices() -> void:
	var lobby := DraftLobby.new()
	add_child(lobby)
	lobby.net = DedicatedServer.new()
	lobby.net.lobby = {"phase": DedicatedServer.PHASE_DRAFT}
	lobby.net.draft_state = {"spire": true, "phase": Draft.PHASE_PICK}
	lobby._time_left = 12.0
	lobby._on_notice("Pick refused", Color.WHITE)
	lobby._process(1.0)
	_check(lobby._status.text == "Pick refused" and lobby._time_left == 11.0, "Notices survive timer updates")
	lobby._process(2.1)
	_check(lobby._status.text != "Pick refused", "Draft hints return after notice")
	lobby.net.free()
	lobby.free()


class MapLobby extends DraftLobby:
	var requested := ""

	func _send_settings(map: String, _size: int) -> void:
		requested = map


func _maps() -> void:
	var lobby := MapLobby.new()
	add_child(lobby)
	lobby.net = DedicatedServer.new()
	var seats := [[], []]
	for i in 10:
		seats[i % 2].append({"peer": i + 1})
	lobby.net.lobby = {"phase": DedicatedServer.PHASE_LOBBY, "admin": true,
			"map": MatchSetup.MAP_SPIRE, "team_size": 5, "seats": seats}
	lobby._cycle_map()
	_check(lobby.requested == MatchSetup.MAP_PRIME, "Ten humans skip The Delta")
	seats[1][4].peer = 0
	lobby._cycle_map()
	_check(lobby.requested == MatchSetup.MAP_DELTA, "Nine humans fit The Delta")
	lobby.net.free()
	lobby.free()


func _titles() -> void:
	var tool := DraftTool.new(DraftToolStore.new("user://menu_titles_test.json"))
	add_child(tool)
	tool.show_tab(1)
	tool.tier_new()
	tool._list_title.grab_focus()
	tool._list_title.text = "My Rankings"
	tool._list_box.get_child(0).pressed.emit()
	_check(not tool.store.get_list("My Rankings").is_empty(), "Switching lists saves the typed title")
	tool.tier_new()
	var old: String = tool._tier_list
	tool._list_title.grab_focus()
	tool._list_title.text = "Second List"
	for b in tool._list_box.get_children():
		if b is Button and not b.is_queued_for_deletion() and b.text.begins_with(old):
			b.pressed.emit()
			break
	_check(tool._tier_list == "Second List", "Clicking the list being renamed keeps it open")
	tool._list_title.grab_focus()
	tool._list_title.text = "Cup Picks"
	tool.tier_duplicate()
	_check(tool.store.list_names().has("Cup Picks") and tool._tier_list == "Cup Picks Copy", "Duplicate saves the typed title")
	tool._list_title.grab_focus()
	tool._list_title.text = "New Picks"
	tool.tier_new()
	_check(tool.store.list_names().has("New Picks"), "New List saves the typed title")
	tool.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://menu_titles_test.json"))


func _bad_saves() -> void:
	const PATH := "user://menu_plan_damage_test.json"
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"lists": null, "plans": [
		{"name": "Bad", "steps": [], "games": 5}, {"name": "Good", "steps": []}]}))
	file.close()
	var store := DraftToolStore.new(PATH)
	_check(store.plans.size() == 1 and store.plans[0].name == "Good", "Load good plans alongside corrupt data")
	file = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"plans": null, "lists": [{"name": "Good", "rows": []}]}))
	file.close()
	store.load_all()
	_check(store.plans.is_empty() and store.lists.size() == 1, "Load lists with a corrupt plans section")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


class TestHud extends SpectatorHud:
	var hint := ""

	func notice(text: String, _col := Color.WHITE) -> void:
		hint = text


func _hud_key() -> void:
	var hud := TestHud.new()
	var action := "spectate_hide_hud"
	var old := InputMap.action_get_events(action)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F9
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, key)
	hud.set_hud_hidden(false)
	_check(hud.hint.contains("F9"), "Spectator HUD hint follows rebinding")
	InputMap.action_erase_events(action)
	for event in old:
		InputMap.action_add_event(action, event)
	hud.free()


func _draft_focus() -> void:
	var board := DraftBoard.new(DraftToolStore.new("user://menu_focus_test.json"))
	add_child(board)
	board._search.grab_focus()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	board._on_tile_input(click, "vesper")
	_check(not board._search.has_focus(), "Clicking a draft tile releases search for Enter")
	board.queue_free()


func _queue_seats() -> void:
	var lobby := DraftLobby.new()
	add_child(lobby)
	var net := DedicatedServer.new()
	lobby.net = net
	var seats := []
	for t in 2:
		var row := []
		for i in 5:
			row.append({"name": "Player" if i == 0 else "", "peer": t + 1 if i == 0 else 0, "ready": false, "held": false, "card": []})
		seats.append(row)
	net.lobby = {"first_team": -1, "comp": {"draft": "standard", "series": 1}, "phase": DedicatedServer.PHASE_LOBBY,
			"queue_mode": "unranked", "ranked": "m1", "map": MatchSetup.MAP_PRIME, "team_size": 5,
			"team_count": 2, "seats": seats, "you": 1, "leader": 1, "team": 0, "seat": 0}
	lobby._refresh()
	var labels := lobby.find_children("*", "Label", true, false)
	_check(not labels.any(func(l): return l.text == "Click to take this seat" and l.is_visible_in_tree()), "Queue seats do not invite clicks")
	lobby.free()
	net.free()


class OfflineMenu extends MainMenu:
	func _ready() -> void:
		_build()


func _lesson_cover() -> void:
	var menu := OfflineMenu.new()
	add_child(menu)
	var button: Button = menu.find_child("SettingsButton", true, false)
	button.tooltip_text = "stale"
	Keybinds._changed()
	menu._process(0.0)
	_check(button.tooltip_text.contains(Keybinds.labels("audio_settings")), "Settings shortcut refreshes after a rebind")
	menu.open_tutorial()
	var lesson := menu.get_node("LessonPicker")
	menu._close_covering_screens()
	_check(lesson.is_queued_for_deletion(), "Draft invitations dismiss the lesson picker")
	menu.queue_free()


func _menu_brightness() -> void:
	var brightness := Display.brightness
	Display.brightness = 1.3
	var scene := MenuScene3D.new()
	add_child(scene)
	Display.brightness = brightness
	var world: WorldEnvironment = scene.find_children("*", "WorldEnvironment", true, false)[0]
	_check(is_equal_approx(world.environment.adjustment_brightness, 1.0), "Match brightness leaves the menu unchanged")
	scene.queue_free()


func _feedback_pending() -> void:
	var form := FeedbackForm.new()
	add_child(form)
	form._text.text = "Unsent"
	form._sending = true
	form._update_send()
	_check(not form._text.editable, "Feedback cannot change in flight")
	form._on_request_completed(HTTPRequest.RESULT_SUCCESS, 500, PackedStringArray(), PackedByteArray())
	_check(form._text.editable and form._text.text == "Unsent", "Failed feedback is editable again")
	form.queue_free()


func _tower_count() -> void:
	var tower := Tower.new()
	tower.team = 0
	tower.alive = true
	Game.register(tower)
	var board := Scoreboard.new()
	var before := [0, 0, 0]
	var after := [0, 0, 0]
	board._teams([0, 0, 0], before)
	tower.is_recaptured = true
	board._teams([0, 0, 0], after)
	_check(before[0] == after[0] + 1, "Recaptured towers do not count as towers left")
	Game.unregister(tower)
	tower.free()
	board.free()


func _build_selection() -> void:
	var screen := ItemsScreen.new()
	screen.reactor_saves = false
	add_child(screen)
	screen._on_start_picked(0)
	screen.add_item(Shop.get_item("chrono_charm"))
	screen.add_item(Shop.get_item("wellspring_orb"))
	screen._active_row = 1
	for it in Shop.all_items():
		if it.purchasable and it.tier == "starter" and not it.is_consumable():
			screen.add_item(it)
			break
	_check(screen.build_ids.size() == 3 and screen._active_row == -1, "Adding a starter clears the old replacement slot")
	screen.queue_free()


func _shop_and_results_keys() -> void:
	var shop := SimpleShop.new()
	shop.shop = ShopPanel.new()
	add_child(shop)
	var results := PostGameScreen.new()
	add_child(results)
	var hint: HintLine = shop.find_children("*", "HintLine", true, false)[0]
	var again: Button = results._buttons.get_node("PostGamePlayAgain")
	var change: Button = results._buttons.get_node("PostGameChangeVoyager")
	hint.show_text("stale")
	again.tooltip_text = "stale"
	change.tooltip_text = "stale"
	Keybinds._changed()
	shop._process(0.0)
	results._process(0.0)
	_check(hint.get_children().any(func(l): return l.text == Keybinds.label("recall")), "Recall hint follows key changes")
	_check(again.tooltip_text.contains(Keybinds.label("restart")) and change.tooltip_text.contains(Keybinds.label("champion_select")),
			"Results shortcuts follow key changes")
	shop.shop.free()
	shop.free()
	results.free()


func _meter_tip() -> void:
	var meter := PracticeMeter.new()
	add_child(meter)
	meter.compact = true
	meter._apply_compact()
	_check(meter._compact_button.tooltip_text == "Show the rows and the graph", "Full explains how to restore meter details")
	meter.queue_free()


func _loading() -> void:
	var host := SelectionHost.new()
	add_child(host)
	Game.reset()
	var champ := Champion.new()
	champ.is_champion = true
	champ.gold = Shop.rules().starting_gold
	Game.register(champ)
	var screen := host._show_loading("Test")
	Game._process(3.0)
	_check(Game.match_time == 0.0, "Loading frames do not advance the clock")
	_check(champ.gold == Shop.rules().starting_gold and champ._passive_gold_carry == 0.0,
			"Loading grants no passive gold or partial income")
	Game.unregister(champ)
	champ.free()
	host._finish_loading(screen)
	Game._process(0.25)
	_check(Game.match_time == 0.25, "Match time starts after loading")
	host._show_loading("Test")
	remove_child(host)
	_check(not Game.offline_loading, "Leaving while loading frees the clock")
	host.queue_free()
