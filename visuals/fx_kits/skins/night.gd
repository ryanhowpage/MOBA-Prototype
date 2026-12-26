extends RefCounted
## Shared pieces for the Night Wings skins' effects: feathers that rock their
## way down, wings that open, moths, owls and ravens in flight, glowing dust.
## Solid pieces are PropFx meshes in their own paint, flocks are FlockFx.


## Seconds into a death when every body of this set lies still. The game takes the
## body away 0.15 s later.
const REST := 1.6


# ----------------------------------------------------------------- moves

## `count` feathers of `mesh` thrown out from `at` that slow down and then rock
## their way to the deck. `out` and `up` are how far (m) the throw carries them.
static func drift(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, mesh, count, life + delay, out + up + 2.0, func(i: int, t: float) -> Transform3D:
		t -= delay + 0.12 * RiseFx.odd(i * 5)
		if t <= 0.0:
			return PropFx.GONE
		var a := TAU * (i + 0.8 * RiseFx.odd(i * 3 + count)) / count
		var way := Vector3(cos(a), 0, sin(a))
		var far := out * (0.45 + 0.6 * RiseFx.odd(i * 7 + 1))
		var gone := 1.0 - exp(-4.5 * t)
		var rock := sin(t * 3.4 + i * 1.9)
		var p := at + way * far * gone + way.cross(Vector3.UP) * rock * 0.16
		p.y += up * (0.5 + 0.7 * RiseFx.odd(i * 11)) * (1.0 - exp(-5.0 * t)) - 0.95 * maxf(t - 0.18, 0.0) * (0.8 + 0.4 * RiseFx.odd(i * 13)) - 0.05 * absf(rock)
		var down := p.y < 0.05
		p.y = maxf(p.y, 0.05)
		var turn := Basis(Vector3.UP, a + 0.9 * sin(i * 2.3) + gone * 1.4) * Basis(Vector3.RIGHT, (0.1 if down else 0.55 * rock) - 1.3 * exp(-5.0 * t)) * Basis(Vector3.BACK, 0.0 if down else 0.5 * cos(t * 3.4 + i))
		return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * (0.7 + 0.5 * RiseFx.odd(i * 17)) * clampf((life - t) / 0.3, 0.001, 1.0)), p))


## Points of glowing dust that hang in the air, turning slowly around `at` as
## they rise (or fall, with a negative `up`).
static func motes(root: Node3D, hex: String, count: int, at: Vector3, r: float, up: float, size: float, life: float, delay := 0.0) -> void:
	var mesh := PropFx.made("night_mote_" + hex, func(st: SurfaceTool) -> void:
		var c := PropFx.paint(hex, 1.0)
		var tips := [Vector3.UP, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
		for i in 4:
			var a: Vector3 = tips[1 + i] * 0.42
			var b: Vector3 = tips[1 + (i + 1) % 4] * 0.42
			PropFx.face(st, [tips[0] * 0.6, a, b], c)
			PropFx.face(st, [-tips[0] * 0.6, b, a], c))
	PropFx.play(root, mesh, count, life + delay, r + absf(up) + 1.0, func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0:
			return PropFx.GONE
		var k := t / life
		var a := i * 2.39996 + t * (0.7 + 0.6 * RiseFx.odd(i))
		var far := r * (0.25 + 0.75 * RiseFx.odd(i * 3)) * (0.35 + 0.65 * (1.0 - exp(-5.0 * t)))
		var p := at + Vector3(cos(a) * far, up * k * (0.5 + 0.8 * RiseFx.odd(i * 5)) + 0.08 * sin(t * 4.0 + i), sin(a) * far)
		p.y = maxf(p.y, 0.05)
		var blink := 0.65 + 0.35 * sin(t * 9.0 + i * 2.1)
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * size * (0.5 + 0.8 * RiseFx.odd(i * 9)) * blink * maxf(sin(PI * clampf(k, 0.0, 1.0)), 0.001)), p), {"glow": 2.4})


