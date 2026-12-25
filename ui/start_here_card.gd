class_name StartHereCard
extends PanelContainer
## The highlighted card on top of the Play menu while a new player is on the
## first matches plan (core/first_matches.gd): what comes next, four segments
## for the four matches, and Go.

signal pressed

var go := Button.new()
var _line := DarkRelay.label("", DarkRelay.FS_SMALL + 1, DarkRelay.TEXT_2)
var _segments: Array[ColorRect] = []


func _init() -> void:
	name = "StartHere"
	custom_minimum_size = Vector2(400, 104)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var box := DarkRelay.panel_style(DarkRelay.UI_LINE, 2, DarkRelay.R_PANEL)
	box.bg_color = DarkRelay.INSET.lerp(DarkRelay.UI_LINE, 0.15)
	box.set_content_margin_all(DarkRelay.SP_3)
	box.content_margin_left = 20
	box.content_margin_right = 20
	add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	words.add_child(DarkRelay.title_label("Start Here", DarkRelay.FS_TITLE))
	_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_line)
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 6)
	strip.custom_minimum_size.y = 14
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(strip)
	for i in FirstMatches.LAST:
		var part := ColorRect.new()
		part.custom_minimum_size.y = 5
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		part.size_flags_vertical = Control.SIZE_SHRINK_END
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(part)
		_segments.append(part)
	go.name = "StartHereGo"
	go.text = "Go"
	go.custom_minimum_size = Vector2(92, 44)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	DarkRelay.make_primary(go)
	go.add_theme_font_size_override("font_size", 16)
	go.pressed.connect(func() -> void: pressed.emit())
	row.add_child(go)


## Shows match `n` of the plan, after The Basics when `lesson` is true.
func show_match(n: int, lesson: bool) -> void:
	_line.text = "The Basics, Then Your First Match" if lesson else str(FirstMatches.LINES[n])
	tooltip_text = "Match %d Of %d Against Bots. Each One Shows You A Few New Things." % [n, FirstMatches.LAST]
	go.tooltip_text = tooltip_text
	for i in _segments.size():
		_segments[i].color = DarkRelay.UI_LINE if i < n else DarkRelay.HULL_EDGE.lightened(0.12)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()
