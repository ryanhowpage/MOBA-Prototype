extends Node
## Smoke test: the in-match speed test (core/speed_test.gd). Runs it over a
## stand-in match and checks that every step is measured, that no setting is
## saved meanwhile and all come back, also when the match ends in the middle,
## and that the report names the right culprit.
##   godot --headless --path . res://tests/speed_test_smoke.tscn

const SCRATCH := "user://speed_test_smoke.cfg"

var _failures := 0


func _ready() -> void:
	await get_tree().process_frame
	_check(not SpeedTest.possible(get_tree()), "without a match there is nothing to measure")
	_check(SpeedTest.run(get_tree()) == null, "and it does not start")
	_verdicts()

	Display.settings_path = SCRATCH
	Display.set_render_scale(83)
	Display.set_antialiasing(Display.AA_LOW)
	Display.set_shadow_quality(1)
	Display.set_vsync(true)
	Display.set_fps_cap(144)
	Display.set_map_detail(false)
	Display.set_effect("floor_marks", false)
	var mine := _state()
	var saved := FileAccess.get_file_as_string(SCRATCH)
	var world := Node3D.new()
	add_child(world)
	Game.world = world

	var t := _start()
	_check(t != null and SpeedTest.run(get_tree()) == null, "it runs in a match, one at a time")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(Display.trying, "settings are only tried, not saved")
	var seen := {}
	while t.report == "":
		seen[Display.render_scale] = true
		seen["cap %d" % Display.fps_cap] = true
		await get_tree().process_frame
	_check(seen.has(50) and seen.has(83) and seen.has("cap 0"), "it really changes them on the way: %s" % [seen.keys()])
	_check(t.rows.size() == SpeedTest.STEPS.size(), "every step was measured")
	_check(t.rows.all(func(r: Array) -> bool: return r[2].frame > 0.0), "each with a frame time")
	_check(_state() == mine, "all settings are back: %s" % [_state()])
	_check(not Display.trying and FileAccess.get_file_as_string(SCRATCH) == saved, "the settings file never changed")
	_check("render scale 83%" in t.report and "Held back by: " in t.report, "the report has the settings and a verdict")
	var copy: Button = t.find_child("Copy", true, false)
	_check(copy != null and t.find_child("Close", true, false) != null, "the result can be copied and closed")
	print(t.report)
	t.queue_free()
	await get_tree().process_frame

	# The match ends in the middle: everything still comes back.
	t = _start()
	while Display.render_scale != 50:
		await get_tree().process_frame
	t.queue_free()
	await get_tree().process_frame
	_check(_state() == mine and not Display.trying, "stopped halfway, all settings are back")
	_check(SpeedTest.current == null and SpeedTest.possible(get_tree()), "and it can run again")
	Game.world = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH))
	print("ALL PASSED" if _failures == 0 else "%d FAILURE(S)" % _failures)
	get_tree().quit(0 if _failures == 0 else 1)


func _start() -> SpeedTest:
	var t := SpeedTest.run(get_tree())
	if t != null:
		t.measure_s = 0.05
		t.settle_s = 0.02
	return t


func _state() -> Array:
	return SpeedTest.KEPT.keys().map(func(k: String) -> Variant: return Display.get(k)) \
		+ [Display.effects_off.duplicate(), Display.camera_option("screen_impact")]


func _row(title: String, key: String, ms: float) -> Array:
	return [title, key, {"frame": ms, "scripts": 4.0, "drawing": 2.0, "card": 5.0}]


func _verdicts() -> void:
	var card := [_row("a", "", 20.0), _row("b", "uncapped", 20.0), _row("c", "scale", 12.0), _row("b", "uncapped", 22.0)]
	_check(SpeedTest.limit(card) == "the graphics card", "much faster with fewer pixels: the graphics card")
	_check(is_equal_approx(SpeedTest.near(card, 2, "frame"), 21.0), "a step is compared with the rows around it")
	_check("c: 83 FPS, 12.0 ms (-9.0, graphics card 5.0)" in SpeedTest.compose(card, PackedStringArray()), "the report says what a step saves")
	card[2][2].frame = 19.5
	_check(SpeedTest.limit(card) == "the processor", "no faster with fewer pixels: the processor")
	card[0][2].frame = 33.3
	_check(SpeedTest.limit(card) == "V-Sync or the FPS cap", "faster with the cap off: the cap")
	# The first uncapped row is as slow as the match was; only a later one is fast.
	var calmer := [_row("a", "", 33.0), _row("b", "uncapped", 32.0), _row("c", "scale", 12.0), _row("b", "uncapped", 15.0)]
	_check(SpeedTest.limit(calmer) == "the graphics card", "a match that calms down later isn't taken for the cap")


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
