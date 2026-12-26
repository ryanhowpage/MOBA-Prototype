extends RefCounted
## Sand, dunes, sun discs, star tiles, coins, lanterns, bells and hourglasses
## for the desert skins' effects (Desert Queen, Sand King, Desert Fox, Silk Road
## and Elephant Caravan). Presentation only.

const SAND := [Color("8A6430"), Color("EBC983")]
const GRAIN := Color(1.6, 1.15, 0.48, 1.0)
## A stroke or ray of warm light: halo, body and heart.
const SUN := ["B06A08", "FFC24A", "FFF6D8"]
const GOLD := "E2AE42"
const OLD := "8E6220"
const CREAM := "F6E6BE"
const ROSE := "C04E86"
const PLUM := "7C3F7E"
const TEAL := "2FB8B4"


# ----------------------------------------------------------------- sand

## Dust rolling out of a ring `r` wide.
static func puff(root: Node3D, count: int, r: float, size: float, out: float, life: float, delay := 0.0, thick := 0.5, dust := SAND) -> void:
	PuffFx.burst(root, dust[0], dust[1], PuffFx.ring(count, r, size, out, 0.35, delay), life, thick, {"rise": 0.12, "dense": 0.15})


## Loose grains thrown up around `at` that fall again.
static func grains(root: Node3D, count: int, r: float, up: float, life: float, at := Vector3(0, 0.2, 0), col := GRAIN) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": col, "ring": [r * 0.3, r], "pos": at, "amount": count, "life": life,
		"speed": up, "dir": Vector3.UP, "spread": 42.0, "gravity": Vector3(0, -7, 0), "size": 0.075, "once": true})


## Sand running down out of `at` onto the deck for as long as `root` is there.
static func pour(root: Node3D, at: Vector3, r: float, count := 26) -> CPUParticles3D:
	return AbilityFx.particles(root, {"tex": "dot", "col": GRAIN, "sphere": r, "pos": at, "amount": count, "life": 0.45,
		"speed": 1.4, "dir": Vector3.DOWN, "spread": 6.0, "gravity": Vector3(0, -12, 0), "size": 0.085})


## Heaps of sand that jump up at `spots` (each [where, size, delay]) and run out
## flat over `life` seconds.
static func heaps(root: Node3D, spots: Array, life: float, hold := 0.1) -> void:
	var far := 3.0
	for s: Array in spots:
		far = maxf(far, (s[0] as Vector3).length() + 2.0 * float(s[1].x))
	PropFx.play(root, dune(), spots.size(), life + 0.3, far, func(i: int, t: float) -> Transform3D:
		var age: float = t - float(spots[i][2])
		if age <= 0.0 or age >= life:
			return PropFx.GONE
		var run := smoothstep(hold, life, age)
		var size: Vector3 = spots[i][1]
		var wide := (0.70 + 0.30 * run) * maxf(1.0 - smoothstep(life * 0.45, life, age), 0.001)
		var tall := maxf(size.y * clampf(age / 0.09, 0.0, 1.0) * pow(1.0 - run, 1.4), 0.001)
		return Transform3D(Basis(Vector3.UP, i * 1.7) * Basis.from_scale(Vector3(size.x * wide, tall, size.z * wide)), spots[i][0]))


## A fallen body hides 1.75 s after death (ChampionModel.DEATH_TIME plus a
## little). What takes its place starts here, so it is up by then.
const HIDES := 1.64


## The Voyager a death effect is for (null when the beats are played alone).
static func fallen(root: Node3D) -> Node3D:
	for n in root.get_children():
		if n is VoyagerMoments.BodyWatch and is_instance_valid(n.c):
			return n.c
	return null


## Where the point `at` of `who`'s model is, seen from `root`, on the ground.
static func lies(root: Node3D, who, at := Vector3.ZERO) -> Vector3:
	if not is_instance_valid(who) or who.get("model") == null:
		return at
	var spot: Vector3 = who.model.global_transform * at - root.global_position
	return Vector3(spot.x, 0, spot.z)


