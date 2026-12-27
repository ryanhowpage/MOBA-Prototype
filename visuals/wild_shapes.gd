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
static func trap_half(st: SurfaceTool, side: float, tall: float, wide: float, x := Transform3D.IDENTITY, plain := false) -> void:
	var at := func(u: float, v: float) -> Vector3:
		var s := v * 2.0 - 1.0
		var full := sqrt(maxf(0.0, 1.0 - pow(absf(s), 2.6)))
		return x * Vector3(side * tall * 0.42 * sin(PI * u * 0.97) * (0.25 + 0.75 * full) * minf(1.0, full * 3.0),
			tall * u * (0.25 + 0.75 * full), wide * 0.5 * s * (0.45 + 0.55 * sin(PI * 0.5 * minf(u * 1.4, 1.0))))
	var red := func(u: float, v: float) -> Color:
		var c := Color("7A1048").lerp(Color("F04898"), smoothstep(0.0, 0.6, u)).lerp(Color("C8E070"), smoothstep(0.86, 1.0, u))
		return Color(c.darkened(0.18 * absf(sin(v * 40.0))), 0.0)
	var green := func(u: float, v: float) -> Color:
		return Color(Color("375A1E").lerp(Color("86CC4A"), u).darkened(0.12 * absf(sin(v * 18.0))), 0.0)
	grid(st, at, 5 if plain else 9, 8 if plain else 14, green if side > 0.0 else red, red if side > 0.0 else green)
	var teeth := 5 if plain else 9
	for i in teeth:
		var v := 0.10 + 0.80 * (i + (0.0 if side > 0.0 else 0.5)) / (teeth - 0.5)
		var root: Vector3 = at.call(1.0, v)
		var y := x.basis.y.normalized()
		var over := x.basis.x.normalized() * -side
		var l := tall * 0.19
		stem(st, [root, root + (y * 0.55 + over * 0.15) * l, root + (y * 0.92 + over * 0.6) * l, root + (y + over * 1.1) * l], tall * (0.026 if plain else 0.017), 0.001, PropFx.paint("E8F0B0"), PropFx.paint("FFFFF0"), 3 if plain else 5)


## The points of a trap half's rim, for a light that runs along it.
static func trap_rim(side: float, tall: float, wide: float, n := 14) -> Array:
	var out := []
	for i in n + 1:
		var s := lerpf(-0.82, 0.82, float(i) / n)
		var full := sqrt(1.0 - pow(absf(s), 2.6))
		out.append(Vector3(side * (tall * 0.42 * sin(PI * 0.873) * (0.25 + 0.75 * full) * minf(1.0, full * 3.0) + 0.02), tall * 0.9 * (0.25 + 0.75 * full), wide * 0.5 * s))
	return out


## A vine that climbs from the floor to `tall`, weaving a little, with leaves.
static func vine(st: SurfaceTool, tall: float, r: float, salt := 1, low := Color("3A5A22", 0), high := Color("5C9A34", 0)) -> void:
	var pts := []
	for i in 13:
		var t := i / 12.0
		pts.append(Vector3(sin(t * 9.0 + salt) * r * 1.6 * (1.0 - t * 0.3), tall * t, cos(t * 7.0 + salt * 2.0) * r * 0.8))
	stem(st, pts, r, r * 0.35, low, high, 7)
	for i in range(1, 13):
		var way := Basis(Vector3.UP, (i % 2 * 2 - 1) * (0.9 + 0.5 * RiseFx.odd(i * 5 + salt))) * Basis(Vector3.RIGHT, -0.9)
		leaf(st, Transform3D(way, pts[i]), tall * 0.12 * (0.8 + 0.5 * RiseFx.odd(i + salt)), tall * 0.075, Color("527A2A", 0), Color("A6DE58", 0))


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


# ------------------------------------------------- the same, played as effects

## A leaf 1 m long in one of four tints: "green", "amber", "violet" or "pink".
static func leaf_mesh(tint := "green") -> ArrayMesh:
	const TINTS := {"green": ["4A6A22", "B4E45A", 0.05], "amber": ["9A5A14", "FFC45A", 0.12], "violet": ["7A34D0", "E0BCFF", 0.35], "pink": ["A82874", "FFA0D4", 0.25]}
	return PropFx.made("wild_leaf_" + tint, func(st: SurfaceTool) -> void:
		var t: Array = TINTS[tint]
		leaf(st, Transform3D.IDENTITY, 1.0, 0.55, Color(Color(t[0]), t[2]), Color(Color(t[1]), t[2])))


