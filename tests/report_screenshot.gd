extends Node
const NAMES := ["Ryan", "MoonRat", "Juniper", "Okto", "Bex", "NovaKid", "Halcyon", "Tarn", "Pixel Pete", "Wrenfield"]
var _dir := "/tmp/shots"

func _ready() -> void:
	_start.call_deferred()

func _start() -> void:
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	get_viewport().disable_3d = true
	Engine.time_scale = 8.0
	while Game.match_time < 45.0:
		await _frames(2)
	Engine.time_scale = 1.0
	get_viewport().disable_3d = false
	get_viewport().scaling_3d_scale = 0.6
	var i := 0
	var enemy = null
	for t in Game.teams():
		for u in Game.units:
			if is_instance_valid(u) and u.is_champion and u.team == t:
				u.player_name = NAMES[i]
				u.gold += 350 + i * 217
				if i == 5: enemy = u
				i += 1
	var hud = get_tree().root.find_children("*", "Hud", true, false)
	if hud.is_empty():
		print("no hud")
		get_tree().quit(1)
		return
	hud = hud[0]
	Input.action_press("scoreboard")
	hud._scores.mock_hover = "NovaKid"
	hud._scores.mock_done = "Okto"
	await _frames(4)
	await _shot("1-scoreboard.png")
	Input.action_release("scoreboard")
	var w := ReportWindow.new({"name": "NovaKid", "voyager": enemy.data, "team": enemy.team})
	hud.add_child(w)
	await _frames(3)
	w.reset_size()
	w.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	w.find_child("Reason_chat", true, false).button_pressed = true
	w._note.text = "Insulted our whole team in all chat after the first fight."
	w._block.button_pressed = true
	await _frames(4)
	await _shot("2-report-in-match.png")
	w.queue_free()
	Game.end_match(Game.TEAM_BLUE)
	await _frames(4)
	hud._post_game.mock_hover = "NovaKid"
	hud._post_game.mock_done = "Okto"
	await _frames(4)
	await _shot("3-after-match.png")
	get_tree().quit()

func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("saved ", file)
