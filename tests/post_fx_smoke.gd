extends Node
## Headless test for match post-processing (visuals/post_fx.gd). Run:
##   godot --headless --path . res://tests/post_fx_smoke.tscn
## Checks every map has its own color grade, that the grades stay gentle
## (black, white, mid gray and the team colors barely move), the lookup
## table, the Post-Processing setting (levels, save/load, the old Ambient
## Occlusion checkbox carried over), that a running match follows the
## setting at once (ambient occlusion and the outline pass), and that the
## Settings panel has the Post-Processing dropdown.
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


static func _diff(a: Color, b: Color) -> float:
	return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))


func _run() -> void:
	# Grades.
	var mids := {}
	for id in MatchSetup.MAPS:
		_check(PostFx.GRADES.has(id), "%s has its own color grade" % id)
		var gray := PostFx.graded(Color(0.5, 0.5, 0.5), id)
		mids[id] = gray
		# PUNCH lifts mid gray a little on purpose; the rest is the map's own tint.
		var lifted := 0.5 + PostFx.PUNCH * (0.5 - PostFx.PIVOT)
		_check(_diff(gray, Color(lifted, lifted, lifted)) < 0.035, "%s keeps mid gray close (%s)" % [id, gray])
		var lane := PostFx.graded(Color(0.6, 0.58, 0.55), id).get_luminance() - PostFx.graded(Color(0.25, 0.24, 0.26), id).get_luminance()
		_check(lane > 0.36, "%s sets a dark Voyager further off a pale lane (%.2f, 0.33 before)" % [id, lane])
		_check(_diff(PostFx.graded(Color.BLACK, id), Color.BLACK) < 0.03, "%s keeps black near black" % id)
		_check(_diff(PostFx.graded(Color.WHITE, id), Color.WHITE) < 0.045, "%s keeps white near white" % id)
		for t in Game.TEAMS:
			var c := Game.team_color(t)
			var g := PostFx.graded(c, id)
			var dh := absf(wrapf(g.h - c.h, -0.5, 0.5)) * 360.0
			_check(dh < 6.0 and absf(g.v - c.v) < 0.06, "%s keeps team %d's color true (hue %.1f deg)" % [id, t, dh])
	_check(_diff(mids["prime"], mids["spire"]) > 0.004 and _diff(mids["prime"], mids["delta"]) > 0.004 \
		and _diff(mids["spire"], mids["delta"]) > 0.004, "the three maps grade differently")
	var lut := PostFx.lut(MatchSetup.MAP_PRIME)
	_check(lut != null and lut.get_width() == PostFx.LUT_SIZE and lut.get_depth() == PostFx.LUT_SIZE, "the lookup table is %d cubed" % PostFx.LUT_SIZE)
	_check(PostFx.lut(MatchSetup.MAP_PRIME) == lut, "lookup tables are built once and shared")
	_check(PostFx.lut("no_such_map") == PostFx.lut(""), "unknown maps use the neutral grade")

	# Setting.
	var saved_path: String = Display.settings_path
	var saved_level: int = Display.post_quality
	Display.settings_path = "user://post_fx_smoke_display.cfg"
	Display.set_post_quality(9)
	_check(Display.post_quality == Display.POST_HIGH, "levels cap at High")
	Display.set_post_quality(Display.POST_LOW)
	Display.post_quality = Display.POST_HIGH
	Display.load_settings()
	_check(Display.post_quality == Display.POST_LOW, "Post-Processing is saved and loaded")
	var old := ConfigFile.new()
	old.set_value("display", "ambient_occlusion", false)
	old.save(Display.settings_path)
	Display.post_quality = Display.POST_HIGH
	Display.load_settings()
	_check(Display.post_quality == Display.POST_OFF, "an old Ambient Occlusion off setting becomes Post-Processing Off")
	old = ConfigFile.new()
	old.set_value("display", "ambient_occlusion", true)
	old.save(Display.settings_path)
	Display.load_settings()
	_check(Display.post_quality == Display.POST_HIGH, "an old Ambient Occlusion on setting becomes Post-Processing High")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Display.settings_path))

	# A headless server builds no post-processing.
	Game.presentation = false
	PostFx._luts.clear()
	var sm: Node3D = load("res://net/server_main.gd").new()
	sm.set_meta("no_boot", true)
	add_child(sm)
	Game.reset()
	Game.world = sm
	sm._build_environment()
	sm._build_map(1, false, MatchSetup.MAP_SPIRE)
	_check(sm.find_children("PostOutline", "", true, false).is_empty(), "a server builds no outline pass")
	_check(PostFx._luts.is_empty(), "a server builds no color lookup tables")
	_check(not Display.post_quality_changed.is_connected(sm._on_post_quality_changed), "a server doesn't follow the Post-Processing setting")
	sm.queue_free()
	await _frames(2)
	Game.reset()
	Game.presentation = true

	# A running match.
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	var envs := get_tree().root.find_children("*", "WorldEnvironment", true, false)
	_check(envs.size() == 1, "the match has one world environment")
	if not envs.is_empty():
		var env: Environment = envs[0].environment
		_check(env.adjustment_enabled and env.adjustment_color_correction == PostFx.lut(Game.map_id), "the match uses its map's grade (%s)" % Game.map_id)
		_check(PostFx._luts.size() == 1, "a match builds only its own map's lookup table")
		var outlines := get_tree().root.find_children("PostOutline", "MeshInstance3D", true, false)
		_check(outlines.size() == 1, "the match has one outline pass")
		if outlines.size() == 1:
			var o: MeshInstance3D = outlines[0]
			var mat := o.material_override as ShaderMaterial
			_check(mat != null and mat.render_priority == Material.RENDER_PRIORITY_MIN, "the outline pass draws under every effect")
			_check(o.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "the outline pass casts no shadow")
			Display.set_post_quality(Display.POST_OFF)
			_check(not o.visible and not env.ssao_enabled, "Off hides the outline and turns ambient occlusion off at once")
			Display.set_post_quality(Display.POST_LOW)
			_check(o.visible and env.ssao_enabled, "Low shows the outline with ambient occlusion")
			Display.set_post_quality(Display.POST_HIGH)
			_check(o.visible and env.ssao_enabled, "High shows the outline with ambient occlusion")

	# Settings panel. Headless runs have no Settings panel on the Audio autoload; make one.
	var panel: AudioSettings = load("res://ui/audio_settings.gd").new()
	add_child(panel)
	await _frames(1)
	var pick: OptionButton = panel._post_quality
	_check(pick != null and pick.item_count == 3 and pick.get_item_text(0) == "Off" and pick.get_item_text(2) == "High", "Settings has an Off/Low/High Post-Processing dropdown")
	if pick != null:
		pick.select(1)
		pick.item_selected.emit(1)
		_check(Display.post_quality == Display.POST_LOW, "picking Low in Settings sets it")
	panel.queue_free()
	var main := get_tree().current_scene
	main.queue_free()
	await _frames(2)
	_check(not Display.post_quality_changed.get_connections().any(func(c): return c.callable.get_object() == main), "a closed match stops following the Post-Processing setting")
	Display.set_post_quality(saved_level)
	Display.settings_path = saved_path
	Display.set_post_quality(saved_level)
