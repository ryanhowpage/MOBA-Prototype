extends Node
## Checks and screenshots the champion hover card (ui/champion_hover_card.gd)
## on both champion select screens. Needs a display, not --headless:
##   godot --path . res://tests/hover_preview_screenshot.tscn -- /tmp/shots
## Opens Single player, hovers a few cards and scrolls through abilities, then
## hosts a game (port 7802), starts the draft and does the same there. Saves
## select_*.png and draft_*.png into the folder given, prints PASS/FAIL lines
## and exits with code 1 if anything failed.

const PORT := 7802

var _dir := "user://"
var _failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(120.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	tree.change_scene_to_file("res://menu.tscn")
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _until(cond: Callable, timeout: float) -> bool:
	var t := 0.0
	while not cond.call() and t < timeout:
		await _wait(0.1)
		t += 0.1
	return cond.call()


func _finish() -> void:
	var net := get_tree().root.get_node_or_null("DedicatedServer")
	if net != null:
		net.stop_local_server()
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _shot(file: String) -> void:
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
	print("wrote ", _dir.path_join(file))


func _move_mouse(at: Vector2) -> void:
	get_viewport().warp_mouse(at)
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	Input.parse_input_event(ev)
	await _wait(0.6)


func _wheel(down: bool, shift := false) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
	ev.shift_pressed = shift
	ev.pressed = true
	ev.position = get_viewport().get_mouse_position()
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	var up := ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _wait(0.2)


func _find(n: Node, type_name: String) -> Node:
	for c in n.find_children("*", type_name, true, false):
		return c
	return null


func _run() -> void:
	await _wait(0.5)
	var menu = get_tree().current_scene
	_check(menu is MainMenu, "the game opens on the main menu")
	if not menu is MainMenu:
		_finish()
		return

	# 1. Single player champion select.
	menu._on_single_player()
	var opened: bool = await _until(func() -> bool: return _find(get_tree().root, "ChampionSelect") != null, 5.0)
	_check(opened, "Single player opens Voyager select")
	if opened:
		var sel: ChampionSelect = _find(get_tree().root, "ChampionSelect")
		await _wait(0.5)
		var hc: ChampionHoverCard = sel._hover_card
		_check(not hc.visible, "no hover card before hovering")
		await _move_mouse(sel._cards[0].get_global_rect().get_center())
		_check(hc.visible and hc.champion() == sel._champions[0], "hovering the first card shows %s" % sel._champions[0].display_name)
		_check(hc.preview._model != null, "the hover card has a 3D model")
		await _shot("select_hover_first.png")
		var right: int = mini(7, sel._cards.size() - 1)
		await _move_mouse(sel._cards[right].get_global_rect().get_center())
		_check(hc.champion() == sel._champions[right], "moving to another card switches the hover card")
		_check(hc.get_global_rect().end.x <= get_viewport().get_visible_rect().size.x, "the hover card stays on screen at the right edge")
		await _shot("select_hover_right_edge.png")
		var mid: int = mini(10, sel._cards.size() - 1)
		await _move_mouse(sel._cards[mid].get_global_rect().get_center())
		_check(hc._slot == 0 and hc._ability_title.text.begins_with("Passive"), "the hover card starts on the passive")
		await _shot("select_hover_passive.png")
		await _wheel(true, true)
		_check(hc._ability_title.text.begins_with("Q "), "Shift + scrolling down shows Q")
		await _wheel(true, true)
		await _wheel(true, true)
		await _wheel(true, true)
		_check(hc._ability_title.text.begins_with("R "), "scrolling to the end shows R")
		await _shot("select_hover_scrolled_r.png")
		await _wheel(true, true)
		_check(hc._ability_title.text.begins_with("Passive"), "scrolling past R wraps to the passive")
		await _wheel(false, true)
		_check(hc._ability_title.text.begins_with("R "), "scrolling up goes back")
		var before: int = sel._grid_scroll.scroll_vertical
		# The grid may fit the window with no scrolling at all; then the
		# wheel just must not page the hover card.
		var can_scroll: bool = sel._grid_scroll.get_v_scroll_bar().max_value > sel._grid_scroll.size.y + 1.0
		await _wheel(true)
		_check((sel._grid_scroll.scroll_vertical > before or not can_scroll) and hc._ability_title.text.begins_with("R "), "the plain wheel scrolls the Voyager window, not the hover card")
		await _move_mouse(Vector2(5, 5))
		_check(not hc.visible, "moving off the cards hides the hover card")


	# 2. Online draft.
	get_tree().change_scene_to_file("res://menu.tscn")
	await _wait(0.5)
	menu = get_tree().current_scene
	menu._show_join()
	menu._port.value = PORT
	menu._on_host()
	var net: DedicatedServer = DedicatedServer.instance(get_tree())
	var in_lobby: bool = await _until(func() -> bool: return get_tree().current_scene is LobbyScreen, 15.0)
	_check(in_lobby, "hosting opens the lobby")
	if not in_lobby:
		_finish()
		return
	await _wait(0.5)
	net.send_ready(true)
	net.send_start()
	var lobby: LobbyScreen = get_tree().current_scene
	var drafting: bool = await _until(func() -> bool: return lobby._phase() == DedicatedServer.PHASE_DRAFT and lobby._scroll.is_visible_in_tree(), 20.0)
	_check(drafting, "the draft starts")
	if drafting:
		await _wait(0.5)
		var path: String = lobby._cards.keys()[8]
		await _move_mouse(lobby._cards[path].get_global_rect().get_center())
		_check(lobby._hover_card.visible and lobby._hover_card.champion().resource_path == path, "hovering a draft card shows the hover card")
		await _shot("draft_hover.png")
		await _wheel(true)
		await _wheel(true)
		_check(lobby._hover_card._ability_title.text.begins_with("W "), "scrolling in the draft steps through abilities")
		await _shot("draft_hover_scrolled.png")
		var last: String = lobby._cards.keys()[5]
		await _move_mouse(lobby._cards[last].get_global_rect().get_center())
		await _shot("draft_hover_right_column.png")
	_finish()
