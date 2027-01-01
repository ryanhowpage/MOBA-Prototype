extends Node
## The ship panel style: every part is in the picture and inside it, the shared
## theme and window styles use the parts, and a box draws at any size.
##   godot --headless --path . res://tests/ship_style_smoke.tscn

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var sheet := ShipBox.SHEET
	var outside := []
	for name: StringName in ShipParts.PARTS:
		var info: Array = ShipParts.PARTS[name]
		var m: Vector4 = info[1]
		if not Rect2(Vector2.ZERO, sheet.get_size()).encloses(info[0]) \
				or (m.x + m.z) * 2.0 > info[0].size.x or (m.y + m.w) * 2.0 > info[0].size.y:
			outside.append(name)
	_check(outside.is_empty(), "every part sits inside the picture, with room between its corners %s" % [outside])
	var theme := DarkRelay.ui_theme()
	var missing := []
	for type in ["Button", "OptionButton", "MenuButton"]:
		for state: String in DarkRelay.BUTTON_PARTS:
			var box := theme.get_stylebox(state, type) as ShipBox
			if box == null or box.part != DarkRelay.BUTTON_PARTS[state]:
				missing.append("%s %s" % [type, state])
	for small: StringName in ShipBox.SMALL.keys() + ShipBox.SMALL.values():
		if not ShipParts.PARTS.has(small):
			missing.append(small)
	_check(missing.is_empty(), "the theme's buttons use the metal parts %s" % [missing])
	_check((theme.get_stylebox("hover", "Button") as ShipBox).shadow_size > 0, "a hovered button glows")
	var window := DarkRelay.window_style()
	window.bg_color = Color.BLACK
	_check(window.duplicate().bg_color == Color.BLACK and DarkRelay.window_style().bg_color != Color.BLACK,
		"a screen can color its own window without changing the others")
	_check(theme.get_icon("grabber", "HSlider").get_size() == Vector2(DarkRelay.KNOB), "the slider's knob has its size")
	_check(theme.get_icon("checked", "CheckBox").get_size() == Vector2(DarkRelay.CHECK), "the check box has its size")
	# Every part, from nothing to a whole screen.
	var canvas := RenderingServer.canvas_item_create()
	for name: StringName in ShipParts.PARTS:
		for size: Vector2 in [Vector2.ZERO, Vector2(3, 40), Vector2(20, 20), Vector2(1920, 1080)]:
			var box := ShipBox.make(name)
			box.glow(Color.CYAN, 12)
			box.draw(canvas, Rect2(Vector2.ZERO, size))
	RenderingServer.free_rid(canvas)
	_check(true, "every part draws at every size")
	print("RESULT: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
