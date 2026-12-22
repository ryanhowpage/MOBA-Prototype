class_name MarkMesh
extends RefCounted
## The solid pieces of marks and status effects (visuals/mark_fx.gd), built
## once each. Vertex colors tell visuals/shaders/fx_mark.gdshader what is
## what: r is the paint (low to high), g the glow, b how far it swings.
## Pieces face +Z, which MarkFx turns away from the unit.

static var _made := {}


static func of(id: String) -> ArrayMesh:
	if not _made.has(id):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		match id:
			"tooth": _tooth(st)
			"gum": _gum(st)
			"crescent": _crescent(st)
			"drone": _drone(st)
			"cracked": _cracked(st)
			"star": _star(st)
			"claw": _claw(st)
			"chain": _chain(st)
			"glob": _glob(st)
			"mute": _mute(st)
			"spike": _lathe(st, [Vector2(0.0, -0.5), Vector2(0.20, -0.12), Vector2(0.0, 0.5)], 5)
			"stud": _lathe(st, [Vector2(0.0, -0.22), Vector2(0.40, -0.22), Vector2(0.40, 0.04), Vector2(0.20, 0.10), Vector2(0.0, 0.26)], 6)
			"bullet": _lathe(st, [Vector2(0.0, -0.5), Vector2(0.17, -0.5), Vector2(0.17, 0.12), Vector2(0.11, 0.34), Vector2(0.0, 0.5)], 7)
			"ingot": _lathe(st, [Vector2(0.0, -0.24), Vector2(0.46, -0.24), Vector2(0.30, 0.20), Vector2(0.0, 0.20)], 4)
			"orb": _lathe(st, [Vector2(0.0, -0.4), Vector2(0.28, -0.28), Vector2(0.4, 0.0), Vector2(0.28, 0.28), Vector2(0.0, 0.4)], 8)
			"corner": _corner(st)
			"weight": _weight(st)
			"wing": _wing(st)
			_: _sign(st, id)
		_made[id] = st.commit()
	return _made[id]


## A shark's tooth: broad, a little hooked, thick in the middle. One unit tall.
static func _tooth(st: SurfaceTool) -> void:
	var left := [Vector2(-0.5, 0.0), Vector2(-0.40, 0.25), Vector2(-0.24, 0.55), Vector2(-0.06, 0.82), Vector2(0.10, 1.0)]
	var right := [Vector2(0.5, 0.0), Vector2(0.42, 0.25), Vector2(0.30, 0.55), Vector2(0.19, 0.82), Vector2(0.10, 1.0)]
	var fat := [0.26, 0.22, 0.15, 0.08, 0.0]
	for i in 4:
		for side: float in [1.0, -1.0]:
			var mid0 := Vector3((left[i].x + right[i].x) * 0.5, left[i].y, fat[i] * side)
			var mid1 := Vector3((left[i + 1].x + right[i + 1].x) * 0.5, left[i + 1].y, fat[i + 1] * side)
			var l0 := Vector3(left[i].x, left[i].y, 0)
			var l1 := Vector3(left[i + 1].x, left[i + 1].y, 0)
			var r0 := Vector3(right[i].x, right[i].y, 0)
			var r1 := Vector3(right[i + 1].x, right[i + 1].y, 0)
			var shade := func(v: Vector3) -> Color: return Color(minf(0.25 + 1.3 * v.y, 1.0), 0.6 * maxf(0.0, 0.2 - v.y) / 0.2, 1.0)
			_quad(st, l0, l1, mid1, mid0, shade, side < 0.0)
			_quad(st, mid0, mid1, r1, r0, shade, side < 0.0)


## A third of the jaw the teeth sit in: a glowing curved rope of gum, on a
## circle one unit wide around the origin, centered on +Z.
static func _gum(st: SurfaceTool) -> void:
	var span := deg_to_rad(98.0)
	var steps := 12
	var around := 6
	var at := func(i: int, j: int) -> Vector3:
		var a := -span * 0.5 + span * i / steps
		var thick := 0.115 * sqrt(maxf(sin(PI * (i + 0.6) / (steps + 1.2)), 0.05))
		var b := TAU * j / around
		var r := 1.0 + cos(b) * thick
		return Vector3(sin(a) * r, maxf(sin(b) * thick + 0.05, 0.01), cos(a) * r)
	for i in steps:
		for j in around:
			_quad(st, at.call(i, j), at.call(i, j + 1), at.call(i + 1, j + 1), at.call(i + 1, j),
				func(_v: Vector3) -> Color: return Color(clampf(_v.y * 8.0 - 0.3, 0.0, 1.0), clampf(_v.y * 5.0, 0.05, 0.75), 0.0), false)


