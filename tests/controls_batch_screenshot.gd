extends Node
## Screenshots for the Dec 20 controls batch (needs a display, not --headless):
##   godot --path . --resolution 1600x900 res://tests/controls_batch_screenshot.tscn -- /tmp/shots
## Saves controls_aim.png (a Normal Cast aim at the cursor, portraits on the
## minimap), controls_minimap_left.png (the minimap at 130% on the left),
## controls_settings_controls.png and controls_settings_gameplay.png.

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	Display.settings_path = "user://controls_batch_screenshot.cfg"
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(40)
	var pc: PlayerController = get_tree().root.find_children("*", "PlayerController", true, false)[0]
	var me = Game.player
	var size := get_viewport().get_visible_rect().size
	var key := ""
	for k in ["Q", "W", "E"]:
		me.ranks[k] = 1
		me.cooldowns[k] = 0.0
		me.mana = me.max_mana
		if key == "" and CastAim.wants_aim(me, k):
			key = k
	if key != "":
		Display.set_cast_mode(key, Display.CAST_NORMAL)
		pc._mouse_pos = size * Vector2(0.72, 0.35)
		get_viewport().warp_mouse(pc._mouse_pos)
		pc._ability_key(key)
		await _frames(10)
	await _shot("controls_aim.png")
	pc.aim().cancel()
	Display.set_minimap_scale(130)
	Display.set_minimap_side("left")
	await _frames(10)
	await _shot("controls_minimap_left.png")
	Display.set_minimap_side("right")
	Display.set_minimap_scale(100)
	Audio.open_settings()
	await _frames(5)
	var panel = Audio._settings_panel
	panel._tabs.current_tab = 3
	await _frames(5)
	await _shot("controls_settings_controls.png")
	panel._tabs.current_tab = 2
	await _frames(5)
	var page := panel._tabs.get_current_tab_control() as ScrollContainer
	if page != null:
		page.scroll_vertical = 10000
	await _frames(5)
	await _shot("controls_settings_gameplay.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
