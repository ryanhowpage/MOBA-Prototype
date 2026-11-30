extends Node
## Headless test for map smoothing and the Antialiasing setting. Run:
##   godot --headless --path . res://tests/map_smoothness_smoke.tscn
## Checks Display.set_antialiasing clamps, saves and loads, that each level
## sets the window's MSAA and screen-space filter (High: MSAA 4x + SMAA by
## default), that the Settings panel (F10) has an Antialiasing picker, and
## that on Relay Prime, The Delta and The Spire every map shader that uses the
## antialiasing helpers (visuals/shader_aa.gd) has them pasted in, with no
## hard step() seams left in the lane plating.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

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


func _run() -> void:
	var saved := Display.antialiasing
	_check(Display.AA_DEFAULT == Display.AA_HIGH, "antialiasing defaults to High")
	Display.set_antialiasing(99)
	_check(Display.antialiasing == Display.AA_HIGH, "antialiasing caps at High")
	Display.set_antialiasing(-3)
	_check(Display.antialiasing == Display.AA_OFF, "antialiasing floors at Off")
	Display.set_antialiasing(Display.AA_MEDIUM)
	Display.antialiasing = Display.AA_OFF
	Display.load_settings()
	_check(Display.antialiasing == Display.AA_MEDIUM, "antialiasing is saved and loaded")
	var want := {
		Display.AA_OFF: [Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_DISABLED],
		Display.AA_LOW: [Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA],
		Display.AA_MEDIUM: [Viewport.MSAA_2X, Viewport.SCREEN_SPACE_AA_SMAA],
		Display.AA_HIGH: [Viewport.MSAA_4X, Viewport.SCREEN_SPACE_AA_SMAA],
	}
	var root := get_tree().root
	for level in want:
		Display.antialiasing = level
		Display._apply_antialiasing()
		_check(root.msaa_3d == want[level][0] and root.screen_space_aa == want[level][1],
			"%s sets MSAA %d and screen-space AA %d" % [Display.AA_NAMES[level], want[level][0], want[level][1]])
	_check(int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d")) == Viewport.MSAA_4X
		and int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/screen_space_aa")) == Viewport.SCREEN_SPACE_AA_SMAA,
		"the project starts at High (MSAA 4x + SMAA) before settings load")
	Display.set_antialiasing(saved)

	var panel: AudioSettings = load("res://ui/audio_settings.gd").new()
	add_child(panel)
	await _frames(1)
	var pick: OptionButton = panel._antialiasing
	_check(pick != null and pick.item_count == Display.AA_NAMES.size(), "Settings has an Antialiasing picker with every level")
	if pick != null:
		pick.select(Display.AA_LOW)
		pick.item_selected.emit(Display.AA_LOW)
		_check(Display.antialiasing == Display.AA_LOW, "picking a level in Settings applies it")
	Display.set_antialiasing(saved)
	panel.queue_free()

	var setup: MatchSetup = load("res://data/match_setup.tres")
	for map in ["prime", "delta", "spire"]:
		setup.mode = MatchSetup.Mode.THREE_TEAMS if map == "delta" else MatchSetup.Mode.CLASSIC
		Game.picked_champion = setup.blue_team[0]
		Game.picked_team_size = 3 if map == "spire" else 5
		get_tree().change_scene_to_file("res://main.tscn")
		await _frames(20)
		var using := 0
		var missing := 0
		var hard_seams := 0
		var leftover := 0
		for mi in root.find_children("*", "GeometryInstance3D", true, false):
			var mats: Array = [mi.material_override]
			if mi is MeshInstance3D and mi.mesh != null:
				for s in mi.mesh.get_surface_count():
					mats.append(mi.mesh.surface_get_material(s))
			for m in mats:
				if not (m is ShaderMaterial) or m.shader == null:
					continue
				var code: String = m.shader.code
				if code.contains("#AA"):
					leftover += 1
				if code.contains("aa_step(") or code.contains("aa_line(") or code.contains("aa_soft_line(") or code.contains("aa_smooth(") or code.contains("aa_detail("):
					using += 1
					if not code.contains("float aa_soft_line("):
						missing += 1
				if code.contains("step(0.025, f.x)"):
					hard_seams += 1
		_check(using > 0, "%s: map shaders use the antialiasing helpers (%d materials)" % [map, using])
		_check(missing == 0 and leftover == 0, "%s: every one has the helpers pasted in" % map)
		_check(hard_seams == 0, "%s: no hard step() seams left in the lane plating" % map)
	setup.mode = MatchSetup.Mode.CLASSIC
