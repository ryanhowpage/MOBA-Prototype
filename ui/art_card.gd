class_name ArtCard
extends Button
## A tall picture card in the ship's metal frame: a Voyager's splash art, its
## name and a line or two under it. Voyager select uses it for the seats of both
## teams, The Spire's pools and the skins. It is a Button, so clicks, keyboard
## focus, toggling and disabling work as usual; it shows no text of its own.

const FADE := Color(0.0235, 0.0392, 0.0745)
const EMPTY_TOP := Color("141C2E")
const EMPTY_LOW := Color("0C1220")
const EMPTY_MARK := Color("2F3B58")
const ART_CUT := Vector4(12, 5, 12, 5)

var art := CardArt.new()
var title := Label.new()
var line := RichTextLabel.new()
var words := Label.new()
## The light along the lower edge, in a team's color (clear for none).
var edge := Color(0, 0, 0, 0):
	set(value):
		edge = value
		_front.queue_redraw()
## Chosen, or whose turn it is: the lit frame.
var lit := false:
	set(value):
		if lit != value:
			lit = value
			_light()
## A short note in the top right corner.
var tag := "":
	set(value):
		tag = value
		_front.queue_redraw()
## The player's account badge, in the top left corner.
var badge := BadgeIcon.make("", 26)
## Shows a big question mark instead of art.
var empty := false:
	set(value):
		empty = value
		art.visible = not value
		_back.queue_redraw()
## How far the dark foot reaches over the words.
var fade_above := 34.0
var side := 9.0
var below := 11.0

var _back := Control.new()
var _foot := Control.new()
var _front := Control.new()
var _text := VBoxContainer.new()
var _tag_size := 13


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for layer: Control in [_back, art, _foot, _text, _front]:
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_back.draw.connect(_draw_back)
	_foot.draw.connect(_draw_foot)
	_front.draw.connect(_draw_front)
	art.corners = ART_CUT
	badge.position = Vector2(11, 11)
	badge.size = Vector2(26, 26)
	badge.hide()
	add_child(badge)
	_text.add_theme_constant_override("separation", 0)
	title.add_theme_font_override("font", DarkRelay.display_font())
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.bbcode_enabled = true
	line.fit_content = true
	line.scroll_active = false
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_color_override("default_color", DarkRelay.TEXT_2)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_color_override("font_color", Color("CDD5E4"))
	words.hide()
	for l: Control in [title, line, words]:
		_text.add_child(l)
	_text.minimum_size_changed.connect(_arrange)
	resized.connect(_arrange)
	for s in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(_light)
	sizes(18, 15)


## Font sizes: the name, the lines under it.
func sizes(name_size: int, line_size: int) -> void:
	title.add_theme_font_size_override("font_size", name_size)
	line.add_theme_font_size_override("normal_font_size", line_size)
	words.add_theme_font_size_override("font_size", line_size)


## Room between the lines, for cards that say more.
func words_gap(px: int) -> void:
	_text.add_theme_constant_override("separation", px)


func show_voyager(d: ChampionData, skin := "") -> void:
	empty = d == null
	if d != null:
		art.show_splash(d, skin)


func _arrange() -> void:
	_back.size = size
	_front.size = size
	art.position = Vector2(4, 4)
	art.size = (size - Vector2(8, 8)).max(Vector2.ZERO)
	var wide := maxf(size.x - 8.0 - 2.0 * side, 1.0)
	_text.size = Vector2(wide, 0)
	var high := _text.get_combined_minimum_size().y
	_text.size = Vector2(wide, high)
	_text.position = Vector2(4.0 + side, size.y - 4.0 - below - high)
	_foot.position = Vector2(4, maxf(4.0, _text.position.y - fade_above))
	_foot.size = Vector2(size.x - 8.0, size.y - 4.0 - _foot.position.y)
	_back.queue_redraw()
	_foot.queue_redraw()
	_front.queue_redraw()


func _hot() -> bool:
	return (is_hovered() or has_focus()) and not disabled and mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND


## Redraws the frame and the light around it.
func _light() -> void:
	_back.queue_redraw()
	_front.queue_redraw()


func _draw_back() -> void:
	if size.x < 24.0 or size.y < 24.0:
		return
	if lit or _hot():
		ShipBox.draw_part(_back.get_canvas_item(), &"soft", Rect2(Vector2.ZERO, size).grow(18), Color(DarkRelay.UI_LINE, 0.5 if lit else 0.35))
		_back.draw_colored_polygon(CardArt.outline(Rect2(Vector2(3, 3), size - Vector2(6, 6)), ART_CUT), EMPTY_LOW)
	if not empty:
		return
	var shape := CardArt.outline(Rect2(Vector2(4, 4), size - Vector2(8, 8)), ART_CUT)
	var colors := PackedColorArray()
	for p in shape:
		colors.append(EMPTY_TOP.lerp(EMPTY_LOW, p.y / size.y))
	_back.draw_polygon(shape, colors)
	var font := DarkRelay.display_font(true)
	_back.draw_string(font, Vector2(0, (size.y - 42.0) * 0.5 + 18.0), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 44, EMPTY_MARK)


func _draw_foot() -> void:
	var w := _foot.size.x
	var h := _foot.size.y
	if w < 24.0 or h < 26.0:
		return
	var mid := h * 0.52
	var dark := Color(FADE, 0.95)
	var clear := Color(FADE, 0.0)
	_foot.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, mid), Vector2(0, mid)]), PackedColorArray([clear, clear, dark, dark]))
	_foot.draw_colored_polygon(PackedVector2Array([Vector2(0, mid), Vector2(w, mid), Vector2(w, h - 12.0), Vector2(w - 12.0, h), Vector2(5, h), Vector2(0, h - 5.0)]), dark)


func _draw_front() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var hot := _hot()
	var item := _front.get_canvas_item()
	ShipBox.draw_part(item, &"card_on" if lit else (&"card_hover" if hot else &"card"), rect)
	if edge.a > 0.0:
		var bar := Rect2(14, size.y - 4.0, size.x - 28.0, 4)
		ShipBox.draw_part(item, &"soft", bar.grow_individual(8, 8, 8, 9), Color(edge, 0.55))
		_front.draw_rect(bar, edge)
	var right := size.x - 9.0
	if tag != "":
		var font := DarkRelay.ui_font(700)
		var wide := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, _tag_size).x
		var box := Rect2(right - wide - 14.0, 9, wide + 14.0, 23)
		_front.draw_colored_polygon(CardArt.outline(box, Vector4(4, 4, 4, 4)), Color(FADE, 0.82))
		_front.draw_string(font, Vector2(box.position.x + 7.0, box.position.y + 16.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, _tag_size, Color("BFEBFF"))
