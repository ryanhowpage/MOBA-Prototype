class_name MatchConsole
extends Control
## The metal the match HUD sits in: one sculpted body holding the items, stats,
## level, abilities and bars, a frame around the minimap and a low rail linking
## the two along the bottom edge of the screen. It only draws (pictures made by
## tools/match_console/bake.py) and keeps clicks on the metal from sending your
## Voyager there; ui/hud.gd places it with the panels (Hud._place_minimap).
## It draws again only when the layout changes.

## Size of the body at full scale, and where the parts sit in it (px).
const BODY := Vector2(901, 129)
const ITEMS_AT := Vector2(7, 4)
const PANEL_AT := Vector2(212, 7)
## Height of the body at the abilities.
const PANEL_HEIGHT := BODY.y - PANEL_AT.y
## From the body's left edge to where the middle of the screen falls, so the
## abilities stay where they were before the console (Jan 2027).
const MIDDLE := 547.0
## Metal around the minimap: on its two open sides, and to the screen's edges.
const MAP_FRAME := 5.0
const MAP_EDGE := 3.0
## Space kept between the body and the screen's edge, and between it and the
## minimap's frame.
const SIDE_GAP := 6.0
const DOCK_GAP := 5.0
## Room for the shadow around each picture, and its pixels per px on screen.
const SHADOW := 12.0
const DETAIL := 2.0
const DIR := "res://art/match_console/"
## Under this much room between body and frame, a plate fills it instead of a
## rail; above RAIL_LIT the rail has its lamp.
const RAIL_MIN := 28.0
const RAIL_LIT := 64.0
const RAIL_H := 14.0
## How far the rail and the plate reach behind what they join.
const TUCK := 4.0

var _body := Rect2()
var _map := Rect2()
var _left := false
## The pictures in use, by name: a draw call alone doesn't keep a texture loaded.
var _pieces := {}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Lays the metal around the body's box and the minimap's (screen px); `left`:
## the minimap is in the bottom left corner.
func place(body: Rect2, map: Rect2, left: bool) -> void:
	if body == _body and map == _map and left == _left:
		return
	_body = body
	_map = map
	_left = left
	queue_redraw()


## The minimap's frame, to the edges of the screen.
func map_box() -> Rect2:
	return _map.grow_individual(MAP_EDGE if _left else MAP_FRAME, MAP_FRAME, MAP_FRAME if _left else MAP_EDGE, MAP_EDGE)


## The open stretch along the screen's edge between body and frame.
func rail_span() -> Vector2:
	var dock := map_box()
	return Vector2(dock.end.x, _body.position.x) if _left else Vector2(_body.end.x, dock.position.x)


## The metal takes clicks, except the low rail: a click that low on the screen
## is meant for the ground.
func _has_point(at: Vector2) -> bool:
	return _body.has_point(at) or map_box().has_point(at)


func _draw() -> void:
	if not _body.has_area():
		return
	var dock := map_box()
	var span := rail_span()
	var bottom := _body.end.y
	if span.y - span.x < RAIL_MIN:
		# No room for a rail: body and frame join at the lower one's height.
		var h := minf(PANEL_HEIGHT * _body.size.y / BODY.y, dock.size.y)
		var tex := _piece("bridge")
		draw_texture_rect_region(tex, Rect2(span.x - 2.0 * TUCK, bottom - h - SHADOW, span.y - span.x + 4.0 * TUCK, h + SHADOW),
			Rect2(0, 0, tex.get_width(), (h + SHADOW) * DETAIL))
	else:
		var lit := span.y - span.x > RAIL_LIT
		var side := 30.0 if lit else 14.0
		_stretched("rail_lit" if lit else "rail", Rect2(span.x - TUCK, bottom - RAIL_H - SHADOW, span.y - span.x + 2.0 * TUCK, RAIL_H + SHADOW),
			side, 0.0, side, 0.0)
	var k := _body.size.x / BODY.x
	draw_texture_rect(_piece("body"), Rect2(_body.position - Vector2(SHADOW, SHADOW) * k, (BODY + Vector2(2.0 * SHADOW, SHADOW)) * k), false)
	# The open corner keeps its steel plate and the lamps their round ends;
	# only the straight runs between stretch.
	var strip := _map.size.y < _map.size.x * 0.6
	var open := SHADOW + 50.0
	var far := 36.0
	_stretched(("strip_" if strip else "map_") + ("left" if _left else "right"),
		dock.grow_individual(0.0 if _left else SHADOW, SHADOW, SHADOW if _left else 0.0, 0.0),
		far if _left else open, SHADOW + (38.0 if strip else 50.0), open if _left else far, 12.0 if strip else 50.0)


## Draws a picture over `r` with its margins (px on screen) kept as they are.
func _stretched(piece: String, r: Rect2, left: float, top: float, right: float, bottom: float) -> void:
	var box := StyleBoxTexture.new()
	box.texture = _piece(piece)
	box.texture_margin_left = left * DETAIL
	box.texture_margin_top = top * DETAIL
	box.texture_margin_right = right * DETAIL
	box.texture_margin_bottom = bottom * DETAIL
	draw_set_transform(r.position, 0.0, Vector2.ONE / DETAIL)
	draw_style_box(box, Rect2(Vector2.ZERO, r.size * DETAIL))
	draw_set_transform(Vector2.ZERO)


func _piece(piece: String) -> Texture2D:
	if not _pieces.has(piece):
		_pieces[piece] = load(DIR + piece + ".png")
	return _pieces[piece]
