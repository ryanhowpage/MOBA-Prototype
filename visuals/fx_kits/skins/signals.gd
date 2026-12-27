extends RefCounted
## What the Signals Flagships draw their effects with: round alien letters
## (First Contact), satellites and gunsights (Mission Zero, Orbital Strike), ink
## monsters, pages and a compass rose (Edge Of The Map), gears and planets
## (Grand Design). Presentation only.

const Finds := preload("res://visuals/fx_kits/skins/finds.gd")


## 0, 1 or 2: the form of the skin whose effect this is.
static func form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## The same for something that only knows whose it is.
static func form_by(id: String, by) -> int:
	return clampi(SkinKit.form_of(id, by.team), 1, 3) - 1 if is_instance_valid(by) and by.get("team") != null else 0


static func strand(key: String, make: Callable) -> ArrayMesh:
	if not StrandFx._meshes.has(key):
		StrandFx._meshes[key] = StrandFx.strip(make.call())
	return StrandFx._meshes[key]


## The turn and length that lay an upright line from `a` to `b`.
static func span(a: Vector3, b: Vector3) -> Transform3D:
	var way := b - a
	var far := maxf(way.length(), 0.01)
	return Transform3D(Basis(Quaternion(Vector3.UP, way / far)) * Basis.from_scale(Vector3(1, far, 1)), a)


static func flat(r: float, y := 0.1, at := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(r, 1, r)), at + Vector3(0, y, 0))


static func hoops(root: Node3D, colors: Array, rows: Array, life: float, look := {}) -> StrandFx.Strands:
	return StrandFx.up(root, StrandFx.hoop(), colors, rows, life, {"taper": 0.0}.merged(look, true))


# --------------------------------------------------------------- letters

## One round alien letter, a unit across and facing +Z: a heavy ring drawn in
## one stroke that ends in a mark inside it. No two of the five end alike.
static func letter(kind: int) -> ArrayMesh:
	kind = posmod(kind, 5)
	return strand("signal_letter_%d" % kind, func() -> Array:
		var pts := []
		var turn := kind * 1.35
		for i in 33:
			var a := turn + TAU * 0.86 * i / 32.0
			pts.append(Vector3(cos(a), sin(a), 0) * 0.5)
		# The mark: corners in the ring's own frame, X toward where it ended.
		var marks := [
			[[0.22, 0.0], [0.1, 0.17], [-0.12, 0.15], [-0.2, -0.04], [-0.06, -0.19], [0.14, -0.14], [0.2, 0.0]],
			[[0.2, 0.0], [-0.1, 0.0], [-0.42, 0.0], [-0.72, 0.0]],
			[[0.18, 0.22], [-0.05, 0.26], [-0.22, 0.05], [-0.12, -0.18], [0.1, -0.2]],
			[[0.24, 0.16], [-0.24, 0.16], [0.2, -0.04], [-0.2, -0.2]],
			[[0.28, 0.0], [0.05, 0.12], [-0.05, 0.0], [0.05, -0.06], [0.3, -0.2], [0.7, -0.26]],
		]
		var end := Basis(Vector3.BACK, turn + TAU * 0.86)
		var from: Vector3 = pts[-1]
		for c: Array in marks[kind]:
			var to := end * Vector3(c[0], c[1], 0)
			for u in [0.35, 0.7, 1.0]:
				pts.append(from.lerp(to, u))
			from = to
		return pts)


## Letters written at `places` (each [Transform3D, delay, line width]), drawn as
## if by a hand and locked in place with a small snap.
static func write(root: Node3D, colors: Array, places: Array, life: float, look := {}) -> void:
	var rows := [[], [], [], [], []]
	for i in places.size():
		rows[i % 5].append(places[i])
	for k in 5:
		if not rows[k].is_empty():
			StrandFx.up(root, letter(k), colors, rows[k], life, {"taper": 0.0, "draw_time": 0.16, "swell": Vector2(1.7, 1.0)}.merged(look, true))


## A ring of `count` letters `r` wide, each `size` tall and facing out, locking
## one after the other over `secs`. The ones by the camera stay low.
static func verse(count: int, r: float, y: float, size: float, secs := 0.25, delay := 0.0, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var a := turn + TAU * i / count
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * size), Vector3(sin(a) * r, y - 0.2 * size * maxf(cos(a), 0.0), cos(a) * r)), delay + secs * i / count, 0.24 * size + 0.05])
	return out


