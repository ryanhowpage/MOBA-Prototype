extends Node
## Screenshots of the Draft Tool's three tabs and a finished Watch AI Vs AI draft (ui/draft_tool.gd). Needs a display:
##   godot --path . res://tests/draft_tool_screenshot.tscn -- /tmp/shots
## Saves draft_tool_<w>x<h>_<tab>.png at 1280x720 and 1920x1080.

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
	var path := _dir.path_join("draft_tool_%dx%d_%s.png" % [sz.x, sz.y, name])
	get_viewport().get_texture().get_image().save_png(path)
	print("wrote ", path)


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(240.0).timeout.connect(func() -> void: tree.quit(1))
	tree.change_scene_to_file("res://menu.tscn")
	await _frames(10)
	var menu = tree.current_scene
	var store := DraftToolStore.new("user://draft_tool_screenshot.json")
	var tool := DraftTool.new(store)
	menu._cover_with(tool)
	await _frames(4)
	var plan := ["kite", "vesper", "summit", "beepis", "vigil", "spall", "null", "payload", "chorus", "lagrange", "lumen", "monolith", "flashpoint"]
	for id in plan:
		if store.by_id.has(id):
			tool.plan_place(id)
	tool.planner.hover = "corvid"
	tool._plan_name.text = "Vs Poke Comps"
	tool._plan_notes.text = "Ban their engage first; save Corvid for Ban 4 if they show Payload."
	tool.tier_new()
	var list := tool._tier_list
	tool.tier_place("corvid", 0, 2)
	tool.tier_use_for_ai()
	tool.show_tab(2)
	tool._mock_timers.button_pressed = false
	for i in 11:
		var s: Dictionary = tool.mock.steps[tool.mock_step]
		if s.team == tool.player_team:
			var free := tool.mock.free_ids(s.team, not s.ban)
			tool.mock_hover(free[i * 5 % free.size()])
			tool.lock_in()
		else:
			tool.ai_lock()
	tool._ai_wait = 9999.0
	tool._think_refresh()
	for sz in SIZES:
		get_window().size = sz
		await _frames(10)
		tool.show_tab(0)
		await _shot(sz, "1_planner")
		tool.show_tab(1)
		tool._tier_list = list
		tool._refresh_tiers()
		await _shot(sz, "2_tiers")
		tool.show_tab(2)
		tool._ai_wait = 9999.0
		await _shot(sz, "3_mock")
	# Watch AI Vs AI, finished, with Play This Draft.
	tool.set_mock_side(DraftToolStore.format_teams(tool.mock.format))
	tool.set_watch_list(0, list)
	tool.set_watch_style(1, "counter")
	while tool.mock_step < tool.mock.steps.size():
		tool.ai_lock()
	for sz in SIZES:
		get_window().size = sz
		await _frames(10)
		await _shot(sz, "4_watch_done")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://draft_tool_screenshot.json"))
	tree.quit(0)