## A crescent moon of a blade, points up, one unit tall, sharp on the outside.
static func _crescent(st: SurfaceTool) -> void:
	var n := 14
	var outer := []
	var inner := []
	for i in n + 1:
		var t := float(i) / n
		var a := lerpf(-0.78, 0.78, t) * PI
		outer.append(Vector2(cos(a) * 0.5 - 0.02, sin(a) * 0.5 + 0.5))
		# The hollow: a smaller circle, pushed the way the points face.
		var b := lerpf(-0.86, 0.86, t) * PI
		inner.append(Vector2(cos(b) * 0.37 - 0.17, sin(b) * 0.42 + 0.5))
	inner[0] = outer[0]
	inner[n] = outer[n]
	for i in n:
		for side: float in [1.0, -1.0]:
			var spine := func(k: int) -> Vector3:
				var p: Vector2 = (outer[k] as Vector2).lerp(inner[k], 0.6)
				return Vector3(p.x, p.y, 0.07 * side * sin(PI * float(k) / n))
			var o := func(k: int) -> Vector3: return Vector3(outer[k].x, outer[k].y, 0)
			var h := func(k: int) -> Vector3: return Vector3(inner[k].x, inner[k].y, 0)
			_face(st, [o.call(i), o.call(i + 1), spine.call(i + 1), spine.call(i)],
				[Color(1, 1.0, 0.0), Color(1, 1.0, 0.0), Color(0.6, 0.12, 0), Color(0.6, 0.12, 0)], side > 0.0)
			_face(st, [spine.call(i), spine.call(i + 1), h.call(i + 1), h.call(i)],
				[Color(0.2, 0.05, 0), Color(0.2, 0.05, 0), Color(0, 0, 0), Color(0, 0, 0)], side > 0.0)


## One of Corvid's drones: a raven's silhouette, wings spread, one bright eye.
## Flies toward +X, about one unit from wing tip to wing tip.
static func _drone(st: SurfaceTool) -> void:
	var dark := func(_v: Vector3) -> Color: return Color(0.15, 0.0, 0.0)
	var nose := Vector3(0.42, 0.0, 0)
	var tail := Vector3(-0.40, 0.03, 0)
	var ring := [Vector3(0.05, 0.13, 0), Vector3(0.05, 0.0, 0.12), Vector3(0.05, -0.10, 0), Vector3(0.05, 0.0, -0.12)]
	for i in 4:
		var a: Vector3 = ring[i]
		var b: Vector3 = ring[(i + 1) % 4]
		_face(st, [nose, b, a], _shades([nose, b, a], dark))
		_face(st, [tail, a, b], _shades([tail, a, b], dark))
	# Fanned tail.
	_face(st, [Vector3(-0.30, 0.03, 0), Vector3(-0.58, 0.05, 0.15), Vector3(-0.52, 0.05, 0), Vector3(-0.58, 0.05, -0.15)],
		[Color(0.2, 0, 0), Color(0.6, 0.0, 0), Color(0.2, 0.0, 0), Color(0.6, 0.0, 0)])
	for s: float in [1.0, -1.0]:
		# Dark wings with a lit trailing edge. They beat from the shoulder.
		var line := [
			[Vector3(0.20, 0.05, 0.07 * s), Vector3(-0.12, 0.05, 0.07 * s), 0.0],
			[Vector3(0.20, 0.14, 0.34 * s), Vector3(-0.20, 0.11, 0.32 * s), 0.45],
			[Vector3(-0.12, 0.10, 0.74 * s), Vector3(-0.30, 0.08, 0.62 * s), 1.0]]
		for i in 2:
			var a: Array = line[i]
			var b: Array = line[i + 1]
			var a2: Vector3 = a[1] + Vector3(-0.075, 0, 0)
			var b2: Vector3 = b[1] + Vector3(-0.075, 0, 0)
			_face(st, [a[0], b[0], b[1], a[1]], [Color(0.9, 0, a[2]), Color(1, 0, b[2]), Color(0.1, 0, b[2]), Color(0.1, 0, a[2])])
			_face(st, [a[1], b[1], b2, a2], [Color(0.4, 1.1, a[2]), Color(0.4, 1.1, b[2]), Color(0.4, 1.1, b[2]), Color(0.4, 1.1, a[2])])
	var e := 0.055
	for s: float in [1.0, -1.0]:
		var c := Vector3(0.22, 0.09, 0.05 * s)
		_face(st, [c + Vector3(e, 0, 0), c + Vector3(0, e, 0), c + Vector3(-e, 0, 0), c + Vector3(0, -e * 0.4, 0.03 * s)],
			[Color(1, 2, 0), Color(1, 2, 0), Color(1, 2, 0), Color(1, 2, 0)])


