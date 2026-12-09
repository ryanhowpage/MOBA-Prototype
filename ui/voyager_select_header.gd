extends HBoxContainer

var title := DarkRelay.label("", 28)
var clock := DarkRelay.label("", 18)


func _init() -> void:
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(title)
	var pill := StyleBoxFlat.new()
	pill.bg_color = DarkRelay.HULL
	pill.set_corner_radius_all(12)
	pill.content_margin_left = 12
	pill.content_margin_right = 12
	clock.add_theme_stylebox_override("normal", pill)
	clock.add_theme_color_override("font_color", DarkRelay.GOLD_TEXT)
	clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clock.hide()
	add_child(clock)


func show_time(seconds: float, timed: bool) -> void:
	clock.visible = timed
	if timed:
		clock.text = "%d s" % ceili(maxf(seconds, 0.0))
