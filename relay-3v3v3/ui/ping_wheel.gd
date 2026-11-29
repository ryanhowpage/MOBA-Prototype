class_name PingWheel
extends Control
## The ping wheel (core/pings.gd): five pings around the cursor and "Look
## here" in the middle. The player controller opens it where V (or Alt +
## left-click) was pressed; moving the mouse toward a slice lights it, and
## letting go places that ping. Only draws; never takes mouse input.

const RADIUS := 110.0
const INNER := 30.0

var center := Vector2.ZERO
var _hover := Pings.ALERT


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)


func open(at: Vector2) -> void:
	center = at
	_hover = Pings.ALERT
	visible = true
	queue_redraw()


func close() -> void:
	visible = false


## The ping the mouse at `m` points at: a wheel slice, or ALERT near the middle.
static func choice(from: Vector2, m: Vector2) -> int:
	var v := m - from
	if v.length() < INNER:
		return Pings.ALERT
	# Angle clockwise from straight up, 0..TAU.
	var a := fposmod(atan2(v.x, -v.y), TAU)
	var n := Pings.WHEEL.size()
	var i := int(floor(fposmod(a + PI / n, TAU) / (TAU / n))) % n
	return Pings.WHEEL[i]


func set_mouse(m: Vector2) -> void:
	var h := choice(center, m)
	if h != _hover:
		_hover = h
	queue_redraw()


func _draw() -> void:
	var n := Pings.WHEEL.size()
	var step := TAU / n
	draw_circle(center, RADIUS + 6.0, Color(DarkRelay.VOID, 0.55))
	var font := get_theme_default_font()
	for i in n:
		var type: int = Pings.WHEEL[i]
		var info := Pings.type_info(type)
		var col: Color = info.color
		var lit := type == _hover
		# Slice i is centered straight up + i steps clockwise.
		var mid := -PI / 2.0 + i * step
		var pts := PackedVector2Array()
		for k in 13:
			var a := mid - step / 2.0 + step * k / 12.0 + 0.03
			if k == 12:
				a -= 0.06
			pts.append(center + Vector2(cos(a), sin(a)) * RADIUS)
		for k in range(12, -1, -1):
			var a2 := mid - step / 2.0 + step * k / 12.0 + 0.03
			if k == 12:
				a2 -= 0.06
			pts.append(center + Vector2(cos(a2), sin(a2)) * (INNER + 6.0))
		draw_colored_polygon(pts, Color(col, 0.55 if lit else 0.16))
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color(col, 1.0 if lit else 0.5), 2.0 if lit else 1.0)
		var text: String = info.text
		var at := center + Vector2(cos(mid), sin(mid)) * (RADIUS * 0.66)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 13).x
		draw_string_outline(font, at + Vector2(-w / 2.0, 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.9))
		draw_string(font, at + Vector2(-w / 2.0, 5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE if lit else Color(col.lightened(0.4), 0.9))
	var alert := Pings.type_info(Pings.ALERT)
	var mid_lit := _hover == Pings.ALERT
	draw_circle(center, INNER, Color(alert.color, 0.5 if mid_lit else 0.15))
	draw_arc(center, INNER, 0.0, TAU, 24, Color(alert.color, 1.0 if mid_lit else 0.5), 2.0 if mid_lit else 1.0)
	var t := "Look"
	var tw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, -1, 12).x
	draw_string(font, center + Vector2(-tw / 2.0, 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
