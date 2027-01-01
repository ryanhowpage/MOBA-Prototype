class_name LanePick
extends OptionButton
## The lane under a bot's card in Voyager select ("Auto Lane", "Jungle"), with
## a small arrow. Opens the list of lanes.

var px := 14


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	fit_to_longest_item = false
	clip_text = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		add_theme_color_override(c, Color(0, 0, 0, 0))
	add_theme_icon_override("arrow", ImageTexture.new())
	get_popup().add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	item_selected.connect(func(_i: int) -> void: queue_redraw())


func _draw() -> void:
	var font := DarkRelay.ui_font(600)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var left := (size.x - wide - 16.0) * 0.5
	var ink := DarkRelay.TEXT_3 if disabled else (Color("BFEBFF") if is_hovered() else DarkRelay.SIGNAL)
	draw_string(font, Vector2(left, size.y * 0.5 + 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
	ModePlate.chevron(self, Vector2(left + wide + 11.0, size.y * 0.5), DarkRelay.TEXT_3 if disabled else DarkRelay.UI_LINE)
