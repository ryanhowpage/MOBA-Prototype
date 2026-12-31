class_name SpireKit
extends RefCounted
## Builds one painted mesh out of simple hard-surface parts (boxes, lofts,
## turned shapes and beams) for SpireLook's scenery. Every part is flat
## shaded, turned ones rounded round their axis, and carries its paint in the vertex color, with the alpha saying how
## much it glows, so a whole prop draws in one call with one material.

var _verts := PackedVector3Array()
var _norms := PackedVector3Array()
var _cols := PackedColorArray()


## Adds triangle a-b-c, facing the way `n` points.
## `smooth` (three normals for a, b and c) rounds the shading.
func _tri(a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color, smooth: Array = []) -> void:
	var cross := (b - a).cross(c - a)
	if cross.length_squared() < 1e-10:
		return
	# Godot draws clockwise triangles as front faces.
	if cross.dot(n) > 0.0:
		var t := b
		b = c
		c = t
		if not smooth.is_empty():
			smooth = [smooth[0], smooth[2], smooth[1]]
	else:
		cross = -cross
	var flat := cross.normalized()
	var corners := [a, b, c]
	for i in 3:
		_verts.append(corners[i])
		_norms.append(flat if smooth.is_empty() else smooth[i])
		_cols.append(col)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	_tri(a, b, c, n, col)
	_tri(a, c, d, n, col)


## A box of `size` centered on `c`, its upright and top edges cut by `cham`.
func box(c: Vector3, size: Vector3, col: Color, cham := 0.0, glow := 0.0) -> void:
	box_at(Transform3D(Basis(), c), size, col, cham, glow)


func box_at(xf: Transform3D, size: Vector3, col: Color, cham := 0.0, glow := 0.0) -> void:
	var h := size * 0.5
	var rings := [[-h.y, h.x, h.z], [h.y, h.x, h.z]]
	if cham > 0.0:
		rings = [[-h.y, h.x, h.z], [h.y - cham, h.x, h.z], [h.y, h.x - cham, h.z - cham]]
	_loft(rings, cham, col, glow, xf)


## Rings [y, half x, half z] joined bottom to top, corners cut by `corner`
## (a fraction of the ring's smaller half size), capped at the top and bottom.
## `caps` false leaves both ends open (a skirt nobody sees into).
func loft(rings: Array, corner: float, col: Color, glow := 0.0, at := Vector3.ZERO, caps := true) -> void:
	_loft(rings, -corner, col, glow, Transform3D(Basis(), at), caps)


## `cut` is the corner cut in meters, or as a fraction of the size if negative.
func _loft(rings: Array, cut: float, col: Color, glow: float, xf: Transform3D, caps := true) -> void:
	var paint := Color(col, glow)
	var loops: Array = []
	for r in rings:
		loops.append(_ring(r, cut, xf))
	var n: int = loops[0].size()
	for i in loops.size() - 1:
		var lo: PackedVector3Array = loops[i]
		var hi: PackedVector3Array = loops[i + 1]
		var mid_lo := xf * Vector3(0, rings[i][0], 0)
		var mid_hi := xf * Vector3(0, rings[i + 1][0], 0)
		for k in n:
			var j := (k + 1) % n
			var a := lo[k]
			var b := lo[j]
			var c := hi[j]
			var d := hi[k]
			var side := (a + b) * 0.5 - mid_lo + (c + d) * 0.5 - mid_hi
			# A flat step (a ledge) faces up or down, not outward.
			var grow: float = rings[i + 1][1] - rings[i][1]
			var rise: float = rings[i + 1][0] - rings[i][0]
			var out := side.normalized() * absf(rise) - xf.basis.y.normalized() * grow * signf(rise if rise != 0.0 else 1.0)
			_quad(a, b, c, d, out, paint)
	if not caps:
		return
	_fan(loops[0], -xf.basis.y, paint)
	_fan(loops[loops.size() - 1], xf.basis.y, paint)


func _ring(r: Array, cut: float, xf: Transform3D) -> PackedVector3Array:
	var hx: float = r[1]
	var hz: float = r[2]
	var c := cut if cut >= 0.0 else -cut * minf(hx, hz)
	c = minf(c, minf(hx, hz) * 0.95)
	var out := PackedVector3Array()
	var pts := [Vector2(hx, hz), Vector2(-hx, hz), Vector2(-hx, -hz), Vector2(hx, -hz)]
	if c > 0.0005:
		pts = [Vector2(hx, hz - c), Vector2(hx - c, hz), Vector2(-hx + c, hz), Vector2(-hx, hz - c),
			Vector2(-hx, -hz + c), Vector2(-hx + c, -hz), Vector2(hx - c, -hz), Vector2(hx, -hz + c)]
	for p in pts:
		out.append(xf * Vector3(p.x, r[0], p.y))
	return out


