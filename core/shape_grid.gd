class_name ShapeGrid
extends RefCounted
## A coarse grid over a fixed list of shapes on the ground plane (rocks, wall
## segments), so a point only has to be tested against the shapes in its
## cell instead of all of them. Each shape is added with its bounding box,
## grown by however far a test may reach; `candidates` then lists, in
## ascending order, every shape whose grown box touches the point's cell.

const CELL := 8.0

var _cells := {}
var _none := PackedInt32Array()


## `boxes[i]` is shape i's bounding box on the ground plane (x, z), already
## grown by the largest reach a query will use.
func _init(boxes: Array[Rect2] = []) -> void:
	for i in boxes.size():
		var b: Rect2 = boxes[i]
		for cx in range(floori(b.position.x / CELL), floori(b.end.x / CELL) + 1):
			for cz in range(floori(b.position.y / CELL), floori(b.end.y / CELL) + 1):
				var key := Vector2i(cx, cz)
				var list: PackedInt32Array = _cells.get(key, PackedInt32Array())
				list.append(i)
				_cells[key] = list


## Indices of the shapes that may touch `q`, in ascending order.
func candidates(q: Vector2) -> PackedInt32Array:
	return _cells.get(Vector2i(floori(q.x / CELL), floori(q.y / CELL)), _none)


## For queries that traverse several cells along a segment.
func cell_candidates(cell: Vector2i) -> PackedInt32Array:
	return _cells.get(cell, _none)
