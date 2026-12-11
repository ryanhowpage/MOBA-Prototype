class_name MinimapIcons
extends RefCounted
## Minimap marks for special allied units that used to share the plain
## diamond, so players can tell a Siege Walker and a captured Salvage Hauler
## apart from wards, beacons and each other at a glance. Both are filled in
## the owning team's color with a dark outline, like the other unit marks.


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
