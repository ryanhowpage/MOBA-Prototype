extends Node
## Smoke test for the FPS and ping counter (ui/perf_counter.gd):
##   godot --headless --path . res://tests/perf_counter_smoke.tscn
## Checks its text offline and online, that the setting saves, that the key
## and the Settings checkbox switch it, and that a match has one clear of the
## minimap on both sides.

class FakeNet extends DedicatedServer:
	var ms := 32.0

	func _ready() -> void:
		pass

	func round_trip_ms() -> float:
		return ms


var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _press() -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F2
		ev.shift_pressed = true
		ev.pressed = down
		Input.parse_input_event(ev)
	await _frames(3)


func _run() -> void:
	get_tree().current_scene = null
	var old_path: String = Display.settings_path
	Display.settings_path = "user://perf_counter_test.cfg"
	Display.set_perf_counter(true)
	var net := FakeNet.new()
	var counter := PerfCounter.new()
	counter.net = net
	add_child(counter)
	await _frames(2)
	_check(counter._label.text.ends_with(" FPS   32 ms"), "online shows FPS and ping (%s)" % counter._label.text)
	var calm: Color = counter._label.modulate
	net.ms = 200.0
	counter._wait = 0.0
	await _frames(2)
	_check(counter._label.modulate != calm and counter._label.modulate.a < 0.7, "a high ping turns the line warm, still faint")
	counter.net = null
	counter._wait = 0.0
	await _frames(2)
	_check(counter._label.text.ends_with(" FPS"), "offline shows only FPS (%s)" % counter._label.text)
	counter.free()
	net.free()

	get_window().size = Vector2i(1280, 720)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 600:
		await _frames(1)
		if not get_tree().root.find_children("*", "PerfCounter", true, false).is_empty() and not Game.offline_loading:
			break
	var found := get_tree().root.find_children("*", "PerfCounter", true, false)
	_check(found.size() == 1, "a match has one counter")
	if found.size() == 1:
		var label: Label = found[0]._label
		var hud: Hud = get_tree().root.find_children("*", "Hud", true, false)[0]
		for side in Display.MINIMAP_SIDES:
			Display.set_minimap_side(side)
			await _frames(2)
			_check(not label.get_global_rect().intersects(hud._minimap.get_global_rect()), "clear of the minimap, %s" % side)
		Display.set_minimap_side("right")
		var help_open: bool = hud._help_expanded
		await _press()
		_check(not label.visible and not Display.perf_counter, "Shift+F2 hides it")
		_check(hud._help_expanded == help_open, "Shift+F2 leaves the controls list (F2) alone")
		Display.perf_counter = true
		Display.load_settings()
		_check(not Display.perf_counter, "off is saved")
		await _press()
		_check(label.visible and Display.perf_counter, "Shift+F2 shows it again")
		# Audio skips its own Settings panel when headless.
		var panel: AudioSettings = load("res://ui/audio_settings.gd").new()
		add_child(panel)
		await _frames(3)
		var boxes := panel.find_children("*", "CheckBox", true, false).filter(func(b): return b.text == "FPS And Ping Counter")
		_check(boxes.size() == 1 and boxes[0].button_pressed, "Settings has the checkbox, ticked")
		if boxes.size() == 1:
			boxes[0].button_pressed = false
			_check(not label.visible, "unticking it hides the counter")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Display.settings_path))
	Display.settings_path = old_path
	Display.load_settings()
	print("perf_counter_smoke: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)