## The same ring lying on the deck, read from the middle.
static func floor_verse(count: int, r: float, size: float, secs := 0.25, delay := 0.0, y := 0.1) -> Array:
	var out := []
	for i in count:
		var a := TAU * i / count
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * size), Vector3(sin(a) * r, y, cos(a) * r)), delay + secs * i / count, 0.24 * size + 0.05])
	return out


# ------------------------------------------------------------ satellites

## A satellite about one unit from wing tip to wing tip, dish down.
static func satellite(body := "E9EDF2", panel := "2E58B8", trim := "F0B840") -> ArrayMesh:
	return PropFx.made("signal_sat_" + body + panel + trim, func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3.ZERO, Vector3(0.2, 0.2, 0.26), PropFx.paint(trim, 0.12))
		PropFx.box(st, Vector3(0, 0.12, 0), Vector3(0.14, 0.05, 0.18), PropFx.paint(body, 0.1))
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.13 * s, 0, 0), Vector3(0.08, 0.03, 0.03), PropFx.paint(body))
			for k in 2:
				PropFx.box(st, Vector3((0.235 + 0.155 * k) * s, 0, 0), Vector3(0.145, 0.018, 0.24), PropFx.paint(panel, 0.35))
			PropFx.box(st, Vector3(0.312 * s, 0, 0), Vector3(0.012, 0.024, 0.25), PropFx.paint(body, 0.3))
		PropFx.lathe(st, [[0.0, -0.12, PropFx.paint(body, 0.1)], [0.13, -0.2, PropFx.paint(body, 0.1)], [0.15, -0.19, PropFx.paint(body, 0.2)], [0.0, -0.13, PropFx.paint(body, 0.2)]], 10))


## `count` satellites on a tilted orbit `r` wide around `at`.
static func orbiters(root: Node3D, mesh: ArrayMesh, count: int, r: float, at: Vector3, size: float, life: float, rate := 2.4, tilt := 0.3, delay := 0.0) -> PropFx.Props:
	var lean := Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, -0.18)
	return PropFx.play(root, mesh, count, life + delay, r + at.length() + size, func(i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t - delay - 0.05 * i, life - 0.05 * i, 0.18, 0.2)
		if s <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count + rate * t
		return Transform3D(lean * Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * size * s), at + lean * Vector3(sin(a), 0, cos(a)) * r))


## The line that orbit is drawn on.
static func orbit(r: float, at: Vector3, width: float, tilt := 0.3, delay := 0.0) -> Array:
	return [Transform3D(Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, -0.18) * Basis.from_scale(Vector3.ONE * r), at), delay, width]


## A round gunsight lying on the deck: two rings and four long ticks that come
## in from outside. Each ring takes `rows`-like room from `r` inward.
static func sight(root: Node3D, colors: Array, r: float, life: float, width := 0.1, from := 1.5, y := 0.1, delay := 0.0) -> void:
	hoops(root, colors, [[flat(r, y), delay, width], [flat(r * 0.55, y), delay + 0.05, width * 0.7]], life, {"swell": Vector2(from, 1.0)})
	var ticks := []
	for i in 4:
		var way := Vector3(sin(TAU * i / 4.0), 0, cos(TAU * i / 4.0))
		ticks.append([span(way * r * 0.68 + Vector3(0, y, 0), way * r * 1.12 + Vector3(0, y, 0)), delay + 0.04 + 0.03 * i, width])
	StrandFx.up(root, StrandFx.line(), colors, ticks, life, {"taper": 0.0, "draw_time": 0.1})


# ------------------------------------------------------------------- ink

