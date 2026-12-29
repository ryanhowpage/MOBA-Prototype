class_name DanceFx
extends RefCounted
## Solid props of the Sun And Dance skins (Whirling Dancer, Sun And Moon Dance,
## Dragon Kite, Moon Rabbit, Sun Lion, Obsidian Crown), and the ways they move:
## gold rings, silk, fans, paper dragons, a moon, a mallet, a mane, black glass.
## All of them are PropFx meshes, so their paint is their own. Presentation only.

## Seconds after a death when these six have settled. Their bodies stay in view
## until about 1.75, later than VoyagerMoments.BODY_GONE.
const SETTLED := 1.6
const GOLD := "FFC24A"
const PALE := "FFE9B0"


# ------------------------------------------------------------------ moving

## `count` of `mesh` in a circle `r` wide, each `size` big, that pop up and sink
## again. `o`: y, lean (outward, radians), rise and sink (seconds), step (delay
## from one to the next), delay, spin (radians a second), out (how far the circle
## has opened by the end, 1 is not at all), climb (meters up over its life),
## turn (where the first one stands), flat (they lie down, tips outward),
## uneven (0 to 1), look (PropFx).
static func ring(root: Node3D, mesh: Mesh, count: int, r: float, size: Vector3, life: float, o := {}) -> PropFx.Props:
	var y: float = o.get("y", 0.0)
	var lean: float = o.get("lean", 0.0)
	var rise: float = o.get("rise", 0.14)
	var sink: float = o.get("sink", 0.18)
	var step: float = o.get("step", 0.0)
	var delay: float = o.get("delay", 0.0)
	var spin: float = o.get("spin", 0.0)
	var out: float = o.get("out", 1.0)
	var climb: float = o.get("climb", 0.0)
	var turn: float = o.get("turn", 0.0)
	var uneven: float = o.get("uneven", 0.0)
	var tilt := PI / 2.0 if o.get("flat", false) else lean
	var whole := life + delay + step * count
	return PropFx.play(root, mesh, count, whole, r * maxf(out, 1.0) + size.length() + absf(climb) + absf(y), func(i: int, t: float) -> Transform3D:
		var at := t - delay - step * i
		var s := PropFx.pop(at, life, rise, sink)
		if s <= 0.0:
			return PropFx.GONE
		var k := clampf(at / life, 0.0, 1.0)
		var open := 1.0 - (1.0 - k) * (1.0 - k)
		var a := TAU * i / count + turn + spin * at
		var way := Vector3(sin(a), 0, cos(a))
		var big := size * s * (1.0 - uneven * RiseFx.odd(i * 5 + count))
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, tilt) * Basis.from_scale(big), way * r * lerpf(1.0, out, open) + Vector3(0, y + climb * open, 0)), o.get("look", {}))


## One `mesh` turning on the spot round Y while it grows from `from` to `to`.
## `o`: spin, y, climb, delay, tilt, turn, look.
static func whirl(root: Node3D, mesh: Mesh, from: Vector3, to: Vector3, life: float, o := {}) -> PropFx.Props:
	var spin: float = o.get("spin", 8.0)
	var y: float = o.get("y", 0.0)
	var climb: float = o.get("climb", 0.0)
	var delay: float = o.get("delay", 0.0)
	var tilt: float = o.get("tilt", 0.0)
	var turn: float = o.get("turn", 0.0)
	var sink: float = o.get("sink", 0.2)
	return PropFx.play(root, mesh, 1, life + delay, maxf(from.length(), to.length()) * 1.2 + absf(climb) + absf(y), func(_i: int, t: float) -> Transform3D:
		var at := t - delay
		if at <= 0.0 or at >= life:
			return PropFx.GONE
		var k := at / life
		var open := 1.0 - (1.0 - k) * (1.0 - k)
		var big := from.lerp(to, open) * clampf(at / 0.1, 0.05, 1.0) * clampf((life - at) / sink, 0.02, 1.0)
		return Transform3D(Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, turn + spin * at) * Basis.from_scale(big), Vector3(0, y + climb * open, 0)), o.get("look", {}))


