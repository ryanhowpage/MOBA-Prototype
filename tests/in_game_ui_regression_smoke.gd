extends Node
## Exercise the real shop, HUD and input controller in a local match.

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + message)
	if not ok:
		failures += 1


func _run() -> void:
	reparent(get_tree().root)
	Game.picked_champion = load("res://data/sharkbite.tres")
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 1800:
		await get_tree().process_frame
		if get_tree().current_scene != null and get_tree().current_scene.get("_started") == true:
			break
	var controllers := get_tree().root.find_children("*", "PlayerController", true, false)
	if controllers.is_empty() or Game.player == null:
		_check(false, "match started")
		get_tree().quit(1)
		return
	var pc: PlayerController = controllers[0]
	var hud := pc.hud
	var me = Game.player
	var path := ["amplifying_shard", "thermite_codex", "bulwark_plate"]
	var saved_slots: Array = me.inventory.slots.duplicate()
	me.inventory.slots[0] = Shop.get_item("thermite_codex")
	for custom in [false, true]:
		var target := Shop.next_in_build(me, path, custom)
		_check(target != null and target.id == "bulwark_plate", "Buy Next credits the Flux Cell in Thermite Codex")
	me.inventory.slots.assign(saved_slots)
	for id in ["flux_battery", "apprentice_tome"]:
		var lines := hud._shop.preview_lines(Shop.get_item(id))
		_check(not lines.is_empty() and not lines.any(func(line): return line.begins_with("Mana")), "Sharkbite preview omits mana for " + id)
	var original_path := Display.settings_path
	Display.settings_path = "user://ui_regression_display.cfg"
	var display_cfg := ConfigFile.new()
	display_cfg.set_value("display", "vsync", "true")
	display_cfg.set_value("display", "render_scale", [])
	display_cfg.set_value("minimap", "scale", 130)
	display_cfg.save(Display.settings_path)
	Display.load_settings()
	_check(Display.vsync and Display.render_scale == 100 and Display.minimap_scale == 130, "invalid settings fall back individually")
	Display.settings_path = original_path
	Display.load_settings()
	hud._shop.show()
	hud._shop._search.grab_focus()
	Input.action_press("scoreboard")
	hud._process(0.0)
	_check(hud._shop._search.has_focus() and not hud._scores.visible, "typing in shop search suppresses the scoreboard")
	Input.action_release("scoreboard")
	hud._shop.hide()
	var hud_cfg := ConfigFile.new()
	hud_cfg.set_value("controls", "expanded", "yes")
	hud_cfg.set_value("shop", "columns", [])
	hud_cfg.set_value("shop", "height", 432.0)
	_check(not Display.setting(hud_cfg, "controls", "expanded", false)
			and Display.setting(hud_cfg, "shop", "columns", 0) == 0
			and Display.setting(hud_cfg, "shop", "height", 0.0) == 432.0, "bad HUD values do not discard valid settings")
	if Audio._settings_panel == null:
		Audio._settings_panel = load("res://ui/audio_settings.gd").new()
		Audio.add_child(Audio._settings_panel)
	pc._ping_hold = "ping"
	hud.open_ping_wheel(Vector2(500, 400))
	Audio.toggle_settings()
	pc._process(0.016)
	_check(Audio.settings_open() and pc._ping_hold == "" and not hud.ping_wheel_open(), "Settings cancels a held ping and its wheel")
	Audio.toggle_settings()
	Audio.toggle_settings()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	Input.parse_input_event(click)
	await get_tree().process_frame
	# Exercise steering over the world regardless of the headless pointer position.
	pc.hud = null
	me.move_target = null
	pc._process(0.016)
	_check(Audio.settings_open() and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and me.move_target == null, "Settings blocks held right-click steering")
	pc.hud = hud
	click.pressed = false
	Input.parse_input_event(click)
	Audio.toggle_settings()
	var ward_key = Keybinds.bindings("place_ward")[0].duplicate()
	ward_key.pressed = true
	Input.parse_input_event(ward_key)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(pc._ward_preview != null, "holding the ward key starts its preview")
	Audio.toggle_settings()
	ward_key.pressed = false
	Input.parse_input_event(ward_key)
	await get_tree().process_frame
	await get_tree().process_frame
	Audio.toggle_settings()
	_check(pc._ward_preview == null, "Settings drops the preview even when the release is swallowed")
	# Run checks before ending the match.
	print("UI regressions: %d failures" % failures)
	get_tree().quit(1 if failures else 0)
