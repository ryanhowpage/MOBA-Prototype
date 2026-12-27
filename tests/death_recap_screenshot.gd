extends Node
## Screenshots the Death Recap mid-match (needs a display, not --headless):
##   godot --path . --resolution 1600x900 --audio-driver Dummy res://tests/death_recap_screenshot.tscn -- /tmp/shots [5v5|3v3v3]
## Saves <mode>_<w>x<h>_strip.png, _full.png and _crowded.png at each of SIZES
## (the window is resized between shots).

const SIZES := [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(1024, 768)]

var _dir := "user://"
var _mode := "5v5"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	if args.size() > 1:
		_mode = args[1]
	_start.call_deferred()


func _hit(me, foe, from, amount: float, kind: int, times := 1) -> void:
	for i in times:
		me.recap.note(foe, me, amount / times, kind, from)


func _start() -> void:
	# Keep this node alive through the scene change.
	get_tree().current_scene = null
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS if _mode == "3v3v3" else MatchSetup.Mode.CLASSIC
	Game.picked_champion = load("res://data/beepis.tres")
	Game.picked_team_size = 3 if _mode == "3v3v3" else 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	Game.match_time = 1122.0
	var me = Game.player
	me.level = 9
	for k in me.ability_order:
		me.ranks[k] = 3
	me.skill_points = 0
	me.stat_point_picks = {"damage": 5, "haste": 5}
	var foes: Array = Game.units.filter(func(u): return u.is_champion and u.team != me.team)
	me.recap.clear()
	Game.match_time = 1115.0
	var a = foes[0]
	_hit(me, a, a.abilities.R, 604, 1)
	_hit(me, a, a.abilities.W, 271, 1)
	_hit(me, a, a.abilities.Q, 214, 1, 2)
	_hit(me, a, a.data.passive, 93, 1)
	Game.match_time = 1122.2
	_hit(me, foes[2], foes[2].abilities.W, 212, 1, 4)
	_hit(me, foes[-1], foes[-1].abilities.Q, 288, 0, 3)
	_hit(me, foes[-1], "attack", 144, 0, 2)
	_hit(me, foes[-1], Shop.get_item("harmonic_conduit"), 61, 1, 2)
	var tower = Game.units.filter(func(u): return u is Tower and u.team != me.team)[0]
	_hit(me, tower, null, 132, 0)
	_hit(me, a, a.abilities.Q, 30, 1)
	me.die(a)
	for size in SIZES:
		get_window().size = size
		await _shoot(me, "strip")
		_hud().toggle_death_recap()
		await _shoot(me, "full")
		_hud().toggle_death_recap()
	for foe in foes:
		for key in ["Q", "W", "E", "R"]:
			_hit(me, foe, foe.abilities[key], 150 + 37 * foe.unit_name.length(), foes.find(foe) % 3, 3)
		_hit(me, foe, "attack", 120, 0, 2)
	_hit(me, Game.units.filter(func(u): return u is Minion or u is Tower)[0], null, 88, 0, 4)
	me.last_recap = me.recap.build(foes[1])
	_hud().toggle_death_recap()
	for size in SIZES:
		get_window().size = size
		await _shoot(me, "crowded")
	get_tree().quit()


func _hud() -> Hud:
	return get_tree().root.find_children("*", "Hud", true, false)[0]


func _frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


func _shoot(me, what: String) -> void:
	for k in 4:
		me.alive = false
		me.respawn_left = 31.0
		await _frames(1)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var file := "%s_%dx%d_%s.png" % [_mode, img.get_width(), img.get_height(), what]
	img.save_png(_dir.path_join(file))
	print("saved ", file, " shown ", _hud()._death_recap.visible)
