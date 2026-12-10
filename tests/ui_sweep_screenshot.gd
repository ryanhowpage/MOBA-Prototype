extends Node
## Screenshots every main menu screen for a UI polish sweep. Needs a display:
##   godot --path . res://tests/ui_sweep_screenshot.tscn -- /tmp/shots
## Saves sweep_<w>x<h>_<screen>.png at 1280x720 and 1920x1080.

const SIZES := [Vector2i(1280, 720), Vector2i(1920, 1080)]
var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_begin.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(sz: Vector2i, name: String) -> void:
	await _frames(6)
	for i in 3:
		await RenderingServer.frame_post_draw
	var path := _dir.path_join("sweep_%dx%d_%s.png" % [sz.x, sz.y, name])
	get_viewport().get_texture().get_image().save_png(path)
	print("wrote ", path)


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(240.0).timeout.connect(func() -> void: tree.quit(1))
	tree.change_scene_to_file("res://menu.tscn")
	await _frames(10)
	for sz in SIZES:
		get_window().size = sz
		await _frames(10)
		var menu = tree.current_scene
		menu._show_main()
		await _shot(sz, "01_main")
		menu._show_list(menu._play_box)
		await _shot(sz, "02_play")
		menu._show_single_maps()
		await _shot(sz, "03_single_maps")
		menu._single_map.hide()
		menu._show_list(menu._collection_box)
		await _shot(sz, "04_collection")
		menu._show_main()
		menu._show_list(menu._play_box)
		menu._show_join()
		await _shot(sz, "05_online")
		menu._direct_toggle.button_pressed = true
		await _shot(sz, "06_online_direct")
		menu._direct_toggle.button_pressed = false
		menu._show_replays()
		await _shot(sz, "07_replays")
		await _shot(sz, "07b_replays_scrolled")
		menu._show_join()
		menu._leave_join()
		menu._show_main()
		await _shot(sz, "07c_main_after_replays")
		menu.open_champions()
		await _frames(20)
		await _shot(sz, "08_voyagers")
		menu.close_champions()
		var items := ItemsScreen.new()
		menu.add_child(items)
		await _frames(20)
		await _shot(sz, "09_items")
		items.queue_free()
		menu.open_patch_notes()
		await _frames(20)
		await _shot(sz, "10_patch_notes")
		var pn = menu.get_node_or_null("PatchNotes")
		if pn: pn.close()
		menu._open_feedback()
		await _frames(10)
		await _shot(sz, "11_feedback")
		var fb = menu.get_node_or_null("FeedbackForm")
		if fb: fb.close()
		await _frames(4)
		Audio.open_settings()
		await _frames(6)
		var panel = Audio._settings_panel
		for t in panel._tabs.get_tab_count():
			panel._tabs.current_tab = t
			await _shot(sz, "12_settings_%d" % t)
		var kb = panel.open_keybinds()
		await _shot(sz, "13_keybinds")
		if kb: kb.queue_free()
		panel.set_open(false)
		await _frames(4)
	tree.quit(0)
