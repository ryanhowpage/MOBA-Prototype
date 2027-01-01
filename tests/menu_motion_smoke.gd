extends Node
## Smoke test for the animated title screen:
##   godot --headless --path . res://tests/menu_motion_smoke.tscn
## Opens the menu and checks the moving space layer (MenuSpaceFX) is there,
## sits between the key art and the menu, and ignores the mouse; that the
## first-launch intro and the logo fade finish; and, frame by frame for three
## seconds of animation, that no button or label (the logo, Single Player,
## the version line) moves or resizes by even a fraction of a pixel. Then
## reopens the menu and checks the intro doesn't play again.
## With a display and a folder after "--", saves title_intro.png (mid-intro)
## and title_idle.png there.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(60.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_run()


func _run() -> void:
	MenuSpaceFX.intro_played = false
	get_tree().change_scene_to_file("res://menu.tscn")
	var on_menu: bool = await _until(func() -> bool: return get_tree().current_scene is MainMenu, 5.0)
	_check(on_menu, "menu opens")
	if not on_menu:
		_finish()
		return
	var menu: MainMenu = get_tree().current_scene
	var fx := menu.get_node_or_null("SpaceFX") as MenuSpaceFX
	_check(fx != null, "the moving space layer is on the menu")
	if fx == null:
		_finish()
		return
	_check(fx.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the space layer ignores the mouse")
	_check(fx.get_index() > menu._art.get_index() and fx.get_index() < menu._menu_center.get_index(),
		"the space layer sits over the key art and under the menu")
	_check(fx.material is ShaderMaterial, "the space layer animates in a shader")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(fx.intro_progress() < 1.0, "the first menu of a launch plays the intro")
	var watched := _watched(menu)
	_check(watched.size() >= 8, "found the logo, buttons and version line to watch (%d)" % watched.size())
	var before := _rects(watched)
	var moved := ""
	var t := 0.0
	var shot_taken := false
	while t < 3.2:
		await get_tree().process_frame
		t += get_process_delta_time()
		var now := _rects(watched)
		for i in watched.size():
			if moved == "" and not now[i].is_equal_approx(before[i]):
				moved = "%s %s -> %s" % [_label(watched[i]), before[i], now[i]]
		if not shot_taken and t > 0.9:
			shot_taken = true
			await _shot("title_intro.png")
	_check(moved == "", "no button or label moves while the title animates" + ("" if moved == "" else " (" + moved + ")"))
	_check(is_equal_approx(fx.intro_progress(), 1.0), "the intro finishes")
	_check(is_equal_approx(menu._title.modulate.a, 1.0), "the logo has faded fully in")
	await _shot("title_idle.png")

	var first_id := menu.get_instance_id()
	get_tree().change_scene_to_file("res://menu.tscn")
	await _until(func() -> bool: return get_tree().current_scene is MainMenu and get_tree().current_scene.get_instance_id() != first_id, 5.0)
	var again: MainMenu = get_tree().current_scene
	await get_tree().process_frame
	var fx2 := again.get_node_or_null("SpaceFX") as MenuSpaceFX
	_check(fx2 != null and is_equal_approx(fx2.intro_progress(), 1.0), "reopening the menu skips the intro")
	_check(is_equal_approx(again._title.modulate.a, 1.0), "reopening the menu shows the logo straight away")
	_finish()


## The logo, every visible button and label in the menu column, and the version line.
func _watched(menu: MainMenu) -> Array:
	var out: Array = []
	for c in menu._menu_center.find_children("*", "", true, false) + menu._bar.find_children("*", "", true, false):
		if (c is Button or c is Label or c is TextureRect) and (c as Control).is_visible_in_tree():
			out.append(c)
	var ver := menu._version
	if ver != null:
		out.append(ver)
	return out


func _rects(nodes: Array) -> Array:
	var out: Array = []
	for n in nodes:
		out.append((n as Control).get_global_rect())
	return out


func _label(n: Control) -> String:
	return "\"%s\"" % n.text if "text" in n else str(n.name)


func _shot(file: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0].path_join(file))


func _until(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while t < timeout:
		if cond.call():
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return cond.call()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("RESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
