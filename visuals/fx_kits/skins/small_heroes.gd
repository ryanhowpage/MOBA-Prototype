extends RefCounted
## Shared pieces for the Small Heroes skins' effects: folded paper stars that
## become real ones, prints of light, star pictures, a flock on strings and the
## shadow animals of a campfire story. Solid pieces are PropFx meshes in their
## own paint, birds in flight are FlockFx. Presentation only.

const Night := preload("res://visuals/fx_kits/skins/night.gd")
const LIT := {"glow": 1.2, "rough": 0.7}


## The form a Flagship shows, from 0.
static func form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


# ----------------------------------------------------------------- stars

## A folded star, 1 m across, standing up with its face at +Z. `lit` is how
## much it glows: paper barely does.
static func star(low: String, high: String, lit := 0.0) -> ArrayMesh:
	return PropFx.made("hero_star_%s_%s_%s" % [low, high, lit], func(st: SurfaceTool) -> void:
		var a := PropFx.paint(low, lit * 0.7)
		var b := PropFx.paint(high, lit)
		for i in 5:
			var tip := Vector3(sin(TAU * i / 5.0), cos(TAU * i / 5.0), 0) * 0.5
			for s: float in [-1.0, 1.0]:
				var turn := TAU * (i + 0.5 * s) / 5.0
				var notch := Vector3(sin(turn), cos(turn), 0) * 0.21
				for z: float in [0.11, -0.11]:
					var mid := Vector3(0, 0, z)
					PropFx.face(st, [mid, tip, notch] if s * z > 0.0 else [mid, notch, tip], b if s > 0.0 else a))


## Stars thrown out from `at` that float: slow, turning, as if things weighed
## almost nothing. `out` and `up` are how far (m) they get.
static func float_stars(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life: float, delay := 0.0, glow := 1.2) -> void:
	PropFx.play(root, mesh, count, life + delay, out + absf(up) + at.length() + 1.0, func(i: int, t: float) -> Transform3D:
		t -= delay + 0.08 * RiseFx.odd(i * 5)
		var here := life - 0.08
		var s := PropFx.pop(t, here, 0.1, 0.35) * size * (0.8 + 0.7 * RiseFx.odd(i * 17))
		if s <= 0.0:
			return PropFx.GONE
		var a := TAU * (i + 0.8 * RiseFx.odd(i * 3 + count)) / count
		var gone := 1.0 - exp(-3.2 * t)
		var k := t / here
		var p := at + Vector3(sin(a), 0, cos(a)) * out * (0.4 + 0.65 * RiseFx.odd(i * 7 + 1)) * gone
		p.y = maxf(p.y + up * (0.5 + 0.7 * RiseFx.odd(i * 11)) * (3.2 * k * (1.15 - k)), 0.06)
		return Transform3D(Basis(Vector3.UP, 0.8 * sin(t * 2.4 + i)) * Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, a + t * (1.5 - 3.0 * RiseFx.odd(i * 13))) * Basis.from_scale(Vector3.ONE * s), p), {"glow": glow, "rough": 0.7})


## Stars on a circle `r` wide and `high` off the deck, going round once every
## `lap` seconds and turned to the camera.
static func ring_stars(root: Node3D, mesh: Mesh, count: int, r: float, high: float, size: float, life: float, lap := 3.0, wave := 0.12, glow := 1.2) -> void:
	PropFx.play(root, mesh, count, life, r + high + 1.0, func(i: int, t: float) -> Transform3D:
		var s := maxf(PropFx.pop(t - 0.02 * i, life - 0.02 * i, 0.16, 0.25), 0.001) * size
		var a := TAU * (float(i) / count + t / lap)
		return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, 0.4 * sin(t * 3.0 + i)) * Basis.from_scale(Vector3.ONE * s),
			Vector3(sin(a) * r, high + wave * sin(t * 3.0 + i * 1.7), cos(a) * r)), {"glow": glow, "rough": 0.7})