## A pair of wings of `mesh` (the left one, out along +X, up along +Y) at `at`,
## facing `yaw`. They swing from `from` to `to` radians back within `beat`
## seconds, hold, and fold shut at the end of `life`.
static func wings(root: Node3D, mesh: Mesh, at: Vector3, size: float, life: float, from: float, to: float, beat := 0.22, yaw := 0.0, tilt := 0.0, delay := 0.0) -> PropFx.Props:
	return PropFx.play(root, mesh, 2, life + delay, size * 1.6 + at.length(), func(i: int, t: float) -> Transform3D:
		t -= delay
		if t <= 0.0:
			return PropFx.GONE
		var s := 1.0 if i == 0 else -1.0
		var k := smoothstep(0.0, beat, t)
		var shut := smoothstep(life - 0.26, life, t)
		var fold := lerpf(lerpf(from, to, k) + 0.07 * sin(t * 6.0) * k, 1.5, shut)
		var grow := (0.35 + 0.65 * k) * (1.0 - 0.9 * shut)
		return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, fold * s) * Basis.from_scale(Vector3(s, 1.0, 1.0) * maxf(size * grow, 0.001)), at), {"glow": 1.3, "rough": 0.8})


# ----------------------------------------------------------------- feathers and wings

## One feather, 1 m long along Z with its quill at -Z, from `low` at the root to
## `high` at the tip, with `bars` across it.
static func feather(low: String, high: String, bars := "", lit := 0.0) -> ArrayMesh:
	return PropFx.made("night_feather_%s_%s_%s" % [low, high, bars], func(st: SurfaceTool) -> void:
		var rows := [[-0.36, 0.02], [-0.24, 0.10], [-0.08, 0.135], [0.02, 0.14], [0.12, 0.138], [0.22, 0.13], [0.33, 0.105], [0.43, 0.06], [0.5, 0.0]]
		var bend := func(z: float) -> float: return 0.10 - 0.42 * z * z
		for i in rows.size() - 1:
			var a: Array = rows[i]
			var b: Array = rows[i + 1]
			var k: float = (float(a[0]) + 0.36) / 0.86
			var c := Color(low).lerp(Color(high), k)
			if bars != "" and i in [2, 4, 6]:
				c = Color(bars)
			c.a = lit * k
			for s in [1.0, -1.0]:
				PropFx.face(st, [Vector3(0, bend.call(a[0]) + 0.02, a[0]), Vector3(0, bend.call(b[0]) + 0.02, b[0]), Vector3(b[1] * s, bend.call(b[0]) - 0.02, b[0]), Vector3(a[1] * s, bend.call(a[0]) - 0.02, a[0])], c)
		var quill := PropFx.paint(high, lit)
		for i in 5:
			var z0 := -0.5 + 0.17 * i
			var z1 := z0 + 0.17
			PropFx.face(st, [Vector3(-0.012, bend.call(z0) + 0.03, z0), Vector3(-0.010, bend.call(z1) + 0.03, z1), Vector3(0.010, bend.call(z1) + 0.03, z1), Vector3(0.012, bend.call(z0) + 0.03, z0)], quill))


