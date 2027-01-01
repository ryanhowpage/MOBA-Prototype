extends Node
## Smoke test: the slow-frame log (core/frame_log.gd). Feeds it frames,
## then reads the file back: one SLOW line per frame over 50 ms with its
## phase and recent casts, a SUMMARY line with the right FPS math, the
## setting's default (off in main, on in DEV) and the per-frame cost.
##   godot --headless --path . res://tests/frame_log_smoke.tscn

const SCRATCH := "user://frame_log_smoke"

var _failures := 0


func _ready() -> void:
	set_process(false)
	set_process_input(false)
	_check(not FrameLog.active, "headless: the log does not start by itself")
	FrameLog.settings_path = SCRATCH + "/frame_log.cfg"
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FrameLog.settings_path))
	_check(FrameLog.wanted() == BuildChannel.is_dev(), "with no saved choice it follows the channel (on in DEV, off in main)")

	# Both online play and replays use the client scene. Wait for the test
	# scene to finish entering the tree before installing the session.
	await get_tree().process_frame
	var original_path := scene_file_path
	scene_file_path = "res://net/client.tscn"
	var net := DedicatedServer.instance(get_tree())
	_check(FrameLog.current_phase() == "online match", "a live client is logged as online")
	net.replaying = true
	_check(FrameLog.current_phase() == "replay", "the same scene is logged as replay during playback")
	net.replaying = false
	scene_file_path = original_path
	FrameLog.start(SCRATCH)
	_check(FrameLog.active, "start() turns it on")
	var t := Time.get_ticks_usec()
	# A compile completed before a fast frame must not be counted on a later hitch.
	FrameLog._compiles_last = FrameLog._pipeline_compiles() - 3
	for i in 200:
		t += 8000
		FrameLog.record_frame(8000, t)
	# Recent events are stamped with the real clock: line the fake one up.
	Game.emit_fx("cast", null, Vector3.ZERO, {"key": "Q"})
	FrameLog.note("effect shot")
	t = Time.get_ticks_usec() + 120000
	FrameLog.record_frame(120000, t)
	t += 30000
	FrameLog.record_frame(30000, t)
	# Per-frame cost on a normal (fast) frame.
	var t0 := Time.get_ticks_usec()
	for i in 20000:
		t += 8000
		FrameLog.record_frame(8000, t)
	var per := float(Time.get_ticks_usec() - t0) / 20000.0
	print("record_frame: %.2f us per normal frame" % per)
	_check(per < 50.0, "a normal frame costs microseconds (%.2f us)" % per)
	var path := FrameLog.file_path
	FrameLog.stop()
	_check(not FrameLog.active, "stop() turns it off")

	var text := FileAccess.get_file_as_string(path)
	var slow := []
	var summaries := []
	for line in text.split("\n"):
		if "  SLOW " in line:
			slow.append(line)
		elif "  SUMMARY " in line:
			summaries.append(line)
	_check(text.begins_with("# The Relay frame log."), "file starts with the header")
	_check(slow.size() == 1, "exactly one SLOW line (got %d)" % slow.size())
	if slow.size() == 1:
		_check("SLOW 120.0 ms" in slow[0], "SLOW line has the frame length")
		_check("phase=" in slow[0] and "pipeline_compiles=0 " in slow[0] and "nodes=" in slow[0], "SLOW line has phase, compiles and counts")
		_check("cast" in slow[0] and "effect shot" in slow[0], "SLOW line lists the recent cast and effect")
	_check(summaries.size() >= 1, "a SUMMARY line is written (minute or on stop)")

	var frames := PackedFloat32Array()
	for i in 99:
		frames.append(10.0)
	frames.append(100.0)
	var line := FrameLog.summary_line({"frames": frames, "phases": {"match": 1090.0}, "seconds": 1.09})
	print(line)
	_check("frames=100" in line, "summary counts frames")
	_check("avg_fps=91.7" in line, "summary average FPS (100 frames in 1.09 s)")
	_check("1%_low_fps=10.0" in line, "summary 1% low = slowest 1% (one 100 ms frame)")
	_check("worst=100.0 ms" in line and "over_50ms=1" in line and "over_33ms=1" in line, "summary worst frame and counts")
	_check("match 1s" in line, "summary time per phase")

	# A restart in the same second gets a new file, not the old one wiped.
	FrameLog.start(SCRATCH)
	var second := FrameLog.file_path
	FrameLog.stop()
	_check(second != path and FileAccess.get_file_as_string(path) == text, "a quick restart keeps the earlier file")

	await _check_parts()

	FrameLog.set_enabled(true)
	_check(FrameLog.active and FrameLog.wanted(), "the setting turns it on and is saved")
	FrameLog.set_enabled(false)
	_check(not FrameLog.active and not FrameLog.wanted(), "the setting turns it off and is saved")

	for f in DirAccess.get_files_at(SCRATCH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH + "/" + f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH))
	print("ALL PASSED: 0 failure(s)" if _failures == 0 else "%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Real frames with a deliberate 80 ms stall in one step each: the slow line
## must name that step.
func _check_parts() -> void:
	FrameLog.start(SCRATCH)
	var path := FrameLog.file_path
	var stall := func() -> void: OS.delay_msec(80)
	await get_tree().process_frame
	await get_tree().process_frame
	var spots := {
		"after": func() -> void: get_tree().create_timer(0.0).timeout.connect(stall),
		"physics": func() -> void: get_tree().physics_frame.connect(stall, CONNECT_ONE_SHOT),
		"start": func() -> void: get_tree().process_frame.connect(stall, CONNECT_ONE_SHOT),
		"scripts": func() -> void: set_process(true),
		"input": func() -> void:
			set_process_input(true)
			var key := InputEventKey.new()
			key.keycode = KEY_F24
			key.pressed = true
			Input.parse_input_event(key)}
	for spot in spots:
		# Headless never draws, so what runs before drawing can't be told
		# apart from what runs after it.
		var part: String = "between" if spot == "after" and FrameLog._draw_end == 0 and DisplayServer.get_name() == "headless" else spot
		spots[spot].call()
		# Long enough for the stalled frame to end and be written up.
		for i in 12:
			await get_tree().process_frame
		_check(int(FrameLog._slow_parts.get(part, 0)) == 1, "an 80 ms stall in %s is logged there (%s)" % [spot, FrameLog._slow_parts])
		FrameLog._slow_parts = {}

	# The steps a headless run never reaches, with marks set by hand.
	var at := 1000000
	FrameLog._scripts_end = at + 1000
	FrameLog._draw_start = at + 3000
	FrameLog._draw_end = at + 6000
	FrameLog._input_start = at + 10000
	FrameLog._physics_start = at + 15000
	FrameLog._process_start = at + 21000
	_check(FrameLog.frame_parts(at, at + 28000) == PackedFloat32Array([1, 2, 3, 4, 5, 6, 7]), "every step gets its own time")
	FrameLog._input_start = 0
	FrameLog._physics_start = 0
	_check(FrameLog.frame_parts(at, at + 28000) == PackedFloat32Array([1, 2, 3, 15, 0, 0, 7]), "without input or a physics tick the wait counts as between")
	FrameLog._clear_marks()
	var total := 0.0
	for ms in FrameLog.frame_parts(at, at + 28000):
		total += ms
	_check(is_equal_approx(total, 28.0), "missing marks still add up to the frame")

	# The watch thread: on time during the stalls above, late when it's held up.
	var now := Time.get_ticks_usec()
	_check(FrameLog.held_up_ms(now - 5000, now) == 0.0, "a watch thread on time reports no pause")
	FrameLog._beat_mutex.lock()
	FrameLog._beat_late.append([now - 10000, 60000])
	FrameLog._beat_mutex.unlock()
	_check(is_equal_approx(FrameLog.held_up_ms(now - 75000, now), 60.0), "a pause of the whole game is reported")
	_check(FrameLog.held_up_ms(now - 5000, now) == 0.0, "a pause before this frame is not")
	FrameLog.stop()
	_check(FrameLog._beat_thread == null and not get_tree().process_frame.is_connected(FrameLog._mark_process), "stop() ends the watch thread and the marks")
	var text := FileAccess.get_file_as_string(path)
	_check(text.count("  SLOW ") >= 5 and text.count("parts=[scripts ") == text.count("  SLOW ") and "whole_game_paused=" in text, "each slow line lists the steps")


func _process(_delta: float) -> void:
	set_process(false)
	if FrameLog.active:
		OS.delay_msec(80)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F24:
		set_process_input(false)
		OS.delay_msec(80)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
