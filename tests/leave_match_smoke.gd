extends Node
## Headless test for Esc in a match and leaving it (ui/audio_settings.gd,
## ui/leave_prompt.gd):
##   godot --headless --path . res://tests/leave_match_smoke.tscn
## Add `-- --port=N` with a server running to check the same online:
##   godot --headless --path . res://net/server.tscn -- --port=N --quick-draft &
## Checks, offline and online: Esc opens Settings and Esc or Resume closes
## it; Settings has Resume, Leave Match and Quit To Desktop in a match (not on
## the menu); Esc closes the shop or cancels attack-move before it opens
## Settings (offline); when the main menu can't be loaded
## (the game's files were replaced mid-match), Leave Match keeps you in the
## match (still connected online, so you can keep playing) and the box says
## why, hides Leave Match and offers Quit to Desktop; clicking Leave Match
## normally goes back to the main menu (online: disconnected).
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _net: DedicatedServer


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().root.size = Vector2i(1600, 900)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	# Headless runs skip the Settings panel; make one like the game does.
	if Audio._settings_panel == null:
		Audio._settings_panel = load("res://ui/audio_settings.gd").new()
		Audio.add_child(Audio._settings_panel)
	var port := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	await _run_offline()
	if port > 0:
		await _run_online(port)
	_finish()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(1)


func _click(b: Button) -> void:
	var c := b.get_global_rect().get_center()
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = c
		e.global_position = c
		e.button_mask = 1 if pressed else 0
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await _frames(1)


func _prompt(world: Node) -> LeavePrompt:
	if world == null or not is_instance_valid(world):
		return null
	for c in world.get_children():
		if c is LeavePrompt and not c.is_queued_for_deletion():
			return c
	return null


func _find_hud(world: Node) -> Hud:
	for c in world.get_children():
		if c is Hud:
			return c
	return null


func _find_controller(world: Node) -> PlayerController:
	for c in world.get_children():
		if c is PlayerController:
			return c
	return null


func _scene() -> String:
	var s = get_tree().current_scene
	return s.scene_file_path if s != null else ""


func _settings() -> AudioSettings:
	return Audio._settings_panel


## Opens Settings with Esc (if needed) and returns its button `node_name`.
func _settings_button(node_name: String) -> Button:
	if not _settings().is_open():
		await _key(KEY_ESCAPE)
	await _frames(2)
	return _settings().find_child(node_name, true, false)


