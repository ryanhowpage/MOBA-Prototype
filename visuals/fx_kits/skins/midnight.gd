extends RefCounted
## Shared pieces for five Flagships' effects that happen late at night: North
## Star's candles, Thirteenth Moon's phases, Nightmare's eyes, the doors, hand
## and crayon of Thing In The Walls, and the cards, doves and hats of Smoke And
## Mirrors. Solid pieces are PropFx meshes in their own paint.

## Turns something that faces +Z up toward the game camera.
const UP := Basis(Vector3.RIGHT, -0.75)
const PHASES := 8


# ----------------------------------------------------------------- moves

## `count` of `mesh` standing in a ring `r` wide and `y` up, each `size` tall.
## They pop up one after another over `gap` seconds each and shrink away at the
## end. `turn` is how fast the ring goes round, `out` turns their faces outward.
static func ring(root: Node3D, mesh: Mesh, count: int, r: float, y: float, size: float, life: float, gap := 0.02, turn := 0.0, out := true, look := {}) -> PropFx.Props:
	return PropFx.play(root, mesh, count, life + gap * count, r + y + size, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - gap * i, life)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count + t * turn
		var way := Vector3(sin(a), 0, cos(a))
		return Transform3D((Basis(Vector3.UP, a) if out else UP) * Basis.from_scale(Vector3.ONE * size * k), way * r + Vector3.UP * y), look)


## `count` of `mesh` thrown from `at`, tumbling (see PropFx.thrown).
static func throw(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life := 0.9, look := {}) -> PropFx.Props:
	return PropFx.play(root, mesh, count, life, out * life + up + 1.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t, at, out, up, size, life), look)


## One of `mesh` at `at`, popping up and shrinking away.
static func one(root: Node3D, mesh: Mesh, at: Vector3, turn: Basis, size: float, life: float, delay := 0.0, rise := 0.12, look := {}) -> PropFx.Props:
	return PropFx.play(root, mesh, 1, life + delay, at.length() + size * 1.5, func(_i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - delay, life, rise)
		return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * k), at) if k > 0.0 else PropFx.GONE, look)


# ----------------------------------------------------------------- candles

## A candle in a brass dish, 1 m tall, its wick at the top.
static func candle() -> ArrayMesh:
	return PropFx.made("midnight_candle", func(st: SurfaceTool) -> void:
		var brass := PropFx.paint("D9A24A", 0.05)
		var wax := PropFx.paint("FFF4DC", 0.12)
		PropFx.lathe(st, [[0.0, 0.0, brass], [0.26, 0.02, brass], [0.32, 0.12, brass], [0.17, 0.08, wax], [0.16, 0.78, PropFx.paint("FFE9B8", 0.5)], [0.17, 0.86, PropFx.paint("FFDC98", 0.8)], [0.0, 0.84, wax]], 10)
		PropFx.box(st, Vector3(0, 0.9, 0), Vector3(0.03, 0.14, 0.03), PropFx.paint("3A2418")))


## A ring of lit candles. Real flames stand on them.
static func candles(root: Node3D, count: int, r: float, y: float, size: float, life: float, colors: Array, turn := 0.0) -> void:
	ring(root, candle(), count, r, y, size, life, 0.02, turn)
	var tongues := []
	for i in count:
		var a := TAU * i / count
		tongues.append([Vector3(sin(a) * r, y + size * 0.9, cos(a) * r), size * 0.55, size * 1.15, 0.06 + 0.02 * i])
	var spin := Node3D.new()
	root.add_child(spin)
	if turn != 0.0:
		spin.create_tween().tween_property(spin, "rotation:y", turn * life, life)
	FlameFx.light(spin, colors, tongues, life * 0.85, Vector2.ZERO, false)


# ----------------------------------------------------------------- the moon

## Phase `k` of 8 (0 new, 4 full) as a coin 2 m across that faces +Z.
static func phase(k: int) -> ArrayMesh:
	return PropFx.made("midnight_phase_%d" % k, func(st: SurfaceTool) -> void: _phase(st, k, Transform3D.IDENTITY))