## An armor plate split down the middle, light showing through the crack.
static func _cracked(st: SurfaceTool) -> void:
	var crack := [Vector2(0.02, 0.0), Vector2(-0.10, 0.26), Vector2(0.09, 0.45), Vector2(-0.05, 0.70), Vector2(0.05, 1.0)]
	var steel := func(v: Vector3) -> Color: return Color(0.55 + 0.45 * v.y, 0.0, 0.0)
	var lit := func(_v: Vector3) -> Color: return Color(1.0, 1.0, 0.0)
	for s: float in [1.0, -1.0]:
		var rim := [Vector2(0.38, 0.0), Vector2(0.48, 0.22), Vector2(0.50, 0.5), Vector2(0.48, 0.80), Vector2(0.30, 1.0)]
		for i in 4:
			var in0 := Vector3(crack[i].x + 0.075 * s, crack[i].y, 0.10)
			var in1 := Vector3(crack[i + 1].x + 0.075 * s, crack[i + 1].y, 0.10)
			var out0 := Vector3(rim[i].x * s, rim[i].y, -0.06)
			var out1 := Vector3(rim[i + 1].x * s, rim[i + 1].y, -0.06)
			var back := Vector3(0, 0, -0.10)
			_quad(st, in0, in1, out1, out0, steel, s > 0.0)
			_quad(st, in0 + back, in1 + back, in1, in0, lit, s > 0.0)
			_quad(st, out0, out1, out1 + back, out0 + back, steel, s > 0.0)
	# The light behind the crack.
	for i in 4:
		_quad(st, Vector3(crack[i].x - 0.08, crack[i].y, 0.02), Vector3(crack[i + 1].x - 0.08, crack[i + 1].y, 0.02),
			Vector3(crack[i + 1].x + 0.08, crack[i + 1].y, 0.02), Vector3(crack[i].x + 0.08, crack[i].y, 0.02), lit, false)


## A chunky five-pointed star, one unit tall, centered on the origin.
static func _star(st: SurfaceTool) -> void:
	var pts := []
	for i in 10:
		var a := PI * 0.5 + TAU * i / 10.0
		var r := 0.5 if i % 2 == 0 else 0.24
		pts.append(Vector3(cos(a) * r, sin(a) * r, 0))
	for side: float in [1.0, -1.0]:
		var top := Vector3(0, 0, 0.17 * side)
		for i in 10:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[(i + 1) % 10]
			_face(st, [top, a, b], [Color(1, 0.55, 0), Color(0.6, 0.25, 0), Color(0.6, 0.25, 0)], side > 0.0)


## A steel claw that bites the deck: hinged foot outside, hook over the ankle.
## One unit tall; its hook reaches toward -Z.
static func _claw(st: SurfaceTool) -> void:
	var line := [Vector3(0, 0.0, 0.10), Vector3(0, 0.42, 0.16), Vector3(0, 0.80, 0.02), Vector3(0, 1.0, -0.26), Vector3(0, 0.90, -0.58)]
	var w := [0.20, 0.17, 0.14, 0.10, 0.02]
	for i in 4:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var dir := (b - a).normalized()
		var up := Vector3.RIGHT.cross(dir)
		var glow0 := 0.9 if i >= 2 else 0.0
		var ring := func(p: Vector3, wide: float) -> Array:
			return [p + Vector3(wide, 0, 0), p + up * wide * 0.7, p - Vector3(wide, 0, 0), p - up * wide * 0.7]
		var r0: Array = ring.call(a, w[i])
		var r1: Array = ring.call(b, w[i + 1])
		for j in 4:
			var k := (j + 1) % 4
			_face(st, [r0[j], r1[j], r1[k], r0[k]], [Color(0.2 + 0.2 * i, glow0 * 0.4, 0), Color(0.4 + 0.2 * i, glow0, 0), Color(0.4 + 0.2 * i, glow0, 0), Color(0.2 + 0.2 * i, glow0 * 0.4, 0)])
	# The foot plate it is bolted to.
	var f := [Vector3(-0.30, 0.0, -0.12), Vector3(0.30, 0.0, -0.12), Vector3(0.24, 0.0, 0.36), Vector3(-0.24, 0.0, 0.36)]
	var t := f.map(func(v: Vector3) -> Vector3: return v * Vector3(0.85, 1, 0.9) + Vector3(0, 0.14, 0))
	var paint := func(_v: Vector3) -> Color: return Color(0.25, 0, 0)
	_quad(st, t[0], t[1], t[2], t[3], paint, false)
	for i in 4:
		var j := (i + 1) % 4
		_quad(st, f[i], f[j], t[j], t[i], paint, false)


