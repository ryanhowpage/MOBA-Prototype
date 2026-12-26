extends RefCounted
## Leaves, vines, crystals, flytraps and trees for the Wild skins: the painted
## props they bring out for a recall or a death (visuals/skin_props) and the
## ones their abilities throw (PropFx). Every shape adds to a SurfaceTool in
## the props' own way, a color per corner with its glow in alpha.
## One unit is a meter; a leaf, vine or crystal grows along +Y from its root.


## A smooth sheet: at.call(u, v) is its point and col.call(u, v) its color, u
## and v from 0 to 1. With `back` its other side has colors of its own.
static func grid(st: SurfaceTool, at: Callable, nu: int, nv: int, col: Callable, back := Callable()) -> void:
	var p := []
	for i in nu + 1:
		var row := PackedVector3Array()
		for j in nv + 1:
			row.append(at.call(float(i) / nu, float(j) / nv))
		p.append(row)
	var n := func(i: int, j: int) -> Vector3:
		var du: Vector3 = p[mini(i + 1, nu)][j] - p[maxi(i - 1, 0)][j]
		var dv: Vector3 = p[i][mini(j + 1, nv)] - p[i][maxi(j - 1, 0)]
		var c := du.cross(dv)
		return c.normalized() if c.length() > 1e-9 else Vector3.UP
	for side: float in ([1.0, -1.0] if back.is_valid() else [1.0]):
		var paint: Callable = back if side < 0.0 else col
		for i in nu:
			for j in nv:
				var q := [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]
				if side < 0.0:
					q.reverse()
				for c: Array in q:
					st.set_color(paint.call(float(c[0]) / nu, float(c[1]) / nv))
					var out: Vector3 = n.call(c[0], c[1]) * side
					st.set_normal(out)
					st.add_vertex(p[c[0]][c[1]] + (out * 0.006 if back.is_valid() else Vector3.ZERO))


## A round stem through `pts`, from radius `r0` to `r1` and color `a` to `b`.
static func stem(st: SurfaceTool, pts: Array, r0: float, r1: float, a: Color, b: Color, sides := 6) -> void:
	var rings := []
	var side := Vector3.RIGHT
	for i in pts.size():
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		side = (side - d * side.dot(d))
		side = side.normalized() if side.length() > 0.01 else d.cross(Vector3.FORWARD).normalized()
		var up := d.cross(side)
		var r := lerpf(r0, r1, float(i) / (pts.size() - 1))
		var ring := []
		for k in sides:
			var w := TAU * k / sides
			var n := side * cos(w) + up * sin(w)
			ring.append([pts[i] + n * r, n])
		rings.append(ring)
	for i in pts.size() - 1:
		for k in sides:
			var m := (k + 1) % sides
			for c: Array in [[i, k], [i + 1, m], [i + 1, k], [i, k], [i, m], [i + 1, m]]:
				st.set_color(a.lerp(b, float(c[0]) / (pts.size() - 1)))
				st.set_normal(rings[c[0]][c[1]][1])
				st.add_vertex(rings[c[0]][c[1]][0])


## A leaf along +Y from its root, its face to +Z, folded along the middle and
## bending toward -Z at the tip.
static func leaf(st: SurfaceTool, x: Transform3D, length: float, width: float, low: Color, high: Color, droop := 0.25) -> void:
	const N := 5
	var rows := []
	for i in N + 1:
		var t := float(i) / N
		var w := width * 0.5 * sin(PI * minf(pow(t, 0.75), 1.0))
		rows.append([Vector3(-w, length * t, -droop * length * t * t + w * 0.25), Vector3(0, length * t, -droop * length * t * t), Vector3(w, length * t, -droop * length * t * t + w * 0.25)])
	for i in N:
		var col := low.lerp(high, (i + 0.5) / N)
		for k in 2:
			var q := [rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k]]
			for m in 4:
				q[m] = x * q[m]
			PropFx.face(st, q, col.darkened(0.12) if k == 0 else col)


## A cut crystal along +Y, deep at the root and pale at the tip.
static func crystal(st: SurfaceTool, x: Transform3D, length: float, r: float, low: Color, high: Color, sides := 5) -> void:
	var rows := [[r * 0.7, 0.0], [r, length * 0.18], [r * 0.82, length * 0.68], [0.0, length]]
	for i in 3:
		var col := low.lerp(high, i / 2.0)
		for k in sides:
			var q := []
			for c: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var a: float = TAU * c[1] / sides
				q.append(x * Vector3(cos(a) * rows[c[0]][0], rows[c[0]][1], sin(a) * rows[c[0]][0]))
			PropFx.face(st, [q[3], q[2], q[1], q[0]] if i < 2 else [q[2], q[1], q[0]], col.lightened(0.12 * (k % 2)))


