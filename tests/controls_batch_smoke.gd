extends Node
## Headless test for the Dec 20 controls batch. Run from the project folder:
##   godot --headless --path . res://tests/controls_batch_smoke.tscn
## 1. Settings: cast modes, attack-move on press, minimap size/side/portraits
##    and edge pan speed save and load.
## 2. Cast modes (core/cast_aim.gd): Quick casts at once; Normal aims on the
##    key, the same key cancels, a left-click casts; Quick With Indicator
##    aims while held and casts on the key-up; right-click and Esc cancel.
##    Abilities with nothing to aim cast at once in any mode.
## 3. Target Voyagers only (held): clicks skip minions; let go, they don't.
## 4. Attack-move: on key press acts at once; a pending A plus a left-click
##    on the minimap attack-moves to that spot.
## 5. Minimap: bigger at a bigger size, bottom left when asked, portraits.
## 6. Camera: a pan key moves a locked camera away and it comes back on
##    release; unlocked, it stays.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _key_event(action: String, pressed: bool) -> InputEventKey:
	var b: InputEventKey = Keybinds.binding(action).duplicate()
	b.keycode = b.physical_keycode
	b.pressed = pressed
	return b


func _click(button: MouseButton, pos := Vector2.ZERO) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	ev.position = pos
	return ev


## Makes ability `key` castable now (learned, off cooldown, mana full).
func _ready_ability(me: Champion, key: String) -> void:
	me.ranks[key] = maxi(1, int(me.ranks.get(key, 0)))
	me.cooldowns[key] = 0.0
	me.mana = me.max_mana
	if me.abilities[key].charges > 1:
		me.charges[key] = me.abilities[key].charges