## Stars at `at` (Vector3s) joined by thin lines, drawn one after another over
## `draw` seconds: a picture out of the night sky.
static func picture(root: Node3D, mesh: Mesh, colors: Array, at: Array, pairs: Array, size: float, life: float, draw := 0.3, width := 0.09) -> void:
	var reach := 1.0
	for p: Vector3 in at:
		reach = maxf(reach, p.length() + 1.0)
	PropFx.play(root, mesh, at.size(), life, reach, func(i: int, t: float) -> Transform3D:
		var wait := draw * i / at.size()
		var s := maxf(PropFx.pop(t - wait, life - wait, 0.1, 0.25), 0.001) * size * (0.8 + 0.4 * RiseFx.odd(i * 7)) * (1.0 + 0.15 * sin(t * 8.0 + i * 2.0))
		return Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3.ONE * s), at[i]), {"glow": 1.4, "rough": 0.7})
	var spans := []
	for i in pairs.size():
		spans.append(PilotFx.span(at[pairs[i][0]], at[pairs[i][1]], draw * i / pairs.size(), width))
	StrandFx.up(root, StrandFx.line(), colors, spans, maxf(life - draw, 0.1), {"taper": 0.0, "draw_time": 0.1, "strength": 0.8})


# ----------------------------------------------------------------- prints

## A dog's paw, 1 m long, lying on the deck with its toes at +Z.
static func paw(hex: String) -> ArrayMesh:
	return PropFx.made("hero_paw_" + hex, func(st: SurfaceTool) -> void:
		var c := PropFx.paint(hex, 1.0)
		for spot: Array in [[Vector2(0, -0.17), 0.27, 0.8], [Vector2(-0.33, 0.10), 0.11, 1.5], [Vector2(-0.13, 0.31), 0.11, 1.5], [Vector2(0.13, 0.31), 0.11, 1.5], [Vector2(0.33, 0.10), 0.11, 1.5]]:
			_flat(st, PropFx.round_(spot[1], 9, spot[0], spot[2]), c))


## A horse's hoofprint, 1 m long, with its toe at +Z.
static func hoof(hex: String) -> ArrayMesh:
	return PropFx.made("hero_hoof_" + hex, func(st: SurfaceTool) -> void:
		var c := PropFx.paint(hex, 1.0)
		for i in 10:
			var a := lerpf(-2.45, 2.45, i / 10.0)
			var b := lerpf(-2.45, 2.45, (i + 1) / 10.0)
			var pts := []
			for e: Array in [[a, 0.45], [b, 0.45], [b, 0.27], [a, 0.27]]:
				pts.append(Vector2(sin(e[0]) * 0.86, cos(e[0])) * e[1])
			_flat(st, PackedVector2Array(pts), c))


## A moon boot's print, 1 m long, with its toe at +Z.
static func boot(hex: String) -> ArrayMesh:
	return PropFx.made("hero_boot_" + hex, func(st: SurfaceTool) -> void:
		var c := PropFx.paint(hex, 0.8)
		for i in 7:
			var y := -0.44 + 0.135 * i
			var w: float = [0.17, 0.19, 0.17, 0.18, 0.22, 0.22, 0.16][i]
			_flat(st, PackedVector2Array([Vector2(-w, y), Vector2(w, y), Vector2(w, y + 0.085), Vector2(-w, y + 0.085)]), c))


static func _flat(st: SurfaceTool, outline: PackedVector2Array, col: Color) -> void:
	var v := []
	for p in outline:
		v.append(Vector3(p.x, 0, p.y))
	if Geometry2D.is_polygon_clockwise(outline):
		v.reverse()
	PropFx.face(st, v, col)
	v.reverse()
	PropFx.face(st, v, col)