## Gold rings round the body, tilted each its own way, that climb from `low` to
## `high` and open by `out`.
static func rings(root: Node3D, count: int, r: float, low: float, high: float, life: float, out := 1.25, tilt := 0.16, thin := 1.0) -> void:
	PropFx.play(root, hoop(), count, life + 0.07 * count, r * out + high, func(i: int, t: float) -> Transform3D:
		var at := t - 0.07 * i
		var s := PropFx.pop(at, life, 0.16, 0.22)
		if s <= 0.0:
			return PropFx.GONE
		var k := at / life
		var open := 1.0 - (1.0 - k) * (1.0 - k)
		var wide := r * lerpf(0.7, out, open) * s
		return Transform3D(Basis(Vector3.UP, at * 7.0 + TAU * i / count) * Basis(Vector3.RIGHT, tilt * (1.0 if i % 2 == 0 else -1.0)) * Basis.from_scale(Vector3(wide, thin, wide)),
			Vector3(0, lerpf(low, high, (i + open) / float(count)), 0)), {"rough": 0.25, "glow": 0.9})


## `count` light things (petals, paper scales) that are thrown up and drift down
## again, swaying. `r` is where they start, `out` how far they get.
static func drift(root: Node3D, mesh: Mesh, count: int, r: float, high: float, size: float, life: float, out := 1.0, up := 1.0, delay := 0.0) -> void:
	PropFx.play(root, mesh, count, life + delay, r + out + high + up + 1.0, func(i: int, t: float) -> Transform3D:
		var at := t - delay - 0.12 * RiseFx.odd(i * 17)
		var own := life * (0.75 + 0.2 * RiseFx.odd(i * 3 + 1))
		var s := PropFx.pop(at, own, 0.1, 0.25)
		if s <= 0.0:
			return PropFx.GONE
		var k := at / own
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 5)) / count
		var way := Vector3(sin(a), 0, cos(a))
		var fast := 1.0 - (1.0 - k) * (1.0 - k)
		var p := way * (r + out * fast * (0.6 + 0.6 * RiseFx.odd(i * 7)))
		p += way.cross(Vector3.UP) * 0.22 * sin(at * 5.0 + i)
		p.y = maxf(high * (0.3 + 0.9 * RiseFx.odd(i * 11)) + up * sin(minf(k * 2.2, PI * 0.5)) - 1.9 * k * k * (high * 0.5 + up), 0.05)
		var lie := Basis(Vector3.UP, a + at * 2.0) * Basis(Vector3.RIGHT, 1.1 * sin(at * 4.0 + i * 2.0)) * Basis(Vector3.BACK, 0.7 * sin(at * 3.1 + i))
		return Transform3D(lie * Basis.from_scale(Vector3.ONE * size * s * (0.7 + 0.6 * RiseFx.odd(i * 13))), p))


## A paper dragon on its bamboo hoops: `path` gives where its nose is at t
## seconds, and its body follows the same way. `joints` hoops, `size` the head's
## width. Nothing shows before `delay`.
static func dragon(root: Node3D, path: Callable, joints: int, size: float, life: float, speed: float, delay := 0.0) -> void:
	var gap := size * 0.42 / maxf(speed, 0.1)
	var whole := life + delay
	var stand := func(t: float) -> Transform3D:
		var p: Vector3 = path.call(t)
		var way: Vector3 = p - path.call(t - 0.03)
		if way.length_squared() < 0.000001:
			way = Vector3.BACK
		way = way.normalized()
		var up := Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT
		return Transform3D(Basis.looking_at(-way, up), p)
	PropFx.play(root, dragon_head(), 1, whole, 14.0, func(_i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t - delay, life, 0.12, 0.2)
		if s <= 0.0:
			return PropFx.GONE
		var x: Transform3D = stand.call(t - delay)
		return Transform3D(x.basis.scaled(Vector3.ONE * size * s), x.origin))
	for kind in 2:
		PropFx.play(root, dragon_hoop(kind), (joints + 1 - kind) / 2, whole, 14.0, func(i: int, t: float) -> Transform3D:
			var n := i * 2 + kind
			var at := t - delay - gap * (n + 0.9)
			var s := PropFx.pop(at, life - gap * (n + 0.9), 0.1, 0.2)
			if s <= 0.0:
				return PropFx.GONE
			var x: Transform3D = stand.call(at)
			x.origin.y += 0.09 * size * sin(t * 13.0 - n * 0.9)
			return Transform3D(x.basis.scaled(Vector3.ONE * size * s * (1.0 - 0.6 * n / float(joints + 1))), x.origin))