## A bird's open wing, 1 m out along +X: a fan of long feathers from the wrist
## and two rows of short ones over them.
static func bird_wing(key: String, long: Array, short: Array, bar: String) -> ArrayMesh:
	return PropFx.made("night_wing_" + key, func(st: SurfaceTool) -> void:
		var put := func(at: Vector2, deg: float, l: float, w: float, z: float, low: String, high: String, bars: bool) -> void:
			var way := Vector2.from_angle(deg_to_rad(deg))
			var side := way.orthogonal()
			var cuts := [[0.0, 0.35], [0.3, 0.9], [0.42, 0.98], [0.62, 1.0], [0.74, 0.98], [0.9, 0.75], [1.0, 0.15]]
			for i in cuts.size() - 1:
				var a: Array = cuts[i]
				var b: Array = cuts[i + 1]
				var c := PropFx.paint(bar if bars and i in [1, 3] else low, 0.0).lerp(PropFx.paint(high), 0.0 if bars and i in [1, 3] else float(b[0]))
				var p := at + way * l * float(a[0])
				var q := at + way * l * float(b[0])
				var u := side * w * 0.5 * float(a[1])
				var v := side * w * 0.5 * float(b[1])
				PropFx.face(st, [Vector3(p.x - u.x, p.y - u.y, z), Vector3(q.x - v.x, q.y - v.y, z), Vector3(q.x + v.x, q.y + v.y, z), Vector3(p.x + u.x, p.y + u.y, z)], c)
		for i in 8:
			var t := i / 7.0
			put.call(Vector2(0.44, 0.24).lerp(Vector2(0.30, 0.18), t), lerpf(34, -56, t), lerpf(0.60, 0.50, t), 0.12, 0.006 * i, long[0], long[1], true)
		for i in 6:
			var t := i / 5.0
			put.call(Vector2(0.28, 0.17).lerp(Vector2(0.02, 0.02), t), lerpf(-58, -96, t), lerpf(0.48, 0.32, t), 0.12, 0.05 + 0.006 * i, long[0], long[1], true)
		for r in 2:
			for i in 9:
				var t := i / 8.0
				put.call(Vector2(0.45, 0.26).lerp(Vector2(0.03, 0.06), t), lerpf(26, -92, t), 0.27 - 0.09 * r, 0.11, 0.075 + 0.02 * r + 0.002 * i, short[0], short[1], false))


## A moth's fore and hind wing, 1 m out along +X. `paint` is [inside, body,
## band, edge, eye ring, eye, heart]; `tails` gives the hind wing a luna's tail.
static func moth_wing(key: String, paint: Array, tails := false) -> ArrayMesh:
	return PropFx.made("night_moth_wing_" + key, func(st: SurfaceTool) -> void:
		var fore := [Vector2(0.02, 0.06), Vector2(0.22, 0.34), Vector2(0.48, 0.60), Vector2(0.78, 0.78), Vector2(0.96, 0.76), Vector2(0.93, 0.56), Vector2(0.84, 0.34), Vector2(0.72, 0.14), Vector2(0.48, 0.0), Vector2(0.2, -0.04), Vector2(0.0, -0.02)]
		var hind := [Vector2(0.0, 0.04), Vector2(0.24, 0.04), Vector2(0.50, 0.02), Vector2(0.64, -0.14), Vector2(0.60, -0.36), Vector2(0.44, -0.54), Vector2(0.27, -0.56), Vector2(0.13, -0.38), Vector2(0.02, -0.12)]
		if tails:
			hind = [Vector2(0.0, 0.04), Vector2(0.24, 0.04), Vector2(0.50, 0.02), Vector2(0.62, -0.14), Vector2(0.56, -0.36), Vector2(0.44, -0.52), Vector2(0.40, -0.80), Vector2(0.47, -1.06), Vector2(0.40, -1.16), Vector2(0.31, -1.04), Vector2(0.29, -0.76), Vector2(0.25, -0.54), Vector2(0.12, -0.36), Vector2(0.02, -0.12)]
		for w: Array in [[fore, Vector2(0.05, 0.03), 0.02, Vector2(0.60, 0.46), 0.115], [hind, Vector2(0.05, 0.0), 0.0, Vector2(0.38, -0.20), 0.085]]:
			var hub: Vector2 = w[1]
			var bands := [[0.0, 0.42, paint[0]], [0.42, 0.72, paint[1]], [0.72, 0.80, paint[2]], [0.80, 0.93, paint[1]], [0.93, 1.0, paint[3]]]
			var n: int = w[0].size()
			for i in n:
				var a: Vector2 = w[0][i]
				var b: Vector2 = w[0][(i + 1) % n]
				for band: Array in bands:
					var v := []
					for c: Array in [[a, band[0]], [a, band[1]], [b, band[1]], [b, band[0]]]:
						var p := hub.lerp(c[0], c[1])
						v.append(Vector3(p.x, p.y, float(w[2]) - 0.10 * p.length_squared()))
					PropFx.face(st, v, PropFx.paint(band[2], 0.12))
			for ring: Array in [[1.0, paint[4], 0.1, 0.0], [0.74, paint[5], 0.55, 0.012], [0.36, paint[6], 0.0, 0.024], [0.13, "FFFFFF", 1.0, 0.036]]:
				for side in [1.0, -1.0]:
					var pts := []
					for i in 14:
						var a := TAU * i / 14.0
						var p: Vector2 = w[3] + Vector2(cos(a), sin(a) * 0.86) * float(w[4]) * float(ring[0]) + (Vector2(-0.025, 0.03) if ring[0] == 0.13 else Vector2.ZERO)
						pts.append(Vector3(p.x, p.y, float(w[2]) - 0.10 * (w[3] as Vector2).length_squared() + (0.02 + float(ring[3])) * side))
					PropFx.face(st, pts, PropFx.paint(ring[1], ring[2])))