## Prints lying at `places`, each [Vector3, yaw, size, delay], that light up as
## the foot comes down and fade out.
static func prints(root: Node3D, mesh: Mesh, places: Array, life: float, glow := 1.1) -> void:
	var reach := 1.0
	var last := 0.0
	for p: Array in places:
		reach = maxf(reach, (p[0] as Vector3).length() + 1.0)
		last = maxf(last, p[3])
	PropFx.play(root, mesh, places.size(), life + last, reach, func(i: int, t: float) -> Transform3D:
		var p: Array = places[i]
		var s := PropFx.pop(t - float(p[3]), life, 0.07, 0.3) * float(p[2])
		return Transform3D(Basis(Vector3.UP, p[1]) * Basis.from_scale(Vector3(s, 1.0, s)), p[0] + Vector3(0, 0.06, 0)) if s > 0.0 else PropFx.GONE, {"glow": glow, "rough": 0.8})


## The prints of something that ran round a circle `r` wide.
static func round_prints(count: int, r: float, size: float, secs: float, delay := 0.0, side := 0.14, from := 0.0) -> Array:
	var out := []
	for i in count:
		var a := from + TAU * i / count
		var far := r + side * (1.0 if i % 2 == 0 else -1.0)
		out.append([Vector3(sin(a) * far, 0, cos(a) * far), a + PI / 2.0, size, delay + secs * i / count])
	return out


## Two feet side by side at `root`, turned along `way`.
static func pair(way: Vector3, n: int, size: float, wide: float) -> Array:
	var side := way.cross(Vector3.UP)
	var yaw := atan2(way.x, way.z)
	var out := []
	for i in 2:
		var s := 1.0 if (i + n) % 2 == 0 else -1.0
		out.append([side * s * wide + way * (0.22 * i - 0.1), yaw, size, 0.05 * i])
	return out


# ----------------------------------------------------------------- shadows

## The outlines of the shadow animals, about 1 m long and facing +X, feet at 0.
const SHAPES := {
	"hare": [Vector2(-0.44, 0.06), Vector2(-0.50, 0.24), Vector2(-0.42, 0.33), Vector2(-0.30, 0.42), Vector2(-0.05, 0.44), Vector2(0.14, 0.40), Vector2(0.10, 0.62), Vector2(0.02, 0.84), Vector2(0.12, 0.86), Vector2(0.23, 0.60), Vector2(0.38, 0.52), Vector2(0.48, 0.40), Vector2(0.40, 0.32), Vector2(0.26, 0.26), Vector2(0.50, 0.08), Vector2(0.44, 0.02), Vector2(0.14, 0.16), Vector2(-0.14, 0.20), Vector2(-0.10, 0.06), Vector2(-0.30, 0.0)],
	"wolf": [Vector2(-0.70, 0.52), Vector2(-0.46, 0.50), Vector2(-0.36, 0.60), Vector2(0.10, 0.60), Vector2(0.24, 0.72), Vector2(0.28, 0.90), Vector2(0.38, 0.78), Vector2(0.62, 0.66), Vector2(0.60, 0.57), Vector2(0.38, 0.54), Vector2(0.26, 0.36), Vector2(0.50, 0.14), Vector2(0.44, 0.08), Vector2(0.14, 0.28), Vector2(-0.16, 0.34), Vector2(-0.24, 0.24), Vector2(-0.52, 0.02), Vector2(-0.58, 0.08), Vector2(-0.40, 0.32), Vector2(-0.46, 0.42), Vector2(-0.70, 0.40)],
	"stag": [Vector2(-0.48, 0.66), Vector2(-0.38, 0.74), Vector2(0.10, 0.72), Vector2(0.24, 0.92), Vector2(0.10, 1.16), Vector2(0.02, 1.34), Vector2(0.10, 1.32), Vector2(0.17, 1.18), Vector2(0.18, 1.40), Vector2(0.25, 1.40), Vector2(0.24, 1.14), Vector2(0.31, 1.02), Vector2(0.52, 0.90), Vector2(0.50, 0.81), Vector2(0.36, 0.80), Vector2(0.27, 0.54), Vector2(0.54, 0.24), Vector2(0.48, 0.18), Vector2(0.14, 0.44), Vector2(-0.20, 0.46), Vector2(-0.28, 0.32), Vector2(-0.54, 0.0), Vector2(-0.60, 0.05), Vector2(-0.42, 0.38), Vector2(-0.46, 0.54)],
	"bear": [Vector2(-0.62, 0.0), Vector2(-0.60, 0.30), Vector2(-0.66, 0.56), Vector2(-0.50, 0.78), Vector2(-0.14, 0.86), Vector2(0.12, 0.94), Vector2(0.24, 0.90), Vector2(0.30, 1.02), Vector2(0.40, 1.02), Vector2(0.42, 0.88), Vector2(0.58, 0.76), Vector2(0.76, 0.70), Vector2(0.74, 0.59), Vector2(0.52, 0.56), Vector2(0.36, 0.44), Vector2(0.44, 0.0), Vector2(0.20, 0.0), Vector2(0.14, 0.32), Vector2(-0.22, 0.32), Vector2(-0.30, 0.0)],
	"owl": [Vector2(0.0, 0.0), Vector2(-0.14, 0.08), Vector2(-0.22, 0.22), Vector2(-0.52, 0.16), Vector2(-0.78, 0.30), Vector2(-0.92, 0.52), Vector2(-0.62, 0.56), Vector2(-0.24, 0.50), Vector2(-0.20, 0.62), Vector2(-0.22, 0.80), Vector2(-0.08, 0.70), Vector2(0.08, 0.70), Vector2(0.22, 0.80), Vector2(0.20, 0.62), Vector2(0.24, 0.50), Vector2(0.62, 0.56), Vector2(0.92, 0.52), Vector2(0.78, 0.30), Vector2(0.52, 0.16), Vector2(0.22, 0.22), Vector2(0.14, 0.08)],
}
## Where each one's eye is (the owl has two).
const EYES := {"hare": [Vector2(0.33, 0.44)], "wolf": [Vector2(0.40, 0.68)], "stag": [Vector2(0.36, 0.90)], "bear": [Vector2(0.50, 0.77)], "owl": [Vector2(-0.09, 0.60), Vector2(0.09, 0.60)]}


