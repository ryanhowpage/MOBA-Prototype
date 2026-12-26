extends RefCounted
## Shared pieces for the Falling And Burning Flagships (Falling Star, Core
## Breach, End Of Days, Total Eclipse, Faster Than Light), on top of PropFx,
## StrandFx and RayFx.

## When these skins' after-body effects start: the figure has come to rest and is
## about to go (it stays in view until 1.75 s).
const REST := 1.55


## Which of a Flagship's three forms recipe `rec` is drawn in: 0, 1 or 2.
static func form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## Flat hoops around a body: `rows` are [height, radius, delay, width].
static func hoops(root: Node3D, cols: Array, rows: Array, life: float, swell := Vector2(0.2, 1.0), look := {}) -> StrandFx.Strands:
	var out := []
	for r: Array in rows:
		out.append([Transform3D(Basis.from_scale(Vector3(r[1], 1, r[1])), Vector3(0, r[0], 0)), r[2], r[3]])
	return StrandFx.up(root, StrandFx.hoop(), cols, out, life, {"swell": swell, "taper": 0.0}.merged(look, true))


## `count` rays that stand out from `at`, evenly around: from `r` out to
## `r + long`, raised `up` (0 flat, 1 steep). The near ones stay lower.
static func rays(root: Node3D, cols: Array, count: int, at: Vector3, r: float, long: float, wide: float, up: float, life: float, delay := 0.0, look := {}) -> RayFx.Rays:
	var out := []
	for i in count:
		var a := TAU * (i + 0.3 * RiseFx.odd(i)) / count
		var way := Vector3(cos(a), up * (0.7 + 0.6 * RiseFx.odd(i * 3)) * (1.0 - 0.6 * maxf(sin(a), 0.0)), sin(a)).normalized()
		out.append([at + way * r, way * long * (0.75 + 0.5 * RiseFx.odd(i * 5)), wide, delay + 0.03 * RiseFx.odd(i * 7)])
	return RayFx.light(root, cols, out, life, {"flow": 7.0, "foot": 0.3, "tip": 0.25, "taper": 0.75}.merged(look, true))


# --------------------------------------------------------------- numerals