## All eight phases in one ring a meter in radius, standing up and facing +Z.
static func phase_ring(size := 0.2) -> ArrayMesh:
	return PropFx.made("midnight_phases_%.2f" % size, func(st: SurfaceTool) -> void:
		for i in PHASES:
			var a := TAU * i / PHASES
			_phase(st, i, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(sin(a), cos(a), 0))))


static func _phase(st: SurfaceTool, k: int, at: Transform3D) -> void:
	var night := PropFx.paint("1B2752", 1.0)
	var silver := PropFx.paint("AEBEE4", 0.5)
	var rim := PropFx.paint("A9BEEA", 0.6)
	var grey := PropFx.paint("7F92C4", 0.45)
	const N := 16
	var term := cos(TAU * k / PHASES)
	var right := k <= 4
	for side: float in [1.0, -1.0]:
		var z := 0.06 * side
		for i in N:
			var y0 := cos(PI * i / N)
			var y1 := cos(PI * (i + 1) / N)
			var w0 := sin(PI * i / N)
			var w1 := sin(PI * (i + 1) / N)
			# From limb to terminator is lit, the rest of the disc dark.
			for part: Array in [[-1.0, -term if not right else term, night if right else silver], [-term if not right else term, 1.0, silver if right else night], [1.0, 1.07, rim], [-1.07, -1.0, rim]]:
				var q := [Vector3(part[0] * w0, y0, z), Vector3(part[1] * w0, y0, z), Vector3(part[1] * w1, y1, z), Vector3(part[0] * w1, y1, z)]
				if side < 0.0:
					q.reverse()
				PropFx.face(st, q.map(func(p: Vector3) -> Vector3: return at * p), part[2])
		# The seas, where the light reaches them.
		for sea: Vector3 in [Vector3(-0.38, 0.34, 0.27), Vector3(0.22, 0.48, 0.17), Vector3(0.42, -0.06, 0.24), Vector3(-0.18, -0.42, 0.2), Vector3(-0.58, -0.1, 0.13)]:
			var edge := (term if right else -term) * sqrt(1.0 - sea.y * sea.y)
			if (sea.x - sea.z < edge) if right else (sea.x + sea.z > edge):
				continue
			var spot := []
			for i in 9:
				var a := -TAU * i / 9.0 * side
				spot.append(at * Vector3(sea.x + cos(a) * sea.z, sea.y + sin(a) * sea.z * 0.8, z + 0.02 * side))
			PropFx.face(st, spot, grey)


