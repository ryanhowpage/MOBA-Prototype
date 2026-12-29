extends RefCounted
## Sails, masts, heavy chain, iron filings, whales and lamp beams for the High
## Tide Flagships' effects (sea.gd has the water). Presentation only.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const Wild := preload("res://visuals/wild_shapes.gd")


## The form of the skin that recipe `rec` is drawn for, 1 to 3.
static func form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


## The turn that points +Z along `way` on the deck.
static func toward(way: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(way.x, way.z))


# ---------------------------------------------------------- sails and ships

## A square sail one unit tall on its yard, full of wind toward +Z, for
## GrowFx.up() with "soft". COLOR.r is lit along its edges.
static func sail() -> ArrayMesh:
	return RiseFx._made("harbor:sail", func(st: SurfaceTool) -> void:
		var at := func(u: float, v: float) -> Vector3:
			var foot := 0.05 * cos(u * PI * 3.0) * (1.0 - v)
			return Vector3(u * lerpf(0.52, 0.42, v), v + foot, 0.26 * sin(PI * clampf(v * 0.85 + 0.05, 0.0, 1.0)) * (1.0 - 0.55 * u * u))
		var paint := func(u: float, v: float) -> Color:
			var seam := 1.0 - smoothstep(0.0, 0.10, absf(fposmod(u * 2.0 + 0.5, 1.0) - 0.5))
			return Color(clampf(0.30 + 0.35 * seam + 0.6 * smoothstep(0.82, 1.0, maxf(absf(u), v)), 0.0, 1.0), absf(u), 0)
		GrowFx._patch(st, 12, 8, at, paint))


## A ship's mast about 3.4 m tall with two sails, for the ghost shader.
static func mast() -> ArrayMesh:
	return RiseFx._made("harbor:mast", func(st: SurfaceTool) -> void:
		Sea._timber(st, Transform3D(Basis.IDENTITY, Vector3(0, 1.7, 0)), Vector3(0.13, 3.4, 0.13))
		Sea._timber(st, Transform3D(Basis.IDENTITY, Vector3(0, 2.75, 0)), Vector3(0.34, 0.12, 0.34))
		for k in 2:
			var top := 3.15 - 1.35 * k
			var wide := 0.72 + 0.22 * k
			var tall := 1.0 + 0.1 * k
			Sea._timber(st, Transform3D(Basis.IDENTITY, Vector3(0, top, 0.08)), Vector3(wide * 2.15, 0.08, 0.08))
			var at := func(u: float, v: float) -> Vector3:
				return Vector3(u * wide * (0.92 + 0.10 * v), top - v * tall - 0.08 * cos(u * PI) * v, 0.10 + 0.34 * sin(PI * clampf(v * 0.85 + 0.05, 0.0, 1.0)) * (1.0 - 0.5 * u * u))
			var paint := func(u: float, v: float) -> Color:
				return Color(maxf(0.35, smoothstep(0.80, 1.0, maxf(absf(u), v))), 0, 0)
			GrowFx._patch(st, 8, 6, at, paint)
		# Its pennant.
		for c: Array in [[0.0, 0.0], [0.62, 0.10], [0.0, 0.26]]:
			st.set_normal(Vector3.BACK)
			st.set_color(Color(1, 0, 0))
			st.add_vertex(Vector3(0.06 + c[0], 3.38 - c[1], 0.0)))


## Raises `mesh` out of the deck at `at`, lets it stand, and sinks it again.
static func ghost(root: Node3D, mesh: Mesh, at: Transform3D, body: Color, light: Color, life: float, deep := 1.4, solid := 0.34) -> Node3D:
	var hull := Node3D.new()
	root.add_child(hull)
	Sea._timed(hull, mesh, Sea.GHOST, life, {"body": body, "light": light, "solid": solid})
	hull.transform = at
	_surface(hull, at.origin.y, deep, life)
	return hull


