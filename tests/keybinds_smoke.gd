extends Node
## Headless test for remappable keys (core/keybinds.gd, ui/keybind_menu.gd).
## Run from the project folder:
##   godot --headless --path . res://tests/keybinds_smoke.tscn
## 1. Defaults: every listed action is registered with a key, nothing in one
##    scope shares a binding, Ctrl + Q/W/E/R learn ranks.
## 2. Matching: Ctrl + 1 is a talent (not item slot 1), Ctrl + Q learns Q
##    (doesn't cast), Shift + Q still casts Q.
## 3. Conflicts: binding a key another action uses swaps their keys, or
##    leaves the other action unbound when there was nothing to swap.
## 4. Clear, reset one action, reset all.
## 5. Saving: only changed actions are written; they load back after a
##    reset; broken entries and unknown actions are skipped.
## 6. The menu: Settings opens it; click a binding, press a key, it's bound
##    and saved; Esc cancels a capture, then closes the window; right-click
##    clears; "Reset all" needs two clicks; keys don't leak to the match.
## 7. In a match: remapped keys learn a rank, open the shop and fire a spell,
##    and the controls reminder and item bar show the new keys.
## 8. Spectator keys: their own section and scope (defaults 1-0, Space, V,
##    Tab, WASD...), rebinding the player's keys leaves them alone, and the
##    spectator's Ctrl+Shift+wheel zoom range.
## Saves go to a scratch file, never the player's own keybinds.cfg.
## Exits 1 on any failure.

