extends Node
## Headless test for the start of a match (visuals/match_intro.gd), offline:
##   godot --headless --path . res://tests/match_intro_smoke.tscn
## Relay Prime: the flight goes from red's core over the middle to the player
## and ends exactly where the match camera is, before the first wave, with the
## HUD, bars and fog back. Then skipping it (keys keep their job, clicks and
## Space don't), a match that ends in the middle, and the cases without one.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _hud: Hud
var _rig: CameraRig


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	MatchIntro.enabled = true
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_map = MatchSetup.MAP_PRIME
	Game.picked_team_size = 5
	Game.picked_champion = setup.blue_team[1]
	Game.player = null
	get_tree().change_scene_to_file("res://main.tscn")
	await _until(func() -> bool: return Game.player != null and is_instance_valid(Game.world) and Game.world.get("_started"), 90.0)
	_hud = Game.world._match_hud
	_rig = Game.camera
	# Unlocked, the camera doesn't follow the player by itself.
	_rig.locked = false
	_rig.look_at_point(Vector3.ZERO)
	await _flight()
	await _skips()
	_without()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> bool:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
	return ok


func _until(done: Callable, limit := 20.0) -> bool:
	var end := Time.get_ticks_msec() + limit * 1000.0
	while Time.get_ticks_msec() < end:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _seen_from() -> Vector2:
	var c := MatchIntro.playing._cam
	var o := c.global_position
	var d := -c.global_basis.z
	return Vector2(o.x - d.x * o.y / d.y, o.z - d.z * o.y / d.y)


func _flight() -> void:
	print("\n== The flight")
	var m := MatchIntro.playing
	if not _check(m != null, "a match starts with it"):
		return
	var at: Vector3 = Game.player.global_position
	var red := Game.units.filter(func(u) -> bool: return u is CoreStructure and u.team == 1)[0] as Node3D
	_check(not _hud.visible and m._cam.current and FogOverlay.lifted, "the HUD is away, it has the camera, and the darkness is lifted")
	_check(_seen_from().distance_to(Vector2(red.global_position.x, red.global_position.z)) < 15.0, "it starts at red's core")
	# The picture is still black.
	await _until(func() -> bool: return m._t > 0.1)
	_check(Game.units.all(func(u) -> bool: return u.team != 1 or not u.is_champion or not u.visible), "red's Voyagers stay hidden (%.2f s)" % m._t)
	await _until(func() -> bool: return m._t > MatchIntro.LENGTH * MatchIntro.LOW * 0.5)
	_check(_seen_from().length() < at.length() * 0.3, "halfway it is over the middle")
	await _until(func() -> bool: return m._t > MatchIntro.LENGTH * MatchIntro.LOW + 0.3)
	_check(not FogOverlay.lifted and FogOverlay.share < 1.0, "the fog comes back softly")
	# The last picture, and the match camera's own.
	var last := Transform3D()
	var handed := [Transform3D()]
	m.finished.connect(func() -> void: handed[0] = _rig.global_transform)
	while is_instance_valid(m) and not m._over:
		last = m._cam.global_transform
		await get_tree().process_frame
	await get_tree().process_frame
	_check(MatchIntro.playing == null and _rig.current and _hud.visible and not FogOverlay.lifted and FogOverlay.share == 1.0, "then camera, HUD and fog are back")
	_check(not _rig.locked and _rig.is_processing(), "an unlocked camera stays unlocked")
	_check(last.origin.distance_to(handed[0].origin) < 0.6 and last.basis.z.distance_to(handed[0].basis.z) < 0.05, "without a jump (%.2f m)" % last.origin.distance_to(handed[0].origin))
	_rig.locked = true
	_check(MatchIntro.LENGTH < Game.world.FIRST_WAVE_DELAY - 0.4, "before the first wave")


func _again() -> MatchIntro:
	Game.match_time = 0.0
	var m := MatchIntro.begin(_hud)
	await get_tree().process_frame
	await get_tree().process_frame
	return m


func _key(code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code
		ev.keycode = code
		ev.pressed = down
		Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _skips() -> void:
	print("\n== Skipping it")
	await _again()
	_key(KEY_ALT)
	_check(MatchIntro.playing != null, "Alt alone (Alt+Tab) doesn't")
	_key(KEY_P)
	_check(MatchIntro.playing == null and _hud.visible and _rig.current and _hud._shop.visible, "the shop's key does, and opens the shop at once")
	_hud._shop.hide()
	await _again()
	_key(KEY_ESCAPE)
	_check(MatchIntro.playing == null and not Audio.settings_open(), "Esc does, and nothing else")
	await _again()
	var order = Game.player.move_target if "move_target" in Game.player else null
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_RIGHT
		ev.pressed = down
		ev.position = Vector2(300, 200)
		Input.parse_input_event(ev)
	Input.flush_buffered_events()
	_check(MatchIntro.playing == null and (order == null or Game.player.move_target == order), "a click does, and sends nobody anywhere")
	var m: MatchIntro = await _again()
	var bar = Game.player.get("_bar_root")
	_check(bar == null or not bar.visible, "bars are hidden meanwhile")
	m.finish()
	_check(bar == null or bar.visible, "and back afterwards")


func _without() -> void:
	print("\n== No intro")
	Game.match_time = 0.0
	_check(MatchIntro.wanted(_hud), "in this match at 0:00: yes")
	Display.set_effect("match_intro", false)
	_check(not MatchIntro.wanted(_hud), "switched off in Settings: no")
	Display.set_effect("match_intro", true)
	Game.match_time = 60.0
	_check(not MatchIntro.wanted(_hud), "back in a running match: no")
	Game.match_time = 0.0
	_hud.lesson_match = true
	_check(not MatchIntro.wanted(_hud), "a lesson: no")
	_hud.lesson_match = false
	_check(not MatchIntro.wanted(null), "without the player's HUD (spectators): no")
	MatchIntro.begin(_hud)
	Game.end_match(0)
	_check(MatchIntro.playing == null and _rig.current and _hud._post_game != null, "a match that ends in the middle ends it first")
