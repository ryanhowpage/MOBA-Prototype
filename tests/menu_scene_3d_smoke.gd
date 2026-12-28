extends Node
## Smoke test for the 3D main menu and the Voyager select pedestal:
##   godot --headless --path . res://tests/menu_scene_3d_smoke.tscn
## With a display and a folder after "--" (xvfb-run, add --resolution WxH
## before --), also saves menu_3d_<W>x<H>.png, menu_3d_next_<W>x<H>.png and
## pedestal_<W>x<H>.png there.
## Checks: the menu's default background is the live 3D scene (no fight clips
## load), a featured Voyager stands on it with a Title Case caption, it swaps
## to a different Voyager, the background follows Settings > Video > Menu
## Background both ways without moving the menu, the scene stops drawing
## behind the Collection, and the select pedestal shows, recolors and
## clears a Voyager. Prints PASS/FAIL lines and exits with code 1 if anything
## failed.

var _failures := 0
var _dir := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and DisplayServer.get_name() != "headless":
		_dir = args[0]
		DirAccess.make_dir_recursive_absolute(_dir)
	_begin.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _check_clip_caption(art: MenuKeyArt, when: String) -> void:
	var caption := art._caption.get_global_rect()
	var window := get_viewport().get_visible_rect()
	_check(window.encloses(caption) and caption.position.x >= window.size.x * 0.62
		and is_equal_approx(caption.end.x, window.end.x - 24.0),
		"Fight Clips caption %s stays clear of the backing and 24 px from the right edge (%s in %s)" % [when, caption, window])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	var sz := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%dx%d.png" % [file, sz.x, sz.y]))


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(90.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	Display.menu_background = Display.MENU_BG_3D
	MenuSpaceFX.intro_played = true
	# A camera left in the tree that isn't current, like a match's rig still
	# tearing down after Leave Match: the menu must never hand the view to it.
	var stray := Camera3D.new()
	stray.name = "StrayCamera"
	tree.root.add_child(stray)
	stray.clear_current(false)
	tree.change_scene_to_file("res://menu.tscn")
	await _frames(4)
	var menu: MainMenu = tree.current_scene as MainMenu
	_check(menu != null, "the menu opens")
	if menu == null:
		_finish()
		return
	var scene := menu.get_node_or_null("MenuScene") as MenuScene3D
	_check(scene != null, "the menu's default background is the live 3D scene")
	_check(menu.get_node_or_null("KeyArt") == null, "no fight clips load behind the 3D scene")
	if scene == null:
		_finish()
		return
	_check(scene.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the 3D scene ignores the mouse")
	_check(scene.get_index() < menu._menu_center.get_index(), "the 3D scene sits under the menu")
	var first := scene.hero()
	_check(first != null and scene._hero != null, "a featured Voyager stands on the pedestal")
	var caption := scene._caption.text
	_check(caption.begins_with("Featured Voyager") and first != null and first.display_name in caption,
		"the caption names the featured Voyager (%s)" % caption)
	var lower := PackedStringArray()
	for w in caption.split(" "):
		if w != "" and w[0] != w[0].to_upper():
			lower.append(w)
	_check(lower.is_empty(), "the caption is Title Case (%s)" % ", ".join(lower))
	_check(scene._flanks.size() == 2, "two more Voyagers stand behind it")
	var quit := menu.find_child("QuitButton", true, false) as Button
	_check(quit != null and quit.text == "Quit", "the menu has a Quit button")
	if quit != null:
		var box := quit.get_theme_stylebox("normal") as StyleBoxFlat
		_check(box != null and box.bg_color.a > 0.5 and box.border_color.a > 0.5,
			"Quit has the same filled, framed box as the other menu buttons")
		_check(quit.pressed.get_connections().size() > 0, "pressing Quit is wired to quit the game")
	_check(scene._veil.visible, "the 3D scene starts behind a dark veil while its first frames draw")
	await get_tree().create_timer(2.5).timeout
	_check(not scene._veil.visible and scene._world.visible, "the veil fades away and the 3D scene shows")
	_check(get_viewport().get_camera_3d() == scene._cam, "the menu's own camera draws the scene")
	await _shot("menu_3d")
	if DisplayServer.get_name() != "headless":
		# The scene's cost per frame, for comparing with a match.
		var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var objects := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
		var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		print("INFO  menu frame: %d draw calls, %d objects, %d primitives" % [calls, objects, prims])
		_check(calls < 3000, "the 3D menu stays under 3000 draw calls a frame (%d)" % calls)
	scene.next_hero()
	await get_tree().create_timer(MenuScene3D.BEAM_TIME * 2.0 + 0.6).timeout
	_check(scene.hero() != null and scene.hero() != first, "the featured Voyager swaps to another one (%s -> %s)" % [
		first.display_name if first else "none", scene.hero().display_name if scene.hero() else "none"])
	_check(scene._hero_pivot.scale.is_equal_approx(Vector3.ONE), "the new Voyager ends at full size")
	await _shot("menu_3d_next")

	# Settings > Video > Menu Background swaps it live, and the menu stays put.
	var play := menu._play_button
	var before := play.get_global_rect()
	Display.set_menu_background(Display.MENU_BG_CLIPS)
	await _frames(3)
	var art := menu.get_node_or_null("KeyArt") as MenuKeyArt
	_check(art != null, "Fight Clips swaps in the clip background")
	if art != null:
		art.set_process(false)
		var bottom := art.get_child(art._band.get_index() + 1) as TextureRect
		_check(bottom != null and art._clips.size() > 0, "Fight Clips has a bottom shade and a playable clip")
		if bottom != null and art._clips.size() > 0:
			# Headless starts at 64 x 64. Exercise two real menu sizes.
			var original_size := get_window().size
			get_window().size = Vector2i(1280, 720)
			await _frames(3)
			for change in range(1, 5):
				art._next()
				var front := art._front.get_index()
				_check(art._back.get_index() < front and front < art._band.get_index()
					and front < bottom.get_index() and front < art._caption.get_index(),
					"Fight Clips change %d keeps the new clip above the old one and below both shades and the caption" % change)
				await get_tree().create_timer(MenuKeyArt.FADE + 0.1).timeout
				_check_clip_caption(art, "change %d" % change)
			get_window().size = Vector2i(1920, 1080)
			await _frames(3)
			_check_clip_caption(art, "after resize")
			get_window().size = original_size
			await _frames(3)
	_check(not is_instance_valid(scene) or scene.is_queued_for_deletion(), "the 3D scene is freed")
	Display.set_menu_background(Display.MENU_BG_3D)
	await _frames(3)
	scene = menu.get_node_or_null("MenuScene") as MenuScene3D
	_check(scene != null and menu.get_node_or_null("KeyArt") == null, "Live 3D Scene swaps it back")
	_check(play.get_global_rect() == before, "swapping the background never moves the menu")
	if scene != null:
		_check(scene.get_index() < menu._menu_center.get_index(), "the swapped background sits under the menu")
		menu.open_collection()
		await _frames(2)
		_check(not scene._world.visible, "the 3D scene stops drawing behind the Collection")
		_check(get_viewport().get_camera_3d() == null, "no 3D camera draws behind the browser, not even a leftover one")
		# Switching the background while the browser is open starts it hidden.
		Display.set_menu_background(Display.MENU_BG_CLIPS)
		await _frames(2)
		Display.set_menu_background(Display.MENU_BG_3D)
		await _frames(2)
		scene = menu.get_node_or_null("MenuScene") as MenuScene3D
		_check(scene != null and not scene._world.visible, "a 3D scene swapped in behind the browser starts hidden")
		menu.close_collection()
		await _frames(2)
		_check(scene != null and scene._world.visible, "it draws again when the browser closes")
		# Patch Notes and Items are opaque too.
		menu.open_patch_notes()
		await _frames(2)
		_check(scene != null and not scene._world.visible, "the 3D scene stops drawing behind Patch Notes")
		(menu.get_node("PatchNotes") as PatchNotesScreen).close()
		await _frames(2)
		_check(scene != null and scene._world.visible, "it draws again when Patch Notes closes")
		menu.open_profile()
		await _frames(2)
		_check(scene != null and not scene._world.visible, "the 3D scene stops drawing behind the Profile")
		for c in menu.get_children():
			if c is ProfileScreen:
				c.close()
		await _frames(2)
		_check(scene != null and scene._world.visible, "it draws again when the Profile closes")
		# The deck, light column and dust cast no shadows; the far models use lighter detail.
		var casters := PackedStringArray()
		for g in scene._world.get_children():
			if (g is GPUParticles3D or (g is MeshInstance3D and (g.mesh is PlaneMesh or g.material_override is ShaderMaterial))) \
					and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				casters.append(g.name)
		_check(casters.is_empty(), "the deck, light column and dust cast no shadows (%s)" % ", ".join(casters))
		var far_ok := true
		for m in scene._flanks:
			for g in m.find_children("*", "GeometryInstance3D", true, false):
				far_ok = far_ok and is_equal_approx(g.lod_bias, MenuScene3D.FAR_LOD_BIAS)
		_check(far_ok, "the two back Voyagers use lighter mesh detail")

	# The Voyager select pedestal.
	var pedestal := VoyagerPedestal.new()
	pedestal.custom_minimum_size = Vector2(240, 200)
	pedestal.size = Vector2(240, 200)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	layer.add_child(pedestal)
	var voyagers := ChampionSelect.find_champions()
	_check(voyagers.size() > 2, "found Voyagers")
	var a: ChampionData = voyagers[0]
	var b: ChampionData = voyagers[1]
	pedestal.show_voyager(a, Color.ORANGE)
	await _frames(2)
	_check(pedestal.voyager() == a and pedestal.model() != null, "the pedestal stands %s on it" % a.display_name)
	await get_tree().create_timer(VoyagerPedestal.REVEAL_FADE + 0.3).timeout
	_check(pedestal.self_modulate.a == 1.0 and pedestal._viewport.render_target_update_mode == SubViewport.UPDATE_WHEN_PARENT_VISIBLE,
		"the pedestal starts rendering after the first frame and fades in")
	_check(is_equal_approx(pedestal._plinth.scale.y, 1.0), "the pedestal widens but keeps its top under the Voyager's feet")
	_check(pedestal._accent_mats.size() > 0 and pedestal._accent_mats[0].emission == Color.ORANGE, "the pedestal lights up in the class color")
	var old_model := pedestal.model()
	pedestal.show_voyager(b, Color.CYAN)
	await _frames(2)
	_check(pedestal.voyager() == b and pedestal.model() != old_model, "a new pick swaps the model")
	_check(pedestal._accent_mats[0].emission == Color.CYAN, "and relights the pedestal")
	await get_tree().create_timer(1.0).timeout
	await _shot("pedestal")
	pedestal.show_voyager(null)
	_check(pedestal.voyager() == null and pedestal.model() == null, "clearing the pick empties the pedestal")
	_finish()


func _finish() -> void:
	print("menu_scene_3d_smoke: %s" % ("FAIL (%d)" % _failures if _failures > 0 else "PASS"))
	get_tree().quit(1 if _failures > 0 else 0)
