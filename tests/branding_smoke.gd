extends Node
## Smoke test for the game's logo and solid buttons:
##   godot --headless --path . res://tests/branding_smoke.tscn
## Checks the logo SVG (RelayLogo) rasterizes at the asked height with its
## own width-to-height ratio and isn't blank, the main menu shows it in
## place of the old text title (with a BETA tag on the BETA client), and the
## game-wide theme gives Button, OptionButton and MenuButton fully solid
## fills in every state that has one. With a display and a folder after
## "--", also saves menu_logo.png there.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(30.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_run()


func _run() -> void:
	# The logo itself.
	var size := RelayLogo.logo_size()
	_check(size.x > size.y, "the logo is wider than it is tall (%s)" % size)
	var tex := RelayLogo.logo_texture(200.0)
	_check(tex != null, "the logo SVG rasterizes")
	if tex != null:
		_check(absi(tex.get_height() - 200) <= 1, "it is drawn at the asked height (%d)" % tex.get_height())
		_check(absf(float(tex.get_width()) / tex.get_height() - size.x / size.y) < 0.05, "it keeps its shape")
		var img := tex.get_image()
		var lit := 0
		for y in range(0, img.get_height(), 4):
			for x in range(0, img.get_width(), 4):
				if img.get_pixel(x, y).a > 0.5:
					lit += 1
		_check(lit > 200, "it isn't blank (%d samples drawn)" % lit)

	# The theme on the root window.
	var theme := get_tree().root.theme
	_check(theme != null, "the game sets a theme on the root window")
	if theme != null:
		var see_through := []
		for type in ["Button", "OptionButton", "MenuButton"]:
			for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
				var box := theme.get_stylebox(state, type) as ShipBox
				if box == null or box.modulate.a < 1.0 or not ShipParts.PARTS.has(box.part):
					see_through.append("%s %s" % [type, state])
		_check(see_through.is_empty(), "buttons are solid in every state %s" % [see_through])

	# The menu.
	get_tree().change_scene_to_file("res://menu.tscn")
	var t0 := Time.get_ticks_msec()
	while not get_tree().current_scene is MainMenu and Time.get_ticks_msec() - t0 < 5000:
		await get_tree().process_frame
	var menu := get_tree().current_scene as MainMenu
	_check(menu != null, "menu opens")
	if menu == null:
		_finish()
		return
	await get_tree().process_frame
	await get_tree().process_frame
	_check(menu._title is TextureRect and menu._title.texture != null, "the menu shows the logo")
	await _check_logo_fits(menu)
	var old_text := false
	for c in menu._menu_center.find_children("*", "Label", true, false):
		if (c as Label).text.begins_with("Ryan's Relay"):
			old_text = true
	_check(not old_text, "the old text title is gone")
	var beta := BuildChannel.is_dev()
	_check((menu._beta_tag != null) == beta, "DEV BUILD tag only on the DEV client")
	var b := Button.new()
	menu.add_child(b)
	var fill := (b.get_theme_stylebox("normal") as ShipBox)
	_check(fill != null and fill.part == &"button" and fill.modulate.a == 1.0, "a menu button picks up the solid style")
	b.queue_free()
	await get_tree().create_timer(1.6).timeout
	await _shot("menu_logo.png")
	_finish()


## The bar, the front's panels and the Play screen all fit, with the logo clear
## of the bar's buttons.
func _check_logo_fits(menu: MainMenu) -> void:
	var win := get_window()
	var size := win.size
	var factor := win.content_scale_factor
	menu._show_list()
	for view: Array in [[Vector2i(1920, 1080), 1.0], [Vector2i(1600, 900), 1.0], [Vector2i(1280, 720), 1.0], [Vector2i(1600, 900), 1.5], [Vector2i(1280, 720), 2.0]]:
		win.size = view[0]
		win.content_scale_factor = view[1]
		for i in 4:
			await get_tree().process_frame
		var room := get_viewport().get_visible_rect()
		var logo := menu._title.get_global_rect()
		var first: Rect2 = menu._bar.buttons[MenuTopBar.SHOP].get_global_rect()
		_check(room.encloses(logo) and logo.end.x < first.position.x, "the logo is clear of the buttons in %s at %d%%" % [view[0], view[1] * 100])
		_check(room.encloses(menu._column.get_global_rect()) and room.encloses(menu._side.get_global_rect())
				and menu._column.get_global_rect().end.x < menu._side.position.x * menu._menu_center.scale.x,
				"Play fits %s at %d%% (%s, %s in %s)" % [view[0], view[1] * 100, menu._column.get_global_rect(), menu._side.get_global_rect(), room])
	menu._show_main()
	win.size = size
	win.content_scale_factor = factor
	await get_tree().process_frame
	await get_tree().process_frame


func _shot(file: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0].path_join(file))


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("RESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