## Five chain links along -Z, one unit long in all.
static func _chain(st: SurfaceTool) -> void:
	for k in 5:
		var c := Vector3(0, 0, -0.1 - 0.2 * k)
		var flat := k % 2 == 0
		var ring := []
		for i in 8:
			var a := TAU * i / 8.0
			var p := Vector3(cos(a) * 0.075, 0, sin(a) * 0.135)
			ring.append(p if flat else Vector3(0, p.x, p.z))
		for i in 8:
			var a: Vector3 = ring[i]
			var b: Vector3 = ring[(i + 1) % 8]
			var side := Vector3(0, 0.032, 0) if flat else Vector3(0.032, 0, 0)
			var ai := a * 0.55
			var bi := b * 0.55
			var paint := func(_v: Vector3) -> Color: return Color(0.75, 0.25, 0)
			for s: float in [1.0, -1.0]:
				_quad(st, c + a, c + b, c + (b + bi) * 0.5 + side * s, c + (a + ai) * 0.5 + side * s, paint, s < 0.0)
				_quad(st, c + (a + ai) * 0.5 + side * s, c + (b + bi) * 0.5 + side * s, c + bi, c + ai, paint, s < 0.0)


## A sagging blob of something thick, one unit wide, its foot on the deck.
static func _glob(st: SurfaceTool) -> void:
	var around := 10
	var up := 5
	var at := func(i: int, j: int) -> Vector3:
		var a := TAU * i / around
		var t := float(j) / up
		var r := 0.5 * sqrt(1.0 - t * t) * (1.0 + 0.25 * (1.0 - t) * sin(a * 3.0 + 0.6))
		return Vector3(cos(a) * r, 0.55 * t, sin(a) * r)
	for i in around:
		for j in up:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var v: Vector3 = at.call(i + k.x, j + k.y)
				var t := v.y / 0.55
				st.set_normal((v + Vector3(0, 0.10, 0)).normalized())
				st.set_color(Color(t * t, 0.30 * (1.0 - t), 0.35 * t))
				st.add_vertex(v)


## "No sound": a speaker with a cross beside it, one unit wide, facing +Z.
static func _mute(st: SurfaceTool) -> void:
	var paint := func(v: Vector3) -> Color: return Color(0.75 + 0.5 * v.y, 0.35, 0)
	_slab(st, [Vector2(-0.52, -0.14), Vector2(-0.52, 0.14), Vector2(-0.34, 0.14), Vector2(-0.34, -0.14)], 0.10, paint)
	_slab(st, [Vector2(-0.33, -0.15), Vector2(-0.33, 0.15), Vector2(-0.04, 0.40), Vector2(-0.04, -0.40)], 0.12, paint)
	var hot := func(_v: Vector3) -> Color: return Color(1.0, 1.0, 0)
	for s: float in [1.0, -1.0]:
		var a := Vector2(0.10, -0.20 * s)
		var b := Vector2(0.50, 0.20 * s)
		var side := (b - a).orthogonal().normalized() * 0.075
		var line := [a + side, b + side, b - side, a - side]
		if Geometry2D.is_polygon_clockwise(PackedVector2Array(line)) == false:
			line.reverse()
		_slab(st, line, 0.12, hot)


## A shape turned on the Y axis: `line` is (radius, height) from the bottom up.
## Its top half glows.
static func _lathe(st: SurfaceTool, line: Array, around: int) -> void:
	var shade := func(v: Vector3) -> Color: return Color(clampf(0.5 + v.y, 0.0, 1.0), 0.15 + 0.7 * maxf(v.y, 0.0) * 2.0, 0)
	for i in line.size() - 1:
		for j in around:
			var a := TAU * j / around
			var b := TAU * (j + 1) / around
			var at := func(p: Vector2, turn: float) -> Vector3: return Vector3(sin(turn) * p.x, p.y, cos(turn) * p.x)
			var v := [at.call(line[i], a), at.call(line[i + 1], a), at.call(line[i + 1], b), at.call(line[i], b)]
			# A point at either end leaves a triangle.
			if line[i].x <= 0.0:
				v.remove_at(3)
			elif line[i + 1].x <= 0.0:
				v.remove_at(2)
			_face(st, v, _shades(v, shade), true)