## `count` heaps along a ring; the near ones are lower, so nobody is hidden.
static func ring_of(count: int, r: float, size: Vector3, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.4 * RiseFx.odd(i)) / count
		var near := maxf(sin(a), 0.0)
		out.append([Vector3(cos(a), 0, sin(a)) * r, size * (0.8 + 0.4 * RiseFx.odd(i * 3)) * Vector3(1, 1.0 - 0.5 * near, 1), delay + 0.05 * RiseFx.odd(i * 5)])
	return out


# ----------------------------------------------------------------- moving props

## `count` props in a ring on the deck, facing out and leaning `lean`, that come
## up one after another over `spread` seconds and sink again.
static func stand(root: Node3D, mesh: Mesh, count: int, r: float, size: Vector3, life: float, lean := 0.0, spread := 0.0, delay := 0.0, look := {}) -> void:
	PropFx.play(root, mesh, count, life + delay + spread, r + size.length() + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count
		var near := maxf(cos(a), 0.0)
		var up := PropFx.pop(t - delay - spread * i / count, life, 0.14, 0.2)
		if up <= 0.0:
			return PropFx.GONE
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3(size.x, size.y * up * (1.0 - 0.45 * near), size.z)), Vector3(sin(a), 0, cos(a)) * r), look)


## Props thrown out of `at`, tumbling, that land on the deck.
static func toss(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life := 0.9, delay := 0.0, look := {}) -> void:
	PropFx.play(root, mesh, count, life + delay, out * life + 3.0, func(i: int, t: float) -> Transform3D:
		return PropFx.GONE if t < delay else PropFx.thrown(i, count, t - delay, at, out, up, size, life), look)


## Props circling at height `y`, `turn` radians a second. Keep them low or high:
## at chest height one would pass in front of whoever is inside.
static func wheel(root: Node3D, mesh: Mesh, count: int, r: float, y: float, size: float, life: float, turn := 2.0, look := {}) -> void:
	PropFx.play(root, mesh, count, life, r + size + y, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count + turn * t
		var up := PropFx.pop(t - 0.03 * i, life - 0.03 * i, 0.15, 0.25)
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * maxf(size * up, 0.001)), Vector3(sin(a) * r, y + 0.07 * sin(t * 3.0 + i * 2.0), cos(a) * r)), look)


## One prop facing the camera at `at` that swells in, turns by `turn` radians
## and is gone after `life`.
static func show(root: Node3D, mesh: Mesh, at: Vector3, size: float, life: float, turn := 0.0, look := {}, rise := 0.0) -> void:
	PropFx.play(root, mesh, 1, life, at.length() + size * 2.0 + absf(rise), func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / life, 0.0, 1.0)
		var on := 1.0 - pow(1.0 - k, 3.0)
		return Transform3D(Basis(Vector3.RIGHT, -0.65) * Basis(Vector3.BACK, turn * on) * Basis.from_scale(Vector3.ONE * maxf(size * PropFx.pop(t, life, 0.14, 0.2), 0.001)), at + Vector3.UP * rise * on), look).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Wide warm rays fanning out round `at`, facing the camera.
static func fan(root: Node3D, at: Vector3, r: float, count: int, life: float, wide := 0.2, delay := 0.0) -> void:
	var rays := []
	var face := Basis(Vector3.RIGHT, -0.7)
	for i in count:
		var a := TAU * (i + 0.5) / count
		var way := face * Vector3(cos(a), sin(a), 0)
		rays.append([at + way * r * 0.25, way * r * (1.0 if i % 2 == 0 else 0.68), wide * r, delay + 0.02 * (i % 3)])
	RayFx.light(root, SUN, rays, life, {"taper": 0.35, "tip": 0.75, "foot": 0.15, "boil": 0.15})


# ----------------------------------------------------------------- shapes

