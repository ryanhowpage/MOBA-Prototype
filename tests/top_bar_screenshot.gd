extends Node
## Screenshots the top bar and the talent and stat pickers mid-match (needs a
## display, not --headless):
##   godot --path . --resolution 1600x900 --audio-driver Dummy res://tests/top_bar_screenshot.tscn -- /tmp/shots [mode] [voyager]
## `mode` is 5v5 (default), 3v3v3 or spire; `voyager` is a data file name. Saves <mode>_<w>x<h>_talent.png,
## _stat.png (leftover skill points), _names.png (tournament team names) and
## _spectator.png (the bar without portraits, as spectators see it).

var _dir := "user://"
var _mode := "5v5"
var _voyager := "beepis"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	if args.size() > 1:
		_mode = args[1]
	if args.size() > 2:
		_voyager = args[2]
	_start.call_deferred()


func _start() -> void:
	# Keep this node alive through the scene change.
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = load("res://data/%s.tres" % _voyager)
	setup.mode = MatchSetup.Mode.THREE_TEAMS if _mode == "3v3v3" else MatchSetup.Mode.CLASSIC
	if _mode == "spire":
		Game.picked_map = MatchSetup.MAP_SPIRE
	Game.picked_team_size = {"5v5": 5, "3v3v3": 3, "spire": 1}[_mode]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	# A match in progress: uneven kills and gold, a few dead, some towers down.
	Game.match_time = 1122.0
	var i := 0
	var lost := {0: 2, 1: 4, 2: 1}
	for u in Game.units.duplicate():
		if not is_instance_valid(u):
			continue
		if u.is_champion:
			u.kills = (i * 3) % 7 + (2 if u.team == Game.TEAM_BLUE else 0)
			u.gold += 5350 + i * 217 + (2800 if u.team == Game.TEAM_BLUE else 0)
			if u != Game.player and i % 4 == 2:
				u.alive = false
				u.respawn_left = 8.0 + i * 3.0
			i += 1
	await _frames(3)
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Tower and lost.get(u.team, 0) > 0:
			lost[u.team] -= 1
			Game.units.erase(u)
	var me = Game.player
	me.level = 15
	me.skill_points = 2
	for k in me.ability_order:
		me.ranks[k] = 5 if k != "R" else 2
	await _frames(8)
	var vs := get_viewport().get_visible_rect().size
	var tag := "%s_%dx%d" % [_mode, int(vs.x), int(vs.y)]
	await _shot(tag + "_talent.png")
	for t in me.talent_tiers():
		me.talent_picks[t.level] = 0
	me.stat_point_picks = {"damage": 2, "haste": 1}
	await _frames(8)
	await _shot(tag + "_stat.png")
	Game.team_labels = ["Orbital Kings", "Red Giants", "Verdant Nine"]
	await _frames(5)
	await _shot(tag + "_names.png")
	for bar in get_tree().root.find_children("*", "TopBar", true, false):
		bar.roster = false
	await _frames(5)
	await _shot(tag + "_spectator.png")
	get_tree().quit()


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_dir.path_join(file))
	print("saved ", file)
