extends HBoxContainer
## Voyager select header, shared by offline, online, The Spire and The Delta:
## a dim mode label on the left, the centered title ("Voyager Select" in blue,
## " · 5v5 · map" dimmer) with the gold status line under it, and the turn
## timer pill on the right.

const SIDE_WIDTH := 260.0

## Set `title.text` as before ("Voyager Select  ·  5v5  ·  Relay Prime"); the
## shown heading colors the part after the first "·" dimmer.
var title := DarkRelay.title_label("", DarkRelay.FS_DISPLAY)
var status := DarkRelay.label("", DarkRelay.FS_SUB)
var mode_label := DarkRelay.label("", DarkRelay.FS_SMALL)
var clock := DarkRelay.title_label("", 20)
var _heading := RichTextLabel.new()
var _shown := "\u0000"


func _init() -> void:
	add_theme_constant_override("separation", 12)
	var left := Control.new()
	left.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	add_child(left)
	mode_label.add_theme_color_override("font_color", VoyagerSelectLayout.DIM)
	mode_label.set_anchors_preset(Control.PRESET_TOP_LEFT)
	mode_label.position = Vector2(0, 6)
	left.add_child(mode_label)

	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 4)
	add_child(center)
	title.hide()
	center.add_child(title)
	_heading.bbcode_enabled = true
	_heading.fit_content = true
	_heading.scroll_active = false
	_heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	_heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heading.add_theme_font_size_override("normal_font_size", DarkRelay.FS_DISPLAY)
	_heading.add_theme_font_override("normal_font", DarkRelay.display_font())
	center.add_child(_heading)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color", VoyagerSelectLayout.GOLD)
	center.add_child(status)

	var right := HBoxContainer.new()
	right.custom_minimum_size = Vector2(SIDE_WIDTH, 0)
	right.alignment = BoxContainer.ALIGNMENT_END
	add_child(right)
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0, 0, 0, 0)
	pill.border_color = VoyagerSelectLayout.GOLD
	pill.set_border_width_all(1)
	pill.set_corner_radius_all(20)
	pill.content_margin_left = 16
	pill.content_margin_right = 16
	pill.content_margin_top = 6
	pill.content_margin_bottom = 6
	clock.add_theme_stylebox_override("normal", pill)
	clock.add_theme_color_override("font_color", VoyagerSelectLayout.GOLD)
	clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clock.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	clock.hide()
	right.add_child(clock)


func _process(_delta: float) -> void:
	if title.text == _shown:
		return
	_shown = title.text
	var cut := _shown.find("·")
	var main := _shown if cut < 0 else _shown.substr(0, cut).strip_edges()
	var rest := "" if cut < 0 else "  ·  " + _shown.substr(cut + 1).strip_edges()
	_heading.text = "[center][color=#%s]%s[/color][color=#%s]%s[/color][/center]" % [
			VoyagerSelectLayout.TITLE.to_html(false), main, VoyagerSelectLayout.DIM.to_html(false), rest]


func show_time(seconds: float, timed: bool) -> void:
	clock.visible = timed
	if timed:
		var s := ceili(maxf(seconds, 0.0))
		clock.text = "%d:%02d" % [s / 60, s % 60]