## A smooth heap of sand one unit high and wide, with wind ripples across it.
static func dune() -> ArrayMesh:
	return PropFx.made("desert_dune", func(st: SurfaceTool) -> void:
		var n := 30
		var steps := 10
		var p := func(k: int, q: int) -> Vector3:
			var f := float(k) / steps
			var a := TAU * q / n
			var r := (1.0 - f) * (1.0 + (0.10 * sin(a * 3.0 + f * 5.0) + 0.03 * sin(a * 7.0)) * (1.0 - f))
			# Flat at the edge, steep in the middle, round on top.
			return Vector3(cos(a) * r, 0.5 - 0.5 * cos(PI * pow(f, 1.25)), sin(a) * r)
		for k in steps:
			for q in n:
				for c: Array in [[1, 0], [1, 1], [0, 1], [1, 0], [0, 1], [0, 0]]:
					var at: Vector3 = p.call(k + c[0], q + c[1])
					var on: Vector3 = p.call(k + c[0], q + c[1] + 1) - p.call(k + c[0], q + c[1] - 1)
					var up: Vector3 = p.call(mini(k + c[0] + 1, steps), q + c[1]) - p.call(maxi(k + c[0] - 1, 0), q + c[1])
					var col := Color("F2D494").lerp(Color("D2A760"), 0.5 + 0.5 * sin((k + c[0]) * 2.6 + 1.5 * sin(TAU * (q + c[1]) / n * 2.0)))
					col.a = 0.05
					st.set_color(col)
					st.set_normal(Vector3.UP if k + c[0] == steps else up.cross(on).normalized())
					st.add_vertex(at))


## A gold sun with sixteen points, one unit in radius, facing +Z.
static func sun() -> ArrayMesh:
	return PropFx.made("desert_sun", func(st: SurfaceTool) -> void:
		var points := PackedVector2Array()
		for i in 32:
			points.append(Vector2.from_angle(TAU * i / 32.0) * ([1.0, 0.60, 0.80, 0.60][i % 4]))
		PropFx.sheet(st, points, 0.06, PropFx.paint(GOLD, 0.3), Vector3.ZERO, PropFx.paint(OLD, 0.1))
		PropFx.sheet(st, PropFx.round_(0.56, 28), 0.12, PropFx.paint("FFCB6A", 0.45), Vector3.ZERO, PropFx.paint(GOLD, 0.2))
		PropFx.sheet(st, PropFx.round_(0.42, 28), 0.16, PropFx.paint("FFE3A0", 0.6)))


## One long flat ray of gold standing on the deck, one unit tall.
static func ray() -> ArrayMesh:
	return PropFx.made("desert_ray", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.20, 0), Vector2(0.20, 0), Vector2(0.12, 0.62), Vector2(0, 1.0), Vector2(-0.12, 0.62)]), 0.07, PropFx.paint(GOLD, 0.2), Vector3.ZERO, PropFx.paint(OLD))
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.07, 0.08), Vector2(0.07, 0.08), Vector2(0.045, 0.6), Vector2(0, 0.86), Vector2(-0.045, 0.6)]), 0.12, PropFx.paint("FFE9AE", 0.9)))


## An hourglass 1.6 units tall around its middle.
static func hourglass() -> ArrayMesh:
	return PropFx.made("desert_hourglass", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint(GOLD, 0.2)
		var glass := PropFx.paint("FFF2CE", 0.55)
		var sand := PropFx.paint("EDB552", 0.75)
		for s in [-1.0, 1.0]:
			var rows := [[0.0, 0.80, gold], [0.46, 0.80, gold], [0.46, 0.68, gold], [0.0, 0.68, gold]]
			PropFx.lathe(st, rows.map(func(r: Array) -> Array: return [r[0], r[1] * s, r[2]]), 16)
		PropFx.lathe(st, [[0.32, -0.68, sand], [0.36, -0.45, sand], [0.27, -0.28, glass], [0.05, 0.0, glass], [0.20, 0.20, sand], [0.36, 0.45, glass], [0.32, 0.68, glass]], 16)
		for i in 3:
			var a := TAU * (i + 0.5) / 3.0
			PropFx.box(st, Vector3(cos(a) * 0.40, 0, sin(a) * 0.40), Vector3(0.07, 1.36, 0.07), PropFx.paint(OLD, 0.05)))


## A small stepped stone marker with a gold cap, one unit tall.
static func stone() -> ArrayMesh:
	return PropFx.made("desert_stone", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.05, 0), Vector3(0.52, 0.10, 0.52), PropFx.paint("A9824C"))
		PropFx.box(st, Vector3(0, 0.44, 0), Vector3(0.38, 0.70, 0.38), PropFx.paint("D8B47A", 0.05), 0.68)
		PropFx.box(st, Vector3(0, 0.50, 0), Vector3(0.10, 0.46, 0.40), PropFx.paint("FFDF8E", 0.8), 0.8)
		PropFx.box(st, Vector3(0, 0.90, 0), Vector3(0.28, 0.20, 0.28), PropFx.paint(GOLD, 0.35), 0.05))