# ---------------------------------------------------------------- building

## A shape turned around its own Y, put where `x` says: `rows` as in PropFx.lathe.
static func turned(st: SurfaceTool, rows: Array, sides: int, x := Transform3D.IDENTITY) -> void:
	for k in rows.size() - 1:
		var a: Array = rows[k]
		var b: Array = rows[k + 1]
		for i in sides:
			var u := TAU * i / sides
			var v := TAU * (i + 1) / sides
			var p := Vector3(sin(u), 0, cos(u))
			var q := Vector3(sin(v), 0, cos(v))
			var c := [x * (p * a[0] + Vector3.UP * a[1]), x * (p * b[0] + Vector3.UP * b[1]), x * (q * b[0] + Vector3.UP * b[1]), x * (q * a[0] + Vector3.UP * a[1])]
			if a[0] < 0.0001:
				c.remove_at(3)
			elif b[0] < 0.0001:
				c.remove_at(2)
			PropFx.face(st, c, a[2])


## A ball of radii `r` at `at`.
static func ball(st: SurfaceTool, at: Vector3, r: Vector3, col: Color, rows := 6, sides := 12) -> void:
	var list := []
	for i in rows + 1:
		var a := PI * i / rows
		list.append([sin(a) if i > 0 and i < rows else 0.0, -cos(a), col])
	turned(st, list, sides, Transform3D(Basis.from_scale(r), at))


## A round bar through `pts`, `r` thick, or as thick as thick.call(u) says.
static func bar(st: SurfaceTool, pts: Array, r: float, col: Color, sides := 5, thick := Callable()) -> void:
	var rows := []
	for i in pts.size():
		var way: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(way)
		var fat := r * (float(thick.call(float(i) / (pts.size() - 1))) if thick.is_valid() else 1.0)
		var row := []
		for k in sides:
			var a := TAU * k / sides
			row.append(pts[i] + (side * cos(a) + up * sin(a)) * fat)
		rows.append(row)
	for i in rows.size() - 1:
		for k in sides:
			var n := (k + 1) % sides
			PropFx.face(st, [rows[i][k], rows[i][n], rows[i + 1][n], rows[i + 1][k]], col)


## A flat splinter from `foot` to `tip`, `wide` in the middle and `thick` deep,
## with a lit or darker ridge down its face.
static func leaf(st: SurfaceTool, foot: Vector3, tip: Vector3, wide: float, thick: float, col: Color, ridge: Color, face := Vector3.BACK, belly := 0.4) -> void:
	var way := tip - foot
	var side := way.cross(face).normalized() * wide * 0.5
	var mid := foot + way * belly
	var up := face.normalized() * thick * 0.5
	for s in [1.0, -1.0]:
		for e in [1.0, -1.0]:
			var tri := [foot, mid + side * e, mid + up * s]
			var top := [mid + up * s, mid + side * e, tip]
			if s * e > 0.0:
				tri.reverse()
				top.reverse()
			PropFx.face(st, tri, col if e > 0.0 else ridge)
			PropFx.face(st, top, col if e > 0.0 else ridge)


## A thin gold ring one unit in radius, lying down, `thick` for its size.
static func hoop(thick := 0.026) -> ArrayMesh:
	return PropFx.made("dance_hoop_%d" % int(thick * 1000.0), func(st: SurfaceTool) -> void:
		var pts := []
		for i in 49:
			pts.append(Vector3(sin(TAU * i / 48.0), 0, cos(TAU * i / 48.0)))
		bar(st, pts, thick, PropFx.paint(GOLD, 0.45), 5))


