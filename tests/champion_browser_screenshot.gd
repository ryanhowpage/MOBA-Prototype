extends Node
## Screenshots the main menu and the Collection's Voyagers tab (ui/champion_browser.gd)
## at 1280x720 and 1920x1080. Needs a display, not --headless:
##   godot --path . res://tests/champion_browser_screenshot.tscn -- /tmp/shots
## Saves browser_*.png into the folder given and quits.

const SIZES := [Vector2i(1280, 720), Vector2i(1920, 1080)]

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.change_scene_to_file("res://menu.tscn")
	_run()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(file: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("wrote ", _dir.path_join(file))


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	await _wait(0.5)
	var menu: MainMenu = get_tree().current_scene
	for size in SIZES:
		get_tree().root.size = size
		DisplayServer.window_set_size(size)
		await _wait(0.6)
		var tag := "%dx%d" % [size.x, size.y]
		menu.close_collection()
		await _shot("browser_%s_menu.png" % tag)
		menu.open_collection()
		var br: ChampionBrowser = menu._collection.page(CollectionScreen.VOYAGERS)
		var picks := [["Beepis", 1], ["Ballast", 0], ["Corona", 5], ["Null", 2]]
		await _wait(0.8)
		await _shot("browser_%s_wall.png" % tag)
		br.show_page()
		for p in picks:
			for i in br.champions().size():
				if br.champions()[i].display_name == p[0]:
					br.select(i)
			br._show_slot(p[1])
			await _wait(1.2)
			await _shot("browser_%s_%s.png" % [tag, p[0].to_lower()])
		for tab in ["Talents", "Bonds"]:
			br.show_tab(tab)
			await _wait(0.3)
			await _shot("browser_%s_tab_%s.png" % [tag, tab.to_lower()])
		br.show_tab("Abilities")
	get_tree().quit(0)