## Esc in `world`: Settings and its Match row (Resume, Leave Match, Quit To
## Desktop), closing panels first, a failed leave, then a real one.
func _exercise(world: Node, label: String) -> void:
	await _key(KEY_ESCAPE)
	await _frames(2)
	_check(_settings().is_open() and _prompt(world) == null, "%s: Esc opens Settings" % label)
	if label == "offline":
		var hud := _find_hud(world)
		var before = Game.player.move_target
		await _key(KEY_P)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.position = Vector2(100, 400)
		click.pressed = true
		get_viewport().push_input(click, true)
		click.pressed = false
		get_viewport().push_input(click, true)
		await _frames(1)
		_check(not hud._shop.visible and Game.player.move_target == before, "Settings blocks shop and move orders")
		var window := get_window()
		var old_size := window.size
		var old_scale := window.content_scale_factor
		window.size = Vector2i(1280, 720)
		window.content_scale_factor = 1.3
		await _frames(3)
		var viewport_rect := get_viewport().get_visible_rect()
		_check(viewport_rect.encloses(hud._shop.get_global_rect()), "Shop fits at 130 percent")
		hud._scores.visible = true
		hud._scores._process(0)
		_check(viewport_rect.encloses(hud._scores.get_global_rect()), "Scoreboard fits at 130 percent")
		hud._scores.visible = false
		window.content_scale_factor = old_scale
		window.size = old_size
		await _frames(2)
	var resume: Button = _settings().find_child("SettingsResume", true, false)
	var lb: Button = _settings().find_child("SettingsLeaveMatch", true, false)
	var qb: Button = _settings().find_child("SettingsQuitToDesktop", true, false)
	_check(resume != null and lb != null and qb != null and resume.is_visible_in_tree() \
		and lb.is_visible_in_tree() and qb.is_visible_in_tree(), "%s: Settings has Resume, Leave Match and Quit To Desktop" % label)
	_check(lb != null and lb.tooltip_text.begins_with("Back to the main menu"), "%s: Leave Match says what leaving does (%s)" % [label, lb.tooltip_text if lb != null else ""])
	await _key(KEY_ESCAPE)
	await _frames(1)
	_check(not _settings().is_open(), "%s: Esc closes Settings" % label)
	await _click(await _settings_button("SettingsResume"))
	await _frames(1)
	_check(not _settings().is_open(), "%s: Resume closes Settings" % label)

	var hud := _find_hud(world)
	if hud != null and label == "offline":
		hud._shop.show()
		await _key(KEY_ESCAPE)
		await _frames(1)
		_check(not hud._shop.visible and not _settings().is_open(), "%s: Esc closes the shop first, without opening Settings" % label)
		var pc := _find_controller(world)
		if pc != null:
			pc._awaiting_attack_move = true
			await _key(KEY_ESCAPE)
			await _frames(1)
			_check(not pc._awaiting_attack_move and not _settings().is_open(), "%s: Esc cancels attack-move first" % label)

	# The build changed on disk: the menu can't be loaded.
	LeavePrompt.menu_path = "res://missing_menu_for_test.tscn"
	await _click(await _settings_button("SettingsLeaveMatch"))
	await _frames(5)
	_check(is_instance_valid(world) and get_tree().current_scene == world, "%s: a menu that won't load keeps you in the match" % label)
	var p := _prompt(world)
	_check(p != null and not (p.find_child("LeaveMatch", true, false) as Button).visible \
		and (p.find_child("QuitToDesktop", true, false) as Button).visible \
		and p.find_child("Stay", true, false) != null \
		and "Quit To Desktop" in p._label.text, "%s: a box says why and offers Quit To Desktop and Stay" % label)
	if _net != null:
		_check(_net.is_client(), "%s: you are still connected, so you can keep playing" % label)
	if p != null:
		await _key(KEY_ESCAPE)
		await _frames(1)
		_check(_prompt(world) == null, "%s: Esc closes that box" % label)
	LeavePrompt.menu_path = "res://menu.tscn"

	# Register a material even if the headless run skipped terrain visuals.
	var fog_material := ShaderMaterial.new()
	FogOverlay.tinted.append(fog_material)
	# Observe the first live menu frame, while the old match may still exist.
	# A check after the usual half-second wait can miss stale groups and UI.
	var old_hud: WeakRef = weakref(_find_hud(world))
	CouplerFx.ensure_drawer()
	CouplerFx.orphan_links.append({"a": Game.player, "b": Game.player, "left": 1.0})
	var old_ui := CanvasLayer.new()
	old_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	world.add_child(old_ui)
	old_ui.add_to_group(&"leave_smoke_old_ui")
	var ui_ref: WeakRef = weakref(old_ui)
	# A registry entry and a lit environment inside the old match.
	var old_mirror := Node3D.new()
	world.add_child(old_mirror)
	Mirror.all.append(old_mirror)
	var old_env := WorldEnvironment.new()
	old_env.environment = Environment.new()
	world.add_child(old_env)
	var env_ref: WeakRef = weakref(old_env)
	get_tree().scene_changed.connect(func() -> void:
		_check(not FogOverlay.tinted.has(fog_material), "%s: the menu releases the previous map fog materials" % label)
		_check(not Mirror.all.has(old_mirror), "%s: the old match's nodes leave match registries at handoff" % label)
		var hud_node = old_hud.get_ref()
		_check(hud_node == null or not get_viewport().size_changed.is_connected(hud_node._place_feed), "%s: old HUD resize callback is disconnected" % label)
		_check(Game.player == null and Game.camera == null and Game.vision == null and Game.team_systems == null and Game.map_info.is_empty(), "%s: scene references are released at handoff" % label)
		_check(not is_instance_valid(CouplerFx._drawer) and CouplerFx.orphan_links.is_empty(), "%s: the next match can create its own chain drawer" % label)
		_check(Audio.current_music_track() == "menu", "%s: the first menu frame selects title music" % label)
		var retiring_env := env_ref.get_ref() as WorldEnvironment
		_check(retiring_env == null or retiring_env.environment == null, "%s: the old match lets go of the world environment at handoff" % label)
		var retiring_ui := ui_ref.get_ref() as CanvasLayer
		_check(get_tree().get_nodes_in_group(&"leave_smoke_old_ui").is_empty(), "%s: old groups are gone at handoff" % label)
		_check(retiring_ui == null or (not retiring_ui.visible and not retiring_ui.can_process()), "%s: old UI is hidden and inert at handoff" % label)
		_check(Game.world == null and Game.units.is_empty(), "%s: old units are gone at handoff" % label)
	, CONNECT_ONE_SHOT)
	await _click(await _settings_button("SettingsLeaveMatch"))
	await _wait(0.5)
	_check(_scene() == "res://menu.tscn", "%s: Leave Match goes back to the main menu (%s)" % [label, _scene()])
	if _net != null:
		_check(not _net.is_client(), "%s: and disconnects from the server" % label)
	await _frames(2)
	_check(not _settings().is_open(), "%s: Settings is closed on the main menu" % label)
	_settings().set_open(true)
	_check(not (_settings().find_child("SettingsLeaveMatch", true, false) as Button).is_visible_in_tree(), "%s: the Match row is hidden outside a match" % label)
	_settings().set_open(false)


func _run_offline() -> void:
	print("\n== Offline")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	await _exercise(get_tree().current_scene, "offline")


func _run_online(port: int) -> void:
	print("\n== Online")
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	add_child(pilot)
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	if _net.my_champ_id == 0:
		_check(false, "the server gave us a Voyager")
		return
	get_tree().change_scene_to_file("res://net/client.tscn")
	await _wait(1.5)
	await _exercise(get_tree().current_scene, "online")