## One moon at `at` that runs through its phases, from `from` to `to`, in `life`
## seconds: 0 to 4 fills it, 4 to 8 empties it.
static func wax(root: Node3D, at: Vector3, size: float, life: float, from := 0, to := 8, delay := 0.0) -> void:
	var steps := absi(to - from) + 1
	var each := life / steps
	for n in steps:
		var k := (from + n * signi(to - from)) % PHASES
		PropFx.play(root, phase(k), 1, delay + life, at.length() + size, func(_i: int, t: float) -> Transform3D:
			t -= delay
			if t < each * n or t >= each * (n + 1):
				return PropFx.GONE
			var grow := clampf(t / 0.12, 0.01, 1.0) * clampf((life - t) / 0.12, 0.01, 1.0)
			return Transform3D(UP * Basis.from_scale(Vector3.ONE * size * grow), at), {"glow": 1.2}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ----------------------------------------------------------------- eyes

## An open eye 1 m wide that looks along +Z.
static func eye(iris := "FFD45A") -> ArrayMesh:
	return PropFx.made("midnight_eye_" + iris, func(st: SurfaceTool) -> void:
		var lid := PackedVector2Array()
		for i in 12:
			var x := cos(TAU * i / 12.0)
			lid.append(Vector2(x * 0.5, 0.27 * (1.0 - absf(x) * absf(x)) * signf(sin(TAU * i / 12.0) + 0.0001)))
		var dark := PackedVector2Array()
		for p in lid:
			dark.append(p * Vector2(1.14, 1.28))
		PropFx.sheet(st, dark, 0.03, PropFx.paint("1A0F33"))
		PropFx.sheet(st, lid, 0.06, PropFx.paint("CFC4EE", 0.4))
		PropFx.sheet(st, PropFx.round_(0.2, 14), 0.09, PropFx.paint(iris, 1.2))
		PropFx.sheet(st, PackedVector2Array([Vector2(0, -0.19), Vector2(0.05, 0), Vector2(0, 0.19), Vector2(-0.05, 0)]), 0.12, PropFx.paint("0B0616")))


## Eyes that open at `spots` ([place, width]), blink once and shut.
## They all face the camera.
static func eyes(root: Node3D, spots: Array, life: float, iris := "FFD45A", gap := 0.04) -> void:
	PropFx.play(root, eye(iris), spots.size(), life + gap * spots.size(), 6.0, func(i: int, t: float) -> Transform3D:
		t -= gap * i
		if t <= 0.0 or t >= life:
			return PropFx.GONE
		var blink := life * (0.45 + 0.2 * RiseFx.odd(i * 3))
		var lid := smoothstep(0.0, 0.10, t) * smoothstep(life, life - 0.12, t) * (1.0 - 0.95 * smoothstep(0.07, 0.0, absf(t - blink)))
		var size: float = spots[i][1]
		var tilt := Basis(Vector3.BACK, 0.5 * (RiseFx.odd(i * 7) - 0.5))
		return Transform3D(UP * tilt * Basis.from_scale(Vector3(size, size * maxf(lid, 0.03), size)), spots[i][0]), {"glow": 1.3}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Eyes that open together after `delay` and shut one after another from `first`
## to `last` (seconds from now).
static func eyes_shut(root: Node3D, spots: Array, delay: float, first: float, last: float, iris := "FFD45A") -> void:
	PropFx.play(root, eye(iris), spots.size(), last + 0.05, 6.0, func(i: int, t: float) -> Transform3D:
		var until := lerpf(first, last, i / maxf(spots.size() - 1, 1.0))
		if t <= delay or t >= until:
			return PropFx.GONE
		var lid := smoothstep(delay, delay + 0.12, t) * smoothstep(until, until - 0.16, t)
		var size: float = spots[i][1]
		var tilt := Basis(Vector3.BACK, 0.5 * (RiseFx.odd(i * 7) - 0.5))
		return Transform3D(UP * tilt * Basis.from_scale(Vector3(size, size * maxf(lid, 0.03), size)), spots[i][0]), {"glow": 1.3}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `count` places round a ring `r` wide between `low` and `high`, for eyes().
static func around(count: int, r: float, low: float, high: float, size: float, seed_ := 0) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.6 * RiseFx.odd(i * 5 + seed_)) / count
		out.append([Vector3(sin(a) * r, lerpf(low, high, RiseFx.odd(i * 3 + seed_)), cos(a) * r), size * (0.6 + 0.7 * RiseFx.odd(i * 11 + seed_))])
	return out


# ----------------------------------------------------------------- in the walls

## A child's door, 1 m tall, hinged on its left edge at the origin, facing +Z.
static func door_leaf(col: String) -> ArrayMesh:
	return PropFx.made("midnight_leaf_" + col, func(st: SurfaceTool) -> void:
		var c := Color(col)
		PropFx.box(st, Vector3(0.24, 0.48, 0), Vector3(0.46, 0.94, 0.05), Color(c, 0.08))
		for y: float in [0.26, 0.70]:
			PropFx.box(st, Vector3(0.24, y, 0), Vector3(0.32, 0.34, 0.08), Color(c.darkened(0.25), 0.05))
		PropFx.box(st, Vector3(0.40, 0.48, 0), Vector3(0.05, 0.05, 0.15), PropFx.paint("FFD36A", 0.7)))


## Its frame, with the dark behind it.
static func door_frame() -> ArrayMesh:
	return PropFx.made("midnight_frame", func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("E9E0CC", 0.08)
		for x: float in [-0.03, 0.51]:
			PropFx.box(st, Vector3(x, 0.5, 0), Vector3(0.07, 1.0, 0.12), wood)
		PropFx.box(st, Vector3(0.24, 1.0, 0), Vector3(0.66, 0.08, 0.14), wood)
		PropFx.box(st, Vector3(0.24, 0.48, -0.05), Vector3(0.48, 0.96, 0.02), PropFx.paint("0D0819")))


const DOOR_COLORS := ["4E86C6", "E6B43C", "7A5CC8", "3E9AA8"]


## Doors at `spots` ([place, turn about Y, height]) that rise out of the deck,
## fly open, and slam shut before they go.
static func doors(root: Node3D, spots: Array, life: float, gap := 0.05) -> void:
	var total := life + gap * spots.size()
	var stand := func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - gap * i, life, 0.10, 0.10)
		var tall: float = spots[i][2]
		return Transform3D(Basis(Vector3.UP, spots[i][1]) * Basis.from_scale(Vector3(tall, tall * k, tall)), spots[i][0]) if k > 0.0 else PropFx.GONE
	var middle := Transform3D(Basis.IDENTITY, Vector3(-0.24, 0, 0))
	PropFx.play(root, door_frame(), spots.size(), total, 8.0, func(i: int, t: float) -> Transform3D: return stand.call(i, t) * middle, {"glow": 1.2})
	for c in mini(DOOR_COLORS.size(), spots.size()):
		var mine := range(c, spots.size(), DOOR_COLORS.size())
		PropFx.play(root, door_leaf(DOOR_COLORS[c]), mine.size(), total, 8.0, func(n: int, t: float) -> Transform3D:
			var i: int = mine[n]
			var s := (t - gap * i) / life
			var open := 1.9 * smoothstep(0.12, 0.28, s) * (1.0 - smoothstep(0.66, 0.74, s))
			return stand.call(i, t) * middle * Transform3D(Basis(Vector3.UP, -open), Vector3(0, 0, 0.03)), {"glow": 1.2})


## A long thin arm and its hand, 1 m from the elbow at the origin to the finger
## tips, along +Y, palm toward +Z.
static func hand() -> ArrayMesh:
	return PropFx.made("midnight_hand", func(st: SurfaceTool) -> void:
		var dark := PropFx.paint("241A4C", 0.1)
		var edge := PropFx.paint("8E78F0", 0.7)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.045, 0), Vector2(0.045, 0), Vector2(0.032, 0.5), Vector2(0.10, 0.60), Vector2(0.09, 0.71), Vector2(-0.09, 0.71), Vector2(-0.10, 0.60), Vector2(-0.032, 0.5)]), 0.05, dark, Vector3.ZERO, edge)
		for f: Array in [[-0.075, 0.20, 0.28], [-0.026, 0.06, 0.32], [0.026, -0.06, 0.31], [0.075, -0.20, 0.26], [0.09, -0.85, 0.20]]:
			var foot := Vector2(f[0], 0.70 if absf(f[1]) < 0.5 else 0.60)
			var way := Vector2(-sin(f[1]), cos(f[1]))
			var side := way.orthogonal() * 0.019
			var mid := foot + way * float(f[2]) * 0.55 + side * (0.9 if f[1] > 0.0 else -0.9)
			PropFx.sheet(st, PackedVector2Array([foot + side, foot - side, mid - side * 0.9, foot + way * float(f[2]), mid + side * 0.9]), 0.04, dark, Vector3.ZERO, edge))


