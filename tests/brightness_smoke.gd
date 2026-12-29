extends Node
## Headless test for the match lighting and the Brightness setting. Run:
##   godot --headless --path . res://tests/brightness_smoke.tscn
## Checks the Lit Hull match lighting (map/map_look.gd: AgX, key, fill, ambient,
## glow, SSAO and the Post-Processing setting),
## that Display.set_brightness clamps to 70%..140% and saves, that a running
## match's environment follows the setting at once, and that the Settings
## panel (F10) has a Brightness slider wired to it.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	# Settings saved during the run go to a scratch file, so the run never
	# changes the real display_settings.cfg.
	var old_path := Display.settings_path
	var scratch := "user://brightness-smoke-%d.cfg" % Time.get_ticks_usec()
	Display.settings_path = scratch
	await _run()
	Display.settings_path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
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
	var saved := Display.brightness
	Display.set_brightness(5.0)
	_check(is_equal_approx(Display.brightness, Display.BRIGHTNESS_MAX), "brightness caps at 140%")
	Display.set_brightness(0.0)
	_check(is_equal_approx(Display.brightness, Display.BRIGHTNESS_MIN), "brightness floors at 70%")
	Display.set_brightness(1.2)
	Display.brightness = 1.0
	Display.load_settings()
	_check(is_equal_approx(Display.brightness, 1.2), "brightness is saved and loaded")
	Display.set_brightness(1.0)

	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(20)
	var envs := get_tree().root.find_children("*", "WorldEnvironment", true, false)
	_check(envs.size() == 1, "the match has one world environment")
	if envs.is_empty():
		return
	var env: Environment = envs[0].environment
	_check(is_equal_approx(env.ambient_light_energy, MapLook.AMBIENT_ENERGY), "ambient light uses the map look's energy")
	_check(env.tonemap_mode == Environment.TONE_MAPPER_AGX, "AgX tone mapping")
	_check(env.glow_enabled and is_equal_approx(env.glow_intensity, 0.6) and is_equal_approx(env.glow_hdr_threshold, 1.3), "glow blooms only self-lit parts")
	var suns: Array = []
	var fills: Array = []
	for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
		(fills if l.name == "FillLight" else suns).append(l)
	_check(suns.size() >= 1 and is_equal_approx(suns[0].light_energy, MapLook.KEY_ENERGY), "key light uses the map look's energy")
	_check(fills.size() == 1 and not fills[0].shadow_enabled, "one shadowless cool fill light")
	var post_saved := Display.post_quality
	Display.set_post_quality(Display.POST_HIGH)
	_check(env.ssao_enabled, "Post-Processing High turns SSAO on in the match")
	Display.set_post_quality(Display.POST_OFF)
	_check(not env.ssao_enabled, "Post-Processing Off turns SSAO off at once")
	Display.post_quality = Display.POST_HIGH
	Display.load_settings()
	_check(Display.post_quality == Display.POST_OFF, "the Post-Processing setting is saved and loaded")
	Display.set_post_quality(post_saved)
	if not suns.is_empty():
		var previous := Display.shadow_quality
		Display.set_shadow_quality(0)
		_check(not suns[0].shadow_enabled, "Off disables match shadows")
		Display.set_shadow_quality(1)
		_check(suns[0].shadow_enabled, "Low enables match shadows")
		Display.set_shadow_quality(previous)
	_check(env.adjustment_enabled and is_equal_approx(env.adjustment_brightness, 1.0), "default brightness is 100%")
	Display.set_brightness(1.25)
	_check(is_equal_approx(env.adjustment_brightness, 1.25), "the match follows the Brightness setting at once")

	# Headless runs have no Settings panel on the Audio autoload; make one.
	var panel: AudioSettings = load("res://ui/audio_settings.gd").new()
	add_child(panel)
	await _frames(1)
	var slider: HSlider = panel._brightness
	_check(slider != null and is_equal_approx(slider.min_value, 0.7) and is_equal_approx(slider.max_value, 1.4), "Settings has a 70%..140% Brightness slider")
	slider.value = 0.9
	_check(is_equal_approx(Display.brightness, 0.9) and is_equal_approx(env.adjustment_brightness, 0.9), "moving the slider changes the match")
	panel.queue_free()
	Display.set_brightness(saved)