static func _surface(hull: Node3D, y: float, deep: float, life: float) -> void:
	hull.position.y = y - deep
	var tw := hull.create_tween()
	tw.tween_property(hull, "position:y", y, minf(0.35, life * 0.3)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(life * 0.4)
	tw.tween_property(hull, "position:y", y - deep * 0.7, life * 0.3).set_ease(Tween.EASE_IN)


# ------------------------------------------------------------------- chains

## A heavy studded link one unit long along +Z.
static func link(low := "3C4654", high := "8C9CB0") -> ArrayMesh:
	return PropFx.made("harbor_link_" + low, func(st: SurfaceTool) -> void:
		const AROUND := 14
		const SIDES := 6
		var on := func(i: int, k: int) -> Array:
			var a := TAU * i / AROUND
			var b := TAU * k / SIDES
			var way := Vector3(cos(a), 0, sin(a))
			var n := way * cos(b) + Vector3.UP * sin(b)
			return [Vector3(way.x * 0.24, 0, way.z * 0.40) + n * 0.105, n]
		for i in AROUND:
			for k in SIDES:
				for c: Array in [[i, k], [i + 1, k + 1], [i + 1, k], [i, k], [i, k + 1], [i + 1, k + 1]]:
					var p: Array = on.call(c[0], c[1])
					st.set_normal(p[1])
					st.set_color(Color(low).lerp(Color(high), 0.5 + 0.5 * p[1].y))
					st.add_vertex(p[0])
		PropFx.box(st, Vector3.ZERO, Vector3(0.40, 0.11, 0.11), Color(low)))


## A chain through `pts`, laid one link after another in `run` seconds. It
## drops away at the end of `life`. `lift` is how high each link falls from.
static func chain(root: Node3D, pts: Array, life: float, size: float, run := 0.2, lift := 0.4, low := "3C4654", high := "8C9CB0") -> PropFx.Props:
	var step := size * 0.62
	var spots := []
	var need := 0.0
	var far := 1.0
	for i in range(1, pts.size()):
		var way: Vector3 = pts[i] - pts[i - 1]
		var span := way.length()
		far = maxf(far, (pts[i] as Vector3).length())
		while span > 0.001 and need <= span and spots.size() < 90:
			spots.append([pts[i - 1] + way * (need / span), way / span])
			need += step
		need -= span
	var n := maxi(spots.size(), 1)
	return PropFx.play(root, link(low, high), spots.size(), life, far + 1.0, func(i: int, t: float) -> Transform3D:
		var own := t - run * i / n
		if own <= 0.0:
			return PropFx.GONE
		var way: Vector3 = spots[i][1]
		var side := way.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
		var face := Basis(side, way.cross(side) * -1.0, way).orthonormalized() * Basis(Vector3.BACK, PI * 0.5 * (i % 2) + 0.35)
		var down := 1.0 - clampf(own / 0.10, 0.0, 1.0)
		return Transform3D(face * Basis.from_scale(Vector3.ONE * size * clampf((life - t) / 0.18, 0.01, 1.0)), spots[i][0] + Vector3(0, lift * down * down, 0)),
		{"rough": 0.35, "metal": 0.5})


## A ring of chain round a body that swings in from `from` times its width.
static func hoop(root: Node3D, r: float, y: float, size: float, life: float, spin := 2.0, from := 1.6, tilt := 0.0, low := "3C4654", high := "8C9CB0") -> PropFx.Props:
	var n := maxi(int(TAU * r / (size * 0.64)), 6)
	return PropFx.play(root, link(low, high), n, life, maxf(r * from, y) + 1.0, func(i: int, t: float) -> Transform3D:
		var k := 1.0 - pow(1.0 - clampf(t / 0.22, 0.0, 1.0), 2.0)
		var a := TAU * i / n + spin * t
		var here := Vector3(sin(a), 0, cos(a)) * r * lerpf(from, 1.0, k)
		here.y = y + tilt * sin(a)
		var s := size * lerpf(from, 1.0, k) * clampf(t / 0.08, 0.01, 1.0) * clampf((life - t) / 0.15, 0.01, 1.0)
		return Transform3D(Basis(Vector3.UP, a + PI * 0.5) * Basis(Vector3.BACK, PI * 0.5 * (i % 2) + 0.35) * Basis.from_scale(Vector3.ONE * s), here),
		{"rough": 0.35, "metal": 0.5})


## Four-pointed stars thrown up like spray.
static func stars(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.24, opts := {}) -> void:
	TossFx.fling(root, MomentKit.mesh("star"), Color("8CC4FF"), Color("E4F4FF"), count, at,
		{"out": out, "up": up, "size": size, "life": 0.95, "heat": 1.0, "metal": 0.0, "gravity": 8.0}.merged(opts, true))


# ------------------------------------------------------------- iron filings

## A spike of black iron filings one unit tall, its needle worn bright.
static func spike() -> ArrayMesh:
	return PropFx.made("harbor_spike", func(st: SurfaceTool) -> void:
		var black := Color("14171D")
		var gray := Color("3A424E")
		PropFx.lathe(st, [[0.30, 0.0, black], [0.17, 0.16, black], [0.095, 0.42, black], [0.045, 0.72, gray], [0.0, 1.0, Color("D6E2EA", 0.12)]], 7)
		for i in 4:
			var a := TAU * (i + 0.3) / 4.0
			var foot := Vector3(cos(a), 0, sin(a)) * 0.24
			var tip := foot * 1.9 + Vector3(0, 0.34 + 0.1 * (i % 2), 0)
			Wild.stem(st, [foot, tip], 0.085, 0.006, black, Color("8A98A6"), 5))


## Filings that stand up in spikes and lie down again: each of `spots` is
## [where, height, delay, seconds up, lean outward].
static func bristle(root: Node3D, spots: Array, life: float) -> PropFx.Props:
	var far := 1.0
	for s: Array in spots:
		far = maxf(far, (s[0] as Vector3).length())
	return PropFx.play(root, spike(), spots.size(), life, far + 2.5, func(i: int, t: float) -> Transform3D:
		var s: Array = spots[i]
		var own: float = (t - s[2]) / s[3]
		if own <= 0.0 or own >= 1.0:
			return PropFx.GONE
		var tall: float = s[1] * smoothstep(0.0, 0.22, own) * (1.0 - smoothstep(0.62, 1.0, own))
		tall *= 1.0 + 0.10 * sin(t * 31.0 + i * 2.1)
		var out: Vector3 = (s[0] as Vector3) * Vector3(1, 0, 1)
		var axis := Vector3.UP.cross(out.normalized()) if out.length() > 0.05 else Vector3.RIGHT
		var way := Basis(axis.normalized(), s[4] * (0.5 + 0.8 * own)) * Basis(Vector3.UP, i * 1.7)
		var wide: float = s[1] * 0.46 * smoothstep(0.0, 0.12, own) * (1.0 - smoothstep(0.85, 1.0, own))
		return Transform3D(way * Basis.from_scale(Vector3(maxf(wide, 0.01), maxf(tall, 0.01), maxf(wide, 0.01))), s[0]),
		{"rough": 0.32, "metal": 0.55, "glow": 1.2})


## A wave of them that runs from `r0` to `r1` in `run` seconds.
static func tide(root: Node3D, r0: float, r1: float, tall: float, run: float, up := 0.4, lean := 0.5, delay := 0.0, wide := TAU, turn := 0.0) -> void:
	var spots := []
	var rows := clampi(int(absf(r1 - r0) / 0.55) + 1, 2, 9)
	for j in rows:
		var k := float(j) / (rows - 1)
		var r := lerpf(r0, r1, k)
		var n := clampi(int(r * wide / 0.62), 3, 34)
		for i in n:
			var odd := RiseFx.odd(i * 7 + j * 13)
			var a := turn + (TAU * (i + 0.5 * (j % 2)) / n if wide >= TAU - 0.01 else wide * ((i + 0.5) / n - 0.5)) + 0.12 * (odd - 0.5)
			var near := maxf(cos(a), 0.0)
			var here := Vector3(sin(a), 0, cos(a)) * r * (0.97 + 0.05 * odd)
			spots.append([here, tall * (0.65 + 0.5 * odd) * (1.0 - 0.3 * near), delay + run * k + 0.03 * odd, up, lean])
	bristle(root, spots, delay + run + up + 0.1)


## A sea lord's trident two units tall, standing on its foot.
static func trident(low := "8A6A24", high := "F0CE72") -> ArrayMesh:
	return PropFx.made("harbor_trident_" + low, func(st: SurfaceTool) -> void:
		var a := Color(low)
		var b := Color(high)
		Wild.stem(st, [Vector3.ZERO, Vector3(0, 0.7, 0), Vector3(0, 1.4, 0)], 0.045, 0.05, a, b, 8)
		PropFx.lathe(st, [[0.05, 1.28, a], [0.12, 1.34, b], [0.12, 1.40, b], [0.05, 1.46, a]], 10)
		for s: float in [-1.0, 1.0]:
			Wild.stem(st, [Vector3(0, 1.38, 0), Vector3(0.20 * s, 1.40, 0), Vector3(0.28 * s, 1.52, 0), Vector3(0.28 * s, 1.74, 0)], 0.045, 0.04, a, b, 6)
		for x: float in [-0.28, 0.0, 0.28]:
			var up := 0.10 if x == 0.0 else 0.0
			Wild.stem(st, [Vector3(x, 1.40 + up, 0), Vector3(x, 1.74 + up, 0)], 0.04, 0.04, a, b, 6)
			PropFx.sheet(st, PackedVector2Array([Vector2(x - 0.10, 1.70 + up), Vector2(x, 1.76 + up), Vector2(x + 0.10, 1.70 + up), Vector2(x, 2.0 + up)]), 0.05, b))


# ------------------------------------------------------------------- whales

## A whale about 1 m long, nose toward +Z. The pearl one is Free Whale's.
static func whale(pearl := false) -> ArrayMesh:
	return PropFx.made("harbor_whale_%s" % pearl, func(st: SurfaceTool) -> void:
		var back := Color("DDEFF2", 0.12) if pearl else Color("33729C")
		var belly := Color("FFFFFF", 0.2) if pearl else Color("E2EAE4")
		var brass := Color("E9C468", 0.15) if pearl else Color("C99A40")
		# From the tail stock to the blunt head: [z, half height, half width, middle].
		var rows := [[-0.42, 0.018, 0.016, 0.03], [-0.30, 0.045, 0.040, 0.02], [-0.12, 0.100, 0.100, 0.0], [0.08, 0.140, 0.140, 0.0], [0.26, 0.140, 0.138, 0.0], [0.40, 0.112, 0.112, 0.005], [0.48, 0.066, 0.070, 0.01], [0.50, 0.0, 0.0, 0.01]]
		var at := func(u: float, v: float) -> Vector3:
			var f := v * (rows.size() - 1)
			var k := mini(int(f), rows.size() - 2)
			var m := f - k
			var a := u * TAU
			return Vector3(sin(a) * lerpf(rows[k][2], rows[k + 1][2], m), cos(a) * lerpf(rows[k][1], rows[k + 1][1], m) + lerpf(rows[k][3], rows[k + 1][3], m), lerpf(rows[k][0], rows[k + 1][0], m))
		var col := func(u: float, v: float) -> Color:
			if absf(v - 0.43) < 0.03 or absf(v - 0.62) < 0.03:
				return brass
			return belly if absf(u - 0.5) < 0.24 else back
		Wild.grid(st, at, 20, 21, col)
		for s: float in [-1.0, 1.0]:
			# Flukes, and a long fin.
			Wild.grid(st, func(u: float, v: float) -> Vector3: return Vector3(s * 0.27 * u, 0.03 + 0.05 * u * u, -0.40 - 0.16 * u + (v - 0.5) * 0.17 * (1.0 - u * 0.85)), 6, 3, func(_u: float, _v: float) -> Color: return back)
			Wild.grid(st, func(u: float, v: float) -> Vector3: return Vector3(s * (0.10 + 0.26 * u), -0.05 - 0.07 * u, 0.20 - 0.12 * u + (v - 0.5) * 0.12 * (1.0 - 0.8 * u)), 6, 3, func(_u: float, _v: float) -> Color: return back)
			PropFx.box(st, Vector3(0.115 * s, 0.01, 0.36), Vector3(0.03, 0.03, 0.03), Color("FFE9A8", 1.0)))


## A whale's tail standing up out of the water, two units tall and as wide,
## its flat side to +Z.
static func tail(pearl := false) -> ArrayMesh:
	return PropFx.made("harbor_tail_%s" % pearl, func(st: SurfaceTool) -> void:
		var back := Color("DDEFF2", 0.12) if pearl else Color("33729C")
		var pale := Color("FFFFFF", 0.25) if pearl else Color("DCE6E2")
		var brass := Color("E9C468", 0.2) if pearl else Color("C99A40")
		PropFx.lathe(st, [[0.34, 0.0, back], [0.24, 0.5, back], [0.155, 0.9, brass], [0.15, 1.0, back], [0.11, 1.35, back], [0.05, 1.5, back]], 14)
		for s: float in [-1.0, 1.0]:
			var at := func(u: float, v: float) -> Vector3:
				# Out to the tip, swept back, with a notch in the middle.
				var lead := Vector2(0.95 * u, 1.22 + 0.62 * u - 0.30 * u * u * u)
				var rear := Vector2(0.95 * u, 1.50 + 0.42 * u - 0.10 * sin(PI * u) - 0.02 * u)
				var p := lead.lerp(rear, v)
				return Vector3(p.x * s, p.y, 0.10 * sin(PI * v) * (1.0 - u) + 0.10 * u * u)
			Wild.grid(st, at, 10, 4, func(_u: float, v: float) -> Color: return pale if v > 0.75 else back, func(_u: float, _v: float) -> Color: return pale))


## Brings a tail up at `at` (facing `way`), holds it and slams it down at
## `slam` seconds.
static func slap(root: Node3D, at: Vector3, way: Vector3, size: float, slam: float, pearl := false) -> void:
	var face := toward(way)
	PropFx.play(root, tail(pearl), 1, slam + 0.5, size * 2.5 + 1.0, func(_i: int, t: float) -> Transform3D:
		var up := smoothstep(0.0, slam * 0.6, t)
		var down := smoothstep(slam - 0.12, slam, t)
		var sink := smoothstep(slam + 0.05, slam + 0.5, t)
		return Transform3D(face * Basis(Vector3.RIGHT, -0.35 * up * (1.0 - down) + 1.25 * down) * Basis.from_scale(Vector3.ONE * size * lerpf(0.5, 1.0, up)), at + Vector3(0, -1.6 * size * (1.0 - up) - 1.0 * size * sink, 0)),
		{"rough": 0.3, "metal": 0.2})


## A whale that swims from angle `from` over `turn` radians of a circle `r`
## wide, rising and diving `hops` times.
static func swim(root: Node3D, r: float, size: float, life: float, from: float, turn: float, y: float, hop: float, hops := 1.0, pearl := false) -> PropFx.Props:
	return PropFx.play(root, whale(pearl), 1, life, r + size + 1.0, func(_i: int, t: float) -> Transform3D:
		var u := t / life
		var at := func(k: float) -> Vector3:
			var a := from + turn * k
			return Vector3(sin(a) * r, y + hop * sin(PI * fposmod(k * hops, 1.0) if k < 1.0 else PI), cos(a) * r)
		var here: Vector3 = at.call(u)
		var way: Vector3 = (at.call(minf(u + 0.01, 0.999)) - at.call(maxf(u - 0.01, 0.0))).normalized()
		var side := Vector3.UP.cross(way).normalized()
		var roll := Basis(way, -0.25 * signf(turn))
		return Transform3D(roll * Basis(side, way.cross(side), way) * Basis(Vector3.RIGHT, 0.10 * sin(t * 9.0)) * Basis.from_scale(Vector3.ONE * size * clampf(minf(u / 0.12, (1.0 - u) / 0.12), 0.01, 1.0)), here),
		{"rough": 0.3, "metal": 0.2})


# -------------------------------------------------------------- lamp beams

## Turns whatever hangs on it.
class Turning extends Node3D:
	var speed := 2.0

	func _process(delta: float) -> void:
		rotation.y += speed * delta


## Lighthouse beams `far` long from height `y`, opening to `wide`, that sweep
## round at `speed` radians a second. `count` of them, evenly spaced.
static func beams(root: Node3D, colors: Array, count: int, y: float, far: float, wide: float, speed: float, life: float, from := 0.0) -> RayFx.Rays:
	var turning := Turning.new()
	turning.speed = speed
	turning.rotation.y = from
	turning.position.y = y
	root.add_child(turning)
	var rays := []
	for i in count:
		var a := TAU * i / count
		var way := Vector3(sin(a), 0, cos(a))
		rays.append([way * 0.12, way * far + Vector3(0, -0.22 * y, 0), wide, 0.0])
	return RayFx.light(turning, colors, rays, life, {"foot": 0.0, "tip": 0.55, "throat": 0.16, "open_by": 1.0, "boil": 0.15, "flow": 1.5})


## A lighthouse lens standing at `at` and facing `way`: rings inside rings.
static func lens(root: Node3D, colors: Array, at: Vector3, way: Vector3, r: float, life: float, rings := 4, delay := 0.0, swell := Vector2(0.2, 1.0)) -> void:
	var face := Basis(Quaternion(Vector3.UP, way.normalized())) if absf(way.normalized().y) < 0.99 else Basis.IDENTITY
	var out := []
	for i in rings:
		out.append([Transform3D(face * Basis.from_scale(Vector3.ONE * r * (1.0 - float(i) / rings * 0.86)), at + way.normalized() * 0.05 * i), delay + 0.025 * i, 0.13 - 0.015 * i])
	StrandFx.up(root, StrandFx.hoop(), colors, out, life, {"swell": swell, "taper": 0.0})


## Sea mist rolling out low in a ring, lit from inside.
static func mist(root: Node3D, low: Color, high: Color, r: float, size: float, life := 1.0, thick := 0.32, out := 1.2, count := 9, delay := 0.0) -> void:
	PuffFx.burst(root, low, high, PuffFx.ring(count + 6, r, size * 1.45, out, 0.25, delay), life, thick * 0.8, {"dense": 0.15, "rise": 0.12, "grow": 1.6, "glow": 0.25})
