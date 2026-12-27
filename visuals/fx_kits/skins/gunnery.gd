extends RefCounted
## What Broadside's skins shoot in place of shells: tennis balls, walnuts and
## tin soldiers, paper boats and round shot, with the few ways they fly. On top
## of PropFx. Every mesh is about one unit big. Presentation only.

const Works := preload("res://visuals/fx_kits/skins/clockwork.gd")
const FELT := {"rough": 0.95, "glow": 1.2}
const WOOD := {"rough": 0.6, "glow": 1.4}
const PAPER := {"rough": 0.9, "glow": 1.0}
const IRONWARE := {"rough": 0.35, "metal": 0.45, "glow": 1.4}


# ------------------------------------------------------------------ meshes

## A ball one unit across; `paint` gives its color for a point on it.
static func ball(key: String, paint: Callable, cols := 22, rows := 12) -> ArrayMesh:
	return PropFx.made("gunnery_ball_" + key, func(st: SurfaceTool) -> void:
		var on := func(i: int, j: int) -> Vector3:
			var a := TAU * i / cols
			var b := PI * j / rows
			return Vector3(cos(a) * sin(b), cos(b), sin(a) * sin(b))
		for i in cols:
			for j in rows:
				for c: Array in [[0, 0], [1, 1], [0, 1], [0, 0], [1, 0], [1, 1]]:
					var p: Vector3 = on.call(i + c[0], j + c[1])
					st.set_color(paint.call(p))
					st.set_normal(p)
					st.add_vertex(p * 0.5))


## Yellow felt with the white seam that winds round it.
static func tennis_ball() -> ArrayMesh:
	return ball("tennis", func(p: Vector3) -> Color:
		var seam := absf(p.y + 1.1 * (p.x * p.x - p.z * p.z))
		return PropFx.paint("FFFFFF", 0.25) if seam < 0.17 else PropFx.paint("DDEB3C", 0.30), 28, 16)


static func round_shot(gilded := false) -> ArrayMesh:
	return ball("gilded" if gilded else "iron", func(p: Vector3) -> Color:
		if gilded:
			return PropFx.paint("FFE08A", 0.55) if absf(p.y) < 0.2 else PropFx.paint("C98B34", 0.18)
		return PropFx.paint("50555E", 0.05))


## A walnut standing on its end: furrowed, with a ridge where it will open.
static func walnut() -> ArrayMesh:
	return ball("walnut", func(p: Vector3) -> Color:
		if absf(p.x) < 0.10:
			return PropFx.paint("F2C46A", 0.35)
		return PropFx.paint("8E5A2C" if sin(p.y * 13.0 + sin(p.z * 9.0) * 2.0) > -0.2 else "5E3818", 0.03))


## Half of one, its hollow toward -X, with gold light in it.
static func half_shell() -> ArrayMesh:
	return PropFx.made("gunnery_half", func(st: SurfaceTool) -> void:
		for pass_: Array in [[0.5, "8E5A2C", 0.03, 1.0], [0.42, "FFD36A", 0.8, -1.0]]:
			for i in 12:
				for j in 7:
					for c: Array in [[0, 0], [1, 1], [0, 1], [0, 0], [1, 0], [1, 1]]:
						var a: float = TAU * (i + c[0]) / 12.0
						var b: float = PI * 0.5 * (j + c[1]) / 7.0
						var p := Vector3(cos(b), sin(b) * sin(a), sin(b) * cos(a))
						var dark := 0.35 if pass_[3] > 0.0 and sin(p.y * 13.0 + sin(p.z * 9.0) * 2.0) < -0.2 else 0.0
						st.set_color(PropFx.paint(pass_[1], pass_[2]).darkened(dark))
						st.set_normal(p * float(pass_[3]))
						st.add_vertex(p * float(pass_[0])))


## A curl of wood off a plane.
static func shaving() -> ArrayMesh:
	return PropFx.made("gunnery_shaving", func(st: SurfaceTool) -> void:
		var last := Vector3.ZERO
		for i in 15:
			var a := i * 0.62
			var here := Vector3(cos(a), sin(a), 0) * (0.42 - 0.018 * i) + Vector3(0, 0, 0.03 * i)
			if i > 0:
				var w := Vector3(0, 0, 0.13)
				PropFx.face(st, [last - w, last + w, here + w, here - w], PropFx.paint("F0CB92" if i % 2 == 0 else "D9A968", 0.10))
			last = here)


## A jagged splinter of plank along Y.
static func splinter() -> ArrayMesh:
	return PropFx.made("gunnery_splinter", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, -0.1, 0), Vector3(0.20, 0.7, 0.10), PropFx.paint("9A6B45", 0.04), 0.7)
		PropFx.box(st, Vector3(0.03, 0.36, 0), Vector3(0.13, 0.3, 0.08), PropFx.paint("E2BC88", 0.08), 0.1))