## A length of silk wound `1.25` times round a unit circle, climbing one unit and
## flying wider as it goes: cream (or `body`) with gold hems.
static func silk(key: String, body: String, hem := GOLD, turns := 1.25, wide := 0.24) -> ArrayMesh:
	return PropFx.made("dance_silk_" + key, func(st: SurfaceTool) -> void:
		var n := 54
		var rows := []
		for i in n + 1:
			var u := float(i) / n
			var a := u * turns * TAU
			var r := 0.55 + 0.45 * pow(u + 0.0001, 0.7) + 0.035 * sin(u * 34.0)
			var mid := Vector3(sin(a) * r, u + 0.03 * sin(u * 27.0), cos(a) * r)
			# The cloth stands on its edge and leans, and thins out at both ends.
			var lean := Vector3(sin(a), 1.4 + 0.6 * sin(u * 21.0), cos(a)).normalized()
			var half := wide * 0.5 * clampf(minf(u, 1.0 - u) * 7.0, 0.08, 1.0)
			rows.append([mid - lean * half, mid - lean * half * 0.72, mid + lean * half * 0.72, mid + lean * half])
		for i in n:
			for k in 3:
				PropFx.face(st, [rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]], PropFx.paint(body if k == 1 else hem, 0.12 if k == 1 else 0.4)))


## A dancer's skirt from above: a wide wavy circle of cloth one unit in radius,
## its middle `0.28` high, with gold seams and hem.
static func skirt(key: String, body: String, under: String) -> ArrayMesh:
	return PropFx.made("dance_skirt_" + key, func(st: SurfaceTool) -> void:
		var n := 72
		var steps := [0.20, 0.45, 0.72, 0.93, 1.0]
		var at := func(i: int, k: int) -> Vector3:
			var r: float = steps[k]
			var a := TAU * i / n + 0.55 * r
			var h := 0.30 * (1.0 - r) + 0.075 * r * r * sin(TAU * i / n * 9.0)
			return Vector3(sin(a) * r, h, cos(a) * r)
		for i in n:
			for k in 4:
				var col := PropFx.paint(body if i % 8 < 6 else under, 0.1)
				if k == 3 or i % 8 == 6:
					col = PropFx.paint(GOLD, 0.35)
				PropFx.face(st, [at.call(i, k), at.call(i, k + 1), at.call(i + 1, k + 1), at.call(i + 1, k)], col))


## An open hand fan one unit tall, its pin at the origin: pleats of `body`, gold
## or silver ribs, a disc painted on it.
static func fan(key: String, body: String, shade: String, rib: String, disc: String) -> ArrayMesh:
	return PropFx.made("dance_fan_" + key, func(st: SurfaceTool) -> void:
		var pleats := 14
		var half := 1.25
		var at := func(i: int, r: float) -> Vector3:
			var a := lerpf(-half, half, float(i) / pleats)
			return Vector3(sin(a) * r, cos(a) * r, 0.05 * r * (1.0 if i % 2 == 0 else -1.0))
		for i in pleats:
			var col := PropFx.paint(body if i % 2 == 0 else shade, 0.16)
			PropFx.face(st, [at.call(i, 0.36), at.call(i, 0.92), at.call(i + 1, 0.92), at.call(i + 1, 0.36)], col)
			PropFx.face(st, [at.call(i, 0.92), at.call(i, 1.0), at.call(i + 1, 1.0), at.call(i + 1, 0.92)], PropFx.paint(rib, 0.55))
		for i in range(0, pleats + 1, 2):
			var tip: Vector3 = at.call(i, 0.97)
			bar(st, [Vector3.ZERO, tip], 0.014, PropFx.paint(rib, 0.2), 4)
		PropFx.sheet(st, PropFx.round_(0.17, 18, Vector2(0, 0.66)), 0.15, PropFx.paint(disc, 0.7)))


static func sun_fan() -> ArrayMesh:
	return fan("sun", "FFC43C", "F0A020", "FFE6A0", "FFF6DA")


static func moon_fan() -> ArrayMesh:
	return fan("moon", "C4D2F4", "9FB2E2", "F2F6FF", "FFFFFF")


static func bell() -> ArrayMesh:
	return PropFx.made("dance_bell", func(st: SurfaceTool) -> void:
		var g := PropFx.paint("F2B638", 0.15)
		turned(st, [[0.0, -0.5, g], [0.3, -0.42, g], [0.48, -0.12, PropFx.paint("8A5A10")], [0.48, -0.04, g], [0.42, 0.22, g], [0.2, 0.44, g], [0.0, 0.5, g]], 14)
		bar(st, [Vector3(-0.12, 0.48, 0), Vector3(-0.1, 0.66, 0), Vector3(0.1, 0.66, 0), Vector3(0.12, 0.48, 0)], 0.045, g, 5))