## An eight-pointed compass rose lying flat, one unit across.
static func rose(light := "F2BE5A", dark := "3355B8") -> ArrayMesh:
	return PropFx.made("signal_rose_" + light + dark, func(st: SurfaceTool) -> void:
		for i in 8:
			var a := TAU * i / 8.0
			var y := 0.014 if i % 2 == 0 else 0.0
			var tip := Vector3(sin(a), 0, cos(a)) * (0.5 if i % 2 == 0 else 0.3) + Vector3(0, y, 0)
			for s: float in [-1.0, 1.0]:
				var side := Vector3(sin(a + s * PI / 8.0), 0, cos(a + s * PI / 8.0)) * 0.12 + Vector3(0, y, 0)
				var v := [Vector3(0, y, 0), side, tip] if s > 0.0 else [Vector3(0, y, 0), tip, side]
				PropFx.face(st, v, PropFx.paint(light, 0.3) if s > 0.0 else PropFx.paint(dark, 0.25)))


static func roses(root: Node3D, at: Vector3, r: float, life: float, spin := 0.6, delay := 0.0) -> void:
	PropFx.play(root, rose(), 1, delay + life, at.length() + r * 2.0, func(_i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t - delay, life, 0.16, 0.25)
		return Transform3D(Basis(Vector3.UP, spin * t + 2.0 * (1.0 - minf((t - delay) / 0.3, 1.0))) * Basis.from_scale(Vector3.ONE * maxf(r * 2.0 * s, 0.001)), at) if s > 0.0 else PropFx.GONE)


## The head and neck of a sea monster off an old map, one unit tall, looking +Z.
static func monster(low := "1C2C80", high := "7FA4FF") -> ArrayMesh:
	return PropFx.made("signal_monster_" + low + high, func(st: SurfaceTool) -> void:
		var skin := Finds._blend(low, high, 0.3)
		var pale := PropFx.paint("F3DFA6", 0.45)
		Finds.tube(st, [Vector3(0, -0.15, -0.25), Vector3(0, 0.2, -0.2), Vector3(0, 0.5, -0.07), Vector3(0, 0.75, -0.06), Vector3(0, 0.88, 0.06), Vector3(0, 0.86, 0.22), Vector3(0, 0.79, 0.40)],
			[0.17, 0.155, 0.12, 0.105, 0.125, 0.10, 0.045], skin, 8)
		# Its jaw, open.
		Finds.tube(st, [Vector3(0, 0.78, 0.08), Vector3(0, 0.70, 0.22), Vector3(0, 0.65, 0.34)], [0.07, 0.055, 0.02], skin, 6)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.085 * s, 0.935, 0.12), Vector3(0.05, 0.05, 0.05), pale)
			PropFx.face(st, [Vector3(0.08 * s, 0.86, 0.0), Vector3(0.30 * s, 1.0, -0.12), Vector3(0.10 * s, 0.76, -0.08)], PropFx.paint(high, 0.5))
			PropFx.face(st, [Vector3(0.08 * s, 0.86, 0.0), Vector3(0.10 * s, 0.76, -0.08), Vector3(0.30 * s, 1.0, -0.12)], PropFx.paint(high, 0.5))
		for i in 4:
			var y := 0.2 + 0.2 * i
			var z: float = [-0.34, -0.24, -0.16, -0.10][i]
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.02, y), Vector2(0.02, y), Vector2(0.0, y + 0.2)]), 0.14, PropFx.paint(high, 0.5), Vector3(0, 0, z)))


## One loop of its back above the water, one unit long and half as tall.
static func hump(low := "1C2C80", high := "7FA4FF") -> ArrayMesh:
	return PropFx.made("signal_hump_" + low + high, func(st: SurfaceTool) -> void:
		var pts := []
		var radii := []
		for i in 9:
			var a := PI * i / 8.0
			pts.append(Vector3(0, 0.44 * sin(a) - 0.06, -0.42 * cos(a)))
			radii.append(0.10 + 0.05 * sin(a))
		Finds.tube(st, pts, radii, func(t: float) -> Color: return Color(Color(low).lerp(Color(high), sin(PI * t)), 0.3), 8)
		for i in 3:
			var a := PI * (0.3 + 0.2 * i)
			var y := 0.44 * sin(a) + 0.05
			var z := -0.42 * cos(a)
			for s: float in [-1.0, 1.0]:
				PropFx.face(st, [Vector3(0, y, z - 0.09 * s), Vector3(0, y, z + 0.09 * s), Vector3(0, y + 0.18, z - 0.06)], PropFx.paint(high, 0.5)))


