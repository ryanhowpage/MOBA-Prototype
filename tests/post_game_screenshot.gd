extends Node
## Screenshots the results after a short bot match (needs a display, not
## --headless):
##   godot --path . --resolution 1280x720 res://tests/post_game_screenshot.tscn -- /tmp/shots 5 90 0
## Arguments: output folder, champions per team (default 5), match seconds the
## bots play at 4x speed before the match is ended (default 90), the winning
## team (default 0, the player's). Saves the Summary while it counts and once
## it is done, a new skin's reveal, the scoreboard and Tab held. The account's
## numbers are made up (tests/fixtures don't reach the account service).

var _dir := "user://"
var _size := 5
var _seconds := 90.0
var _winner := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	if args.size() > 1:
		_size = args[1].to_int()
	if args.size() > 2:
		_seconds = args[2].to_float()
	if args.size() > 3:
		_winner = args[3].to_int()
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = _size
	MatchEnding.enabled = false
	get_tree().change_scene_to_file("res://main.tscn")
	while Game.player == null or not Game.world.get("_started"):
		await _frames(1)
	print("match on ", Time.get_ticks_msec())
	# A small picture while nobody looks. Turning rendering off instead stalls
	# the software renderer once there is a lot to upload.
	var window := get_tree().root
	var sharp := window.scaling_3d_scale
	window.scaling_3d_scale = 0.25
	Engine.time_scale = 4.0
	var next := 0.0
	while Game.match_time < _seconds:
		await _frames(1)
		if Game.match_time >= next:
			next += 2.0
			print("match at ", roundi(Game.match_time), " s ", Time.get_ticks_msec())
	print("match played")
	Engine.time_scale = 1.0
	# A match worth looking at, whatever the bots got to.
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for u in Game.units:
		if u is Champion:
			u.kills = rng.randi_range(1, 14)
			u.deaths = rng.randi_range(2, 9)
			u.assists = rng.randi_range(3, 18)
	Game.end_match(_winner)
	await _frames(3)
	window.scaling_3d_scale = sharp
	var pg: PostGameScreen = get_tree().root.find_children("*", "PostGameScreen", true, false)[0]
	if pg.summary != null:
		_pay(pg)
	var tag := "post_game_%dv%d_%d" % [_size, _size, _winner]
	if pg.summary != null:
		pg.summary._t = 1.2
		if pg.summary.stage != null:
			pg.summary.stage._t = 1.2
	await _frames(3)
	await _shot(tag + "_counting.png")
	if pg.summary != null:
		pg.summary._t = 6.0
		pg.summary.skip()
		pg.summary.stage._t = 6.0
		await _frames(3)
		await _shot(tag + ".png")
		pg.open_tab("Scoreboard")
		await _frames(3)
		await _shot(tag + "_scoreboard.png")
		pg.open_tab("Summary")
	Input.action_press("scoreboard")
	await _frames(3)
	await _shot(tag + "_tab.png")
	Input.action_release("scoreboard")
	# A software renderer can hang while the game closes.
	OS.kill(OS.get_process_id())


## What the account service would say about a good match.
func _pay(pg: PostGameScreen) -> void:
	var id := AccountProgress.voyager_id(Game.player.data)
	var skin := ""
	for s in VoyagerSkins.of(id):
		if skin == "" and int(VoyagerSkins.catalog()[s].get("tier", 0)) == 0:
			skin = s
	var state := {"level": 13, "into": 195, "need": 400, "mastery": {"xp": {id: 1805}, "ranks": [200, 800, 1800, 4000, 8000], "skin_rank": 3, "rewards": []},
		"skins": {"all": Array(VoyagerSkins.of(id)), "owned": [skin], "worn": {}, "credits": 500, "season_only": []},
		"season": {"tier_xp": 300, "tiers": 50, "xp": 4230, "tier": 14}}
	pg._xp = {"voyager": id, "xp": 305, "level": 13, "level_before": 12, "keys": 1, "parts": [{"what": "time", "xp": 205}, {"what": "missions", "xp": 100}],
		"mastery": {"xp": 1805, "rank": 3, "rank_before": 2}, "season": {"tier": 14, "tier_before": 13, "rewards": [{"kind": "credits", "credits": 100}]}, "missions": ["Win a match."]}
	pg._xp_phase = "done"
	pg.summary.show_account(pg._xp, state)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