## A shadow animal cut out of the dark, its edge lit by the fire.
static func shadow(kind: String, dark := "20152E", rim := "FFB23C") -> ArrayMesh:
	return PropFx.made("hero_shadow_%s_%s_%s" % [kind, dark, rim], func(st: SurfaceTool) -> void:
		var outline := PackedVector2Array(SHAPES[kind])
		# A lit sheet a little larger behind a dark one: a rim of firelight.
		var wide := Geometry2D.offset_polygon(outline, 0.035, Geometry2D.JOIN_ROUND)
		PropFx.sheet(st, wide[0] if not wide.is_empty() else outline, 0.03, PropFx.paint(rim, 0.9))
		PropFx.sheet(st, outline, 0.09, PropFx.paint(dark))
		for eye: Vector2 in EYES[kind]:
			for z: float in [0.05, -0.05]:
				PropFx.sheet(st, PropFx.round_(0.035, 6, eye), 0.02, PropFx.paint("FFF0C0", 1.0), Vector3(0, 0, z)))


## Shadow animals that run: `runs` are [from, to, height of a leap (m), delay,
## seconds], and each shows its side to the camera. They bound along, gathering
## and stretching.
static func chase(root: Node3D, mesh: Mesh, runs: Array, size: float, bounds := 2.0) -> void:
	var life := 0.0
	var reach := size + 1.0
	for r: Array in runs:
		life = maxf(life, r[3] + r[4])
		reach = maxf(reach, maxf((r[0] as Vector3).length(), (r[1] as Vector3).length()) + size * 1.5 + float(r[2]))
	PropFx.play(root, mesh, runs.size(), life, reach, func(i: int, t: float) -> Transform3D:
		var r: Array = runs[i]
		var k := (t - float(r[3])) / float(r[4])
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var way: Vector3 = r[1] - r[0]
		var beat := absf(sin(PI * k * bounds))
		var p: Vector3 = (r[0] as Vector3).lerp(r[1], k) + Vector3(0, beat * float(r[2]), 0)
		var facing := -1.0 if way.x < 0.0 else 1.0
		var tip := 0.35 * cos(PI * fposmod(k * bounds, 1.0))
		var s := size * clampf(minf(k * 7.0, (1.0 - k) * 5.0), 0.02, 1.0)
		return Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, tip * facing) * Basis.from_scale(Vector3(facing * s * (0.86 + 0.26 * beat), s * (1.06 - 0.14 * beat), s)), p), {"glow": 1.6, "rough": 0.9})