# ----------------------------------------------------------------- in flight

## A raven, 1 m across the wings, beak at +Z (see FlockFx for the colors).
static func raven() -> ArrayMesh:
	return RiseFx._made("night_raven", func(st: SurfaceTool) -> void:
		var coat := Color(0, 0.15, 0)
		FlockFx._hull(st, [Vector2(0.03, -0.28), Vector2(0.095, -0.12), Vector2(0.115, 0.05), Vector2(0.075, 0.17), Vector2(0.09, 0.24), Vector2(0.035, 0.33), Vector2(0.0, 0.47)], [coat, coat, coat, coat, Color(0, 0.3, 0), Color(0, 0.8, 0)], 1.0, 0.9)
		for s in [-1.0, 1.0]:
			FlockFx._wing(st, [Vector3(0.05 * s, 0.075, 0.30), Vector3(0.085 * s, 0.06, 0.26), Vector3(0.09 * s, 0.03, 0.27), Vector3(0.055 * s, 0.045, 0.305)], Color(1, 0, 0))
			var root := Vector3(0.05 * s, 0.05, 0.16)
			var wrist := Vector3(0.30 * s, 0.06, 0.20)
			var back := Vector3(0.05 * s, 0.04, -0.14)
			FlockFx._wing(st, [root, wrist, Vector3(0.28 * s, 0.05, -0.17), back], Color(0, 0.15, 1))
			FlockFx._wing(st, [root, wrist, Vector3(0.29 * s, 0.065, 0.10), Vector3(0.06 * s, 0.06, 0.06)], Color(0, 0.9, 1))
			for i in 5:
				var a := 0.34 - 0.40 * i
				var tip := wrist + Vector3(cos(a) * s, 0, sin(a) - 0.2) * (0.34 - 0.02 * i)
				var base := wrist.lerp(Vector3(0.28 * s, 0.05, -0.17), i / 5.0)
				var side := Vector3(sin(a) * s, 0, -cos(a)) * 0.035
				FlockFx._wing(st, [base + side * -1.0, tip - side * 0.6, tip + side * 0.6, base + side * 1.4], Color(0, 0.15 if i % 2 else 0.5, 1))
			FlockFx._wing(st, [Vector3(0.0, 0.03, -0.22), Vector3(0.09 * s, 0.03, -0.48), Vector3(0.05 * s, 0.03, -0.56), Vector3(0.0, 0.03, -0.60)], coat))