static func crystal_mesh(low: String, high: String, lit := 0.45) -> ArrayMesh:
	return PropFx.made("wild_crystal_" + low + high, func(st: SurfaceTool) -> void:
		crystal(st, Transform3D.IDENTITY, 1.0, 0.16, Color(Color(low), lit * 0.3), Color(Color(high), lit)))


## A leafy vine 1 m tall.
static func vine_mesh(kind := 0) -> ArrayMesh:
	return PropFx.made("wild_creeper_%d" % kind, func(st: SurfaceTool) -> void: vine(st, 1.0, 0.032, kind * 3 + 1, Color("3A5A22", 0), Color("8CB440", 0)))


static func flower_mesh() -> ArrayMesh:
	return PropFx.made("wild_flower", func(st: SurfaceTool) -> void:
		stem(st, [Vector3.ZERO, Vector3(0.04, 0.45, 0), Vector3(0, 0.9, 0)], 0.035, 0.025, Color("466A28", 0), Color("94CC4C", 0), 4)
		leaf(st, Transform3D(Basis(Vector3.RIGHT, 0.8), Vector3.ZERO), 0.6, 0.26, Color("466A28", 0), Color("A0DA54", 0))
		flower(st, Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, 0.9, 0)), 0.36, Color("8A3AD8", 0.25), Color("E0B8FF", 0.6)))


## Seconds after death when these bodies have settled, and when they hide
## (Champion keeps them drawn for ChampionModel.DEATH_TIME + 0.15).
const SETTLED := 1.55
const GONE := 1.74


## The model of the Voyager dying under `root` (VoyagerMoments.death), to ask
## where its parts lie later: a weak one, since a respawn may free it first.
## It holds nothing when only the effect is played.
static func body(root: Node3D) -> WeakRef:
	for n in root.get_children():
		if n is VoyagerMoments.BodyWatch and is_instance_valid(n.c):
			return weakref(n.c.model)
	return weakref(null)


## Where `part` (a function from the model to one of its nodes) of body `who`
## is now, seen from `root`, so what is left of it goes on from there. Without
## a body it is `other`. Ask for its own parts by SETTLED: at GONE the model
## may stand in its idle pose again, and only its props are still in place.
static func lies(root: Node3D, who: WeakRef, part: Callable, other: Transform3D) -> Transform3D:
	var m = who.get_ref()
	if m == null or not m.is_inside_tree() or not root.is_inside_tree():
		return other
	var node: Node3D = part.call(m)
	return root.global_transform.affine_inverse() * node.global_transform if node != null else other


## Stands `pieces` ([Transform3D, delay]) of `mesh` up from their feet: each
## shoots up with a little spring, sways and draws back in before `life` is up.
static func stand(root: Node3D, mesh: Mesh, pieces: Array, life: float, look := {}, sway := 0.05, rise := 0.16) -> PropFx.Props:
	var reach := 1.0
	for p: Array in pieces:
		reach = maxf(reach, p[0].origin.length() + p[0].basis.get_scale().y * 1.3)
	return PropFx.play(root, mesh, pieces.size(), life, reach, func(i: int, t: float) -> Transform3D:
		var p: Array = pieces[i]
		var k := PropFx.pop(t - p[1], life - p[1], rise, 0.2)
		if k <= 0.0:
			return PropFx.GONE
		var x: Transform3D = p[0]
		return Transform3D(x.basis * Basis(Vector3.BACK, sway * sin(t * 5.0 + i * 1.7)) * Basis.from_scale(Vector3(minf(k, 1.0), k, minf(k, 1.0))), x.origin), look)


## Pieces for stand(): `count` of them round a ring `r` wide, `lean` radians
## outward (inward below zero). Those nearest the camera are shorter.
static func ring(count: int, r: float, size: Vector3, lean := 0.0, delay := 0.0, turn := 0.0, wave := 0.0) -> Array:
	var out := []
	for i in count:
		var a := turn + TAU * (i + 0.3 * (RiseFx.odd(i * 3 + count) - 0.5)) / count
		var big := 0.82 + 0.4 * RiseFx.odd(i * 7 + count)
		var low := 1.0 - 0.3 * maxf(cos(a), 0.0)
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(size * Vector3(big, big * low, big)), Vector3(sin(a), 0, cos(a)) * r), delay + wave * i / count + 0.05 * RiseFx.odd(i)])
	return out


