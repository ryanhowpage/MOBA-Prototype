extends Node
## Run headlessly with a fresh user directory. No matchmaking or purchases.

class Cards extends ChampionSelect:
	var confirmations := 0
	func _select(_i: int) -> void:
		pass
	func _confirm() -> void:
		confirmations += 1

class Lobby extends LobbyScreen:
	func _boot() -> void:
		pass
	func _refresh() -> void:
		pass

class Menu extends MainMenu:
	func _setup_net() -> void:
		pass
	func _refresh_directory_host() -> void:
		pass

var failures := 0


func check(ok: bool, message: String) -> void:
	print("PASS " if ok else "FAIL ", message)
	if not ok:
		failures += 1


func _ready() -> void:
	run.call_deferred()


func run() -> void:
	var cards := Cards.new()
	add_child(cards)
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.double_click = true
	for button in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_LEFT]:
		click.button_index = button
		cards._voyagers._on_tile_input(click, cards._voyagers.tiles[3])
	check(cards.confirmations == 1, "D64 only left double-click confirms")
	cards.free()
	var lobby := Lobby.new()
	add_child(lobby)
	lobby.net = DedicatedServer.instance(get_tree())
	lobby._last_draft_phase = "pick"
	lobby._selected = "vesper"
	lobby._on_draft({"phase": "ban"})
	check(lobby._selected == "", "D65 ban starts empty")
	lobby.free()
	var bias := int(Time.get_time_zone_from_system().bias) * 60
	var local := Time.get_unix_time_from_datetime_string("2020-12-10T00:00:00") + (86399 if bias < 0 else 0)
	check(MatchHistory.ago(local - bias) == "Dec 10", "D63 local calendar date")
	var skin := ShopOffer.skin(load("res://data/accretor.tres"), "accretor_world_builder")
	var state := {"skins": {"owned": [], "credits": 500}, "mastery": {"skin_rank": 3}}
	check(SkinCard.status(state, skin.voyager, skin.id).kind == "later" and skin.status(state).kind == "later", "D68 unreleased tier")
	var page := Control.new()
	add_child(page)
	var prompt := ShopBuyPrompt.new()
	page.add_child(prompt)
	prompt.show()
	page.hide()
	page.show()
	check(not prompt.visible, "D70 stale purchase closes")
	prompt.show()
	prompt.show_busy(true, "")
	page.hide()
	page.show()
	check(prompt.visible, "D70 pending purchase stays open")
	page.free()
	FirstMatches.enabled = true
	var profile := ProjectSettings.globalize_path(PlayerProfile.CONFIG_PATH)
	if DirAccess.make_dir_absolute(profile) == OK:
		var stage := FirstMatches.stage()
		DirAccess.remove_absolute(profile)
		check(stage == 1, "D58 failed save returns first stage")
	else:
		check(false, "D58 needs a fresh profile")
		get_tree().quit(1)
		return
	var menu := Menu.new()
	add_child(menu)
	await get_tree().process_frame
	FirstMatches.set_on(true)
	menu._show_list()
	var panel := AudioSettings.new()
	add_child(panel)
	Display.brightness = 1.3
	Display.render_scale = 70
	Display.perf_counter = false
	var logging := FrameLog.active
	FrameLog.active = true
	panel.set_open(true)
	FrameLog.active = logging
	var labels := panel.find_children("*", "Label", true, false).map(func(l): return l.text)
	var boxes := {}
	for b: CheckBox in panel.find_children("*", "CheckBox", true, false):
		boxes[b.text] = b.button_pressed
	check("130%" in labels and "70%" in labels and boxes.get("FPS And Ping Counter") == false and boxes.get("Log Slow Frames") == true, "D67 saved graphics values")
	var plan := panel.find_child("FirstMatchesPlan", true, false) as CheckBox
	plan.button_pressed = false
	check(not menu._start_here.is_inside_tree(), "D72 plan off")
	plan.button_pressed = true
	check(menu._start_here.is_inside_tree(), "D72 plan on")
	panel.set_open(false)
	menu._single_map.show()
	menu._show_join()
	check(not menu._single_map.visible, "D69 join hides map list")
	menu.open_collection(CollectionScreen.DRAFT)
	menu.close_collection()
	menu.open_profile()
	menu.open_captain_draft("")
	await get_tree().process_frame
	check(menu.find_children("*", "ProfileScreen", true, false).is_empty(), "D71 invite uncovers draft")
	panel.queue_free()
	menu.queue_free()
	for frame in 4:
		await get_tree().process_frame
	DirAccess.remove_absolute(profile)
	print("Menu regressions: ", failures, " failures")
	get_tree().quit(1 if failures else 0)