func _fan(loop: PackedVector3Array, n: Vector3, paint: Color) -> void:
	for i in range(1, loop.size() - 1):
		_tri(loop[0], loop[i], loop[i + 1], n, paint)


## A shape turned round the y axis from `profile` ([radius, y] points, with the
## outside on the right walking along it: up the outer face), `sides` around.
## `up` forces every face to point up (a flat disc).
func lathe(profile: Array, sides: int, col: Color, glow := 0.0, xf := Transform3D.IDENTITY, up := false) -> void:
	var paint := Color(col, glow)
	for m in profile.size() - 1:
		var r0: float = profile[m][0]
		var y0: float = profile[m][1]
		var r1: float = profile[m + 1][0]
		var y1: float = profile[m + 1][1]
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var n := (d0 + d1).normalized() * (y1 - y0) - Vector3.UP * (r1 - r0)
			if up:
				n = Vector3.UP
			var a := xf * (d0 * r0 + Vector3.UP * y0)
			var b := xf * (d1 * r0 + Vector3.UP * y0)
			var c := xf * (d1 * r1 + Vector3.UP * y1)
			var d := xf * (d0 * r1 + Vector3.UP * y1)
			var out := xf.basis * n
			# Rounded round the axis, crisp along the profile.
			var n0 := (xf.basis * (d0 * (y1 - y0) - Vector3.UP * (r1 - r0))).normalized()
			var n1 := (xf.basis * (d1 * (y1 - y0) - Vector3.UP * (r1 - r0))).normalized()
			if up or absf(y1 - y0) < 0.0001:
				n0 = out.normalized()
				n1 = n0
			_tri(a, b, c, out, paint, [n0, n1, n1])
			_tri(a, c, d, out, paint, [n0, n1, n0])


## A square beam from `a` to `b`, `w` wide and `h` deep.
func beam(a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var d := b - a
	var y := d.normalized()
	var ref := Vector3.UP if absf(y.y) < 0.95 else Vector3.BACK
	var x := ref.cross(y).normalized()
	box_at(Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5), Vector3(w, d.length(), h), col)


## A round tube through `pts`, `r` thick, with `sides` sides and open ends.
func tube(pts: PackedVector3Array, r: float, col: Color, sides: int) -> void:
	var paint := Color(col, 0.0)
	var rings: Array[PackedVector3Array] = []
	var outs: Array[PackedVector3Array] = []
	for i in pts.size():
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := x.cross(dir)
		var ring := PackedVector3Array()
		var out := PackedVector3Array()
		for k in sides:
			out.append(x * cos(TAU * k / sides) + y * sin(TAU * k / sides))
			ring.append(pts[i] + out[k] * r)
		rings.append(ring)
		outs.append(out)
	for i in pts.size() - 1:
		for k in sides:
			var j := (k + 1) % sides
			var n := outs[i][k] + outs[i][j] + outs[i + 1][k] + outs[i + 1][j]
			_tri(rings[i][k], rings[i][j], rings[i + 1][j], n, paint, [outs[i][k], outs[i][j], outs[i + 1][j]])
			_tri(rings[i][k], rings[i + 1][j], rings[i + 1][k], n, paint, [outs[i][k], outs[i + 1][j], outs[i + 1][k]])


## A smooth sheet over a grid of points (rows of equal size), facing up.
func sheet(rows: Array[PackedVector3Array], col: Color) -> void:
	var paint := Color(col, 0.0)
	var up: Array[PackedVector3Array] = []
	for i in rows.size():
		var line := PackedVector3Array()
		for k in rows[i].size():
			var a := rows[mini(i + 1, rows.size() - 1)][k] - rows[maxi(i - 1, 0)][k]
			var b := rows[i][mini(k + 1, rows[i].size() - 1)] - rows[i][maxi(k - 1, 0)]
			var n := a.cross(b).normalized()
			line.append(n if n.y >= 0.0 else -n)
		up.append(line)
	for i in rows.size() - 1:
		for k in rows[i].size() - 1:
			_tri(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], Vector3.UP, paint, [up[i][k], up[i][k + 1], up[i + 1][k + 1]])
			_tri(rows[i][k], rows[i + 1][k + 1], rows[i + 1][k], Vector3.UP, paint, [up[i][k], up[i + 1][k + 1], up[i + 1][k]])


func commit() -> Mesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _verts
	arr[Mesh.ARRAY_NORMAL] = _norms
	arr[Mesh.ARRAY_COLOR] = _cols
	var mesh := ArrayMesh.new()
	if not _verts.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