## A paper lantern one unit tall, lit inside, with a tassel.
static func lantern() -> ArrayMesh:
	return PropFx.made("dance_lantern", func(st: SurfaceTool) -> void:
		var g := PropFx.paint("E8A828", 0.1)
		var rows := []
		for i in 9:
			var a := PI * (0.14 + 0.72 * i / 8.0)
			rows.append([0.36 * sin(a) * (1.0 if i % 2 == 0 else 0.95), -0.30 * cos(a) + 0.02, PropFx.paint("FFB437" if i % 2 == 0 else "FFD67A", 0.85)])
		turned(st, rows, 12)
		turned(st, [[0.0, 0.40, g], [0.18, 0.38, g], [0.18, 0.28, g], [0.0, 0.28, g]], 10)
		turned(st, [[0.0, -0.24, g], [0.18, -0.24, g], [0.18, -0.32, g], [0.0, -0.34, g]], 10)
		bar(st, [Vector3(0, 0.38, 0), Vector3(0, 0.52, 0)], 0.02, g, 4)
		turned(st, [[0.02, -0.34, g], [0.07, -0.42, PropFx.paint("3AA8E0", 0.2)], [0.05, -0.62, g], [0.0, -0.62, g]], 7))


## The paper dragon's head, about one unit wide, looking toward +Z.
static func dragon_head() -> ArrayMesh:
	return PropFx.made("dance_dragon", func(st: SurfaceTool) -> void:
		var g := PropFx.paint("FFB930", 0.18)
		var sky := PropFx.paint("2E9FE0", 0.12)
		var white := PropFx.paint("FFFDF2", 0.2)
		ball(st, Vector3(0, 0.05, 0), Vector3(0.40, 0.36, 0.42), g, 7, 12)
		# Snout, jaw hanging open, teeth.
		PropFx.box(st, Vector3(0, 0.0, 0.46), Vector3(0.46, 0.2, 0.42), g)
		PropFx.box(st, Vector3(0, -0.27, 0.36), Vector3(0.38, 0.09, 0.46), sky)
		for s in [-1.0, 1.0]:
			ball(st, Vector3(0.13 * s, 0.12, 0.64), Vector3(0.09, 0.07, 0.08), PropFx.paint("FFE08A", 0.3), 4, 8)
			ball(st, Vector3(0.23 * s, 0.26, 0.24), Vector3(0.14, 0.14, 0.13), white, 5, 10)
			ball(st, Vector3(0.24 * s, 0.27, 0.35), Vector3(0.06, 0.07, 0.05), PropFx.paint("1A1420"), 4, 8)
			for i in 3:
				leaf(st, Vector3(0.19 * s, -0.09, 0.62 - 0.14 * i), Vector3(0.19 * s, -0.21, 0.62 - 0.14 * i), 0.09, 0.05, white, white, Vector3.RIGHT)
			# Horns, whiskers and the frill of paper leaves.
			bar(st, [Vector3(0.18 * s, 0.32, 0), Vector3(0.28 * s, 0.56, -0.12), Vector3(0.24 * s, 0.78, -0.34)], 0.055, PropFx.paint("FFF0C0", 0.25), 5, func(u: float) -> float: return 1.0 - 0.85 * u)
			bar(st, [Vector3(0.2 * s, 0.02, 0.62), Vector3(0.5 * s, 0.06, 0.6), Vector3(0.74 * s, 0.2, 0.34), Vector3(0.86 * s, 0.14, 0.1)], 0.03, PropFx.paint("FFE08A", 0.5), 4, func(u: float) -> float: return 1.0 - 0.7 * u)
			for i in 4:
				var a := 0.35 + 0.55 * i
				var way := Vector3(sin(a) * s, cos(a), -0.5)
				leaf(st, way * 0.3, way * (0.86 - 0.05 * i), 0.26, 0.05, sky if i % 2 == 0 else white, PropFx.paint("FFD470", 0.25), Vector3.BACK))


