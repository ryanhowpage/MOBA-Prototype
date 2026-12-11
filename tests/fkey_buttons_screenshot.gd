extends Node
## Screenshots the clickable replacements for the old F keys: the HUD corner
## buttons (Menu, Controls, Send Note), the in-match Settings panel with its
## Change Voyager / Controls / Send Note row, and the single player post-game
## buttons. Needs a display:
##   godot --path . --resolution 1600x900 res://tests/fkey_buttons_screenshot.tscn -- /tmp/shots

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(30)
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	hud._note_button.visible = true  # as in the DEV client
	hud._set_help_expanded(false)
	await _frames(5)
	await _shot("fkey_hud_folded.png")
	hud._controls_button.pressed.emit()
	await _frames(5)
	await _shot("fkey_hud_controls_open.png")
	hud._menu_button.pressed.emit()
	await _frames(5)
	await _shot("fkey_settings_menu.png")
	Audio.toggle_settings()
	await _frames(3)
	Game.match_ended.emit(Game.TEAM_BLUE)
	await _frames(10)
	await _shot("fkey_post_game.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("saved ", file)