## A crayon line through `corners` (Vector2s, one unit across), drawn from
## its start to its end. `key` names the drawing.
static func crayon(root: Node3D, key: String, corners: Array, at: Transform3D, colors: Array, width: float, life: float, delay := 0.0) -> StrandFx.Strands:
	return StrandFx.up(root, StrandFx.sign_of("crayon_" + key, corners, false), colors, [[at, delay, width]], life, {"draw_time": 0.16 + delay, "taper": 0.0, "wriggle": 0.05})


## A zigzag from side to side, one unit wide and one tall.
static func scribble(rows := 6) -> Array:
	var out := []
	for i in rows * 2 + 1:
		var y := float(i) / (rows * 2) - 0.5
		var wide := sqrt(maxf(0.25 - y * y, 0.0)) + 0.06
		out.append(Vector2((wide if i % 2 == 0 else -wide) * (0.8 + 0.3 * RiseFx.odd(i)), y))
	return out


## A spiral from the middle out, one unit across.
static func curl(turns := 3.0) -> Array:
	var out := []
	for i in 40:
		var k := i / 39.0
		var a := TAU * turns * k
		out.append(Vector2(cos(a), sin(a)) * (0.04 + 0.46 * k) * (0.92 + 0.16 * RiseFx.odd(i)))
	return out