## One hoop of its body: a painted paper disc with a fin on top.
static func dragon_hoop(kind: int) -> ArrayMesh:
	return PropFx.made("dance_body_%d" % kind, func(st: SurfaceTool) -> void:
		var turn := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
		var body := PropFx.paint(["2E9FE0", "FFFBEA"][kind], 0.14)
		var rim := PropFx.paint("FFC03A", 0.4)
		turned(st, [[0.0, -0.09, body], [0.30, -0.08, rim], [0.36, -0.05, rim], [0.36, 0.05, rim], [0.30, 0.08, body], [0.0, 0.09, body]], 14, turn)
		leaf(st, Vector3(0, 0.30, 0), Vector3(0, 0.62, -0.16), 0.2, 0.06, rim, body, Vector3.RIGHT))


## One paper scale (or petal) one unit long, cupped.
static func petal(key: String, col: String, heart: String) -> ArrayMesh:
	return PropFx.made("dance_petal_" + key, func(st: SurfaceTool) -> void:
		var c := PropFx.paint(col, 0.25)
		var h := PropFx.paint(heart, 0.3)
		var foot := Vector3(0, 0, -0.5)
		for s in [-1.0, 1.0]:
			PropFx.face(st, [foot, Vector3(0.32 * s, 0.14, 0.05), Vector3(0, 0.0, 0.1)], h)
			PropFx.face(st, [Vector3(0, 0, 0.1), Vector3(0.32 * s, 0.14, 0.05), Vector3(0.26 * s, 0.12, 0.42), Vector3(0, 0.04, 0.36)], c))


## A big round moon one unit in radius, facing +Z, with a gold rim and its craters.
static func moon() -> ArrayMesh:
	return PropFx.made("dance_moon", func(st: SurfaceTool) -> void:
		var turn := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
		var body := PropFx.paint("FFEFC0", 0.5)
		var rim := PropFx.paint("FFC24A", 0.6)
		turned(st, [[0.0, -0.06, body], [0.93, -0.06, rim], [1.0, -0.04, rim], [1.0, 0.04, rim], [0.93, 0.06, body], [0.0, 0.06, body]], 40, turn)
		for c: Array in [[-0.42, 0.34, 0.2], [0.36, 0.5, 0.13], [0.5, -0.12, 0.22], [-0.2, -0.46, 0.26], [0.08, 0.1, 0.1], [-0.66, -0.1, 0.1]]:
			PropFx.sheet(st, PropFx.round_(c[2], 16, Vector2(c[0], c[1])), 0.15, PropFx.paint("F2D28A", 0.38)))


## The baker's mallet, one unit long: the handle up Y, the head at the top.
static func mallet() -> ArrayMesh:
	return PropFx.made("dance_mallet", func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("E8B070", 0.08)
		var end := PropFx.paint("FFDFA8", 0.12)
		var band := PropFx.paint("FFC24A", 0.4)
		bar(st, [Vector3.ZERO, Vector3(0, 0.95, 0)], 0.035, PropFx.paint("B87838", 0.05), 7)
		var lie := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.86, 0))
		turned(st, [[0.0, -0.33, end], [0.17, -0.33, wood], [0.185, -0.24, band], [0.19, -0.18, wood], [0.19, 0.18, band], [0.185, 0.24, wood], [0.17, 0.33, end], [0.0, 0.33, end]], 14, lie))


## A soft white rice cake one unit wide with a pinch of pink on it.
static func rice_cake() -> ArrayMesh:
	return PropFx.made("dance_cake", func(st: SurfaceTool) -> void:
		var w := PropFx.paint("FFFDF6", 0.22)
		turned(st, [[0.0, 0.0, w], [0.42, 0.02, w], [0.5, 0.16, w], [0.44, 0.34, w], [0.26, 0.46, PropFx.paint("FFB8D8", 0.25)], [0.0, 0.5, w]], 14))