## Runs for chase() that leap out of the middle to `far` on every side.
static func outward(count: int, near: float, far: float, leap: float, secs: float, delay := 0.0, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var a := turn + TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		out.append([way * near, way * far, leap, delay + 0.03 * i, secs * (0.9 + 0.2 * RiseFx.odd(i * 3))])
	return out


# ----------------------------------------------------------------- the flock

## A silk bird, 1 m across the wings, beak at +Z, with a forked tail (see
## FlockFx for what the colors mean).
static func silk_bird() -> ArrayMesh:
	return RiseFx._made("hero_silk_bird", func(st: SurfaceTool) -> void:
		var silk := Color(0, 0.1, 0)
		FlockFx._hull(st, [Vector2(0.015, -0.24), Vector2(0.07, -0.06), Vector2(0.085, 0.10), Vector2(0.06, 0.22), Vector2(0.05, 0.28), Vector2(0.0, 0.40)], [silk, silk, silk, silk, Color(0, 1, 0)], 1.0, 1.0)
		for s: float in [-1.0, 1.0]:
			var root := Vector3(0.05 * s, 0.05, 0.16)
			var back := Vector3(0.05 * s, 0.04, -0.10)
			var wrist := Vector3(0.24 * s, 0.07, 0.22)
			var hem := Vector3(0.24 * s, 0.05, -0.10)
			FlockFx._wing(st, [root, wrist, hem, back], Color(0, 0.1, 1))
			FlockFx._wing(st, [wrist, Vector3(0.50 * s, 0.05, 0.02), hem, hem], Color(0, 0.9, 1))
			FlockFx._wing(st, [root, wrist, Vector3(0.24 * s, 0.075, 0.16), Vector3(0.06 * s, 0.06, 0.10)], Color(0.8, 0.3, 1))
			FlockFx._wing(st, [Vector3(0, 0.03, -0.20), Vector3(0.05 * s, 0.03, -0.24), Vector3(0.14 * s, 0.03, -0.56), Vector3(0.0, 0.03, -0.32)], Color(0, 0.9, 0)))


## The sky whale's body, 1 m long with its nose at +Z. The fins and the tail
## are fin() and fluke().
static func whale(low: String, high: String, lit := 0.5) -> ArrayMesh:
	return PropFx.made("hero_whale_%s_%s" % [low, high], func(st: SurfaceTool) -> void:
		var rows := [[0.012, -0.46, 0.03], [0.035, -0.34, 0.03], [0.085, -0.16, 0.01], [0.135, 0.04, 0.0], [0.150, 0.20, 0.0], [0.135, 0.34, -0.005], [0.085, 0.45, -0.01], [0.02, 0.50, -0.01]]
		var rings := []
		for row: Array in rows:
			var ring := []
			for k in 12:
				var a := TAU * k / 12.0
				ring.append(Vector3(cos(a) * row[0], sin(a) * float(row[0]) * 0.86 + float(row[2]), row[1]))
			rings.append(ring)
		for i in rings.size() - 1:
			for k in 12:
				var n := (k + 1) % 12
				# A pale throat with folds under a deeper back.
				var under := k >= 6
				var c := PropFx.paint(high, lit) if under and k % 2 == 0 else (PropFx.paint(high, lit * 0.5) if under else PropFx.paint(low, lit * 0.5))
				PropFx.face(st, [rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k]], c)
				PropFx.face(st, [rings[i][k], rings[i + 1][k], rings[i + 1][n], rings[i][n]], c)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.124 * s, -0.015, 0.36), Vector3(0.02, 0.022, 0.022), PropFx.paint("FFFFFF", 1.0)))