## An eight-pointed glazed tile, one unit across, facing +Z: gold, plum, teal or
## cream.
static func tile(kind: int) -> ArrayMesh:
	return PropFx.made("desert_tile_%d" % kind, func(st: SurfaceTool) -> void:
		var glaze: String = ["F2BC4A", "B45AA4", "35BFC2", "F7EAD0"][kind % 4]
		var heart: String = ["FFF3CC", "FFC85A", "FFE7A6", "D67AB4"][kind % 4]
		var star := func(r: float) -> PackedVector2Array:
			var out := PackedVector2Array()
			for i in 16:
				out.append(Vector2.from_angle(TAU * i / 16.0) * (r if i % 2 == 0 else r * 0.765))
			return out
		PropFx.sheet(st, star.call(0.5), 0.10, PropFx.paint(GOLD, 0.35), Vector3.ZERO, PropFx.paint(OLD, 0.1))
		PropFx.sheet(st, star.call(0.42), 0.13, PropFx.paint(glaze, 0.28))
		PropFx.sheet(st, star.call(0.19), 0.16, PropFx.paint(heart, 0.5)))


## A coin half a unit across, lying flat.
static func coin() -> ArrayMesh:
	return PropFx.made("desert_coin", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint("F0BE4E", 0.4)
		PropFx.lathe(st, [[0.0, -0.03, gold], [0.25, -0.04, PropFx.paint(OLD, 0.1)], [0.25, 0.04, PropFx.paint("FFE9A8", 0.6)], [0.19, 0.03, gold], [0.0, 0.03, gold]], 12))


## A round bead, half a unit across.
static func bead(kind := 0) -> ArrayMesh:
	return PropFx.made("desert_bead_%d" % kind, func(st: SurfaceTool) -> void:
		var c := PropFx.paint([TEAL, "7FF2EA", "E8BE62"][kind], [0.4, 0.8, 0.3][kind])
		var gold := PropFx.paint(GOLD, 0.2)
		PropFx.lathe(st, [[0.07, -0.24, gold], [0.15, -0.21, c], [0.24, -0.08, c], [0.24, 0.08, c], [0.15, 0.21, gold], [0.07, 0.24, gold]], 10))


## A brass bell one unit tall, hung from the origin.
static func bell() -> ArrayMesh:
	return PropFx.made("desert_bell", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint(GOLD, 0.12)
		var lit := PropFx.paint("FFE3A0", 0.6)
		PropFx.lathe(st, [[0.05, 0.0, gold], [0.07, -0.12, gold], [0.22, -0.18, gold], [0.30, -0.40, PropFx.paint(ROSE, 0.3)], [0.31, -0.50, gold], [0.36, -0.70, lit], [0.44, -0.78, gold], [0.38, -0.78, gold], [0.28, -0.5, gold]], 16)
		PropFx.lathe(st, [[0.0, -0.96, lit], [0.09, -0.88, lit], [0.05, -0.78, gold], [0.0, -0.4, gold]], 8))


## A caravan lantern one unit tall, standing on the origin.
static func lantern() -> ArrayMesh:
	return PropFx.made("desert_lantern", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint(GOLD, 0.1)
		var warm := PropFx.paint("FFC860", 1.0)
		PropFx.lathe(st, [[0.0, 0.0, gold], [0.24, 0.0, gold], [0.18, 0.12, warm], [0.30, 0.34, warm], [0.22, 0.60, gold], [0.26, 0.64, gold], [0.08, 0.84, gold], [0.05, 0.92, gold], [0.0, 1.0, gold]], 8)
		for i in 8:
			var a := TAU * i / 8.0
			PropFx.box(st, Vector3(cos(a) * 0.26, 0.36, sin(a) * 0.26), Vector3(0.045, 0.46, 0.045), PropFx.paint(ROSE if i % 2 == 0 else OLD, 0.2)))


