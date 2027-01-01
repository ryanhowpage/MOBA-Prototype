class_name VoyagerTile
extends Control
## One Voyager in the grid of Voyager select: its headshot with its name on it
## and its class color along the top. Taken and banned ones go dark and say so.
## It emits gui_input like any Control; the screen decides what a click does.

const CUT := Vector4(7, 7, 7, 7)
const FADE := Color(0.0196, 0.0314, 0.0627)
const EDGE := Color(0.5137, 0.5725, 0.7373, 0.45)
const ICE := Color("BFEBFF")
const BANNED := "Banned"

var voyager: ChampionData
## The chosen one: a cyan frame.
var on := false:
	set(value):
		if on != value:
			on = value
			_front.queue_redraw()
## Why it can't be picked ("Taken", "Banned"), or "" when it can.
var gone := "":
	set(value):
		if gone != value:
			gone = value
			_shade()
## A word on one that can be picked ("Locked", "Last Played").
var note := "":
	set(value):
		if note != value:
			note = value
			_shade()

## Dark, but a click still counts: it takes the Voyager over from a bot.
var open := false
## More for the tooltip: why it can't be picked.
var why := ""

var _art := CardArt.new()
var _front := Control.new()
var _font_size := 14
var _hot := false


func _init() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_art.corners = CUT
	# The headshots have a thin frame of their own, and sit high in this wide box.
	_art.part = Rect2(5.0 / 256.0, 5.0 / 256.0, 246.0 / 256.0, 246.0 / 256.0)
	_art.focus = Vector2(0.5, 0.18)
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_art)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.set_anchors_preset(Control.PRESET_FULL_RECT)
	_front.draw.connect(_draw_front)
	add_child(_front)
	resized.connect(_front.queue_redraw)
	mouse_entered.connect(_warm.bind(true))
	mouse_exited.connect(_warm.bind(false))


static func make(d: ChampionData) -> VoyagerTile:
	var tile := VoyagerTile.new()
	tile.voyager = d
	tile.name = "Tile_" + d.resource_path.get_file().get_basename()
	tile._art.picture = AbilityIcons.broadcast_portrait(d)
	return tile


## Its name, what it is and its title, without a click.
func _get_tooltip(_at: Vector2) -> String:
	var words := "%s\n%s · %s · %s" % [voyager.display_name, voyager.champion_class, voyager.attack_style(), VoyagerDamage.of(voyager)]
	if voyager.title != "":
		words += "\n" + voyager.title
	if why != "":
		words += "\n" + why
	return words


func _make_custom_tooltip(for_text: String) -> Object:
	return DarkRelay.tooltip(NewContent.tag_voyager(for_text, voyager))


func set_font_size(px: int) -> void:
	if _font_size != px:
		_font_size = px
		_front.queue_redraw()


## Lit as under the mouse, for the keyboard too.
func _warm(hot: bool) -> void:
	_hot = hot
	_front.queue_redraw()


func _shade() -> void:
	_art.look = CardArt.PLAIN if gone == "" and note != "Locked" else (CardArt.LOCKED if gone == "" else CardArt.TAKEN)
	_front.queue_redraw()


func _draw_front() -> void:
	var w := size.x
	var h := size.y
	if w < 24.0 or h < 40.0:
		return
	var font := DarkRelay.ui_font(600)
	var top := h - _font_size - 18.0
	var clear := Color(FADE, 0.0)
	var dark := Color(FADE, 0.92)
	var mid := top + (h - top) * 0.48
	_front.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(w, top), Vector2(w, mid), Vector2(0, mid)]), PackedColorArray([clear, clear, dark, dark]))
	_front.draw_colored_polygon(PackedVector2Array([Vector2(0, mid), Vector2(w, mid), Vector2(w, h - 7.0), Vector2(w - 7.0, h), Vector2(7, h), Vector2(0, h - 7.0)]), dark)
	# A long name steps down a size or two to fit.
	var px := _font_size
	while px > 10 and font.get_string_size(voyager.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w - 4.0:
		px -= 1
	_front.draw_string(font, Vector2(0, h - 7.0), voyager.display_name, HORIZONTAL_ALIGNMENT_CENTER, w, px, DarkRelay.SIGNAL if gone == "" else Color("8590A8"))
	var words := gone if gone != "" else note
	if words != "":
		var bold := DarkRelay.ui_font(700)
		var color := Color("FF8D85") if gone == BANNED else (Color("AEB8CC") if gone != "" else ICE)
		_front.draw_string(bold, Vector2(0, h * 0.18 + _font_size * 0.86), words, HORIZONTAL_ALIGNMENT_CENTER, w, mini(_font_size, 14), color)
	var hot := _hot and (gone == "" or open)
	if on:
		_line(3.0, DarkRelay.UI_LINE)
	elif hot or has_focus():
		_line(2.0, ICE)
	else:
		_line(1.0, EDGE if gone == "" else Color("232D44"))
		if gone == "":
			_front.draw_colored_polygon(PackedVector2Array([Vector2(7, 0), Vector2(w - 7.0, 0), Vector2(w - 4.0, 3), Vector2(4, 3)]), VoyagerSelectLayout.class_color(voyager))


func _line(wide: float, color: Color) -> void:
	var half := wide * 0.5
	var points := CardArt.outline(Rect2(Vector2(half, half), size - Vector2(wide, wide)), CUT)
	points.append(points[0])
	_front.draw_polyline(points, color, wide, true)