## One corner of a target box: two bars meeting, standing on the deck.
static func _corner(st: SurfaceTool) -> void:
	var paint := func(v: Vector3) -> Color: return Color(0.5 + 0.5 * v.y, 0.75, 0)
	_shape(st, [Vector2(-0.5, 0.0), Vector2(-0.5, 0.8), Vector2(0.1, 0.8), Vector2(0.1, 0.62), Vector2(-0.32, 0.62), Vector2(-0.32, 0.0)], 0.16, paint)


## A cast iron weight with a handle, one unit tall.
static func _weight(st: SurfaceTool) -> void:
	_lathe(st, [Vector2(0.0, 0.0), Vector2(0.46, 0.0), Vector2(0.52, 0.22), Vector2(0.34, 0.58), Vector2(0.0, 0.64)], 8)
	_ring(st, Vector2(0, 0.74), 0.13, 0.24, 0.12, func(_v: Vector3) -> Color: return Color(0.9, 0.35, 0))


## A small wing for an ankle: three feathers swept back along -X.
static func _wing(st: SurfaceTool) -> void:
	for i in 3:
		var y := 0.22 * i
		var far := 0.55 + 0.22 * i
		var tip := Vector2(-far, y + 0.28 + 0.10 * i)
		var v := [Vector2(0.06, y), Vector2(0.02, y + 0.20), Vector2(tip.x * 0.6, tip.y + 0.02), tip, Vector2(tip.x * 0.55, y + 0.03)]
		_shape(st, v, 0.09, func(p: Vector3) -> Color: return Color(0.55 + 0.2 * i, 0.25 + 0.7 * clampf(-p.x, 0.0, 1.0), clampf(-p.x, 0.0, 1.0)))