## The rabbit seen against the moon: a small dark shape with his mallet, facing +Z.
static func rabbit_shape() -> ArrayMesh:
	return PropFx.made("dance_rabbit", func(st: SurfaceTool) -> void:
		var dark := PropFx.paint("5A4630")
		ball(st, Vector3(0, 0.26, 0), Vector3(0.2, 0.26, 0.05), dark, 6, 12)
		ball(st, Vector3(0.05, 0.6, 0), Vector3(0.15, 0.14, 0.05), dark, 6, 12)
		ball(st, Vector3(-0.2, 0.14, 0), Vector3(0.07, 0.07, 0.04), dark, 4, 8)
		for x in [0.0, 0.1]:
			leaf(st, Vector3(x, 0.68, 0), Vector3(x - 0.08, 1.06, 0), 0.1, 0.05, dark, dark)
		bar(st, [Vector3(0.1, 0.36, 0), Vector3(0.42, 0.62, 0)], 0.022, dark, 5)
		PropFx.box(st, Vector3(0.44, 0.64, 0), Vector3(0.16, 0.26, 0.06), dark)
		PropFx.box(st, Vector3(0.46, 0.1, 0), Vector3(0.26, 0.2, 0.06), dark, 1.25))


## One ray of the mane, one unit tall: a flat gold flame-shaped blade.
static func ray(key := "gold") -> ArrayMesh:
	return PropFx.made("dance_ray_" + key, func(st: SurfaceTool) -> void:
		var a := PropFx.paint({"gold": "FFC43A", "deep": "FF9A20", "pale": "FFEDB4"}[key], 0.45)
		var b := PropFx.paint({"gold": "FFDF80", "deep": "FFB848", "pale": "FFFFFF"}[key], 0.7)
		leaf(st, Vector3.ZERO, Vector3(0, 1, 0), 0.34, 0.12, a, b, Vector3.BACK, 0.32))


## A lion's head made of sunlight and gold, one unit across its face, roaring at
## +Z, with two rows of rays for a mane.
static func lion() -> ArrayMesh:
	return PropFx.made("dance_lion", func(st: SurfaceTool) -> void:
		var g := PropFx.paint("FFB62E", 0.35)
		var pale := PropFx.paint("FFE7A6", 0.4)
		var dark := PropFx.paint("5A2E08")
		var lit := PropFx.paint("FFFFFF", 1.6)
		for i in 15:
			var a := TAU * (i + 0.5) / 15.0
			var way := Vector3(sin(a), cos(a), -0.12)
			leaf(st, way * 0.38, way * (1.12 + 0.12 * (i % 2)), 0.34, 0.1, PropFx.paint("FF9A20", 0.45), PropFx.paint("FFB848", 0.6), Vector3.BACK, 0.35)
			var b := a + PI / 15.0
			var near := Vector3(sin(b), cos(b), 0.1)
			leaf(st, near * 0.36, near * 0.88, 0.26, 0.1, PropFx.paint("FFCB48", 0.5), PropFx.paint("FFE79A", 0.7), Vector3.BACK, 0.35)
		ball(st, Vector3(0, 0.02, 0.05), Vector3(0.47, 0.46, 0.3), g, 8, 16)
		for s in [-1.0, 1.0]:
			ball(st, Vector3(0.33 * s, 0.4, 0.08), Vector3(0.14, 0.14, 0.08), g, 5, 10)
			ball(st, Vector3(0.13 * s, -0.06, 0.38), Vector3(0.17, 0.13, 0.14), pale, 5, 10)
			leaf(st, Vector3(0.07 * s, 0.12, 0.35), Vector3(0.3 * s, 0.22, 0.27), 0.12, 0.08, lit, lit)
			leaf(st, Vector3(0.1 * s, -0.14, 0.44), Vector3(0.1 * s, -0.31, 0.42), 0.08, 0.06, lit, lit)
			leaf(st, Vector3(0.1 * s, -0.42, 0.36), Vector3(0.1 * s, -0.3, 0.4), 0.06, 0.05, lit, lit)
		ball(st, Vector3(0, 0.05, 0.47), Vector3(0.1, 0.07, 0.07), dark, 5, 10)
		ball(st, Vector3(0, -0.26, 0.3), Vector3(0.19, 0.17, 0.08), dark, 5, 12)
		ball(st, Vector3(0, -0.46, 0.28), Vector3(0.2, 0.08, 0.13), pale, 5, 10))