## A barn owl, 1 m across: a blunt round head and very broad wings.
static func owl() -> ArrayMesh:
	return RiseFx._made("night_owl", func(st: SurfaceTool) -> void:
		var coat := Color(0, 0.4, 0)
		FlockFx._hull(st, [Vector2(0.03, -0.24), Vector2(0.11, -0.08), Vector2(0.13, 0.08), Vector2(0.13, 0.17), Vector2(0.145, 0.24), Vector2(0.13, 0.30), Vector2(0.0, 0.33)], [coat, coat, coat, coat, Color(0, 1, 0), Color(0, 1, 0)], 1.0, 0.95)
		for s in [-1.0, 1.0]:
			FlockFx._wing(st, [Vector3(0.03 * s, 0.05, 0.335), Vector3(0.055 * s, 0.075, 0.32), Vector3(0.08 * s, 0.05, 0.315), Vector3(0.055 * s, 0.02, 0.325)], Color(1, 0, 0))
			var root := Vector3(0.07 * s, 0.05, 0.18)
			var wrist := Vector3(0.28 * s, 0.06, 0.24)
			var back := Vector3(0.07 * s, 0.04, -0.14)
			var hem := Vector3(0.30 * s, 0.05, -0.18)
			FlockFx._wing(st, [root, wrist, hem, back], Color(0, 0.35, 1))
			FlockFx._wing(st, [root, wrist, Vector3(0.29 * s, 0.065, 0.10), Vector3(0.08 * s, 0.06, 0.05)], Color(0, 0.9, 1))
			for i in 6:
				var a := 0.30 - 0.32 * i
				var tip := wrist + Vector3(cos(a) * s, 0, sin(a) - 0.12) * (0.30 - 0.01 * i)
				var base := wrist.lerp(hem, i / 6.0)
				var side := Vector3(sin(a) * s, 0, -cos(a)) * 0.042
				FlockFx._wing(st, [base - side, tip - side * 0.9, tip + side * 0.9, base + side * 1.3], Color(0, 0.25 if i % 2 else 0.75, 1))
			FlockFx._wing(st, [Vector3(0.0, 0.03, -0.18), Vector3(0.12 * s, 0.03, -0.36), Vector3(0.07 * s, 0.03, -0.42), Vector3(0.0, 0.03, -0.44)], Color(0, 0.6, 0)))


## A moth, 1 m across. `tails` gives it a luna's long hind wings.
static func moth(tails := false) -> ArrayMesh:
	return RiseFx._made("night_luna" if tails else "night_moth", func(st: SurfaceTool) -> void:
		FlockFx._hull(st, [Vector2(0.02, -0.22), Vector2(0.055, -0.10), Vector2(0.075, 0.06), Vector2(0.055, 0.15), Vector2(0.0, 0.22)], [Color(0, 0.6, 0), Color(0, 0.8, 0), Color(0, 1, 0), Color(0, 0.6, 0)], 1.0, 1.0)
		for s in [-1.0, 1.0]:
			var hub := Vector3(0.04 * s, 0.04, 0.04)
			var fore := [Vector3(0.10 * s, 0.05, 0.18), Vector3(0.32 * s, 0.05, 0.30), Vector3(0.50 * s, 0.05, 0.27), Vector3(0.44 * s, 0.05, 0.06), Vector3(0.26 * s, 0.05, -0.04)]
			for i in 4:
				FlockFx._wing(st, [hub, fore[i], fore[i + 1], hub], Color(0, 0.85 if i % 2 else 1.0, 1))
			FlockFx._wing(st, [fore[1], fore[2], (fore[2] as Vector3).lerp(hub, 0.14), (fore[1] as Vector3).lerp(hub, 0.14)], Color(0, 0.1, 1))
			FlockFx._wing(st, [fore[2], fore[3], (fore[3] as Vector3).lerp(hub, 0.16), (fore[2] as Vector3).lerp(hub, 0.16)], Color(0, 0.1, 1))
			var hind := [Vector3(0.26 * s, 0.045, -0.02), Vector3(0.36 * s, 0.045, -0.14), Vector3(0.26 * s, 0.045, -0.30), Vector3(0.10 * s, 0.045, -0.22)]
			for i in 3:
				FlockFx._wing(st, [hub, hind[i], hind[i + 1], hub], Color(0, 0.7 if i % 2 else 0.9, 1))
			if tails:
				FlockFx._wing(st, [hind[2], Vector3(0.25 * s, 0.04, -0.52), Vector3(0.31 * s, 0.04, -0.72), Vector3(0.17 * s, 0.045, -0.26)], Color(0.15, 0.7, 0.7))
			for spot: Array in [[Vector3(0.33 * s, 0.056, 0.14), 0.045], [Vector3(0.23 * s, 0.052, -0.14), 0.035]]:
				var at: Vector3 = spot[0]
				var r: float = spot[1]
				FlockFx._wing(st, [at + Vector3(0, 0, r), at + Vector3(r, 0, 0), at - Vector3(0, 0, r), at - Vector3(r, 0, 0)], Color(1, 0, 1))
			FlockFx._wing(st, [Vector3(0.015 * s, 0.03, 0.19), Vector3(0.10 * s, 0.06, 0.34), Vector3(0.12 * s, 0.06, 0.33), Vector3(0.03 * s, 0.03, 0.18)], Color(0, 0.9, 0)))