## A sign: a flat picture one unit across, standing in XY and facing +Z. Steel
## parts take the paint, lit parts glow.
static func _sign(st: SurfaceTool, id: String) -> void:
	var paint := func(v: Vector3) -> Color: return Color(clampf(0.68 + 0.5 * v.y, 0.0, 1.0), 0.10, 0)
	var dark := func(_v: Vector3) -> Color: return Color(0.0, 0.0, 0)
	var hot := func(_v: Vector3) -> Color: return Color(1.0, 0.95, 0)
	match id:
		"eye", "blind_eye":
			var lens := []
			for i in 9:
				var x := -0.56 + 0.14 * i
				lens.append(Vector2(x, 0.34 * cos(x / 0.56 * PI * 0.5)))
			for i in range(1, 8):
				var x := 0.56 - 0.14 * i
				lens.append(Vector2(x, -0.34 * cos(x / 0.56 * PI * 0.5)))
			_shape(st, lens, 0.10, paint)
			_disc(st, Vector2.ZERO, 0.23, 0.16, dark)
			if id == "eye":
				_disc(st, Vector2.ZERO, 0.11, 0.22, hot)
			else:
				_bar(st, Vector2(-0.46, -0.40), Vector2(0.46, 0.40), 0.13, 0.24, hot)
		"cross":
			_ring(st, Vector2.ZERO, 0.24, 0.36, 0.12, paint)
			for i in 4:
				var d := Vector2.RIGHT.rotated(PI * 0.5 * i)
				_bar(st, d * 0.17, d * 0.54, 0.11, 0.16, hot)
		"bang":
			_shape(st, [Vector2(-0.15, 0.55), Vector2(0.15, 0.55), Vector2(0.08, -0.14), Vector2(-0.08, -0.14)], 0.18, hot)
			_disc(st, Vector2(0, -0.38), 0.13, 0.18, hot)
		"noheal":
			_bar(st, Vector2(-0.42, 0), Vector2(0.42, 0), 0.26, 0.14, paint)
			_bar(st, Vector2(0, -0.42), Vector2(0, 0.42), 0.26, 0.14, paint)
			_bar(st, Vector2(-0.42, -0.42), Vector2(0.42, 0.42), 0.12, 0.26, dark)
		"brand":
			for i in 2:
				var y := 0.30 - 0.38 * i
				_shape(st, [Vector2(-0.42, y + 0.16), Vector2(0, y - 0.16), Vector2(0.42, y + 0.16), Vector2(0.42, y - 0.06), Vector2(0, y - 0.40), Vector2(-0.42, y - 0.06)],
					0.14, hot if i == 1 else paint)
		"eclipse":
			_disc(st, Vector2.ZERO, 0.32, 0.20, dark)
			_ring(st, Vector2.ZERO, 0.32, 0.41, 0.12, hot)
			for i in 8:
				var d := Vector2.UP.rotated(TAU * i / 8.0)
				_bar(st, d * 0.42, d * 0.56, 0.08, 0.08, hot)
		"ward", "noward":
			var half := [Vector2(0, 0.46), Vector2(0.38, 0.34), Vector2(0.36, -0.06), Vector2(0.20, -0.34), Vector2(0, -0.50)]
			if id == "ward":
				for s: float in [1.0, -1.0]:
					_shape(st, half.map(func(v: Vector2) -> Vector2: return Vector2(v.x * s, v.y)), 0.12, paint)
				_bar(st, Vector2(-0.18, 0.02), Vector2(0.18, 0.02), 0.11, 0.2, hot)
				_bar(st, Vector2(0, -0.16), Vector2(0, 0.20), 0.11, 0.2, hot)
			else:
				# Split down a jagged line, the halves fallen apart.
				for s: float in [1.0, -1.0]:
					var line := [Vector2(0.05, 0.46), Vector2(0.38, 0.34), Vector2(0.36, -0.06), Vector2(0.20, -0.34), Vector2(0.05, -0.48)] if s > 0.0 \
						else [Vector2(-0.05, 0.46), Vector2(-0.38, 0.34), Vector2(-0.36, -0.06), Vector2(-0.20, -0.34), Vector2(-0.05, -0.48)]
					line.append_array([Vector2(0.10, -0.16), Vector2(-0.04, 0.02), Vector2(0.10, 0.20)])
					_shape(st, line.map(func(v: Vector2) -> Vector2: return v.rotated(-0.16 * s) + Vector2(0.09 * s, 0)), 0.14, paint)
		"magnet":
			for i in 8:
				var a := PI * i / 8.0
				var b := PI * (i + 1) / 8.0
				_shape(st, [Vector2.from_angle(a) * 0.20, Vector2.from_angle(a) * 0.44, Vector2.from_angle(b) * 0.44, Vector2.from_angle(b) * 0.20], 0.18, paint)
			for s: float in [1.0, -1.0]:
				_bar(st, Vector2(0.32 * s, 0.01), Vector2(0.32 * s, -0.26), 0.24, 0.18, paint)
				_bar(st, Vector2(0.32 * s, -0.26), Vector2(0.32 * s, -0.48), 0.24, 0.20, hot)
		"blade", "slowblade":
			var x := 0.0 if id == "blade" else -0.20
			_shape(st, [Vector2(x - 0.10, -0.16), Vector2(x - 0.10, 0.34), Vector2(x, 0.56), Vector2(x + 0.10, 0.34), Vector2(x + 0.10, -0.16)], 0.12, hot if id == "blade" else paint)
			_bar(st, Vector2(x - 0.26, -0.20), Vector2(x + 0.26, -0.20), 0.10, 0.18, paint)
			_bar(st, Vector2(x, -0.24), Vector2(x, -0.52), 0.10, 0.14, dark)
			if id == "slowblade":
				_arrow(st, Vector2(0.30, 0.44), Vector2(0.30, -0.36), hot)
		"down":
			_arrow(st, Vector2(0, 0.52), Vector2(0, -0.52), hot)
		"gear":
			_ring(st, Vector2.ZERO, 0.16, 0.36, 0.14, paint)
			for i in 8:
				var d := Vector2.UP.rotated(TAU * (i + 0.5) / 8.0)
				_bar(st, d * 0.34, d * 0.52, 0.17, 0.14, paint)
			_ring(st, Vector2.ZERO, 0.10, 0.18, 0.18, hot)
		"drop":
			var line := [Vector2(0, 0.56)]
			for i in 9:
				var a := lerpf(0.20, -PI - 0.20, i / 8.0)
				line.append(Vector2.from_angle(a) * 0.34 + Vector2(0, -0.16))
			_shape(st, line, 0.16, paint)
			_disc(st, Vector2(-0.10, -0.20), 0.10, 0.24, hot)
		"link":
			for s: float in [1.0, -1.0]:
				_ring(st, Vector2(0.19 * s, 0.10 * s), 0.17, 0.30, 0.14 + 0.05 * s, paint if s > 0.0 else hot)
		"note":
			for x: float in [-0.24, 0.26]:
				_disc(st, Vector2(x - 0.08, -0.34), 0.16, 0.16, hot)
				_bar(st, Vector2(x + 0.05, -0.32), Vector2(x + 0.05, 0.42), 0.08, 0.12, paint)
			_bar(st, Vector2(-0.23, 0.36), Vector2(0.35, 0.46), 0.17, 0.14, paint)
		"moon":
			var line := []
			for i in 11:
				line.append(Vector2.from_angle(lerpf(-2.2, 2.2, i / 10.0) + PI) * 0.5)
			for i in range(1, 10):
				line.append(Vector2.from_angle(lerpf(2.0, -2.0, i / 10.0) + PI) * 0.36 + Vector2(0.17, 0))
			_shape(st, line, 0.14, hot)
		"loop":
			_arc(st, Vector2.ZERO, 0.28, 0.42, 0.14, deg_to_rad(20), deg_to_rad(310), paint)
			_shape(st, [Vector2(0.14, 0.06), Vector2(0.58, 0.06), Vector2(0.36, 0.38)], 0.18, hot)
			_bar(st, Vector2(0, 0), Vector2(0, 0.20), 0.08, 0.14, hot)
			_bar(st, Vector2(0, 0), Vector2(-0.13, 0), 0.08, 0.14, hot)
		"stop":
			var line := []
			for i in 8:
				line.append(Vector2.from_angle(-TAU * (i + 0.5) / 8.0) * 0.52)
			_shape(st, line, 0.12, paint)
			_bar(st, Vector2(-0.30, 0), Vector2(0.30, 0), 0.18, 0.22, hot)
		"horn":
			_shape(st, [Vector2(-0.52, -0.10), Vector2(-0.52, 0.10), Vector2(0.02, 0.34), Vector2(0.02, -0.34)], 0.16, paint)
			_bar(st, Vector2(-0.34, -0.08), Vector2(-0.28, -0.40), 0.12, 0.12, dark)
			for i in 3:
				var d := Vector2.RIGHT.rotated(0.6 * (i - 1))
				_bar(st, d * 0.20 + Vector2(0.02, 0), d * 0.50 + Vector2(0.02, 0), 0.09, 0.14, hot)
		"flame":
			_shape(st, [Vector2(0.02, 0.58), Vector2(0.20, 0.24), Vector2(0.28, 0.32), Vector2(0.38, -0.10), Vector2(0.22, -0.44), Vector2(-0.22, -0.44), Vector2(-0.38, -0.08),
				Vector2(-0.24, 0.16), Vector2(-0.16, 0.04)], 0.12, paint)
			_shape(st, [Vector2(0.02, 0.14), Vector2(0.17, -0.18), Vector2(0.08, -0.40), Vector2(-0.12, -0.40), Vector2(-0.18, -0.16)], 0.22, hot)
		"spark4", "burst":
			var n := 4 if id == "spark4" else 8
			var line := []
			for i in n * 2:
				line.append(Vector2.UP.rotated(PI * i / n) * (0.56 if i % 2 == 0 else (0.17 if n == 4 else 0.30)))
			_shape(st, line, 0.12, paint)
			_disc(st, Vector2.ZERO, 0.14, 0.22, hot)
		"nosignal":
			# Signal bars, crossed out.
			for i in 3:
				var x := -0.44 + 0.27 * i
				_bar(st, Vector2(x, -0.46), Vector2(x, -0.16 + 0.27 * i), 0.18, 0.14, paint)
			for s: float in [1.0, -1.0]:
				_bar(st, Vector2(0.10, -0.24 - 0.20 * s), Vector2(0.54, -0.24 + 0.20 * s), 0.13, 0.26, hot)
		"chute":
			_shape(st, [Vector2(-0.50, 0.06), Vector2(-0.42, 0.34), Vector2(-0.18, 0.52), Vector2(0.18, 0.52), Vector2(0.42, 0.34), Vector2(0.50, 0.06), Vector2(0.17, 0.14), Vector2(-0.17, 0.14)], 0.18, paint)
			for x: float in [-0.46, 0.46]:
				_bar(st, Vector2(x, 0.08), Vector2(0, -0.40), 0.05, 0.08, paint)
			_bar(st, Vector2(-0.12, -0.42), Vector2(0.12, -0.42), 0.18, 0.18, hot)
		"leaf":
			_shape(st, [Vector2(0, 0.56), Vector2(0.24, 0.28), Vector2(0.32, -0.02), Vector2(0.18, -0.30), Vector2(0, -0.40), Vector2(-0.18, -0.30), Vector2(-0.32, -0.02), Vector2(-0.24, 0.28)], 0.12, paint)
			_bar(st, Vector2(0, -0.56), Vector2(0, 0.34), 0.08, 0.20, hot)
			for s: float in [1.0, -1.0]:
				_bar(st, Vector2(0, -0.12), Vector2(0.20 * s, 0.10), 0.06, 0.20, hot)
		"bolt":
			_shape(st, [Vector2(0.14, 0.56), Vector2(-0.30, -0.08), Vector2(-0.04, -0.08), Vector2(-0.14, -0.56), Vector2(0.30, 0.10), Vector2(0.04, 0.10)], 0.16, hot)
		_:
			push_error("MarkMesh has no piece named %s" % id)