## Leaves shaken loose: they start within `r` at up to `high` and rock down to
## the deck, where they lie a moment. `out` pushes them away from the middle.
static func fall(root: Node3D, mesh: Mesh, count: int, r: float, high: float, life: float, size := 0.24, out := 0.6, delay := 0.0) -> PropFx.Props:
	return PropFx.play(root, mesh, count, life + delay, r + high + out * life, func(i: int, t: float) -> Transform3D:
		var s := t - delay - 0.12 * RiseFx.odd(i * 5)
		if s <= 0.0:
			return PropFx.GONE
		var a := i * 2.4
		var y := high * (0.45 + 0.55 * RiseFx.odd(i * 3 + 1)) - (0.7 + 0.7 * RiseFx.odd(i + 4)) * high * s / life * 1.25
		var on := y <= 0.04
		var rock := 0.0 if on else sin(s * 6.0 + i)
		var far := r * sqrt(RiseFx.odd(i * 11 + 2)) + out * minf(s, life * 0.7)
		var at := Vector3(sin(a) * far + 0.16 * rock, maxf(y, 0.04), cos(a) * far)
		var k := size * (0.7 + 0.6 * RiseFx.odd(i * 13)) * clampf(s / 0.1, 0.0, 1.0) * clampf((life + delay - t) / 0.25, 0.0, 1.0)
		return Transform3D(Basis(Vector3.UP, a + s * (0.0 if on else 1.5)) * Basis(Vector3.RIGHT, 1.45 + 0.6 * rock) * Basis.from_scale(Vector3.ONE * k), at))


## Pieces that circle: from `r0` to `r1` wide and `y0` to `y1` high over their
## life, `rate` radians a second. `face` turns each one the way it goes.
static func swirl(root: Node3D, mesh: Mesh, count: int, r0: float, r1: float, y0: float, y1: float, size: float, life: float, rate := 5.0, face := true) -> PropFx.Props:
	return PropFx.play(root, mesh, count, life, maxf(r0, r1) + maxf(y0, y1) + 1.0, func(i: int, t: float) -> Transform3D:
		var k := t / life
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / count + rate * t
		var r := lerpf(r0, r1, k) * (0.85 + 0.3 * RiseFx.odd(i * 5))
		var y := lerpf(y0, y1, k) + 0.35 * (RiseFx.odd(i * 7) - 0.5) + 0.08 * sin(t * 6.0 + i)
		var turn := Basis(Vector3.UP, a + PI * 0.5) * Basis(Vector3.RIGHT, 1.2) if face else Basis(Vector3(RiseFx.odd(i), 1, RiseFx.odd(i * 9)).normalized(), t * 5.0 + i)
		return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * (0.7 + 0.6 * RiseFx.odd(i * 11)) * PropFx.pop(t, life, 0.12, 0.25)), Vector3(sin(a) * r, y, cos(a) * r)))


## Pieces that burst away from `at` and tumble to the deck.
static func scatter(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life: float, delay := 0.0) -> PropFx.Props:
	return PropFx.play(root, mesh, count, life + delay, at.length() + (out + up) * life, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t - delay, at, out, up, size, life) if t > delay else PropFx.GONE)


## Flytraps: `traps` are [Transform3D, delay]; each springs up open and snaps
## shut `shut` seconds later. With `chew` it opens and snaps again and again,
## that many seconds apart.
static func bite(root: Node3D, traps: Array, life: float, shut := 0.28, chew := 0.0, plain := true) -> void:
	var reach := 1.0
	for p: Array in traps:
		reach = maxf(reach, p[0].origin.length() + p[0].basis.get_scale().y * 1.5)
	for side: float in [1.0, -1.0]:
		var half := PropFx.made("wild_jaw_%d%s" % [side, plain], func(st: SurfaceTool) -> void: trap_half(st, side, 1.0, 1.25, Transform3D.IDENTITY, plain))
		PropFx.play(root, half, traps.size(), life, reach, func(i: int, t: float) -> Transform3D:
			var p: Array = traps[i]
			var s: float = t - p[1]
			var k := PropFx.pop(s, life - p[1], 0.14, 0.2)
			if k <= 0.0:
				return PropFx.GONE
			return (p[0] as Transform3D) * Transform3D(Basis(Vector3.BACK, -side * gape(s, shut, chew)) * Basis.from_scale(Vector3.ONE * k), Vector3.ZERO))


## How far open a jaw is `s` seconds after it came up (radians).
static func gape(s: float, shut: float, chew := 0.0) -> float:
	if s > shut and chew > 0.0:
		s = shut - chew + fposmod(s - shut, chew)
		return 0.85 * smoothstep(shut - chew + 0.06, shut - 0.12, s) * (1.0 - smoothstep(shut - 0.06, shut, s))
	return 1.05 * smoothstep(0.0, 0.16, s) * (1.0 - smoothstep(shut, shut + 0.06, s)) + 0.09 * sin(clampf((s - shut - 0.06) / 0.16, 0.0, 1.0) * PI)
