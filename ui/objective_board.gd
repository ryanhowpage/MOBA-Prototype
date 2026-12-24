class_name ObjectiveBoard
extends Control
## Spectators, top right: each neutral objective and when it comes back, or that
## it is up (net/watch_feed.gd objectives). Hidden when the recording or server
## doesn't say.

const WIDTH := 270.0
const ROW_H := 34.0
const PAD := 9.0
const COLORS := {"Relay Leviathan": DarkRelay.NEBULA, "Salvage Drones": DarkRelay.WARN, "Salvage Hauler": DarkRelay.WARN}

## [name, the match second it comes back, or 0 when it is up].
var rows: Array = []
var _rate := RedrawRate.new(10.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	size = Vector2(WIDTH, rows.size() * ROW_H + PAD * 2.0)
	visible = not rows.is_empty()
	if visible and _rate.due():
		queue_redraw()


static func state_text(row: Array, now: float) -> String:
	return ObjectiveTimers.clock(float(row[1]) - now) if float(row[1]) > now else "Up"


func _draw() -> void:
	var box := DarkRelay.panel_style(Color(DarkRelay.HULL_EDGE, 0.9), 1, 10)
	box.bg_color.a = 0.9
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	for i in rows.size():
		var y := PAD + i * ROW_H
		var mid := Vector2(22, y + ROW_H / 2.0)
		var col: Color = COLORS.get(rows[i][0], DarkRelay.GOOD)
		draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -7), mid + Vector2(7, 0), mid + Vector2(0, 7), mid + Vector2(-7, 0)]), col)
		var text := state_text(rows[i], Game.match_time)
		draw_string(DarkRelay.ui_font(), Vector2(37, y + 23), str(rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, WIDTH - 110, 17, DarkRelay.SIGNAL)
		draw_string(DarkRelay.display_font(), Vector2(0, y + 24), text, HORIZONTAL_ALIGNMENT_RIGHT, WIDTH - 16, 20, DarkRelay.GOOD if text == "Up" else DarkRelay.SIGNAL)
