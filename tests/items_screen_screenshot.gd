extends Node
## Screenshots the main menu's Items And Builds screen (ui/items_screen.gd) at
## 1280x720 and 1920x1080, the Voyager picker, a recommended build and the filters. Needs a
## display, not --headless:
##   godot --path . res://tests/items_screen_screenshot.tscn -- /tmp/shots
## Saves items_*.png into the folder given and quits.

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
	var menu = get_tree().current_scene
	for size in SIZES:
		get_tree().root.size = size
		DisplayServer.window_set_size(size)
		await _wait(0.6)
		var tag := "%dx%d" % [size.x, size.y]
		var items := ItemsScreen.new()
		menu.add_child(items)
		await _wait(0.8)
		await _shot("items_%s_open.png" % tag)
		items.open_picker()
		await _wait(0.3)
		await _shot("items_%s_picker.png" % tag)
		items._picker.visible = false
		# Load the first recommended path of the selected Voyager.
		items._on_start_picked(1)
		await _wait(0.4)
		items._active_row = 2
		items.select_item(Shop.get_item("last_stand_aegis"))
		items._refresh_build()
		await _wait(0.2)
		await _shot("items_%s_build.png" % tag)
		items.set_class_tab("all")
		items.set_stat_tab("nrg")
		await _wait(0.2)
		await _shot("items_%s_filters.png" % tag)
		items.queue_free()
		await _wait(0.2)
	get_tree().quit()
