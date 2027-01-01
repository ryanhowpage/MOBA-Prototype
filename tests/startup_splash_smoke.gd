extends Node
## Headless check of the startup splash and the Licenses window.
##   godot --headless --path . res://tests/startup_splash_smoke.tscn

var _failures := 0


func _ready() -> void:
	var path: String = ProjectSettings.get_setting("application/boot_splash/image")
	_check(path != "" and FileAccess.file_exists(path), "the splash is the game's own picture")
	# tools/split_build.py moves pictures in art/ to a pack Godot opens after the splash.
	_check(not path.begins_with("res://art/"), "the splash stays in the main pack")
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	var back: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	_check(image.get_pixel(0, 0).to_html(false) == back.to_html(false), "the picture's edge is the window's color")

	var settings := AudioSettings.new()
	add_child(settings)
	settings.set_open(true)
	(settings.find_child("Licenses", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	var screen := LicensesScreen.open(get_tree())
	var text := screen.text_box.text
	for want in ["Godot Engine contributors", "Permission is hereby granted", "The Inter Project Authors", "FreeType"]:
		_check(text.contains(want), "Licenses holds: " + want)
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	get_viewport().push_input(esc)
	_check(screen.is_queued_for_deletion() and settings._panel.visible, "Esc closes Licenses and leaves Settings open")
	settings.set_open(false)
	print("startup_splash_smoke: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(0 if _failures == 0 else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
	print(("ok   " if ok else "FAIL ") + what)
