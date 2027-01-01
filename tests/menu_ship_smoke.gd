extends Node
## Smoke test for the main menu's ship (ui/main_menu.gd, ui/menu_scene_3d.gd,
## ui/menu_top_bar.gd, ui/menu_home.gd):
##   godot --headless --path . res://tests/menu_ship_smoke.tscn
## Checks: the most played Voyager stands on the pedestal in the skin the player
## wears and the plate names it; the season panel shows the next reward and the
## missions closest to done; the newest patch notes show; the bar lights the open
## screen and stays above it; with the camera moving, a screen waits for the
## flight and then hides the ship, a second click on the way changes course, and
## the setting turns the flights off; headlines stay short.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Fixture := preload("res://tests/voyager_unlock_screenshot.gd")

var _failures := 0


func _ready() -> void:
	# The game starts on the menu, while the window is still busy adding it.
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")
	var first: MainMenu = load("res://menu.tscn").instantiate()
	add_child(first)
	_check(get_tree().root.get_node_or_null(NodePath(RankedClient.NODE_NAME)) == null and first._shown == first._main_box and first._side.position.x > 0.0, "the first menu of a start is built to the end")
	_run.call_deferred(first)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func _until(done: Callable, seconds := 4.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not done.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	return done.call()


func _run(first: MainMenu) -> void:
	first.queue_free()
	await get_tree().process_frame
	DirAccess.remove_absolute(MainMenu.FAVORITE_PATH)
	Fixture.sign_in()
	get_window().size = Vector2i(1280, 720)
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	_front(menu)
	_learns(menu)
	await _bar(menu)
	await _flights(menu)
	await _narrow(menu)
	_words()
	menu.queue_free()
	await get_tree().process_frame
	DirAccess.remove_absolute(MainMenu.FAVORITE_PATH)
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(int(_failures > 0))


func _front(menu: MainMenu) -> void:
	var ship := menu._art as MenuScene3D
	var photon: ChampionData = load("res://data/photon.tres")
	var skin: String = VoyagerSkins.of("photon")[0]
	_check(ship.hero() == photon and ship.hero_skin() == skin, "the Voyager with the most mastery stands there, in the skin it wears")
	var home := menu._main_box
	_check(home._who.text == VoyagerSkins.entry("photon", skin).name and home._what.text == "Photon, Your Most-Played Voyager", "the plate names the skin and the Voyager (%s, %s)" % [home._who.text, home._what.text])
	_check(home._mastery.text == "Mastery 3" and not home._matches.visible, "the plate shows its mastery, and no matches before the service said how many")
	_check(home._season.visible and home._rows.get_child_count() == 3, "the season panel shows three goals")
	var open := MenuHome.open_missions(AccountProgress.current())
	_check(open.all(func(m: Dictionary) -> bool: return not m.done) and open[0].text == "Help Destroy 3 Towers", "the mission closest to done comes first (%s)" % open[0].text)
	_check(home._news.visible and home._headline.text != "", "the newest patch notes show (%s)" % home._headline.text)
	home.show_state({})
	_check(not home._season.visible, "without an account there is no season panel")
	home.show_state(AccountProgress.current())


## The service names another favorite: it is remembered for the next start.
func _learns(menu: MainMenu) -> void:
	menu._learn_favorite({"voyager": "Rivet", "matches": 1421})
	menu._show_hero()
	var ship := menu._art as MenuScene3D
	_check(ship._pinned == load("res://data/rivet.tres") and ship._pinned_skin == "rivet_first_light", "the most played Voyager takes the pedestal")
	ship._beam(MenuScene3D.BEAM_TIME * 1.5)
	_check(ship.hero() == load("res://data/rivet.tres") and menu._main_box._matches.text == "1,421 Matches", "the plate counts its matches (%s)" % menu._main_box._matches.text)
	var crew := ship.crew_of_player()
	_check(crew.size() == 2 and crew[0] == [load("res://data/photon.tres"), VoyagerSkins.of("photon")[0]], "the Voyagers with the most mastery are the crew, in the skins they wear (%s)" % [crew])
	var known := AccountProgress.state
	AccountProgress.state = {}
	_check(ship.crew_of_player() == crew, "the next start knows the crew before the service answers (%s)" % [ship.crew_of_player()])
	AccountProgress.state = known
	menu._favorite = ""
	_check(menu._favorite_voyager() == load("res://data/rivet.tres"), "the next start knows it before the service answers")
	ship.show_voyager(null)
	ship.next_hero()
	ship._beam(MenuScene3D.BEAM_TIME * 1.5)
	_check(ship.hero() != load("res://data/rivet.tres") and menu._main_box._what.text.begins_with("Featured Voyager"), "without a favorite, Voyagers take turns")


func _lit(menu: MainMenu) -> Array:
	return menu._bar.buttons.keys().filter(func(id: StringName) -> bool: return menu._bar.buttons[id].button_pressed)


func _bar(menu: MainMenu) -> void:
	_check(_lit(menu).is_empty(), "no button is lit on the front")
	for id: StringName in [MenuTopBar.SHOP, MenuTopBar.COLLECTION, MenuTopBar.NOTES, MenuTopBar.PLAY]:
		menu._bar.buttons[id].pressed.emit()
		await get_tree().process_frame
		_check(_lit(menu) == [id], "%s lights its own button (%s)" % [id, _lit(menu)])
		var page := menu._top_page()
		_check((page == null) == (id == MenuTopBar.PLAY) and menu.is_covered() == (page != null), "%s: one screen at a time" % id)
		if page != null:
			_check(page.get_index() < menu._bar.get_index() and is_equal_approx(page.position.y, menu.top_room())
					and is_equal_approx(page.size.y, menu.size.y - menu.top_room()), "%s: the screen starts under the bar" % id)
			_check(not menu._art.visible and menu._bar._hull.modulate.a == 1.0, "%s: the ship isn't drawn behind it" % id)
	_check(menu._play_page.visible and menu._art.visible, "Play shows the ship")
	menu._bar._home.pressed.emit()
	_check(menu._main_box.visible and not menu._play_page.visible and _lit(menu).is_empty(), "the logo goes back to the front")


func _flights(menu: MainMenu) -> void:
	var ship := menu._art as MenuScene3D
	var was := Display.menu_camera
	Display.menu_camera = true
	MenuScene3D.drawn = true
	menu._on_bar(MenuTopBar.COLLECTION)
	_check(ship.flying() and ship.room == MenuScene3D.HALL and menu._collection.modulate.a == 0.0 and menu._blocker.visible and menu._art.visible,
		"the Collection waits for the camera")
	await _until(func() -> bool: return ship._flight > 0.3)
	var x := ship._cam.position.x
	menu._on_bar(MenuTopBar.SHOP)
	await get_tree().process_frame
	_check(x < -1.0 and absf(ship._cam.position.x - x) < 2.0 and ship.room == MenuScene3D.SHOW and not menu._collection.visible, "a click on the way changes course from where the camera is")
	var there: bool = await _until(func() -> bool: return not menu._art.visible)
	_check(there and menu._shop.modulate.a == 1.0 and not menu._blocker.visible and menu._bar._hull.modulate.a > 0.9, "the Shop comes in and hides the ship")
	_check(ship.room == MenuScene3D.SHOW, "the camera stays in the Shop's room")
	menu._shop.close()
	_check(menu._art.visible and ship.flying() and ship.room == MenuScene3D.MAIN, "closing it flies back")
	_check(await _until(func() -> bool: return not ship.flying() and menu._main_box.modulate.a == 1.0), "the front comes back in")
	_check(ship._view() == MenuScene3D.SHOTS[MenuScene3D.MAIN], "the camera ends exactly where it rests")
	Display.menu_camera = false
	menu._on_bar(MenuTopBar.PLAY)
	_check(not ship.flying() and ship.room == MenuScene3D.PLAY, "with Menu Camera Movement off it is there at once")
	_check(await _until(func() -> bool: return menu._play_page.modulate.a == 1.0), "and the screen fades in")
	MenuScene3D.drawn = false
	Display.menu_camera = was


## At 1280x720: the queue's bar clears the titles of the Play screen, and the
## season fits under the menu bar.
func _narrow(menu: MainMenu) -> void:
	menu._on_bar(MenuTopBar.PLAY)
	var overlay := RankedClient.instance(get_tree()).overlay
	overlay._bar.show()
	await get_tree().process_frame
	_check(menu._side.get_global_rect().position.y >= overlay._bar.get_global_rect().end.y, "the queue's bar is clear of the Play screen's right side")
	overlay._bar.hide()
	menu.open_season()
	for i in 10:
		await get_tree().process_frame
	for c in menu.get_children():
		if c is ProfileScreen:
			_check(c._margin.get_global_rect().end.y <= menu.size.y + 1.0, "the season page fits the window (%s)" % c._margin.get_global_rect())
	menu._on_bar(MenuTopBar.HOME)


func _words() -> void:
	_check(MenuHome.headline("Better swings and deaths, steadier health bars and cleaner visuals: full melee swings") == "Better Swings and Deaths, Steadier Health Bars and Cleaner Visuals", "a headline stops at the colon, in Title Case")
	_check(MenuHome.headline("a, " .repeat(40)).length() <= MenuHome.HEADLINE, "a long one stops at a comma")
	_check(MenuHome.story("Graphics: Lanes now show shadows.") == "Lanes now show shadows.", "the story leaves out its heading")
	var size := Vector2(1280, 720)
	_check(MenuTopBar.height(size) == 72.0 and MenuTopBar.height(Vector2(1920, 1080)) == 104.0 and MenuTopBar.height(size * 0.5) == 36.0, "the bar follows the window")
