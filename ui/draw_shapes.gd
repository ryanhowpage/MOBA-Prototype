class_name DrawShapes
extends RefCounted
## Filled shapes for panels that redraw many times a second. Godot's
## draw_circle and draw_colored_polygon build new vertex buffers on the
## graphics card on every call, which costs far more than drawing them, and so
## does draw_rect for an outline. These cover the same pixels without that:
## with meshes that are built once, or with plain filled boxes.

const CIRCLE_SIDES := 64

static var _circle: ArrayMesh
## Diamond meshes by radius: [filled, outline].
static var _diamonds := {}


## The same circle as CanvasItem.draw_circle (filled, not smoothed).
static func circle(on: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	if _circle == null:
		var points := PackedVector2Array()
		for i in CIRCLE_SIDES:
			points.append(Vector2.from_angle(TAU * i / CIRCLE_SIDES))
		_circle = mesh(points)
	on.draw_mesh(_circle, null, Transform2D(0.0, Vector2(radius, radius), 0.0, at), color)


## The same outline as CanvasItem.draw_rect(rect, color, false, width).
static func frame(on: CanvasItem, rect: Rect2, color: Color, width := 1.0) -> void:
	if width <= 0.0 or rect.size.x <= width or rect.size.y <= width:
		on.draw_rect(rect, color, false, width)
		return
	var outer := rect.grow(width * 0.5)
	var side := outer.size.y - width * 2.0
	on.draw_rect(Rect2(outer.position, Vector2(outer.size.x, width)), color)
	on.draw_rect(Rect2(outer.position.x, outer.end.y - width, outer.size.x, width), color)
	on.draw_rect(Rect2(outer.position.x, outer.position.y + width, width, side), color)
	on.draw_rect(Rect2(outer.end.x - width, outer.position.y + width, width, side), color)


## A triangle or a convex shape with four corners, like draw_colored_polygon.
static func corners(on: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	on.draw_primitive(points, PackedColorArray([color]), PackedVector2Array())


## A diamond with a thin outline around it. `radius` should come from a few
## fixed sizes: each one keeps its own meshes.
static func diamond(on: CanvasItem, at: Vector2, radius: float, color: Color, line: Color) -> void:
	if not _diamonds.has(radius):
		var points := PackedVector2Array([Vector2(0, -radius), Vector2(radius, 0), Vector2(0, radius), Vector2(-radius, 0)])
		_diamonds[radius] = [mesh(points), outline_mesh(points, 1.0)]
	var place := Transform2D(0.0, at)
	on.draw_mesh(_diamonds[radius][0], null, place, color)
	on.draw_mesh(_diamonds[radius][1], null, place, line)


## A mesh of the closed line around the convex outline `points`.
static func outline_mesh(points: PackedVector2Array, width: float) -> ArrayMesh:
	var n := points.size()
	var around := PackedVector2Array()
	var order := PackedInt32Array()
	for i in n:
		var before := points[(i + n - 1) % n].direction_to(points[i]).orthogonal()
		var after := points[i].direction_to(points[(i + 1) % n]).orthogonal()
		var out := (before + after).normalized()
		out *= width * 0.5 / out.dot(after)
		around.append_array([points[i] + out, points[i] - out])
		var j := (i + 1) % n
		order.append_array([i * 2, i * 2 + 1, j * 2, j * 2, i * 2 + 1, j * 2 + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = around
	arrays[Mesh.ARRAY_INDEX] = order
	var out_mesh := ArrayMesh.new()
	out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out_mesh


## A mesh of the convex outline `points` around zero, with a picture's `uvs`.
static func mesh(points: PackedVector2Array, uvs := PackedVector2Array()) -> ArrayMesh:
	var corners := PackedInt32Array()
	for i in range(1, points.size() - 1):
		corners.append_array([0, i, i + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = corners
	if not uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