const TEST_PATH := "user://keybinds_test.cfg"

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	Keybinds.save_path = TEST_PATH
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Keybinds.reset_all(false)
	await _run()
	Keybinds.reset_all(false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _ev(k: Key, ctrl := false, shift := false, pressed := true) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.ctrl_pressed = ctrl
	ev.shift_pressed = shift
	ev.pressed = pressed
	return ev


func _key(k: Key, ctrl := false, shift := false) -> void:
	for pressed in [true, false]:
		Input.parse_input_event(_ev(k, ctrl, shift, pressed))
	Input.flush_buffered_events()
	await _frames(3)


func _phys(action: String, slot := 0) -> int:
	var b := Keybinds.binding(action, slot)
	return int(b.physical_keycode) if b is InputEventKey else -1


func _run() -> void:
	print("\n== Defaults")
	var all_bound := true
	# Team Ordnance is used by clicking the strip: its four actions exist but
	# ship with no default key (players may bind them in Settings).
	var click_only := ["team_buff_1", "team_buff_2", "team_buff_3", "team_buff_4"]
	for row in Keybinds.rows():
		var a: String = row[0]
		if a in click_only:
			continue
		all_bound = all_bound and InputMap.has_action(a) and not Keybinds.is_unbound(a)
	_check(all_bound, "every listed action is registered and bound")
	var ordnance_ok := true
	for a in click_only:
		ordnance_ok = ordnance_ok and InputMap.has_action(a) and Keybinds.is_unbound(a)
	_check(ordnance_ok, "Ordnance actions are registered with no default key")
	var clashes := []
	for row in Keybinds.rows():
		var a: String = row[0]
		for b in Keybinds.bindings(a):
			var other := Keybinds.conflict(a, b)
			if other != "":
				clashes.append("%s/%s" % [a, other])
	_check(clashes.is_empty(), "no two actions in one scope share a key (%s)" % [clashes])
	_check(Keybinds.label("target_champions_only") == "`", "the backquote key shows its mark (%s)" % Keybinds.label("target_champions_only"))
	_check(Keybinds.label("level_ability_q") == "Ctrl+Q", "Ctrl+Q learns a Q rank (%s)" % Keybinds.label("level_ability_q"))
	_check(Keybinds.label("talent_1") == "Ctrl+1" and Keybinds.label("item_slot_1") == "1", "Ctrl+1 talent, 1 item slot")
	_check(Keybinds.labels("toggle_fullscreen").contains("F11") and Keybinds.labels("toggle_fullscreen").contains("Alt+Enter"),
			"fullscreen keeps both keys (%s)" % Keybinds.labels("toggle_fullscreen"))
	_check(Keybinds.label("restart") == Keybinds.label("ability_r") and Keybinds.conflict("restart", Keybinds.binding("ability_r")) == "",
			"Restart shares R with the ult without a clash (different scope)")
	_check(not Keybinds.is_customized("ability_q"), "defaults aren't marked as changed")

	print("\n== Matching")
	_check(Keybinds.pressed(_ev(KEY_1, true), "talent_1") and not Keybinds.pressed(_ev(KEY_1, true), "item_slot_1"), "Ctrl+1 is talent 1, not item slot 1")
	_check(Keybinds.pressed(_ev(KEY_1), "item_slot_1") and not Keybinds.pressed(_ev(KEY_1), "talent_1"), "1 is item slot 1")
	_check(Keybinds.pressed(_ev(KEY_Q, true), "level_ability_q") and not Keybinds.pressed(_ev(KEY_Q, true), "ability_q"), "Ctrl+Q learns, doesn't cast")
	_check(Keybinds.pressed(_ev(KEY_Q, false, true), "ability_q"), "Shift+Q still casts Q")
	_check(not Keybinds.pressed(_ev(KEY_Q, false, false, false), "ability_q"), "a release isn't a press")

	print("\n== Spectator keys")
	_check(Keybinds.label("spectate_follow_1") == "1" and Keybinds.label("spectate_follow_10") == "0"
			and Keybinds.label("spectate_vision") == "V" and Keybinds.label("spectate_free_camera") == "Space"
			and Keybinds.label("spectate_scoreboard") == "Tab" and Keybinds.labels("spectate_pan_up").contains("W"),
			"spectate defaults are the old hotkeys (1-0, Space, V, Tab, WASD)")
	_check(Keybinds.label("spectate_broadcast") == "B" and Keybinds.scope_of("spectate_broadcast") == "spectate",
			"B switches the broadcast overlay, in the Spectator keys")
	_check(Keybinds.scope_of("spectate_vision") == "spectate" and Keybinds.conflict("spectate_vision", Keybinds.binding("ping")) == "",
			"spectate keys are their own scope: V is vision and ping without a clash")
	Keybinds.bind("ping", 0, _ev(KEY_SEMICOLON), false)
	Keybinds.bind("scoreboard", 0, _ev(KEY_K), false)
	_check(Keybinds.label("spectate_vision") == "V" and Keybinds.label("spectate_scoreboard") == "Tab",
			"rebinding the player's ping and scoreboard leaves the spectator's keys alone")
	var note := Keybinds.bind("spectate_vision", 0, _ev(KEY_J), false)
	_check(_phys("spectate_vision") == KEY_V and note.contains("reserved for replay controls"),
			"J is refused with the reason and leaves V bound (%s)" % note)
	note = Keybinds.bind("spectate_vision", 0, _ev(KEY_SEMICOLON), false)
	_check(_phys("spectate_vision") == KEY_SEMICOLON and _phys("ping") == KEY_SEMICOLON and note == "",
			"a spectate key can take a key the player uses (%s)" % note)
	note = Keybinds.bind("spectate_director", 0, _ev(KEY_SEMICOLON), false)
	_check(_phys("spectate_director") == KEY_SEMICOLON and _phys("spectate_vision") == KEY_O and note.contains("Vision"),
			"two spectate keys swap like any other (%s)" % note)
	_check(Keybinds.pressed(_ev(KEY_SEMICOLON), "spectate_director") and not Keybinds.pressed(_ev(KEY_SEMICOLON), "spectate_vision"),
			"the swapped key presses the new action")
	for a in ["ping", "scoreboard", "spectate_vision", "spectate_director"]:
		Keybinds.reset_action(a, false)
	_check(_phys("spectate_vision") == KEY_V and _phys("ping") == KEY_V and _phys("spectate_director") == KEY_O, "reset puts V and O back")
	var wide_in := CameraRig.zoom_after(1.0, -1, true)
	var far := 1.0
	for i in 40:
		far = CameraRig.zoom_after(far, 1, true)
	var near := 1.0
	for i in 40:
		near = CameraRig.zoom_after(near, -1, true)
	_check(wide_in < 1.0 and far == CameraRig.SPECTATOR_ZOOM.y and near == CameraRig.SPECTATOR_ZOOM.x
			and far > CameraRig.ZOOM_RANGE.y and near < CameraRig.ZOOM_RANGE.x,
			"Ctrl+Shift+wheel zooms %.2f to %.2f, past the wheel's %.2f to %.2f" % [near, far, CameraRig.ZOOM_RANGE.x, CameraRig.ZOOM_RANGE.y])
	_check(is_equal_approx(CameraRig.zoom_after(far, -1, false), far - 0.08) and CameraRig.zoom_after(far, 1, false) == far
			and CameraRig.zoom_after(1.5, 1, false) == 1.5, "the plain wheel steps from a wide zoom without snapping back")
	var side := InputEventMouseButton.new()
	side.button_index = MOUSE_BUTTON_WHEEL_LEFT
	side.shift_pressed = true
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_WHEEL_UP
	_check(CameraRig.wheel_zoom_step(side) == -1 and CameraRig.wheel_zoom_step(up) == -1,
			"Shift+wheel arriving as a sideways wheel still zooms")

	print("\n== Conflicts")
	note = Keybinds.bind("spell_1", 0, _ev(KEY_F), false)
	_check(_phys("spell_1") == KEY_F and _phys("spell_2") == KEY_D, "F on spell 1 swaps spell 2 to D")
	_check(note.contains("Utility Spell 2") and note.contains("D"), "the swap is explained (%s)" % note)
	note = Keybinds.bind("ability_q", 1, _ev(KEY_K), false)
	_check(_phys("ability_q", 1) == KEY_K and note == "", "a free key goes to the secondary slot quietly")
	note = Keybinds.bind("item_slot_1", 1, _ev(KEY_K), false)
	_check(_phys("item_slot_1", 1) == KEY_K and Keybinds.binding("ability_q", 1) == null and _phys("ability_q") == KEY_Q,
			"taking a key from an empty slot leaves the other slot empty")
	_check(note.contains("Ability Q"), "and says so (%s)" % note)
	Keybinds.bind("stop", 0, _ev(KEY_A), false)
	_check(_phys("stop") == KEY_A and _phys("attack_move") == KEY_S, "S and A swap between stop and attack-move")
	Keybinds.bind("recall", 1, _ev(KEY_B), false)
	_check(_phys("recall") == KEY_B, "moving a key to its own other slot doesn't duplicate it")
	_check(Keybinds.bindings("recall").size() == 1, "recall still has one key (%d)" % Keybinds.bindings("recall").size())
	note = Keybinds.bind("toggle_shop", 0, _ev(KEY_P, true), false)
	_check(_phys("toggle_shop") == KEY_P and Keybinds.label("toggle_shop") == "Ctrl+P" and note == "", "Ctrl+P is its own binding")
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_XBUTTON1
	mb.pressed = true
	var mouse_bind := Keybinds.make_binding(mb)
	_check(mouse_bind != null and Keybinds.event_text(mouse_bind) == "Mouse 4", "Mouse 4 can be bound")
	var left := InputEventMouseButton.new()
	left.button_index = MOUSE_BUTTON_LEFT
	left.pressed = true
	_check(Keybinds.make_binding(left) == null, "left click can't be bound")
	_check(Keybinds.make_binding(_ev(KEY_CTRL, true)) == null and Keybinds.make_binding(_ev(KEY_ESCAPE)) == null, "Ctrl alone and Esc can't be bound")
	Keybinds.bind("center_camera", 1, mouse_bind, false)
	_check(Keybinds.pressed(mb, "center_camera"), "Mouse 4 now centers the camera")

	print("\n== Clear and reset")
	Keybinds.clear("toggle_range", 0, false)
	_check(Keybinds.is_unbound("toggle_range") and Keybinds.labels("toggle_range") == "unbound", "clear leaves it unbound")
	Keybinds.reset_action("toggle_range", false)
	_check(_phys("toggle_range") == KEY_C, "reset one action puts C back")
	Keybinds.bind("toggle_range", 0, _ev(KEY_N), false)
	Keybinds.bind("spell_2", 0, _ev(KEY_C), false)  # C now free... take it
	note = Keybinds.reset_action("toggle_range", false)
	_check(_phys("toggle_range") == KEY_C and Keybinds.is_unbound("spell_2"), "a reset takes its key back from another action")
	_check(note.contains("Utility Spell 2"), "and names who lost it (%s)" % note)
	Keybinds.reset_all(false)
	var any_custom := false
	for row in Keybinds.rows():
		var a: String = row[0]
		any_custom = any_custom or Keybinds.is_customized(a)
	_check(not any_custom and _phys("spell_1") == KEY_D and _phys("stop") == KEY_S, "reset all restores every default")

	print("\n== Saving")
	Keybinds.bind("ability_q", 0, _ev(KEY_1, false, true), false)
	Keybinds.bind("toggle_shop", 0, _ev(KEY_O), false)
	Keybinds.bind("center_camera", 1, mouse_bind, false)
	Keybinds.save()
	var cfg := ConfigFile.new()
	_check(cfg.load(TEST_PATH) == OK, "saved to the file")
	var saved := cfg.get_section_keys("bindings") if cfg.has_section("bindings") else PackedStringArray()
	_check(saved.size() == 3 and saved.has("ability_q") and saved.has("toggle_shop") and saved.has("center_camera"),
			"only changed actions are saved (%s)" % [saved])
	Keybinds.reset_all(false)
	_check(Keybinds.load_saved() and Keybinds.label("ability_q") == "Shift+1" and _phys("toggle_shop") == KEY_O
			and Keybinds.label("center_camera", 1) == "Mouse 4", "they load back after a reset")
	cfg.set_value("bindings", "item_active_1", [{"key": KEY_Z}])
	cfg.set_value("bindings", "item_active_2", [{"key": KEY_X}])
	cfg.set_value("bindings", "no_such_action", [{"key": KEY_J}])
	cfg.set_value("bindings", "stop", ["junk", {"nothing": 1}, {"key": KEY_J}])
	cfg.save(TEST_PATH)
	Keybinds.reset_all(false)
	_check(Keybinds.load_saved() and not InputMap.has_action("no_such_action") and _phys("stop") == KEY_J
			and Keybinds.bindings("stop").size() == 1, "broken entries and unknown actions are skipped")
	_check(not InputMap.has_action("item_active_1") and not InputMap.has_action("item_active_2"), "loading legacy bindings skips retired active actions")
	Keybinds.reset_all(false)
	cfg = ConfigFile.new()
	var old_key: InputEvent = Keybinds.bindings("target_champions_only")[0]
	cfg.set_value("bindings", "spell_2", [Keybinds._to_dict(old_key)])
	cfg.save(TEST_PATH)
	_check(Keybinds.load_saved() and Keybinds.same(Keybinds.binding("spell_2", 0), old_key)
			and Keybinds.conflict("spell_2", old_key) == "", "an older saved bind overrides a new default")
	Keybinds.reset_all()
	cfg = ConfigFile.new()
	cfg.load(TEST_PATH)
	_check(not cfg.has_section("bindings"), "reset all clears the saved binds")

	await _menu_checks()
	await _match_checks()


func _menu_checks() -> void:
	print("\n== Menu")
	var settings: AudioSettings = load("res://ui/audio_settings.gd").new()
	get_tree().root.add_child(settings)
	await _frames()
	var menu := settings.open_keybinds()
	await _frames()
	_check(menu != null and menu.is_inside_tree() and menu.get_parent() == get_tree().root, "Settings opens the Key bindings window")
	_check(settings.open_keybinds() == menu, "opening it twice keeps one window")
	_check(menu._rows.size() == Keybinds.rows().size(), "it lists every action (%d)" % menu._rows.size())
	var groups := []
	for row in Keybinds.rows():
		if not groups.has(row[2]):
			groups.append(row[2])
	_check(groups.has("Abilities") and groups.has("Camera") and groups.has("Leveling, Talents And Stats") and groups.has("Interface") and groups.has("Spectator"),
			"grouped: abilities, leveling and talents, spells and items, camera, interface, spectator")
	var q_btn: Button = menu._rows["ability_q"]["buttons"][0]
	_check(q_btn.text == "Q", "the Q row shows Q (%s)" % q_btn.text)
	q_btn.pressed.emit()
	await _frames()
	_check(menu.is_capturing() and q_btn.text == KeybindMenu.CAPTURE_TEXT, "clicking a binding waits for a key")
	await _key(KEY_CTRL, true)
	_check(menu.is_capturing(), "Ctrl alone keeps waiting")
	await _key(KEY_K)
	_check(not menu.is_capturing() and _phys("ability_q") == KEY_K and q_btn.text == "K", "pressing K binds Q to K")
	var cfg := ConfigFile.new()
	_check(cfg.load(TEST_PATH) == OK and cfg.has_section_key("bindings", "ability_q"), "and it's saved straight away")
	var w_btn: Button = menu._rows["ability_w"]["buttons"][0]
	w_btn.pressed.emit()
	await _frames()
	await _key(KEY_K)
	_check(_phys("ability_w") == KEY_K and _phys("ability_q") == KEY_W, "K on W swaps Q to W")
	_check(menu._status.text.contains("Ability Q"), "the window says what moved (%s)" % menu._status.text)
	var talent_btn: Button = menu._rows["talent_1"]["buttons"][0]
	talent_btn.pressed.emit()
	await _frames()
	await _key(KEY_3, false, true)
	_check(Keybinds.label("talent_1") == "Shift+3", "Shift+3 can take talent 1 (%s)" % Keybinds.label("talent_1"))
	var e_btn: Button = menu._rows["ability_e"]["buttons"][0]
	e_btn.pressed.emit()
	await _frames()
	await _key(KEY_ESCAPE)
	_check(not menu.is_capturing() and _phys("ability_e") == KEY_E and menu.is_inside_tree(), "Esc cancels the capture, not the window")
	var rc := InputEventMouseButton.new()
	rc.button_index = MOUSE_BUTTON_RIGHT
	rc.pressed = true
	menu._on_binding_gui_input(rc, "ability_e", 0)
	_check(Keybinds.is_unbound("ability_e") and e_btn.text == "-", "right-click clears a binding")
	var e_label: Label = menu._rows["ability_e"]["label"]
	_check(e_label.get_theme_color("font_color") == KeybindMenu.COL_UNBOUND, "an unbound action shows in red")
	(menu._rows["ability_e"]["reset"] as Button).pressed.emit()
	await _frames()
	_check(_phys("ability_e") == KEY_E and (menu._rows["ability_e"]["reset"] as Button).disabled, "the arrow puts E back")
	menu._reset_all.pressed.emit()
	await _frames()
	_check(_phys("ability_w") == KEY_K, "one click on Reset all only asks")
	menu._reset_all.pressed.emit()
	await _frames()
	_check(_phys("ability_w") == KEY_W and _phys("ability_q") == KEY_Q and Keybinds.label("talent_1") == "Ctrl+1", "a second click resets everything")
	# Keys pressed with the window open don't reach the game.
	var probe := _KeyProbe.new()
	get_tree().root.add_child(probe)
	get_tree().root.move_child(probe, 0)
	await _key(KEY_Q)
	_check(probe.seen == 0, "keys don't leak to the match while it's open")
	await _key(KEY_ESCAPE)
	await _frames()
	_check(not is_instance_valid(menu) or not menu.is_inside_tree(), "Esc closes the window")
	await _key(KEY_Q)
	_check(probe.seen == 1, "keys reach the game again once it's closed")
	probe.queue_free()
	settings.queue_free()
	await _frames()


func _match_checks() -> void:
	print("\n== In a match")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(2)
	var me = Game.player
	_check(me != null, "match started")
	if me == null:
		return
	var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]

	Keybinds.bind("level_ability_q", 0, _ev(KEY_J), false)
	me.skill_points = 1
	var rank_before: int = me.ability_rank("Q")
	await _key(KEY_Q, true)
	_check(me.ability_rank("Q") == rank_before, "old Ctrl+Q no longer learns once moved")
	await _key(KEY_J)
	_check(me.ability_rank("Q") == rank_before + 1, "J learns a Q rank (%d -> %d)" % [rank_before, me.ability_rank("Q")])

	Keybinds.bind("toggle_shop", 0, _ev(KEY_O), false)
	await _key(KEY_P)
	_check(not hud._shop.visible, "P no longer opens the shop")
	await _key(KEY_O)
	_check(hud._shop.visible, "O opens the shop")
	await _key(KEY_O)
	_check(not hud._shop.visible, "O closes it")
	hud._set_help_expanded(true)
	await _frames(2)
	# Spaces inside a hint are no-break spaces, so the box wraps between hints.
	var help_text := hud._help.text.replace("\u00a0", " ")
	_check(help_text.contains("O: Shop"), "the controls reminder shows O for the shop")
	_check(help_text.contains("J Ctrl+W") or help_text.contains("J/"), "and the moved learn key")

	Keybinds.bind("item_slot_1", 0, _ev(KEY_1, false, true), false)
	await _frames(3)
	var bar: InventoryBar = hud._items
	_check((bar._slots[0]["key"] as Label).text.begins_with("⇧1"), "item slot 1 shows ⇧1 on the bar (%s)" % (bar._slots[0]["key"] as Label).text)
	_check((bar._slots[Inventory.WARD_SLOT]["key"] as Label).text == "7", "the ward slot still shows 7")

	if me.spells.size() > 0:
		Keybinds.bind("spell_1", 0, _ev(KEY_L), false)
		me.spell_cooldowns[0] = 0.0
		me.last_spell_error = ""
		await _key(KEY_D)
		_check(me.spell_cooldowns[0] == 0.0 and me.last_spell_error == "", "D no longer fires spell 1")
		await _key(KEY_L)
		_check(me.spell_cooldowns[0] > 0.0 or me.last_spell_error != "",
				"L tries spell 1 (cooldown %.1f, %s)" % [me.spell_cooldowns[0], me.last_spell_error])
	Keybinds.reset_all(false)


## Counts key presses that reach the game's unhandled input.
class _KeyProbe extends Node:
	var seen := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo:
			seen += 1