## A sea monster swimming round `at`, `r` wide: its head leads and its back
## comes up behind it, loop after loop.
static func swimmer(root: Node3D, r: float, size: float, life: float, loops := 3, rate := 2.6, at := Vector3.ZERO, delay := 0.0, turn := 0.0) -> void:
	var gap := minf(0.95 * size / maxf(r, 0.1), 0.9)
	var place := func(k: int, t: float) -> Transform3D:
		var s := PropFx.pop(t - delay - 0.05 * k, life - 0.05 * k, 0.2, 0.25)
		if s <= 0.0:
			return PropFx.GONE
		var a: float = turn + rate * t - gap * k
		var dip := 0.16 * size * sin(5.0 * t - 1.1 * k)
		return Transform3D(Basis(Vector3.UP, a + PI / 2.0) * Basis.from_scale(Vector3.ONE * size * (1.0 - 0.14 * k) * s), at + Vector3(sin(a) * r, dip + 0.04 * size, cos(a) * r))
	var far := r + size * 2.0 + at.length()
	PropFx.play(root, monster(), 1, life + delay, far, func(_i: int, t: float) -> Transform3D: return place.call(0, t))
	PropFx.play(root, hump(), loops, life + delay, far, func(i: int, t: float) -> Transform3D: return place.call(i + 1, t))


## A page of an old chart, one unit tall, facing +Z, a line of ink on it.
static func page() -> ArrayMesh:
	return PropFx.made("signal_page", func(st: SurfaceTool) -> void:
		var paper := PropFx.paint("F0DDA8", 0.3)
		var aged := PropFx.paint("C9A766", 0.2)
		var ink := PropFx.paint("2A48B0", 0.4)
		var z := func(x: float, y: float) -> float: return 0.10 * sin(x * 4.0) + 0.06 * y
		for i in 4:
			var x0 := -0.38 + 0.19 * i
			var x1 := x0 + 0.19
			var col := paper if i > 0 and i < 3 else aged
			var q := [Vector3(x0, 0, z.call(x0, 0.0)), Vector3(x1, 0, z.call(x1, 0.0)), Vector3(x1, 1, z.call(x1, 1.0)), Vector3(x0, 1, z.call(x0, 1.0))]
			PropFx.face(st, q, col)
			q.reverse()
			PropFx.face(st, q, col)
			for row in 3:
				var y0 := 0.25 + 0.22 * row + 0.05 * sin(i * 2.0 + row)
				var y1 := 0.25 + 0.22 * row + 0.05 * sin((i + 1) * 2.0 + row)
				for s: float in [0.012, -0.012]:
					var l := [Vector3(x0, y0, z.call(x0, y0) + s), Vector3(x1, y1, z.call(x1, y1) + s), Vector3(x1, y1 + 0.045, z.call(x1, y1) + s), Vector3(x0, y0 + 0.045, z.call(x0, y0) + s)]
					if s < 0.0:
						l.reverse()
					PropFx.face(st, l, ink))


# ------------------------------------------------------------- clockwork

## A brass gear lying flat, one unit across, with four spokes.
static func gear(teeth := 12, body := "C8913A", edge := "D9A24C") -> ArrayMesh:
	return PropFx.made("signal_gear_%d_%s" % [teeth, body], func(st: SurfaceTool) -> void:
		var low := PropFx.paint(body, 0.12)
		var high := PropFx.paint(edge, 0.08)
		var h := 0.04
		var at := func(a: float, r: float, y: float) -> Vector3: return Vector3(sin(a) * r, y, cos(a) * r)
		var n := teeth * 2
		for i in n:
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var out := 0.5 if i % 2 == 0 else 0.42
			PropFx.face(st, [at.call(a, 0.33, h), at.call(a, out, h), at.call(b, out, h), at.call(b, 0.33, h)], high)
			PropFx.face(st, [at.call(b, 0.33, -h), at.call(b, out, -h), at.call(a, out, -h), at.call(a, 0.33, -h)], low)
			PropFx.face(st, [at.call(a, out, h), at.call(a, out, -h), at.call(b, out, -h), at.call(b, out, h)], low)
			PropFx.face(st, [at.call(b, 0.33, h), at.call(b, 0.33, -h), at.call(a, 0.33, -h), at.call(a, 0.33, h)], low)
			var far := 0.5 if i % 2 == 1 else 0.42
			PropFx.face(st, [at.call(b, 0.42, h), at.call(b, 0.5, h), at.call(b, 0.5, -h), at.call(b, 0.42, -h)] if far > out else [at.call(b, 0.42, -h), at.call(b, 0.5, -h), at.call(b, 0.5, h), at.call(b, 0.42, h)], low)
		for i in 2:
			PropFx.box(st, Vector3.ZERO, Vector3(0.7, h * 1.4, 0.07) if i == 0 else Vector3(0.07, h * 1.4, 0.7), high)
		PropFx.lathe(st, [[0.11, -0.06, low], [0.11, 0.07, high], [0.0, 0.08, high]], 12))