# ----------------------------------------------------------------- the stage

## A playing card 1 m tall around its middle, with one diamond on its face.
static func card(dark := false) -> ArrayMesh:
	return PropFx.made("midnight_card_%s" % dark, func(st: SurfaceTool) -> void:
		var paper := PropFx.paint("2A1650" if dark else "F6F1FF", 0.1 if dark else 0.3)
		var ink := PropFx.paint("C79BFF" if dark else "6A35C8", 0.9 if dark else 0.3)
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.27, -0.5), Vector2(0.27, -0.5), Vector2(0.33, -0.44), Vector2(0.33, 0.44), Vector2(0.27, 0.5), Vector2(-0.27, 0.5), Vector2(-0.33, 0.44), Vector2(-0.33, -0.44)]), 0.03, paper, Vector3.ZERO, ink)
		PropFx.sheet(st, PackedVector2Array([Vector2(0, -0.24), Vector2(0.15, 0), Vector2(0, 0.24), Vector2(-0.15, 0)]), 0.05, ink)
		for s: float in [1.0, -1.0]:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.22 * s, 0.31 * s), Vector2(-0.17 * s, 0.38 * s), Vector2(-0.22 * s, 0.45 * s), Vector2(-0.27 * s, 0.38 * s)]), 0.05, ink))


## A top hat 1 m tall standing on its brim.
static func hat() -> ArrayMesh:
	return PropFx.made("midnight_hat", func(st: SurfaceTool) -> void:
		var felt := PropFx.paint("2A1650", 0.05)
		var gold := PropFx.paint("E0B24E", 0.4)
		PropFx.lathe(st, [[0.46, 0.0, felt], [0.76, 0.03, gold], [0.77, 0.07, felt], [0.46, 0.09, PropFx.paint("B98AFF", 0.8)], [0.47, 0.26, felt], [0.54, 0.96, gold], [0.55, 1.0, felt], [0.0, 1.0, felt]], 22))


## A dove, 1 m across the wings, beak at +Z (see FlockFx for the colors).
static func dove() -> ArrayMesh:
	return RiseFx._made("midnight_dove", func(st: SurfaceTool) -> void:
		var coat := Color(0, 0.1, 0)
		FlockFx._hull(st, [Vector2(0.02, -0.24), Vector2(0.085, -0.08), Vector2(0.11, 0.08), Vector2(0.07, 0.18), Vector2(0.075, 0.25), Vector2(0.0, 0.36)], [coat, coat, coat, coat, Color(0, 1, 0)], 1.0, 0.95)
		for s: float in [-1.0, 1.0]:
			var root := Vector3(0.05 * s, 0.05, 0.17)
			var wrist := Vector3(0.27 * s, 0.06, 0.22)
			var hem := Vector3(0.27 * s, 0.05, -0.14)
			FlockFx._wing(st, [root, wrist, hem, Vector3(0.05 * s, 0.04, -0.10)], Color(0, 0.1, 1))
			for i in 5:
				var a := 0.30 - 0.36 * i
				var tip := wrist + Vector3(cos(a) * s, 0, sin(a) - 0.12) * (0.29 - 0.015 * i)
				var base := wrist.lerp(hem, i / 5.0)
				var side := Vector3(sin(a) * s, 0, -cos(a)) * 0.04
				FlockFx._wing(st, [base - side, tip - side * 0.7, tip + side * 0.7, base + side * 1.3], Color(0, 0.05 if i % 2 else 0.4, 1))
			FlockFx._wing(st, [Vector3(0.0, 0.03, -0.18), Vector3(0.13 * s, 0.03, -0.42), Vector3(0.06 * s, 0.03, -0.46), Vector3(0.0, 0.03, -0.44)], coat))