## A clay jar with a painted band, one unit tall.
static func jar() -> ArrayMesh:
	return PropFx.made("desert_jar", func(st: SurfaceTool) -> void:
		var clay := PropFx.paint("C98A4A")
		var band := PropFx.paint(TEAL, 0.4)
		PropFx.lathe(st, [[0.0, -0.5, clay], [0.16, -0.5, clay], [0.34, -0.12, band], [0.35, 0.06, clay], [0.16, 0.34, PropFx.paint(GOLD, 0.2)], [0.22, 0.46, clay], [0.0, 0.42, clay]], 12))


## A rolled carpet one unit long, lying along X.
static func roll() -> ArrayMesh:
	return PropFx.made("desert_roll", func(st: SurfaceTool) -> void:
		var bands := [[-0.5, GOLD], [-0.42, ROSE], [-0.2, PLUM], [-0.1, ROSE], [0.1, PLUM], [0.2, ROSE], [0.42, GOLD], [0.5, GOLD]]
		var ring := func(x: float) -> Array:
			var out := []
			for i in 10:
				out.append(Vector3(x, cos(TAU * i / 10.0) * 0.16, sin(TAU * i / 10.0) * 0.16))
			return out
		for k in bands.size() - 1:
			var a: Array = ring.call(bands[k][0])
			var b: Array = ring.call(bands[k + 1][0])
			for i in 10:
				PropFx.face(st, [a[i], b[i], b[(i + 1) % 10], a[(i + 1) % 10]], PropFx.paint(bands[k][1], 0.12))
		PropFx.face(st, ring.call(0.5), PropFx.paint(CREAM, 0.1))
		var back: Array = ring.call(-0.5)
		back.reverse()
		PropFx.face(st, back, PropFx.paint(CREAM, 0.1)))


## A flying carpet lying flat, one unit wide and 1.7 long along Z, rippling.
static func carpet() -> ArrayMesh:
	return PropFx.made("desert_carpet", func(st: SurfaceTool) -> void:
		var wave := func(z: float) -> float: return 0.07 * sin(z * 7.0)
		var strip := func(x0: float, x1: float, z0: float, z1: float, up: float, col: Color) -> void:
			for i in 12:
				var a := lerpf(z0, z1, i / 12.0)
				var b := lerpf(z0, z1, (i + 1) / 12.0)
				PropFx.face(st, [Vector3(x0, wave.call(a) + up, a), Vector3(x1, wave.call(a) + up, a), Vector3(x1, wave.call(b) + up, b), Vector3(x0, wave.call(b) + up, b)], col)
		strip.call(-0.5, 0.5, -0.85, 0.85, 0.0, PropFx.paint(GOLD, 0.3))
		strip.call(-0.43, 0.43, -0.77, 0.77, 0.012, PropFx.paint(ROSE, 0.35))
		strip.call(-0.33, 0.33, -0.64, 0.64, 0.024, PropFx.paint(PLUM, 0.25))
		strip.call(-0.20, 0.20, -0.42, 0.42, 0.036, PropFx.paint("F2BC4A", 0.45))
		strip.call(-0.10, 0.10, -0.24, 0.24, 0.048, PropFx.paint(CREAM, 0.6))
		for s in [-1.0, 1.0]:
			for i in 9:
				PropFx.box(st, Vector3(-0.44 + 0.11 * i, wave.call(0.9 * s), 0.92 * s), Vector3(0.035, 0.02, 0.14), PropFx.paint(CREAM, 0.3)))


## A fox's paw print, one unit wide, lying on the deck and pointing to +Z.
static func paw() -> ArrayMesh:
	return PropFx.made("desert_paw", func(st: SurfaceTool) -> void:
		for spot in [[0.0, -0.18, 0.26], [-0.30, 0.10, 0.11], [-0.11, 0.30, 0.12], [0.11, 0.30, 0.12], [0.30, 0.10, 0.11]]:
			var ring := []
			for i in 10:
				var a := -TAU * i / 10.0
				ring.append(Vector3(spot[0] + cos(a) * spot[2], 0.0, spot[1] + sin(a) * spot[2] * 0.9))
			PropFx.face(st, ring, PropFx.paint("6FF0E4", 0.9)))