## A rough little rock round `at`, black with a violet edge or any `col`.
static func rock(st: SurfaceTool, at: Vector3, r: float, salt: int, col: Color) -> void:
	const SIDES := 6
	var p := func(j: int, k: int) -> Vector3:
		var a := TAU * (k % SIDES) / SIDES
		var h: float = [-1.0, -0.5, 0.45, 1.0][j]
		var w: float = [0.35, 0.95, 0.85, 0.3][j]
		var bump := 0.78 + 0.4 * RiseFx.odd(salt * 7 + j * SIDES + k % SIDES)
		return at + Vector3(cos(a) * w * bump, h * 0.8, sin(a) * w * bump) * r
	for j in 3:
		for k in SIDES:
			PropFx.face(st, [p.call(j + 1, k), p.call(j + 1, k + 1), p.call(j, k + 1), p.call(j, k)], col.lightened(0.16 * RiseFx.odd(salt + j * 5 + k)))
	PropFx.face(st, range(SIDES - 1, -1, -1).map(func(k: int) -> Vector3: return p.call(3, k)), col.lightened(0.14))
	PropFx.face(st, range(SIDES).map(func(k: int) -> Vector3: return p.call(0, k)), col)


## One half of a flytrap that shuts like a hand: hinged along Z at the root,
## `tall` along +Y, bulging to `side` X. Teeth lean over the rim to the other
## half and mesh with its teeth.
static func trap_half(st: SurfaceTool, side: float, tall: float, wide: float, x := Transform3D.IDENTITY) -> void:
	var at := func(u: float, v: float) -> Vector3:
		var s := v * 2.0 - 1.0
		var full := sqrt(maxf(0.0, 1.0 - pow(absf(s), 2.6)))
		return x * Vector3(side * tall * 0.42 * sin(PI * u * 0.97) * (0.25 + 0.75 * full) * minf(1.0, full * 3.0),
			tall * u * (0.25 + 0.75 * full), wide * 0.5 * s * (0.45 + 0.55 * sin(PI * 0.5 * minf(u * 1.4, 1.0))))
	var red := func(u: float, v: float) -> Color:
		var c := Color("7A1030").lerp(Color("F0486E"), smoothstep(0.0, 0.6, u)).lerp(Color("C8E070"), smoothstep(0.86, 1.0, u))
		return Color(c.darkened(0.18 * absf(sin(v * 40.0))), 0.0)
	var green := func(u: float, v: float) -> Color:
		return Color(Color("245A1E").lerp(Color("86CC4A"), u).darkened(0.12 * absf(sin(v * 18.0))), 0.0)
	grid(st, at, 9, 14, green if side > 0.0 else red, red if side > 0.0 else green)
	for i in 9:
		var v := 0.10 + 0.80 * (i + (0.0 if side > 0.0 else 0.5)) / 8.5
		var root: Vector3 = at.call(1.0, v)
		var y := x.basis.y.normalized()
		var over := x.basis.x.normalized() * -side
		var l := tall * 0.19
		stem(st, [root, root + (y * 0.55 + over * 0.15) * l, root + (y * 0.92 + over * 0.6) * l, root + (y + over * 1.1) * l], tall * 0.017, 0.001, PropFx.paint("E8F0B0"), PropFx.paint("FFFFF0"), 5)


## The points of a trap half's rim, for a light that runs along it.
static func trap_rim(side: float, tall: float, wide: float, n := 14) -> Array:
	var out := []
	for i in n + 1:
		var s := lerpf(-0.82, 0.82, float(i) / n)
		var full := sqrt(1.0 - pow(absf(s), 2.6))
		out.append(Vector3(side * (tall * 0.42 * sin(PI * 0.873) * (0.25 + 0.75 * full) * minf(1.0, full * 3.0) + 0.02), tall * 0.9 * (0.25 + 0.75 * full), wide * 0.5 * s))
	return out


## A vine that climbs from the floor to `tall`, weaving a little, with leaves.
static func vine(st: SurfaceTool, tall: float, r: float, salt := 1, low := Color("2C5A22", 0), high := Color("5C9A34", 0)) -> void:
	var pts := []
	for i in 13:
		var t := i / 12.0
		pts.append(Vector3(sin(t * 9.0 + salt) * r * 1.6 * (1.0 - t * 0.3), tall * t, cos(t * 7.0 + salt * 2.0) * r * 0.8))
	stem(st, pts, r, r * 0.35, low, high, 7)
	for i in range(1, 13):
		var way := Basis(Vector3.UP, (i % 2 * 2 - 1) * (0.9 + 0.5 * RiseFx.odd(i * 5 + salt))) * Basis(Vector3.RIGHT, -0.9)
		leaf(st, Transform3D(way, pts[i]), tall * 0.12 * (0.8 + 0.5 * RiseFx.odd(i + salt)), tall * 0.075, Color("3A7A2A", 0), Color("A6DE58", 0))


## A flower on +Y: petals round a bright heart.
static func flower(st: SurfaceTool, x: Transform3D, r: float, low: Color, high: Color, petals := 5, heart := Color("FFF0A0", 0.6)) -> void:
	for i in petals:
		leaf(st, x * Transform3D(Basis(Vector3.UP, TAU * i / petals) * Basis(Vector3.RIGHT, 1.05), Vector3.ZERO), r, r * 0.75, low, high, -0.25)
	PropFx.box(st, x.origin + x.basis.y * r * 0.10, Vector3.ONE * r * 0.26, heart, 0.6)


## The paint these shapes wear as part of a prop (SkinProps._part).
static func paint(rough := 0.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PropFx.SHADER
	m.set_shader_parameter("rough", rough)
	return m