## Gears at `places` (each [Transform3D lying as you want it, delay]), each
## turning against the one before it at `rate`.
static func gears(root: Node3D, mesh: ArrayMesh, places: Array, life: float, rate := 3.0) -> PropFx.Props:
	var far := 1.0
	var last := 0.0
	for p: Array in places:
		far = maxf(far, p[0].origin.length() + p[0].basis.get_scale().length())
		last = maxf(last, p[1])
	return PropFx.play(root, mesh, places.size(), life + last, far, func(i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t - places[i][1], life, 0.16, 0.2)
		if s <= 0.0:
			return PropFx.GONE
		var turn := rate * t * (1.0 if i % 2 == 0 else -1.0)
		return Transform3D((places[i][0] as Transform3D).basis * Basis(Vector3.UP, turn) * Basis.from_scale(Vector3.ONE * s), places[i][0].origin), {"metal": 0.6, "rough": 0.35})


## A small world, one unit across. 0 blue with land, 1 rust, 2 pale and banded
## with a ring, 3 violet ice, 4 gray moon.
static func world(kind: int) -> ArrayMesh:
	kind = posmod(kind, 5)
	return PropFx.made("signal_world_%d" % kind, func(st: SurfaceTool) -> void:
		var bands: Array = [["EAF4FF", "4E8BE0", "5E9A6A", "3F74D0", "6DA8F0", "4E8BE0", "EAF4FF"], ["F0C8A0", "C8693A", "B8562C", "D98652", "A84C28", "C8693A", "E8B48A"],
			["F2E2B8", "E0C084", "F6EBCB", "CFA768", "F2DFA8", "DDBB7C", "F2E2B8"], ["E2D8FF", "9C86E8", "B9A8F6", "8068D0", "A896EE", "9080DC", "E2D8FF"], ["C8CCD4", "9298A4", "B4B8C2", "868C98", "A8AEB8", "9298A4", "C8CCD4"]][kind]
		var rows := []
		for i in 8:
			var a := -PI / 2.0 + PI * i / 7.0
			rows.append([0.5 * cos(a), 0.5 * sin(a), PropFx.paint(bands[mini(i, 6)], 0.28)])
		PropFx.lathe(st, rows, 14)
		if kind == 2:
			for s: float in [1.0, -1.0]:
				var ring := [[0.62, 0.012 * s, PropFx.paint("E8CE94", 0.4)], [0.92, 0.012 * s, PropFx.paint("E8CE94", 0.4)]]
				if s > 0.0:
					ring.reverse()
				PropFx.lathe(st, ring, 22))


## Worlds running round `at`, one orbit each, from `r` inward by `step`.
static func worlds(root: Node3D, count: int, r: float, at: Vector3, size: float, life: float, rate := 2.6, step := 0.0, delay := 0.0) -> void:
	for i in count:
		var far := r - step * i
		PropFx.play(root, world(i), 1, life + delay, r + at.length() + size, func(_k: int, t: float) -> Transform3D:
			var s := PropFx.pop(t - delay - 0.05 * i, life - 0.05 * i, 0.18, 0.22)
			if s <= 0.0:
				return PropFx.GONE
			var a: float = TAU * i / count + rate * (1.0 + 0.22 * i * signf(step)) * t
			return Transform3D(Basis(Vector3.BACK, 0.4) * Basis(Vector3.UP, 1.5 * t) * Basis.from_scale(Vector3.ONE * size * (1.0 - 0.09 * (i % 3)) * s), at + Vector3(sin(a) * far, 0, cos(a) * far)))