## A great flat sun one unit in radius with short rays, facing +Z.
static func sun() -> ArrayMesh:
	return PropFx.made("dance_sun", func(st: SurfaceTool) -> void:
		var turn := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
		var c := PropFx.paint("FFA526", 0.7)
		var rim := PropFx.paint("FFD25A", 0.9)
		turned(st, [[0.0, -0.05, c], [0.9, -0.05, rim], [1.0, -0.03, rim], [1.0, 0.03, rim], [0.9, 0.05, c], [0.0, 0.05, c]], 40, turn)
		for i in 20:
			var a := TAU * i / 20.0
			var way := Vector3(sin(a), cos(a), 0)
			leaf(st, way * 1.03, way * (1.22 + 0.08 * (i % 2)), 0.16, 0.05, rim, c))


## The lion lying down, head on her paws, seen dark against the sun.
static func lion_shape() -> ArrayMesh:
	return PropFx.made("dance_lion_shape", func(st: SurfaceTool) -> void:
		var dark := PropFx.paint("6A3410")
		ball(st, Vector3(-0.25, 0.16, 0), Vector3(0.46, 0.17, 0.05), dark, 6, 14)
		ball(st, Vector3(0.3, 0.2, 0.02), Vector3(0.16, 0.16, 0.05), dark, 6, 12)
		for i in 11:
			var a := TAU * i / 11.0
			leaf(st, Vector3(0.3, 0.2, 0), Vector3(0.3 + sin(a) * 0.31, 0.2 + cos(a) * 0.31, 0), 0.14, 0.04, dark, dark)
		PropFx.box(st, Vector3(0.46, 0.04, 0), Vector3(0.4, 0.08, 0.06), dark)
		bar(st, [Vector3(-0.66, 0.1, 0), Vector3(-0.86, 0.16, 0), Vector3(-0.94, 0.34, 0)], 0.028, dark, 5)
		ball(st, Vector3(-0.94, 0.38, 0), Vector3(0.06, 0.07, 0.04), dark, 4, 8))


## A blade of black glass one unit tall, one edge lit violet.
static func glass(kind := 0) -> ArrayMesh:
	return PropFx.made("dance_glass_%d" % kind, func(st: SurfaceTool) -> void:
		var tones := [PropFx.paint("15111F"), PropFx.paint("2C2440"), PropFx.paint("0B0812"), PropFx.paint("3E3358")]
		var seam := PropFx.paint("B469FF", 1.5)
		var foot := []
		var belly := []
		for i in 4:
			var a := TAU * i / 4.0 + 0.4
			var fat := 0.1 + 0.05 * RiseFx.odd(i * 3 + kind)
			foot.append(Vector3(cos(a) * fat, 0, sin(a) * fat * 0.7))
			belly.append(Vector3(cos(a) * fat * 1.45, 0.34 + 0.12 * RiseFx.odd(i * 7 + kind), sin(a) * fat))
		var tip := Vector3(0.06 * (1 - kind), 1, 0)
		for i in 4:
			var n := (i + 1) % 4
			PropFx.face(st, [foot[i], foot[n], belly[n], belly[i]], tones[(i + 1) % 4])
			PropFx.face(st, [belly[i], belly[n], tip], tones[i])
		bar(st, [foot[0] * 1.03, belly[0] * 1.03, tip], 0.013, seam, 4))


## The crown: a ring of black glass blades, one unit in radius, with lit stones.
static func crown() -> ArrayMesh:
	return PropFx.made("dance_crown", func(st: SurfaceTool) -> void:
		var dark := PropFx.paint("221A34")
		var seam := PropFx.paint("B469FF", 1.5)
		turned(st, [[0.94, 0.0, dark], [1.04, 0.02, dark], [1.06, 0.2, dark], [0.94, 0.22, dark], [0.92, 0.02, dark]], 27)
		for i in 9:
			var a := TAU * i / 9.0
			var out := Vector3(sin(a), 0, cos(a))
			var tall := 1.15 if i % 2 == 0 else 0.75
			leaf(st, out * 1.0 + Vector3(0, 0.16, 0), out * 1.24 + Vector3(0, tall, 0), 0.42, 0.14, PropFx.paint("15111F"), PropFx.paint("3E3358"), out, 0.35)
			var b := a + PI / 9.0
			var at := Vector3(sin(b), 0, cos(b)) * 1.06
			leaf(st, at + Vector3(0, 0.0, 0), at + Vector3(0, 0.24, 0), 0.14, 0.08, seam, seam, at.normalized(), 0.5))
