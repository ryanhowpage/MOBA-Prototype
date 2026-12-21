extends Node
## Screenshots of Voyager select with the Reactor tile and the Reactor panel
## open (ui/reactor_panel.gd). Needs a display:
##   godot --path . res://tests/reactor_panel_screenshot.tscn -- /tmp/shots
## Saves reactor_<w>x<h>_<name>.png at 1280x720 and 1920x1080.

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
	var path := _dir.path_join("reactor_%dx%d_%s.png" % [sz.x, sz.y, name])
	get_viewport().get_texture().get_image().save_png(path)
	print("wrote ", path)


func _begin() -> void:
	get_tree().create_timer(120.0).timeout.connect(func() -> void: get_tree().quit(1))
	for sz in SIZES:
		get_window().size = sz
		await _frames(4)
		var select := ChampionSelect.new()
		select.setup = load("res://data/match_setup.tres")
		select.reactor_saves = false
		add_child(select)
		await _shot(sz, "select")
		select.open_reactor()
		var panel: ReactorPanel = select._reactor_panel
		# A Weapons/Systems page with a Module, then the Marksman tab open.
		var p := ReactorPage.recommended("Marksman")
		panel.pages = [{"name": "Kite Page", "page": p}]
		panel._load_slot(0)
		panel._show_group("Marksman")
		await _shot(sz, "panel")
		select.queue_free()
		await _frames(2)
	get_tree().quit(0)