func _run() -> void:
	print("== Settings save and load")
	var saved_path: String = Display.settings_path
	Display.settings_path = "user://controls_batch_test.cfg"
	Display.set_cast_mode("W", Display.CAST_NORMAL)
	Display.set_cast_mode("E", Display.CAST_INDICATOR)
	Display.set_attack_move_on_press(true)
	Display.set_minimap_scale(130)
	Display.set_minimap_side("left")
	Display.set_minimap_portraits(false)
	Display.set_edge_pan_speed(1.7)
	Display.load_settings()
	_check(Display.cast_mode("W") == Display.CAST_NORMAL and Display.cast_mode("E") == Display.CAST_INDICATOR \
		and Display.cast_mode("Q") == Display.CAST_QUICK, "cast modes load back")
	_check(Display.attack_move_on_press and Display.minimap_scale == 130 and Display.minimap_side == "left" \
		and not Display.minimap_portraits and is_equal_approx(Display.edge_pan_speed, 1.7), "the other settings load back")
	Display.set_minimap_scale(999)
	_check(Display.minimap_scale == Display.MINIMAP_SCALE_MAX, "minimap size is clamped")
	# Back to defaults for the rest.
	for k in Display.CAST_KEYS:
		Display.set_cast_mode(k, Display.CAST_QUICK)
	Display.set_attack_move_on_press(false)
	Display.set_minimap_scale(100)
	Display.set_minimap_side("right")
	Display.set_minimap_portraits(true)
	Display.set_edge_pan_speed(1.0)

	# Give the map room to grow and leave (5, 5) clear for world clicks.
	# The headless window starts at 64 x 64.
	get_window().size = Vector2i(1920, 1080)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	var me: Champion = Game.player
	var pc: PlayerController = get_tree().root.find_children("*", "PlayerController", true, false)[0]
	var hud: Hud = pc.hud
	var cam: CameraRig = pc.cam

	print("\n== Cast modes")
	var aim_key := ""
	var self_key := ""
	for k in Display.CAST_KEYS:
		_ready_ability(me, k)
		var a: AbilityData = me.abilities.get(k)
		if a == null:
			continue
		if aim_key == "" and k != "R" and CastAim.wants_aim(me, k):
			aim_key = k
		if self_key == "" and (a.kind in AbilityRangePreview.SELF_KINDS or a.kind in CastAim.NO_AIM_KINDS):
			self_key = k
	_check(aim_key != "", "%s has an aimed basic ability (%s)" % [me.unit_name, aim_key])
	if aim_key != "":
		var aim := pc.aim()
		# Normal: the key aims, the key again cancels.
		Display.set_cast_mode(aim_key, Display.CAST_NORMAL)
		pc._ability_key(aim_key)
		_check(aim.is_aiming() and aim.key == aim_key, "Normal: the key starts aiming instead of casting")
		await _frames(2)
		var previews := get_tree().root.find_children("*", "AbilityRangePreview", true, false)
		_check(previews.size() >= 1 and previews[-1].aim is Vector3, "the aimed shape is on the ground, pointed at the cursor")
		_check(me.cooldowns[aim_key] <= 0.0, "nothing was cast yet")
		pc._ability_key(aim_key)
		_check(not aim.is_aiming(), "Normal: the same key again cancels")
		# Normal: left-click casts.
		pc._ability_key(aim_key)
		pc._mouse_pos = Vector2(5, 5)
		var used := pc._aim_input(_click(MOUSE_BUTTON_LEFT, Vector2(5, 5)))
		_check(used and not aim.is_aiming(), "Normal: a left-click ends the aim")
		_check(int(me.cast_counts.get(aim_key, 0)) >= 1, "Normal: and casts the ability")
		# Right-click and Esc cancel.
		_ready_ability(me, aim_key)
		await _frames(1)
		var casts := int(me.cast_counts.get(aim_key, 0))
		pc._ability_key(aim_key)
		var took := pc._aim_input(_click(MOUSE_BUTTON_RIGHT))
		_check(not aim.is_aiming() and not took, "right-click cancels the aim and still goes on to move")
		pc._ability_key(aim_key)
		var esc := InputEventAction.new()
		esc.action = "main_menu"
		esc.pressed = true
		_check(pc._aim_input(esc) and not aim.is_aiming(), "Esc cancels the aim")
		_check(int(me.cast_counts.get(aim_key, 0)) == casts, "no cast from a canceled aim")
		# Quick With Indicator: held aims, key-up casts.
		Display.set_cast_mode(aim_key, Display.CAST_INDICATOR)
		pc._ability_key(aim_key)
		_check(aim.is_aiming() and aim.mode == Display.CAST_INDICATOR, "Indicator: the key down aims")
		pc._aim_input(_key_event("ability_" + aim_key.to_lower(), false))
		_check(not aim.is_aiming() and int(me.cast_counts.get(aim_key, 0)) == casts + 1, "Indicator: the key up casts")
		# Quick: casts at once.
		_ready_ability(me, aim_key)
		await _frames(1)
		Display.set_cast_mode(aim_key, Display.CAST_QUICK)
		pc._ability_key(aim_key)
		_check(not aim.is_aiming() and int(me.cast_counts.get(aim_key, 0)) == casts + 2, "Quick: the key casts at once")
		# An aim ends by itself when the ability can't be cast any more.
		_ready_ability(me, aim_key)
		await _frames(1)
		Display.set_cast_mode(aim_key, Display.CAST_NORMAL)
		pc._ability_key(aim_key)
		me.cooldowns[aim_key] = 5.0
		await _frames(2)
		_check(not aim.is_aiming(), "an aim ends when the ability goes on cooldown")
		Display.set_cast_mode(aim_key, Display.CAST_QUICK)
	if self_key != "":
		_ready_ability(me, self_key)
		Display.set_cast_mode(self_key, Display.CAST_NORMAL)
		_check(not CastAim.wants_aim(me, self_key), "an ability with nothing to aim (%s) is never aimed" % self_key)
		Display.set_cast_mode(self_key, Display.CAST_QUICK)
	# Every Voyager: no cast range is never aimed; a placed field is.
	var zero_aimed := []
	var fields := 0
	var fields_aimed := 0
	var dir := DirAccess.open("res://data")
	for f in dir.get_files():
		var path := "res://data/" + f.trim_suffix(".remap")
		if not path.ends_with(".tres"):
			continue
		var d = load(path)
		if not d is ChampionData:
			continue
		for ab in d.abilities:
			if not ab is AbilityData:
				continue
			if ab.cast_range <= 0.0 and CastAim.aims(ab, ab.cast_range):
				zero_aimed.append(ab.display_name)
			if ab.kind == "field" and ab.cast_range > 0.0:
				fields += 1
				if CastAim.aims(ab, ab.cast_range):
					fields_aimed += 1
	_check(zero_aimed.is_empty(), "no ability without a cast range is aimed %s" % str(zero_aimed))
	_check(fields > 0 and fields_aimed == fields, "ranged fields are aimed (%d/%d)" % [fields_aimed, fields])
	# A Normal aim never takes the click that picks a teleport destination.
	if aim_key != "":
		_ready_ability(me, aim_key)
		Display.set_cast_mode(aim_key, Display.CAST_NORMAL)
		pc._ability_key(aim_key)
		pc.teleport_picking = true
		_check(not pc._aim_input(_click(MOUSE_BUTTON_LEFT, Vector2(5, 5))), "a teleport pick's click is not taken by the aim")
		pc.teleport_picking = false
		pc._cancel_aim()
		Display.set_cast_mode(aim_key, Display.CAST_QUICK)
	_ready_ability(me, "Q")
	me.cooldowns["Q"] = 5.0
	_check(not CastAim.wants_aim(me, "Q"), "an ability on cooldown casts (and says why) instead of aiming")

	print("\n== Target Voyagers only")
	var spot := me.global_position + Vector3(3, 0, 0)
	var m := Minion.new()
	m.configure("melee", 1 - me.team)
	Game.world.add_child(m)
	m.global_position = spot
	m.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(6)
	_check(pc._enemy_at(spot) == m, "a click on the minion takes it")
	Input.action_press("target_champions_only")
	_check(pc._enemy_at(spot) == null and pc.attack_move_target(spot) == null, "holding the Voyagers-only key skips it")
	Input.action_release("target_champions_only")
	_check(pc._enemy_at(spot) == m, "let go, it is taken again")
	m.queue_free()
	await _frames(1)

	print("\n== Attack-move")
	me.stop()
	Display.set_attack_move_on_press(true)
	pc._mouse_pos = Vector2(5, 5)
	pc._unhandled_input(_key_event("attack_move", true))
	_check(not pc._awaiting_attack_move and me.attack_move_dest != null, "on key press: A attack-moves at once")
	Display.set_attack_move_on_press(false)
	me.stop()
	var rect := hud._minimap.get_global_rect()
	var center := rect.get_center()
	pc._mouse_pos = center
	var want = hud.minimap_point(center)
	_check(want is Vector3, "the minimap's middle maps to a world point")
	pc._unhandled_input(_key_event("attack_move", true))
	_check(pc._awaiting_attack_move, "A waits for a click by default")
	var took_click := pc._attack_move_click(_click(MOUSE_BUTTON_LEFT, center))
	_check(took_click and not pc._awaiting_attack_move, "a left-click on the minimap answers the pending A")
	_check(me.attack_move_dest is Vector3 and want is Vector3 and Game.flat_dist(me.attack_move_dest, want) < 1.0,
		"and attack-moves to that spot")
	_check(want is Vector3 and Game.flat_dist(pc.cast_point("Q"), want) < 0.01, "abilities aim at the minimap spot under the cursor too")
	pc._mouse_pos = null
	me.stop()

	print("\n== Minimap layout")
	var w100 := hud._minimap.size.x
	Display.set_minimap_scale(130)
	await _frames(2)
	_check(hud._minimap.offset_right - hud._minimap.offset_left > w100 + 10.0, "a bigger size makes it bigger")
	Display.set_minimap_side("left")
	await _frames(2)
	_check(hud._minimap.anchor_left == 0.0 and hud._minimap.offset_left >= 0.0, "it moves to the bottom left")
	_check(hud._talents.offset_bottom <= hud._minimap.offset_top, "talent choices sit above a left minimap")
	if Display.portrait_place == "minimap":
		_check(hud._talents.offset_bottom <= hud._portraits.offset_top, "and above the ally portraits over it")
	Display.set_minimap_side("right")
	Display.set_minimap_scale(100)
	await _frames(2)
	_check(hud._minimap.anchor_left == 1.0, "and back to the bottom right")
	_check(hud._minimap._portrait_of(me) != null, "Voyagers have a portrait to show on it")

	print("\n== Camera pan")
	cam.locked = true
	await _frames(3)
	var home := me.global_position
	Input.action_press("camera_pan_right")
	await _frames(20)
	_check(cam._focus.x > home.x + 1.0, "a pan key moves a locked camera")
	Input.action_release("camera_pan_right")
	await _frames(3)
	_check(Game.flat_dist(cam._focus, me.global_position) < 0.5, "let go, a locked camera comes back")
	cam.locked = false
	var start := cam._focus
	Input.action_press("camera_pan_left")
	await _frames(20)
	Input.action_release("camera_pan_left")
	await _frames(3)
	_check(cam._focus.x < start.x - 1.0, "unlocked, the camera stays where it panned")
	cam.locked = true
	Display.settings_path = saved_path
