class_name MapGlyph
extends Control
## A map as a simple line drawing: lanes as lines, bases as rings and the
## neutral objectives as dots, in the menu's own colors. Used by the main
## menu's map buttons. Decoration only: it never takes the mouse.

const LANE_W := 3.0
const BASE_R := 7.0
const LANE_COLOR := DarkRelay.TEXT_2
const BASE_COLOR := DarkRelay.UI_LINE
const NEUTRAL_COLOR := DarkRelay.ENERGY_TEXT

## Per map: its width and height in units, and what to draw in those units.
## The Delta's base rings sit on its corners, where two lanes meet.
const SHAPES := {
	MatchSetup.MAP_PRIME: {
		"box": Vector2(1.0, 1.0),
		"river": [Vector2(0.24, 0.24), Vector2(0.76, 0.76)],
		"lanes": [
			[Vector2(0, 1), Vector2(0, 0.12), Vector2(0.12, 0), Vector2(1, 0)],
			[Vector2(0, 1), Vector2(1, 0)],
			[Vector2(0, 1), Vector2(0.88, 1), Vector2(1, 0.88), Vector2(1, 0)]],
		"bases": [Vector2(0, 1), Vector2(1, 0)],
		"neutral": [Vector2(0.3, 0.3), Vector2(0.7, 0.7)],
	},
	MatchSetup.MAP_DELTA: {
		"box": Vector2(1.15, 1.0),
		"river": [],
		"lanes": [[Vector2(0, 1), Vector2(0.575, 0), Vector2(1.15, 1), Vector2(0, 1)]],
		"bases": [Vector2(0, 1), Vector2(0.575, 0), Vector2(1.15, 1)],
		"neutral": [Vector2(0.575, 0.64)],
	},
	MatchSetup.MAP_SPIRE: {
		# The Switchback: down round the first bend, up through the Beacon and
		# round the second (LaneMap.LANE_HALF).
		"box": Vector2(2.2, 0.8),
		"river": [],
		"lanes": [[Vector2(0, 0.4), Vector2(0.3, 0.4), Vector2(0.38, 0.45), Vector2(0.58, 0.75), Vector2(0.66, 0.8),
			Vector2(0.82, 0.8), Vector2(0.9, 0.75), Vector2(1.3, 0.05), Vector2(1.38, 0), Vector2(1.54, 0),
			Vector2(1.62, 0.05), Vector2(1.82, 0.35), Vector2(1.9, 0.4), Vector2(2.2, 0.4)]],
		"bases": [Vector2(0, 0.4), Vector2(2.2, 0.4)],
		"neutral": [Vector2(1.1, 0.4)],
	},
}

var map_id := MatchSetup.MAP_PRIME


func _init(id := MatchSetup.MAP_PRIME) -> void:
	map_id = id
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var shape: Dictionary = SHAPES.get(map_id, SHAPES[MatchSetup.MAP_PRIME])
	var box: Vector2 = shape.box
	var room := size - Vector2.ONE * (BASE_R + LANE_W) * 2.0
	var unit := minf(room.x / box.x, room.y / maxf(box.y, 1.0))
	var at := (size - box * unit) * 0.5
	var place := func(p: Vector2) -> Vector2: return at + p * unit
	if not shape.river.is_empty():
		draw_line(place.call(shape.river[0]), place.call(shape.river[1]), Color(NEUTRAL_COLOR, 0.6), LANE_W - 1.0, true)
	for lane: Array in shape.lanes:
		draw_polyline(PackedVector2Array(lane.map(place)), LANE_COLOR, LANE_W, true)
	for p: Vector2 in shape.neutral:
		_dot(place.call(p), BASE_R - 2.0, NEUTRAL_COLOR, true)
	for p: Vector2 in shape.bases:
		_dot(place.call(p), BASE_R, BASE_COLOR, false)


## A ring (or a filled dot) that hides the lines running under it.
func _dot(p: Vector2, r: float, col: Color, filled: bool) -> void:
	draw_circle(p, r + LANE_W, DarkRelay.HULL, true, -1.0, true)
	draw_circle(p, r, col, filled, -1.0 if filled else LANE_W, true)
