class_name DrawShapes
extends RefCounted
## Filled shapes for panels that redraw many times a second. Godot's
## draw_circle and draw_colored_polygon build new vertex buffers on the
## graphics card on every call, which costs far more than drawing them. These
## draw the same triangles from one mesh that is built once.

const CIRCLE_SIDES := 64

static var _circle: ArrayMesh


## The same circle as CanvasItem.draw_circle (filled, not smoothed).
static func circle(on: CanvasItem, at: Vector2, radius: float, color: Color) -> void:
	if _circle == null:
		var points := PackedVector2Array()
		for i in CIRCLE_SIDES:
			points.append(Vector2.from_angle(TAU * i / CIRCLE_SIDES))
		_circle = mesh(points)
	on.draw_mesh(_circle, null, Transform2D(0.0, Vector2(radius, radius), 0.0, at), color)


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