# ----------------------------------------------------------------- runs

## Runs (FlockFx) that burst away from `at`, each on its own curve.
static func away(count: int, at: Vector3, far: float, up: float, secs: float) -> Array:
	var runs := []
	for i in count:
		var a := TAU * (i + 0.6 * RiseFx.odd(i)) / count
		var way := Vector3(cos(a), 0, sin(a))
		var side := way.cross(Vector3.UP) * (1.0 if i % 2 == 0 else -1.0)
		var top := up * (0.5 + 0.7 * RiseFx.odd(i * 3)) * (1.0 - 0.45 * maxf(way.z, 0.0))
		runs.append([at + way * 0.2, at + way * far * 0.7 + side * far * 0.7 + Vector3(0, -0.2, 0), at + way * far + side * far * 0.15 + Vector3(0, top, 0), 0.015 * i, secs * (0.8 + 0.4 * RiseFx.odd(i * 7))])
	return runs


## Runs that pour in from `from` to `to`, `wide` across, and fold together there.
static func home(count: int, from: Vector3, to: Vector3, wide: float, secs: float) -> Array:
	var way := (to - from) * Vector3(1, 0, 1)
	var side := way.normalized().cross(Vector3.UP) if way.length() > 0.05 else Vector3.RIGHT
	var runs := []
	for i in count:
		var s := (RiseFx.odd(i * 5 + 1) - 0.5) * 2.0
		var h := RiseFx.odd(i * 3 + 2)
		runs.append([from + side * s * wide * 0.5 + Vector3(0, h * 0.9 - 0.4, 0), (from + to) * 0.5 + side * s * wide * 1.6 + Vector3(0, 0.2 + 1.5 * h, 0),
			to + Vector3(0, 0.5 * (h - 0.5), 0), 0.018 * i, secs * (0.8 + 0.4 * RiseFx.odd(i * 11))])
	return runs


## Runs that climb out of a ring `r` wide around the middle, between `low` and
## `high`, up to `top`, winding around as they go.
static func climb(count: int, r: float, low: float, high: float, top: float, secs: float) -> Array:
	var runs := []
	for i in count:
		var a := TAU * (i + 0.5 * RiseFx.odd(i)) / count
		var way := Vector3(sin(a), 0, cos(a))
		var on := way.rotated(Vector3.UP, 1.3)
		var y := lerpf(low, high, RiseFx.odd(i * 3 + 1))
		runs.append([way * r + Vector3(0, y, 0), (way + on) * r * 1.3 + Vector3(0, lerpf(y, top, 0.4), 0), on * r * 0.7 + Vector3(0, top * (0.8 + 0.4 * RiseFx.odd(i * 5)), 0), 0.02 * i, secs * (0.8 + 0.4 * RiseFx.odd(i * 7))])
	return runs
