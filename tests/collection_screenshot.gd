extends Node
## Pictures of the Collection from a made-up account, no service needed: every
## tab, a locked Voyager, a skin being tried on, and signed out. Needs a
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
	_pick(browser, "rivet")
	await _shot("collection_voyagers", 60)
	_check(_fits(screen.find_child("ProfileButton", true, false)) and _fits(screen._credits), "the top bar fits the window")
	_check(_fits(browser._name) and _fits(browser._stats) and browser._own.get_global_rect().end.y <= browser._name.get_global_rect().position.y + 1.0,
		"the hero's lines don't run into each other (%s, %s)" % [browser._own.get_global_rect(), browser._name.get_global_rect()])
	browser._filters_button.button_pressed = not browser._filters_button.button_pressed
	await _shot("collection_filters")
	browser._filters_button.button_pressed = not browser._filters_button.button_pressed
	_pick(browser, "epoch")
	await _shot("collection_locked", 60)
	_check(_fits(browser._open) and browser._open.text == "Open With 1 Key", "a locked Voyager shows the Key button")
	browser._on_open()
	await _shot("collection_key")
	browser.show_tab("Skins")
	browser.look_at_skin(VoyagerSkins.of("epoch")[0])
	await _shot("collection_skin_locked", 60)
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
	browser.show_tab("Skins")
	await _shot("collection_signed_out", 30)
	_check(not browser._own.visible and not browser._skin_action.visible, "signed out: nothing to open or wear")
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(int(_failures > 0))
