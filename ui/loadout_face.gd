class_name LoadoutFace
extends Control
## What one loadout choice looks like in Voyager select: its icon in a metal
## slot, then its name over a dim line ("Jump Drive", "Spell D"). It lies over a
## button, which keeps doing its own work: LoadoutFace.on(button) hides the
## button's own look, then show_choice() fills the face in.

const ICE := Color("BFEBFF")

var icon_side := 58.0
## The icon only (relics in the bottom bar).
var bare := false
var name_size := 16
## Most width for the words: a longer name wraps between words, and the line
## under it at " · ".
var words_width := 220.0
## Only shown, never changed here: no hover light.
var fixed := false
var heading := ""
var under := ""
var picture: Texture2D
var _names := PackedStringArray()
var _lines := PackedStringArray()


static func on(button: Button) -> LoadoutFace:
	var face := LoadoutFace.new()
	face.name = "Face"
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.focus_mode = Control.FOCUS_NONE
	button.clip_text = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color",
			"icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_disabled_color", "icon_focus_color"]:
		button.add_theme_color_override(c, Color(0, 0, 0, 0))
	button.add_theme_constant_override("icon_max_width", 1)
	button.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	if button is OptionButton:
		button.fit_to_longest_item = false
		button.add_theme_icon_override("arrow", ImageTexture.new())
		button.get_popup().add_theme_constant_override("icon_max_width", 26)
		button.get_popup().add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	button.add_child(face)
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s in [button.mouse_entered, button.mouse_exited]:
		s.connect(face.queue_redraw)
	return face


func show_choice(tex: Texture2D, title: String, line: String) -> void:
	picture = tex
	heading = title
	under = line
	fit()


## Sizes the button under it.
func fit() -> void:
	var wide := icon_side
	_lines = PackedStringArray()
	if not bare:
		var bold := DarkRelay.ui_font(600)
		var plain := DarkRelay.ui_font(500)
		_names = _wrapped(heading, " ", bold, name_size)
		if under != "":
			_lines = _wrapped(under, " · ", plain, name_size - 1)
		var words := 0.0
		for l in _names:
			words = maxf(words, bold.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x)
		for l in _lines:
			words = maxf(words, plain.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size - 1).x)
		wide += 9.0 + ceilf(words) + 2.0
	(get_parent() as Control).custom_minimum_size = Vector2(wide, icon_side)
	queue_redraw()


func _wrapped(text: String, at: String, font: Font, px: int) -> PackedStringArray:
	var out := PackedStringArray()
	var now := ""
	for part in text.split(at):
		var next := part if now == "" else now + at + part
		if now != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > words_width:
			out.append(now + at.rstrip(" "))
			now = part
		else:
			now = next
	out.append(now)
	return out


func _draw() -> void:
	var button := get_parent() as Button
	var slot := Rect2(0, (size.y - icon_side) * 0.5, icon_side, icon_side)
	var hot := button.is_hovered() and not button.disabled and not fixed
	ShipBox.draw_part(get_canvas_item(), &"slot", slot)
	if picture != null:
		var inside := slot.grow(-4.5)
		var cut := CardArt.outline(inside, Vector4(5, 5, 5, 5))
		var uvs := PackedVector2Array()
		for p in cut:
			uvs.append((p - inside.position) / inside.size)
		draw_colored_polygon(cut, Color(0.5, 0.5, 0.55) if button.disabled and not fixed else Color.WHITE, uvs, picture)
	if hot:
		var ring := CardArt.outline(slot.grow(-1.0), Vector4(7, 7, 7, 7))
		ring.append(ring[0])
		draw_polyline(ring, DarkRelay.UI_LINE, 2.0, true)
	if bare:
		return
	var left := icon_side + 9.0
	var gap := name_size * 1.24
	var top := (size.y - gap * (_names.size() + _lines.size())) * 0.5 + name_size * 0.98
	for i in _names.size():
		draw_string(DarkRelay.ui_font(600), Vector2(left, top + gap * i), _names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, ICE if hot else DarkRelay.SIGNAL)
	for i in _lines.size():
		draw_string(DarkRelay.ui_font(500), Vector2(left, top + gap * (i + _names.size())), _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, name_size - 1, DarkRelay.TEXT_2)
