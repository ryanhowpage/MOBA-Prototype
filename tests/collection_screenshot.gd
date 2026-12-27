extends Node
## Pictures of the Collection from a made-up account, no service needed: every
## tab, the card wall, Voyagers' own pages, a skin being tried on, and signed out. Needs a
## display, not --headless:
##   godot --path . --resolution 1600x900 res://tests/collection_screenshot.tscn -- /tmp/shots
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const Account := preload("res://tests/voyager_unlock_screenshot.gd")

var _dir := "user://"
var _failures := 0
var _bounds := Rect2()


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
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%dx%d.png" % [file, _bounds.size.x, _bounds.size.y]))


func _fits(c: Control) -> bool:
	return c.is_visible_in_tree() and _bounds.grow(0.5).encloses(c.get_global_rect())


func _pick(browser: ChampionBrowser, id: String) -> void:
	browser.select(browser.champions().find_custom(func(d) -> bool: return AccountProgress.voyager_id(d) == id))


func _run() -> void:
	_bounds = get_viewport().get_visible_rect()
	# Nothing answers here, so the made-up account stays.
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")
	Account.sign_in()
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	add_child(menu)
	menu._collection_button.pressed.emit()
	var screen := menu._collection
	var browser: ChampionBrowser = screen.page(CollectionScreen.VOYAGERS)
	_pick(browser, "comet")
	await _shot("collection_wall", 60)
	_check(_fits(screen.find_child("ProfileButton", true, false)) and _fits(screen._credits), "the side menu fits the window")
	_check(_fits(browser._open) and _fits(browser._to_page) and _fits(browser._clear), "the drawer and the filter bar fit the window")
	browser._filters_button.button_pressed = true
	await _shot("collection_wall_filters")
	browser._filters_button.button_pressed = false
	browser.set_chip("own", "Unowned", true)
	await _shot("collection_wall_unowned", 60)
	browser.clear_filters()
	browser.show_page()
	for id in ["epoch", "rivet", "comet", "coupler", "drone_druid", "sharkbite"]:
		_pick(browser, id)
		await _shot("collection_page_" + id, 60)
		_check(_fits(browser._name) and _fits(browser._stats) and browser._stats.get_global_rect().end.x <= browser._kit.global_position.x, "%s: the left side fits (%s)" % [id, browser._ident.get_global_rect()])
		_check(browser._text_scroll.size.y >= 200.0 and _fits(browser._skin_scroll) and _fits(browser._strip_scroll), "%s: the right side and the strip fit" % id)
	_pick(browser, "epoch")
	browser._show_slot(1)
	await _shot("collection_page_ability", 40)
	_check(_fits(browser._open) and browser._open.text == "Open With 1 Key", "a locked Voyager shows the Key button")
	browser._on_open()
	browser.look_at_skin(VoyagerSkins.of("epoch")[0])
	await _shot("collection_page_skin", 60)
	_check(_fits(browser._skin_action), "the skin's button fits")
	for tab in ["Talents", "Bonds"]:
		browser.show_tab(tab)
		await _shot("collection_page_" + tab.to_lower())
	browser.show_tab("Abilities")
	browser.show_splash(true)
	await _shot("collection_page_splash")
	browser.show_splash(false)
	browser._filters_button.button_pressed = true
	await _shot("collection_page_filters")
	screen.show_tab(CollectionScreen.SKINS)
	await _shot("collection_skins", 60)
	(screen.page(CollectionScreen.SKINS) as SkinsPage).set_filter(3)
	await _shot("collection_skins_season", 30)
	screen.show_tab(CollectionScreen.STYLES)
	await _shot("collection_styles", 20)
	screen.show_tab(CollectionScreen.ITEMS)
	await _shot("collection_items", 20)
	screen.show_tab(CollectionScreen.DRAFT)
	await _shot("collection_draft", 20)
	screen.close()
	Account.sign_in({"no_level": true, "everything": true, "locked": []})
	menu.open_collection()
	await _shot("collection_creator", 30)
	_check(not screen._wallet.visible and not browser._own_row.visible, "the Creator needs no Keys and has everything")
	OS.set_environment("RELAY_SESSION_TOKEN", "")
	AccountSession._loaded = false
	AccountSession._claims = {}
	screen.refresh()
	await _shot("collection_wall_signed_out", 30)
	browser.show_page()
	await _shot("collection_page_signed_out", 30)
	_check(not browser._own_tag.visible and not browser._deed.visible and not browser._skin_action.visible, "signed out: nothing to open or wear")
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(int(_failures > 0))
