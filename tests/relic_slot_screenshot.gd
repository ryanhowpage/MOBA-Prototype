extends Node
## Screenshots the relic slot in the item grid (under the ward slot) and the
## relic pick window: empty slot before a win, the pick window with icons,
## a passive relic held, and an active relic on cooldown. Needs a display:
##   godot --path . --resolution 1600x900 res://tests/relic_slot_screenshot.tscn -- /tmp/shots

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
	Game.picked_team_size = 5  # Relay Prime: the Relay gate and relics
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(30)
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	hud._set_help_expanded(false)
	var p = Game.player
	print("map: ", Game.map_id)
	await _frames(5)
	await _shot("relic_slot_empty.png")
	p.relic_choice_pending = true
	p.relic_choice_until = Game.match_time + 15.0
	await _frames(8)
	await _shot("relic_pick_window.png")
	p.order_pick_relic(0)
	await _frames(20)
	await _shot("relic_slot_held.png")
	p.relic = Relics.by_id("gravity_anchor")
	p.relic_tier = 2
	p.relic_ready_at = Game.match_time + 23.0
	await _frames(90)
	await _shot("relic_slot_active_cd.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("saved ", file)