## A tin soldier one unit tall, facing +Z. His right arm is salute().
static func soldier() -> ArrayMesh:
	return PropFx.made("gunnery_soldier", func(st: SurfaceTool) -> void:
		var coat := PropFx.paint("93337A", 0.10)
		var gold := PropFx.paint("FFCF5C", 0.45)
		var cream := PropFx.paint("FFF3DC", 0.12)
		var ink := PropFx.paint("241A26", 0.0)
		PropFx.lathe(st, [[0.0, 0.0, cream], [0.21, 0.0, PropFx.paint("B07A40")], [0.21, 0.05, PropFx.paint("D09A5C")], [0.0, 0.05, gold]], 14)
		for s in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.055 * s, 0.17, 0), Vector3(0.09, 0.24, 0.10), cream)
			PropFx.box(st, Vector3(0.055 * s, 0.08, 0.01), Vector3(0.095, 0.08, 0.13), ink)
			PropFx.box(st, Vector3(0.155 * s, 0.625, 0), Vector3(0.10, 0.04, 0.12), gold)
		PropFx.box(st, Vector3(0, 0.45, 0), Vector3(0.21, 0.34, 0.14), coat, 1.15)
		PropFx.box(st, Vector3(0, 0.33, 0), Vector3(0.225, 0.045, 0.155), gold)
		for y in [0.42, 0.49, 0.56]:
			PropFx.box(st, Vector3(0, y, 0.082), Vector3(0.13, 0.022, 0.012), gold)
		PropFx.box(st, Vector3(-0.15, 0.48, 0), Vector3(0.07, 0.26, 0.08), coat)
		PropFx.box(st, Vector3(-0.15, 0.33, 0), Vector3(0.06, 0.06, 0.07), cream)
		PropFx.lathe(st, [[0.0, 0.63, cream], [0.07, 0.65, PropFx.paint("F6CFA4", 0.05)], [0.085, 0.71, PropFx.paint("F6CFA4", 0.05)], [0.075, 0.77, ink]], 12)
		PropFx.lathe(st, [[0.10, 0.76, ink], [0.09, 0.79, ink], [0.10, 0.94, gold], [0.0, 0.95, ink]], 12)
		PropFx.box(st, Vector3(0, 0.86, 0.095), Vector3(0.07, 0.07, 0.02), gold)
		PropFx.box(st, Vector3(0, 1.0, 0.05), Vector3(0.05, 0.13, 0.05), cream, 0.5))


## His arm, hanging down from its shoulder at the origin.
static func salute() -> ArrayMesh:
	return PropFx.made("gunnery_salute", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, -0.11, 0), Vector3(0.07, 0.22, 0.08), PropFx.paint("93337A", 0.10))
		PropFx.box(st, Vector3(0, -0.25, 0), Vector3(0.055, 0.08, 0.06), PropFx.paint("FFF3DC", 0.12)))


## A wind-up key in X and Y: two loops over a stem that ends at the origin.
static func key() -> ArrayMesh:
	return PropFx.made("gunnery_key", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint("F2BC4C", 0.25)
		PropFx.box(st, Vector3(0, 0.22, 0), Vector3(0.10, 0.44, 0.10), gold)
		PropFx.box(st, Vector3(0, 0.40, 0), Vector3(0.20, 0.10, 0.14), PropFx.paint("FFE3A0", 0.4))
		for s in [-1.0, 1.0]:
			for i in 14:
				var a := TAU * i / 14.0
				var b := TAU * (i + 1) / 14.0
				var mid := Vector3(0.27 * s, 0.64, 0)
				var p := func(t: float, r: float) -> Vector3:
					return mid + Vector3(cos(t) * r * 1.15, sin(t) * r, 0)
				var z := Vector3(0, 0, 0.05)
				PropFx.face(st, [p.call(a, 0.25) + z, p.call(a, 0.14) + z, p.call(b, 0.14) + z, p.call(b, 0.25) + z], gold)
				PropFx.face(st, [p.call(a, 0.25) - z, p.call(b, 0.25) - z, p.call(b, 0.14) - z, p.call(a, 0.14) - z], gold)
				PropFx.face(st, [p.call(a, 0.25) - z, p.call(a, 0.25) + z, p.call(b, 0.25) + z, p.call(b, 0.25) - z], gold.darkened(0.3)))


