extends Node
## Headless test for the Settings > Camera extras (core/camera_rig.gd,
## core/ally_watch.gd, ui/ally_portraits.gd, ui/offscreen_arrows.gd):
##   godot --headless --path . res://tests/camera_controls_smoke.tscn
## In an offline 5v5 it checks: the new keys (Alt + 1-4, Backspace) and the six
## options at their defaults (Jump to alert and Smooth return off); holding an ally key looks at that ally and the
## camera glides back after; smooth return glides after a long move and snaps
## when off; an ally in trouble is an alert the alert key jumps to, and a ping
## becomes the newest alert; an off-screen ally in trouble gets an edge arrow;
## holding an ally portrait looks at them; a teleport channel previews the
## landing (only your own); an unlocked camera jumps back to you when you
## respawn and stays unlocked; every option switched off turns its control off;
## the Settings panel has a box per option; options save and load.
## Saves go to a scratch file, never the player's own settings.
## Prints PASS/FAIL lines; exits 1 on any failure.

const TEST_SETTINGS := "user://camera_controls_test.cfg"

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().root.size = Vector2i(1600, 900)
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	Display.settings_path = TEST_SETTINGS
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
	Display.load_settings()
	_check(Display.CAMERA_OPTIONS.size() == 7 and Display.CAMERA_OPTIONS.all(func(r): return Display.camera_option(r[0]) == r[3]),
		"seven camera options at their defaults")
	_check(not Display.camera_option("alert_key") and not Display.camera_option("smooth_return")
		and Display.camera_option("ally_keys") and Display.camera_option("travel_preview"),
		"Jump to alert and Smooth camera return start off, the rest on")
	# Everything on for the checks below.
	for row in Display.CAMERA_OPTIONS:
		Display.camera_options[row[0]] = true
	await _run()
	_finish()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS))
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _key(k: Key, pressed: bool, alt := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.alt_pressed = alt
	e.pressed = pressed
	Input.parse_input_event(e)


func _near(a: Vector3, b: Vector3, d := 0.6) -> bool:
	return Game.flat_dist(a, b) <= d


func _opt(key: String, on: bool) -> void:
	Display.set_camera_option(key, on)


func _run() -> void:
	print("\n== Keys and options")
	_check(Keybinds.label("camera_ally_1") == "Alt+1" and Keybinds.label("camera_ally_4") == "Alt+4",
		"ally camera keys default to Alt + 1-4 (%s)" % Keybinds.label("camera_ally_1"))
	_check(Keybinds.label("camera_alert") == "Backspace", "the alert key defaults to Backspace")

	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	var main = get_tree().current_scene
	var hud: Hud = null
	for c in main.get_children():
		if c is Hud:
			hud = c
	var me = Game.player
	var cam := Game.camera as CameraRig
	_check(me != null and hud != null and cam != null and cam.watch != null, "match, HUD, camera and ally watch are up")
	if me == null or hud == null or cam == null:
		return
	var allies: Array = cam.watch.allies()
	_check(allies.size() == 4 and not allies.has(me) and allies.all(func(u): return u.team == me.team),
		"the watch lists the 4 allies, never yourself (%d)" % allies.size())
	if allies.size() < 2:
		return
	# Spread everyone out so looks are easy to tell apart.
	me.global_position = Vector3(-30, 0, 30)
	me.stop()
	await _frames(int(CameraRig.GLIDE_TIME * 60) + 20)
	_check(_near(cam._focus, me.global_position), "a locked camera follows you")

	print("\n== Ally camera keys")
	var a0 = allies[0]
	var a1 = allies[1]
	a0.global_position = Vector3(30, 0, -30)
	a1.global_position = Vector3(30, 0, 30)
	_key(KEY_1, true, true)
	await _frames(3)
	_check(_near(cam._focus, a0.global_position), "holding Alt+1 looks at ally 1")
	_key(KEY_1, false, true)
	_key(KEY_2, true, true)
	await _frames(3)
	_check(_near(cam._focus, a1.global_position), "holding Alt+2 looks at ally 2")
	_key(KEY_2, false, true)
	await _frames(2)
	_check(not _near(cam._focus, me.global_position, 2.0), "letting go glides back instead of snapping")
	await _wait(CameraRig.GLIDE_TIME + 0.2)
	_check(_near(cam._focus, me.global_position), "and arrives back on you")
	_opt("ally_keys", false)
	_key(KEY_1, true, true)
	await _frames(3)
	_check(_near(cam._focus, me.global_position), "with Ally camera keys off, Alt+1 does nothing")
	_key(KEY_1, false, true)
	_opt("ally_keys", true)

	print("\n== Smooth return")
	var start: Vector3 = me.global_position
	me.global_position = start + Vector3(40, 0, 0)
	await _frames(2)
	_check(not _near(cam._focus, me.global_position, 3.0), "after a long move the camera glides")
	await _wait(CameraRig.GLIDE_TIME + 0.2)
	_check(_near(cam._focus, me.global_position), "and catches up")
	_opt("smooth_return", false)
	me.global_position = start
	await _frames(2)
	_check(_near(cam._focus, me.global_position), "with Smooth camera return off, it snaps")
	_opt("smooth_return", true)

	print("\n== Alerts and trouble")
	a0.global_position = Vector3(45, 0, -20)  # clear of enemy tower range
	await _frames(2)
	a0.hp = a0.max_hp * 0.2
	await _frames(2)
	_check(cam.watch.is_in_trouble(a0) and cam.watch.in_trouble().has(a0), "an ally at 20% who just got hurt is in trouble")
	_check(cam.watch.alert_point() is Vector3 and _near(cam.watch.alert_point(), a0.global_position), "and that is the newest alert")
	_key(KEY_BACKSPACE, true)
	await _frames(3)
	_check(_near(cam._focus, a0.global_position), "holding Backspace looks at the alert")
	_key(KEY_BACKSPACE, false)
	await _wait(CameraRig.GLIDE_TIME + 0.15)
	var arrows: Array = hud._arrows.arrows()
	_check(arrows.size() == 1 and arrows[0].unit == a0, "an off-screen ally in trouble gets an edge arrow (%d)" % arrows.size())
	if arrows.size() == 1:
		var vp := get_viewport().get_visible_rect().size
		var at: Vector2 = arrows[0].at
		_check(at.x >= 0.0 and at.y >= 0.0 and at.x <= vp.x and at.y <= vp.y, "the arrow sits on screen (%s)" % at)
	_opt("offscreen_arrows", false)
	_check(hud._arrows.arrows().is_empty(), "with Off-screen ally arrows off, no arrow")
	_opt("offscreen_arrows", true)
	var spot := Vector3(-40, 0, -40)
	Pings.ensure().place(me.team, Pings.ALERT, spot, "Test")
	await _frames(2)
	_check(cam.watch.alert_point() is Vector3 and _near(cam.watch.alert_point(), spot), "a team ping becomes the newest alert")
	_opt("alert_key", false)
	_key(KEY_BACKSPACE, true)
	await _frames(3)
	_check(not _near(cam._focus, spot, 5.0), "with Jump to alert off, Backspace does nothing")
	_key(KEY_BACKSPACE, false)
	_opt("alert_key", true)
	await _wait(CameraRig.GLIDE_TIME + 0.2)

	print("\n== Ally portraits")
	await _frames(2)
	_check(hud._portraits.visible, "ally portraits show")
	_check(Display.portrait_place == "minimap", "portraits start above the minimap")
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var m_rect: Rect2 = hud._minimap.get_global_rect()
	var p_rect: Rect2 = hud._portraits.get_global_rect()
	_check(p_rect.end.y <= m_rect.position.y and p_rect.position.y >= m_rect.position.y - 70.0 \
			and absf(p_rect.end.x - m_rect.end.x) < 1.0 and not p_rect.intersects(hud._feed.get_global_rect()),
		"above the minimap: a row right over it, clear of the kill feed (%s, minimap %s)" % [p_rect, m_rect])
	Display.set_portrait_place("left")
	await _frames(2)
	p_rect = hud._portraits.get_global_rect()
	_check(hud._portraits.vertical and p_rect.position.x < 20.0 and p_rect.size.y > p_rect.size.x * 3.0 \
			and p_rect.end.y < screen.y - 8.0, "Left Edge: a column on the left edge (%s)" % p_rect)
	var a_first = hud._portraits._allies()[0]
	_check(hud._portraits._index_at(hud._portraits._slot_rect(0, 1).get_center()) == 0 and a_first != null,
		"in a column, clicking the first slot finds the first ally")
	Display.set_portrait_place("right")
	await _frames(2)
	p_rect = hud._portraits.get_global_rect()
	m_rect = hud._minimap.get_global_rect()
	_check(p_rect.end.x > screen.x - 20.0 and p_rect.end.y <= m_rect.position.y and not p_rect.intersects(hud._feed.get_global_rect()),
		"Right Edge: a column on the right edge, above the minimap and clear of the kill feed (%s)" % p_rect)
	Display.set_portrait_place("minimap")
	await _frames(2)
	_check(not hud._portraits.vertical, "back above the minimap it is a row again")
	# Hold the left button down for real: the strip lets go once it is up.
	_left_button(true)
	hud._portraits._hold(a1)
	await _frames(3)
	_check(_near(cam._focus, a1.global_position), "holding a portrait looks at that ally")
	_left_button(false)
	hud._portraits._release()
	await _wait(CameraRig.GLIDE_TIME + 0.2)
	_check(_near(cam._focus, me.global_position), "letting go comes back")
	_opt("ally_portraits", false)
	await _frames(2)
	_check(not hud._portraits.visible, "with Ally portraits off, they hide")
	_opt("ally_portraits", true)

	print("\n== Teleport landing preview")
	var land := Vector3(50, 0, 50)
	FxDirector._camera_preview({"unit": me, "px": land.x, "pz": land.z, "dur": 0.5})
	await _frames(3)
	_check(_near(cam._focus, land), "your teleport channel shows the landing")
	await _wait(0.5 + CameraRig.GLIDE_TIME + 0.2)
	_check(_near(cam._focus, me.global_position), "the camera comes back when it ends")
	FxDirector._camera_preview({"unit": a0, "px": land.x, "pz": land.z, "dur": 0.5})
	await _frames(3)
	_check(_near(cam._focus, me.global_position), "an ally's teleport doesn't move your camera")
	FxDirector._camera_preview({"unit": me, "px": land.x, "pz": land.z, "dur": 3.0})
	await _frames(2)
	cam.end_travel_preview(me)
	await _wait(CameraRig.GLIDE_TIME + 0.2)
	_check(_near(cam._focus, me.global_position), "a canceled teleport stops the preview")
	_opt("travel_preview", false)
	FxDirector._camera_preview({"unit": me, "px": land.x, "pz": land.z, "dur": 0.5})
	await _frames(3)
	_check(_near(cam._focus, me.global_position), "with Teleport landing preview off, no preview")
	_opt("travel_preview", true)

	print("\n== Respawn")
	var far := Vector3(0, 0, 45)
	cam.end_travel_preview()
	# Away from the screen edge, or the unlocked camera pans.
	_mouse_to(get_viewport().get_visible_rect().size / 2.0)
	cam.locked = false
	cam.look_at_point(far)
	await _frames(1)
	me.die(null)
	await _frames(2)
	_check(not me.alive and _near(cam._focus, far, 4.0), "dying leaves an unlocked camera where it was")
	me.revive_now()
	await _frames(2)
	_check(me.alive and _near(cam._focus, me.global_position, 2.0), "respawning jumps an unlocked camera back to you")
	_check(not cam.locked, "and it stays unlocked")
	cam.look_at_point(far)
	await _frames(3)
	_check(_near(cam._focus, far, 4.0), "it jumps once, then you can look away again")
	# Respawn while holding the minimap: the look wins until you let go.
	me.die(null)
	await _frames(2)
	cam.peek_at(far)
	me.revive_now()
	await _frames(3)
	_check(_near(cam._focus, far), "a held minimap look isn't interrupted by the respawn")
	cam.end_peek()
	await _frames(1)
	_check(_near(cam._focus, me.global_position, 2.0), "letting go then jumps back to you")
	cam.locked = true
	await _wait(CameraRig.GLIDE_TIME + 0.2)

	print("\n== Settings")
	var settings: AudioSettings = load("res://ui/audio_settings.gd").new()
	add_child(settings)
	await _frames(1)
	_check(settings != null and settings._camera_boxes.size() == 7, "the Settings panel has a box per camera option")
	if settings != null and settings._camera_boxes.has("smooth_return"):
		settings._camera_boxes["smooth_return"].button_pressed = false
		_check(not Display.camera_option("smooth_return"), "unticking a box switches the option off")
		settings._camera_boxes["smooth_return"].button_pressed = true
	_check(settings._portrait_place != null and settings._portrait_place.item_count == 3 \
			and settings._portrait_place.get_item_text(0) == "Above Minimap", "Settings has a Portrait Position dropdown with three choices")
	settings._portrait_place.select(2)
	settings._portrait_place.item_selected.emit(2)
	_check(Display.portrait_place == "right", "picking Right Edge moves the portraits there")
	Display.portrait_place = "minimap"
	Display.load_settings()
	_check(Display.portrait_place == "right", "the portrait position saves and loads back")
	Display.set_portrait_place("minimap")
	_opt("offscreen_arrows", false)
	Display.camera_options["offscreen_arrows"] = true
	Display.load_settings()
	_check(not Display.camera_option("offscreen_arrows") and Display.camera_option("ally_keys"), "options save and load back")
	_opt("offscreen_arrows", true)


## Presses or lets go of the left mouse button off screen, away from the HUD.
func _left_button(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = Vector2(-50, -50)
	e.global_position = e.position
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _mouse_to(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)
	Input.flush_buffered_events()
