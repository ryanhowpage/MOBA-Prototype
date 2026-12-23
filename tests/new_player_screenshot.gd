extends Node
## Walks the game the way a brand-new player meets it (core/first_matches.gd)
## and screenshots every stop. Needs a display and an empty user folder:
##   godot --path . --resolution 1600x900 res://tests/new_player_screenshot.tscn -- /tmp/shots menus
## Parts: menus, and match1 to match3 for a match of the plan.
var _dir := "user://"
var _part := "menus"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	if args.size() > 1:
		_part = args[1]
	DirAccess.make_dir_recursive_absolute(_dir)
	_go.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file + ".png"))
	print("saved ", file, " at ", Time.get_ticks_msec() / 1000)


func _find(type: String) -> Node:
	var found := get_tree().root.find_children("*", type, true, false)
	return found[0] if not found.is_empty() else null


func _go() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	if _part == "menus":
		await _menus()
	else:
		await _match(int(_part.trim_prefix("match")))
	get_tree().quit()


func _set_stage(n: int) -> void:
	FirstMatches._save({"first_match": n, "first_match_voyager": "vesper" if n > 1 else ""})


func _open_select(n: int) -> void:
	_set_stage(n)
	FirstMatches.begin()
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)


func _menus() -> void:
	get_tree().change_scene_to_file("res://menu.tscn")
	await _frames(40)
	var menu = get_tree().current_scene
	print("new player's match: ", FirstMatches.stage())
	menu._show_list(menu._play_box)
	await _shot("1_menu")
	_set_stage(3)
	menu._show_list(menu._play_box)
	await _shot("1_menu_match3")
	for n in [1, 2, 3]:
		await _open_select(n)
		await _shot("2_select_match%d" % n)
	Audio.open_settings()
	await _frames(5)
	var tabs := _find("TabContainer") as TabContainer
	for i in tabs.get_tab_count() if tabs != null else 0:
		if tabs.get_tab_title(i) == "Gameplay":
			tabs.current_tab = i
	await _shot("7_settings")


func _match(n: int) -> void:
	_set_stage(n)
	FirstMatches.begin()
	Game.picked_champion = load("res://data/vesper.tres")
	get_tree().change_scene_to_file("res://main.tscn")
	while _find("Hud") == null or Game.offline_loading:
		await _frames(2)
	await _frames(10)
	var hud = _find("Hud")
	var me = Game.player
	if n == 1:
		me.order_level_ability("Q")
		await _frames(8)
	await _shot("3_match%d_start" % n)
	hud._shop.show()
	await _shot("4_shop_match%d" % n)
	hud._shop.hide()
	while me.level < 10:
		me.gain_xp(200)
	for k in ["W", "E", "Q", "W", "R", "E", "Q", "W"]:
		me.order_level_ability(k)
	me.relic_choice_pending = true
	me.relic_choice_until = Game.match_time + 20
	await _frames(8)
	print("talents ", me.talent_picks, " relic ", me.relic)
	await _shot("5_picks_match%d" % n)
	me.relic_choice_pending = false
	me.cs = 41
	Game.end_match(me.team)
	await _frames(10)
	await _shot("6_results_match%d" % n)
	print("next match: ", FirstMatches.stage())
