class_name MinimapIcons
extends RefCounted
## Minimap marks that aren't plain dots or diamonds. A Siege Walker and a
## captured Salvage Hauler, so players can tell them apart from wards, beacons
## and each other at a glance: both are filled in the owning team's color with
## a dark outline, like the other unit marks. Repair Nodes, and the seconds
## until an empty camp or a used node is back.

## A countdown shows for the last this many seconds, so a freshly cleared
## jungle doesn't cover the map in numbers.
const COUNT_FROM := 60.0


## Siege Walker (Team Ordnance): a boxy mech body on two splayed legs, with
## a bright sensor slit across the front.
static func walker(canvas: CanvasItem, p: Vector2, col: Color) -> void:
	var outline := Color(DarkRelay.VOID, 0.9)
	# Legs first, so the body sits on top of them.
	var legs := [[p + Vector2(-2.5, 1.5), p + Vector2(-5.0, 6.0)], [p + Vector2(2.5, 1.5), p + Vector2(5.0, 6.0)]]
	for l in legs:
		canvas.draw_line(l[0], l[1], outline, 3.2)
	for l in legs:
		canvas.draw_line(l[0], l[1], col, 1.6)
	var body := PackedVector2Array([p + Vector2(-5, -5), p + Vector2(5, -5), p + Vector2(5, 2), p + Vector2(-5, 2)])
	canvas.draw_colored_polygon(body, col)
	body.append(body[0])
	canvas.draw_polyline(body, outline, 1.0)
	canvas.draw_line(p + Vector2(-3, -2.5), p + Vector2(3, -2.5), Color(1, 1, 1, 0.9), 1.4)


## Captured Salvage Hauler: the war drone seen from above, a pointed hull
## with four rotor rings on swept arms and a bright sensor eye at the nose.
static func hauler(canvas: CanvasItem, p: Vector2, col: Color) -> void:
	var outline := Color(DarkRelay.VOID, 0.9)
	var rotors := [Vector2(-5, -4), Vector2(5, -4), Vector2(-5, 4), Vector2(5, 4)]
	for r in rotors:
		canvas.draw_line(p, p + r, outline, 3.0)
	for r in rotors:
		canvas.draw_line(p, p + r, col, 1.4)
		canvas.draw_circle(p + r, 2.6, outline)
		canvas.draw_circle(p + r, 1.8, col.lightened(0.2))
	var hull := PackedVector2Array([p + Vector2(0, -6), p + Vector2(3.5, -1), p + Vector2(2.5, 4), p + Vector2(-2.5, 4), p + Vector2(-3.5, -1)])
	canvas.draw_colored_polygon(hull, col)
	hull.append(hull[0])
	canvas.draw_polyline(hull, outline, 1.0)
	canvas.draw_circle(p + Vector2(0, -2.5), 1.2, Color(1, 1, 1, 0.95))


## Repair Node: a small medic cross, filled while lit, a faint outline while
## dark, as the viewer's team last saw it (RepairNode.known_for).
static func repair_node(canvas: CanvasItem, p: Vector2, lit: bool) -> void:
	var a := 1.3
	var b := 3.8
	var pts := PackedVector2Array([p + Vector2(-a, -b), p + Vector2(a, -b), p + Vector2(a, -a), p + Vector2(b, -a),
		p + Vector2(b, a), p + Vector2(a, a), p + Vector2(a, b), p + Vector2(-a, b),
		p + Vector2(-a, a), p + Vector2(-b, a), p + Vector2(-b, -a), p + Vector2(-a, -a), p + Vector2(-a, -b)])
	if lit:
		canvas.draw_polyline(pts, Color(DarkRelay.VOID, 0.9), 2.4)
		canvas.draw_rect(Rect2(p - Vector2(a, b), Vector2(a, b) * 2.0), RepairNode.PAD_COL)
		canvas.draw_rect(Rect2(p - Vector2(b, a), Vector2(b, a) * 2.0), RepairNode.PAD_COL)
	else:
		canvas.draw_polyline(pts, Color(RepairNode.PAD_COL, 0.4), 1.0)


## The number countdown() shows for `left` seconds, or 0 for none: when `left`
## is unknown (below zero) or longer than COUNT_FROM.
static func count_of(left: float) -> int:
	return ceili(left) if left > 0.0 and left <= COUNT_FROM else 0


## Seconds left, under a mark at `p` (count_of).
static func countdown(canvas: CanvasItem, font: Font, p: Vector2, left: float) -> void:
	var seconds := count_of(left)
	if seconds == 0:
		return
	var text := str(seconds)
	var at := p + Vector2(-12, 12)
	canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 24, 9, 3, Color(DarkRelay.VOID, 0.95))
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 24, 9, Color(1, 1, 1, 0.9))