## A whale's fin (or half its tail) reaching out along +X, 1 m long.
static func fin(low: String, high: String, lit := 0.5) -> ArrayMesh:
	return PropFx.made("hero_fin_%s_%s" % [low, high], func(st: SurfaceTool) -> void:
		var top := [Vector3(0, 0, 0.16), Vector3(0.45, 0.02, 0.10), Vector3(1.0, 0, -0.26), Vector3(0.52, 0, -0.22), Vector3(0, 0, -0.14)]
		for y: float in [0.012, -0.012]:
			var pts := []
			for p: Vector3 in top:
				pts.append(p + Vector3(0, y, 0))
			if y < 0.0:
				pts.reverse()
			PropFx.face(st, pts, PropFx.paint(low if y > 0.0 else high, lit * 0.7)))


## Swims a whole whale `size` m long along `path` (t -> Vector3) for `life`
## seconds: slow strokes of the tail, fins out like wings.
static func swim(root: Node3D, path: Callable, size: float, life: float, reach: float, low := "3E6FC8", high := "D6F0FF", delay := 0.0) -> void:
	var at := func(t: float) -> Transform3D:
		var p: Vector3 = path.call(t)
		var way: Vector3 = path.call(t + 0.05) - path.call(t - 0.05)
		way = way.normalized() if way.length() > 0.001 else Vector3.BACK
		if absf(way.y) > 0.97:
			way = (way + Vector3(0.3, 0, 0)).normalized()
		var s := maxf(PropFx.pop(t, life, 0.25, 0.3), 0.001) * size
		return Transform3D(Basis.looking_at(-way) * Basis(Vector3.RIGHT, 0.10 * sin(t * 3.4)) * Basis.from_scale(Vector3.ONE * s), p)
	var look := {"glow": 1.0, "rough": 0.5}
	PropFx.play(root, whale(low, high), 1, life + delay, reach, func(_i: int, t: float) -> Transform3D:
		return at.call(t - delay) if t > delay else PropFx.GONE, look)
	PropFx.play(root, fin(low, high), 4, life + delay, reach, func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0:
			return PropFx.GONE
		var s := 1.0 if i % 2 == 0 else -1.0
		var body: Transform3D = at.call(t)
		if i < 2:
			return body * Transform3D(Basis(Vector3.BACK, s * (0.32 * sin(t * 3.4) - 0.1)) * Basis.from_scale(Vector3(s * 0.40, 1, 0.42)), Vector3(0.12 * s, -0.05, 0.22))
		return body * Transform3D(Basis(Vector3.RIGHT, 0.55 * sin(t * 3.4 - 1.2)) * Basis.from_scale(Vector3(s * 0.24, 1, 0.42)), Vector3(0, 0.03, -0.44)), look)


# ----------------------------------------------------------------- small things

## Glitter hanging in the air (Night.motes).
static func glitter(root: Node3D, hex: String, count: int, at: Vector3, r: float, up: float, size: float, life: float, delay := 0.0) -> void:
	Night.motes(root, hex, count, at, r, up, size, life, delay)


static func hoops(root: Node3D, colors: Array, r: float, high: float, count: int, life: float, climb := 0.0, width := 0.16, swell := Vector2(0.4, 1.1)) -> void:
	var out := []
	for i in count:
		out.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, high + 0.32 * i, 0)), 0.07 * i, width])
	StrandFx.up(root, StrandFx.hoop(), colors, out, life, {"taper": 0.0, "climb": climb, "swell": swell})
