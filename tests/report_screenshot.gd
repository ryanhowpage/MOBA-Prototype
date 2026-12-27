extends Node
## Pictures of Report A Player with made-up players, no service needed: the
## flags on the scoreboard, the report window in a match and the flags after
## it. Needs a display, not --headless:
##   godot --path . --resolution 1600x900 res://tests/report_screenshot.tscn -- /tmp/shots

const Service := preload("res://tests/fixtures/accounts/friends_service.gd")
const Account := preload("res://tests/voyager_unlock_screenshot.gd")
const NAMES := ["Ryan", "MoonRat", "Juniper", "Okto", "Bex", "NovaKid", "Halcyon", "Tarn", "Pixel Pete", "Wrenfield"]
## Match seconds the bots play first, at 8x speed with the 3D view off.
const WARM_UP := 45.0

var _dir := "user://"
var _service := Service.new()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_start.call_deferred()


func _start() -> void:
	Account.sign_in()
	Social.stand_in = _service.answer
	Social.begin()
	Social.set_process(false)
	get_tree().current_scene = null
	Game.picked_champion = load("res://data/match_setup.tres").blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	get_viewport().disable_3d = true
	Engine.time_scale = 8.0
	while Game.match_time < WARM_UP:
		await _frames(2)
	Engine.time_scale = 1.0
	get_viewport().disable_3d = false
	var players := []
	for t in Game.teams():
		players.append_array(Game.units.filter(func(u) -> bool: return is_instance_valid(u) and u.is_champion and u.team == t))
	var people := {}
	for i in players.size():
		players[i].player_name = NAMES[i]
		players[i].gold += 350 + i * 217
		players[i].set_meta("net_id", i)
		people[i] = ["a_%d" % i, NAMES[i]]
	# Someone who left: a bot plays on.
	players[7].player_name = ""
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
	Reports.known = {"match": "m", "people": people}
	Reports.sent = {"a_3": true}
	Input.action_press("scoreboard")
	hud.set_process(false)
	hud._scores.visible = true
	hud._scores.reporting = true
	await _frames(5)
	await _shot("scoreboard")
	hud._scores.visible = false
	Input.action_release("scoreboard")
	Social.open_report({"id": "a_5", "name": "NovaKid", "voyager": players[5].data, "team": players[5].team, "match": "m"})
	await _frames(3)
	Social._report.find_child("Reason_chat", true, false).button_pressed = true
	Social._report._note.text = "Insulted our whole team in all chat after the first fight."
	await _frames(3)
	await _shot("window")
	Social.close_report()
	Game.end_match(Game.TEAM_BLUE)
	await _frames(4)
	var pg := hud._post_game
	for r: Dictionary in pg.rows:
		for u in players:
			if u.get_meta("net_id", u.get_instance_id()) == r.id:
				r.player = Reports.player_of(u)
				r.person = Reports.person_on(u)
				r.left = u.player_name == ""
	pg.reporting = true
	pg.set_rows(pg.rows)
	await _frames(4)
	await _shot("post_game")
	get_tree().quit()


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join("report_%s.png" % file))
	print("saved ", file)