## A toy gun on two wheels, its barrel along +Z.
static func toy_gun() -> ArrayMesh:
	return PropFx.made("gunnery_toy_gun", func(st: SurfaceTool) -> void:
		var brass := PropFx.paint("E8B24A", 0.12)
		var wood := PropFx.paint("93337A", 0.08)
		for part: Array in [[0.15, 0.17, -0.42, 0.0], [0.17, 0.12, 0.0, 0.42], [0.12, 0.12, 0.42, 0.52], [0.17, 0.17, 0.52, 0.60]]:
			for i in 12:
				var a := TAU * i / 12.0
				var b := TAU * (i + 1) / 12.0
				var y := Vector3(0, 0.34, 0)
				PropFx.face(st, [y + Vector3(cos(a) * part[0], sin(a) * part[0], part[2]), y + Vector3(cos(a) * part[1], sin(a) * part[1], part[3]),
						y + Vector3(cos(b) * part[1], sin(b) * part[1], part[3]), y + Vector3(cos(b) * part[0], sin(b) * part[0], part[2])], brass)
		PropFx.box(st, Vector3(0, 0.34, -0.43), Vector3(0.24, 0.24, 0.05), brass)
		PropFx.box(st, Vector3(0, 0.18, -0.20), Vector3(0.20, 0.12, 0.70), wood)
		for s in [-1.0, 1.0]:
			for i in 14:
				var a := TAU * i / 14.0
				var b := TAU * (i + 1) / 14.0
				var hub := Vector3(0.20 * s, 0.22, 0)
				var out := Vector3(0.06 * s, 0, 0)
				var p := hub + Vector3(0, sin(a), cos(a)) * 0.22
				var q := hub + Vector3(0, sin(b), cos(b)) * 0.22
				PropFx.face(st, [hub + out, p + out, q + out], PropFx.paint("FFF3DC", 0.1) if i % 2 == 0 else brass)
				PropFx.face(st, [p, p + out, q + out, q], PropFx.paint("B07A40")))


## A folded paper boat, bow toward +Z.
static func paper_boat() -> ArrayMesh:
	return PropFx.made("gunnery_boat", func(st: SurfaceTool) -> void:
		var bow := Vector3(0, 0.36, 0.52)
		var aft := Vector3(0, 0.36, -0.52)
		var k1 := Vector3(0, 0, 0.26)
		var k2 := Vector3(0, 0, -0.26)
		for s in [-1.0, 1.0]:
			var rim := Vector3(0.21 * s, 0.22, 0)
			var low := Vector3(0.13 * s, 0.0, 0)
			var side := PropFx.paint("FFFBF0", 0.16) if s > 0.0 else PropFx.paint("E9DFC8", 0.10)
			for f: Array in [[bow, rim, low, k1], [aft, rim, low, k2]]:
				PropFx.face(st, f if (f[0].z > 0.0) == (s < 0.0) else [f[3], f[2], f[1], f[0]], side)
			var fold := Vector3(0.05 * s, 0.10, 0)
			PropFx.face(st, [Vector3(0, 0.72, 0), Vector3(0, 0.10, 0.30) + fold, Vector3(0, 0.10, -0.30) + fold], side)
			PropFx.box(st, Vector3(0.028 * s, 0.33, 0), Vector3(0.012, 0.05, 0.36), PropFx.paint("C9566E", 0.15)))


## A net `wide` and one unit high across +Z, on two posts.
static func net(wide: float) -> ArrayMesh:
	return PropFx.made("gunnery_net_%.1f" % wide, func(st: SurfaceTool) -> void:
		var white := PropFx.paint("FFFFFF", 0.7)
		var cord := PropFx.paint("E8EED0", 0.35)
		PropFx.box(st, Vector3(0, 0.95, 0), Vector3(wide, 0.10, 0.04), white)
		PropFx.box(st, Vector3(0, 0.12, 0), Vector3(wide, 0.03, 0.03), cord)
		for y in [0.29, 0.46, 0.63, 0.80]:
			PropFx.box(st, Vector3(0, y, 0), Vector3(wide, 0.018, 0.018), cord)
		var n := int(wide / 0.17)
		for i in n + 1:
			PropFx.box(st, Vector3((float(i) / n - 0.5) * wide, 0.53, 0), Vector3(0.018, 0.82, 0.018), cord)
		for s in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.5 * wide * s, 0.52, 0), Vector3(0.07, 1.04, 0.07), PropFx.paint("F2802A", 0.4)))


# ------------------------------------------------------------------ motion

## A thin hoop that opens to exactly how far something reached.
static func reach(root: Node3D, colors: Array, r: float, wide: float, life: float) -> void:
	StrandFx.up(root, StrandFx.hoop(), colors, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12, 0)), 0.0, wide]], life, {"swell": Vector2(0.3, 1.0), "taper": 0.0})


## Pieces thrown all around from `at`, tumbling, down to the deck.
static func fling(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life: float, look := {}, delay := 0.0) -> void:
	PropFx.play(root, mesh, count, life + delay, out * life + 2.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t - delay, at, out, up, size, life) if t > delay else PropFx.GONE, look)


