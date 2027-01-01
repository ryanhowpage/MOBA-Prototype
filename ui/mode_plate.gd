class_name ModePlate
extends OptionButton
## The metal plate at the top of Voyager select with the mode and the map
## ("5v5", then "Relay Prime" dimmer). Against bots it is the mode's dropdown;
## online it only says what is played.

var mode := ""
var map := ""
var small := false
## True when a click opens the list.
var opens := false:
	set(value):
		opens = value
		mouse_filter = Control.MOUSE_FILTER_STOP if value else Control.MOUSE_FILTER_IGNORE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if value else Control.CURSOR_ARROW


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	fit_to_longest_item = false
	clip_text = true
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		add_theme_color_override(c, Color(0, 0, 0, 0))
	add_theme_icon_override("arrow", ImageTexture.new())
	get_popup().add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	opens = false
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func show_mode(left: String, right: String) -> void:
	if mode == left and map == right:
		return
	mode = left
	map = right
	queue_redraw()


func wanted() -> Vector2:
	var font := DarkRelay.display_font()
	var wide := font.get_string_size(mode, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	if map != "":
		wide += 10.0 + font.get_string_size(map, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	return Vector2(ceilf(wide + 116.0 + (20.0 if opens else 0.0)), 50)


func _draw() -> void:
	ShipBox.draw_part(get_canvas_item(), &"title", Rect2(Vector2.ZERO, size))
	var hot := opens and is_hovered() and not disabled
	var font := DarkRelay.display_font()
	var at := Vector2(58, size.y * 0.5 + 7.0)
	draw_string(font, at, mode, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, DarkRelay.SIGNAL)
	at.x += font.get_string_size(mode, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 10.0
	draw_string(font, at, map, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE if hot else DarkRelay.TEXT_2)
	if opens and not disabled:
		chevron(self, Vector2(size.x - 54.0, size.y * 0.5), DarkRelay.UI_LINE)


## A small arrow down, for what opens a list.
static func chevron(item: CanvasItem, at: Vector2, color: Color) -> void:
	item.draw_polyline(PackedVector2Array([at + Vector2(-5, -3), at + Vector2(0, 2.5), at + Vector2(5, -3)]), color, 2.0, true)