const _ROMAN := ["", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"]


## The hour `n` (1 to 12) as on an old watch, one unit tall, standing on its
## foot and facing +Z. `lit` is how much its face glows.
static func numeral(n: int, face: String, edge: String, lit := 0.3) -> ArrayMesh:
	return PropFx.made("burning_hour_%d_%s_%s_%s" % [n, face, edge, lit], func(st: SurfaceTool) -> void:
		var col := PropFx.paint(face, lit)
		var rim := PropFx.paint(edge)
		var letters: String = _ROMAN[n]
		var wide := 0.0
		for c in letters:
			wide += 0.25 if c == "I" else 0.56
		var x := -wide * 0.5
		for c in letters:
			if c == "I":
				_stroke(st, Vector2(x + 0.125, 0), Vector2(x + 0.125, 1), 0.13, col, rim)
				x += 0.25
				continue
			var a := x + 0.09
			var b := x + 0.47
			if c == "V":
				_stroke(st, Vector2((a + b) * 0.5, 0), Vector2(a, 1), 0.14, col, rim)
				_stroke(st, Vector2((a + b) * 0.5, 0), Vector2(b, 1), 0.08, col, rim)
			else:
				_stroke(st, Vector2(b, 0), Vector2(a, 1), 0.14, col, rim)
				_stroke(st, Vector2(a, 0), Vector2(b, 1), 0.08, col, rim)
			x += 0.56)


static func _stroke(st: SurfaceTool, from: Vector2, to: Vector2, wide: float, col: Color, edge: Color) -> void:
	var w := Vector2(wide * 0.5, 0)
	PropFx.sheet(st, PackedVector2Array([from - w, from + w, to + w, to - w]), 0.12, col, Vector3.ZERO, edge)


## Hours that fall out of the air onto `spots`, each [hour, where its foot
## lands, size, when it lands]; they stand until `life` and then drop through
## the deck. `high` is how far they fall.
static func hours_fall(root: Node3D, spots: Array, face: String, edge: String, life: float, high := 3.0, lit := 0.3) -> void:
	for s: Array in spots:
		var at: Vector3 = s[1]
		var size: float = s[2]
		var when: float = s[3]
		PropFx.play(root, numeral(s[0], face, edge, lit), 1, life, at.length() + high, func(_i: int, t: float) -> Transform3D:
			var k := clampf((t - when + 0.22) / 0.22, 0.0, 1.0)
			if k <= 0.0:
				return PropFx.GONE
			var after := maxf(t - when, 0.0)
			var y := high * (1.0 - k * k) + 0.16 * size * absf(sin(after * 16.0)) * exp(-after * 9.0)
			var sink := smoothstep(life - 0.22, life, t)
			var tip := -0.30 + 0.35 * sin(after * 14.0) * exp(-after * 7.0)
			return Transform3D(Basis(Vector3.RIGHT, tip) * Basis.from_scale(Vector3(size, maxf(size * (1.0 - sink), 0.001), size)), at + Vector3(0, y, 0)), {"rough": 0.4, "metal": 0.2, "glow": 1.8})


# ------------------------------------------------------------- hard parts

## A curved shield plate: part of a ring one unit in radius, `wide` radians
## centered on +Z, with a lit bar along its top and bottom edges.
static func ring_plate(wide: float, body: String, trim: String, light: String) -> ArrayMesh:
	return PropFx.made("burning_plate_%s_%s_%s_%s" % [snappedf(wide, 0.01), body, trim, light], func(st: SurfaceTool) -> void:
		var steps := 6
		var bands := [[-0.12, -0.095, PropFx.paint(light, 1.0)], [-0.095, -0.05, PropFx.paint(trim)], [-0.05, 0.05, PropFx.paint(body)], [0.05, 0.095, PropFx.paint(trim)], [0.095, 0.12, PropFx.paint(light, 1.0)]]
		var spot := func(a: float, y: float, r: float) -> Vector3: return Vector3(sin(a) * r, y, cos(a) * r)
		for i in steps:
			var a0 := wide * (float(i) / steps - 0.5)
			var a1 := wide * (float(i + 1) / steps - 0.5)
			for b: Array in bands:
				PropFx.face(st, [spot.call(a0, b[0], 1.0), spot.call(a1, b[0], 1.0), spot.call(a1, b[1], 1.0), spot.call(a0, b[1], 1.0)], b[2])
				PropFx.face(st, [spot.call(a1, b[0], 0.94), spot.call(a0, b[0], 0.94), spot.call(a0, b[1], 0.94), spot.call(a1, b[1], 0.94)], b[2])
			for y: float in [-0.12, 0.12]:
				PropFx.face(st, [spot.call(a0, y, 0.94), spot.call(a1, y, 0.94), spot.call(a1, y, 1.0), spot.call(a0, y, 1.0)], PropFx.paint(light, 1.0))
		for a: float in [-wide * 0.5, wide * 0.5]:
			PropFx.face(st, [spot.call(a, -0.12, 0.94), spot.call(a, -0.12, 1.0), spot.call(a, 0.12, 1.0), spot.call(a, 0.12, 0.94)], PropFx.paint(trim)))


## A control rod: a steel stick one unit tall with a grip and a lit tip.
static func rod(body: String, band: String, light: String) -> ArrayMesh:
	return PropFx.made("burning_rod_%s_%s_%s" % [body, band, light], func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[0.10, 0.0, PropFx.paint(body)], [0.10, 0.52, PropFx.paint(band)], [0.10, 0.62, PropFx.paint(body)], [0.10, 0.76, PropFx.paint("2A3038")], [0.14, 0.78, PropFx.paint(light, 1.0)], [0.14, 0.93, PropFx.paint(light, 1.0)], [0.0, 1.0, PropFx.paint(light, 1.0)]], 8))