## Where a ball is after `t` seconds that left the deck at `up` m/s, losing some
## speed with every bounce.
static func bounce(t: float, up: float, keep := 0.62, pull := 13.0) -> float:
	for k in 6:
		var air := 2.0 * up / pull
		if t < air:
			return up * t - 0.5 * pull * t * t
		t -= air
		up *= keep
	return 0.0


## Balls that hop: each of `spots` is [where, m/s sideways, m/s up, delay].
static func hop(root: Node3D, mesh: Mesh, spots: Array, size: float, life: float, look := {}) -> void:
	PropFx.play(root, mesh, spots.size(), life, 6.0, func(i: int, t: float) -> Transform3D:
		var s: Array = spots[i]
		var own: float = t - s[3]
		if own <= 0.0:
			return PropFx.GONE
		var at: Vector3 = s[0] + s[1] * (1.0 - exp(-1.6 * own)) / 1.6
		at.y += bounce(own, s[2]) + size * 0.5
		var roll: Vector3 = Vector3.UP.cross(s[1])
		roll = roll.normalized() if roll.length() > 0.01 else Vector3.RIGHT
		return Transform3D(Basis(roll, own * 9.0) * Basis.from_scale(Vector3.ONE * size * clampf((life - t) / 0.22, 0.01, 1.0)), at), look)


## Spots for hop() in a ring, going outward so that they stay within `r`.
static func ring(count: int, r: float, up: float, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var a := turn + TAU * i / count
		var way := Vector3(sin(a), 0, cos(a))
		out.append([way * r * 0.2, way * r * (0.75 + 0.3 * RiseFx.odd(i)), up * (0.8 + 0.4 * RiseFx.odd(i * 3)), 0.02 * RiseFx.odd(i * 5)])
	return out


## `mesh` held at each of `spots` ([Transform3D, delay]): pops up, stands, goes.
static func stand(root: Node3D, mesh: Mesh, spots: Array, life: float, look := {}, kick := 0.0) -> void:
	PropFx.play(root, mesh, spots.size(), life + 0.2, 5.0, func(i: int, t: float) -> Transform3D:
		var own: float = t - float(spots[i][1])
		var k := PropFx.pop(own, life)
		if k <= 0.0:
			return PropFx.GONE
		var at: Transform3D = spots[i][0]
		var back := at.basis.z.normalized() * -kick * exp(-own * 8.0) * minf(own * 40.0, 1.0)
		return Transform3D(at.basis * Basis.from_scale(Vector3.ONE * k), at.origin + back), look)


## Tin soldiers pop up out of the deck at `spots` ([Vector3, delay]) facing
## `turn`, salute, and drop back down.
static func parade(root: Node3D, spots: Array, turn: float, tall: float, life: float) -> void:
	var pose := func(i: int, t: float) -> Transform3D:
		var own: float = t - float(spots[i][1])
		if own <= 0.0 or own >= life:
			return PropFx.GONE
		var up := clampf(own / 0.14, 0.0, 1.0)
		var high := up * (1.0 + 0.9 * (1.0 - up)) - smoothstep(life - 0.18, life, own) * 1.15 - 1.0
		var rock := 0.16 * exp(-own * 6.0) * sin(own * 30.0)
		return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, rock) * Basis.from_scale(Vector3.ONE * tall), spots[i][0] + Vector3(0, high * tall, 0))
	PropFx.play(root, soldier(), spots.size(), life + 0.3, 5.0, pose, IRONWARE)
	PropFx.play(root, salute(), spots.size(), life + 0.3, 5.0, func(i: int, t: float) -> Transform3D:
		var body: Transform3D = pose.call(i, t)
		var lift := smoothstep(0.16, 0.30, t - float(spots[i][1])) * 2.55
		return body * Transform3D(Basis(Vector3.BACK, lift), Vector3(0.155, 0.60, 0.02)), IRONWARE)


## A walnut that cracks: its halves swing apart and lie glowing.
static func crack(root: Node3D, at: Vector3, size: float, life: float, turn := 0.0) -> void:
	PropFx.play(root, half_shell(), 2, life, size * 3.0 + at.length(), func(i: int, t: float) -> Transform3D:
		var s := 1.0 if i == 0 else -1.0
		var open := 1.0 - pow(1.0 - clampf((t - 0.05) / 0.22, 0.0, 1.0), 3.0)
		var hop_ := bounce(t, 2.4 * sqrt(size), 0.4)
		var way := Basis(Vector3.UP, turn + (0.0 if i == 0 else PI))
		return Transform3D(way * Basis(Vector3.BACK, 1.25 * open) * Basis.from_scale(Vector3.ONE * size * clampf((life - t) / 0.18, 0.01, 1.0)),
				at + Basis(Vector3.UP, turn) * Vector3(s * size * 0.62 * open, size * 0.42 + hop_, 0)), {"rough": 0.6, "glow": 1.9})