static func _disc(st: SurfaceTool, at: Vector2, r: float, deep: float, shade: Callable) -> void:
	var line := []
	for i in 12:
		line.append(at + Vector2.from_angle(TAU * i / 12.0) * r)
	_shape(st, line, deep, shade)


static func _bar(st: SurfaceTool, a: Vector2, b: Vector2, wide: float, deep: float, shade: Callable) -> void:
	var side := (b - a).orthogonal().normalized() * wide * 0.5
	_shape(st, [a + side, b + side, b - side, a - side], deep, shade)


static func _arrow(st: SurfaceTool, a: Vector2, b: Vector2, shade: Callable) -> void:
	var d := (b - a).normalized()
	var side := d.orthogonal()
	var neck := b - d * 0.36
	_shape(st, [a + side * 0.08, neck + side * 0.08, neck + side * 0.24, b, neck - side * 0.24, neck - side * 0.08, a - side * 0.08], 0.16, shade)


static func _ring(st: SurfaceTool, at: Vector2, r_in: float, r_out: float, deep: float, shade: Callable) -> void:
	_arc(st, at, r_in, r_out, deep, 0.0, TAU, shade)


static func _arc(st: SurfaceTool, at: Vector2, r_in: float, r_out: float, deep: float, from: float, to: float, shade: Callable) -> void:
	var n := maxi(ceili((to - from) / 0.45), 3)
	for i in n:
		var a := Vector2.from_angle(lerpf(from, to, float(i) / n))
		var b := Vector2.from_angle(lerpf(from, to, float(i + 1) / n))
		_shape(st, [at + a * r_in, at + a * r_out, at + b * r_out, at + b * r_in], deep, shade)


