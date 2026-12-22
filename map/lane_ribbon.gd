class_name LaneRibbon
extends RefCounted
## The visible plating of a lane as one continuous ribbon mesh. Before, each
## straight piece of a lane was its own rectangle running half a lane width
## past both ends, so at every bend two rectangles overlapped with square
## corners sticking out, the edge strips stopped and crossed, and the plate
## seams restarted at a different spot. The ribbon follows the lane with a
## round bend at each corner (an arc of radius ROUND x the lane width), and
## carries the distance along the lane in UV.x (meters) and 0..1 across it in
## UV.y, so plates, seams and edge strips run unbroken around the bend.
##
## Purely visual: the lane's path (Lane.points), and so every unit's walking,
## is unchanged. The bend cuts the inside of a corner by a little; the lane
## stays wide enough that the path is always well inside the plating.

## Corner arc radius, in lane widths (at least half a width, so the inner
## edge never folds over itself).
const ROUND := 1.0
## Largest turn per arc step, in radians (about 6 degrees).
const ARC_STEP := 0.1


## A mesh for a lane through `points` (on the ground, y ignored), `width`
## wide, running `extend` meters past both ends.
static func mesh(points: PackedVector3Array, width: float, extend: float) -> ArrayMesh:
	var path := centerline(points, width, extend)
	var rims := _edges(path, width * 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var n := path.size()
	for i in n:
		if i > 0:
			along += path[i].distance_to(path[i - 1])
		for k in 2:
			var p: Vector2 = rims[k][i]
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(along, float(k)))
			st.add_vertex(Vector3(p.x, 0.0, p.y))
	for i in n - 1:
		var a := i * 2
		# Clockwise seen from above, so the top is the front face.
		st.add_index(a)
		st.add_index(a + 2)
		st.add_index(a + 1)
		st.add_index(a + 1)
		st.add_index(a + 2)
		st.add_index(a + 3)
	return st.commit()


## The ground a ribbon covers `hw` to either side of `path` (see centerline),
## as one polygon.
static func footprint(path: PackedVector2Array, hw: float) -> PackedVector2Array:
	var rims := _edges(path, hw)
	var out := rims[0]
	var back := rims[1]
	back.reverse()
	out.append_array(back)
	return out


## The two long edges of a ribbon along `path`, `hw` to either side of it.
static func _edges(path: PackedVector2Array, hw: float) -> Array[PackedVector2Array]:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := path.size()
	for i in n:
		var t := Vector2.ZERO
		if i > 0:
			t += (path[i] - path[i - 1]).normalized()
		if i < n - 1:
			t += (path[i + 1] - path[i]).normalized()
		t = t.normalized()
		var side := Vector2(-t.y, t.x)
		# Keep the width true where two pieces meet at a small angle.
		if i > 0 and i < n - 1:
			var seg := (path[i + 1] - path[i]).normalized()
			side /= maxf(side.dot(Vector2(-seg.y, seg.x)), 0.5)
		left.append(path[i] - side * hw)
		right.append(path[i] + side * hw)
	return [left, right]


## The ribbon's middle line on the ground plane: the lane's points, pushed
## out by `extend` at both ends, with each corner replaced by a circular arc.
static func centerline(points: PackedVector3Array, width: float, extend: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for v in points:
		var q := Vector2(v.x, v.z)
		if p.is_empty() or q.distance_to(p[p.size() - 1]) > 0.01:
			p.append(q)
	var out := PackedVector2Array()
	if p.size() < 2:
		return out
	p[0] -= (p[1] - p[0]).normalized() * extend
	var last := p.size() - 1
	p[last] += (p[last] - p[last - 1]).normalized() * extend
	out.append(p[0])
	for i in range(1, last):
		var a := (p[i] - p[i - 1]).normalized()
		var b := (p[i + 1] - p[i]).normalized()
		var turn := acos(clampf(a.dot(b), -1.0, 1.0))
		if turn < 0.02 or turn > PI - 0.02:
			out.append(p[i])
			continue
		# Pull the arc's ends back from the corner along both pieces.
		var r := maxf(width * ROUND, width * 0.5 + 0.1)
		var room := minf(p[i].distance_to(p[i - 1]), p[i].distance_to(p[i + 1])) * 0.5
		var t := minf(r * tan(turn * 0.5), room)
		r = t / tan(turn * 0.5)
		var start := p[i] - a * t
		var center := p[i] + (b - a).normalized() * (r / cos(turn * 0.5))
		var a0 := (start - center).angle()
		var sweep := turn * signf(a.cross(b))
		var steps := maxi(2, ceili(turn / ARC_STEP))
		for k in steps + 1:
			_add(out, center + Vector2.from_angle(a0 + sweep * float(k) / steps) * r)
	_add(out, p[last])
	return out


static func _add(out: PackedVector2Array, q: Vector2) -> void:
	if out.is_empty() or q.distance_to(out[out.size() - 1]) > 0.01:
		out.append(q)