## _slab for any outline, hollows and all, its corners in either order.
static func _shape(st: SurfaceTool, rim: Array, deep: float, shade: Callable) -> void:
	var line := PackedVector2Array(rim)
	if not Geometry2D.is_polygon_clockwise(line):
		line.reverse()
	var tris := Geometry2D.triangulate_polygon(line)
	if tris.is_empty():
		push_error("MarkMesh: an outline crosses itself")
	for z: float in [deep * 0.5, -deep * 0.5]:
		for i in range(0, tris.size(), 3):
			var v := [line[tris[i]], line[tris[i + 1]], line[tris[i + 2]]]
			if Geometry2D.is_polygon_clockwise(PackedVector2Array(v)) != (z > 0.0):
				v.reverse()
			v = v.map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, z))
			_face(st, v, _shades(v, shade))
	for i in line.size():
		var j := (i + 1) % line.size()
		var a := line[i]
		var b := line[j]
		_quad(st, Vector3(b.x, b.y, deep * 0.5), Vector3(a.x, a.y, deep * 0.5), Vector3(a.x, a.y, -deep * 0.5), Vector3(b.x, b.y, -deep * 0.5), shade, false)


## A flat shape standing in XY, `deep` thick, corners clockwise from the front.
static func _slab(st: SurfaceTool, rim: Array, deep: float, shade: Callable) -> void:
	var front := rim.map(func(v: Vector2) -> Vector3: return Vector3(v.x, v.y, deep * 0.5))
	var back := rim.map(func(v: Vector2) -> Vector3: return Vector3(v.x, v.y, -deep * 0.5))
	_face(st, front, _shades(front, shade))
	var turned := back.duplicate()
	turned.reverse()
	_face(st, turned, _shades(turned, shade))
	for i in rim.size():
		var j := (i + 1) % rim.size()
		_quad(st, front[j], front[i], back[i], back[j], shade, false)


static func _shades(v: Array, shade: Callable) -> Array:
	return v.map(shade)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, shade: Callable, flip: bool) -> void:
	_face(st, [a, b, c, d], _shades([a, b, c, d], shade), flip)


## One flat face from its corners in order. The shader lights both sides, so
## only the normal's direction matters: `flip` turns it over.
static func _face(st: SurfaceTool, v: Array, col: Array, flip := false) -> void:
	var n: Vector3 = (v[2] - v[0]).cross(v[1] - v[0]).normalized()
	for i in range(1, v.size() - 1):
		for k: int in ([0, i + 1, i] if flip else [0, i, i + 1]):
			st.set_normal(-n if flip else n)
			st.set_color(col[k])
			st.add_vertex(v[k])
