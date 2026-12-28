extends "res://visuals/fx_kits/ferrite.gd"
## Meteor Golem (Ferrite): black space rock with hot pink crystal in it. His
## throw is a small meteor with its tail, the shield a coat of crystal, his
## slide a furrow ploughed by a landing, and Iron Slam a whole impact: pebbles
## rain in, then a crater of black slabs and crystal opens out to the rim.

const Wild := preload("res://visuals/wild_shapes.gd")
const PINK := ["8A1E78", "FF7ADC", "FFF0FC"]
const ASH := [Color("38323E"), Color("9A8CA4")]


## This kit names its own colors, so the skin's tones leave them alone.
static func _own() -> void:
	SkinKit.painting = null


static func _shard() -> ArrayMesh:
	return Wild.crystal_mesh("7A1E8E", "FFB4F0", 0.7)


## A lump of black rock 1 m across, a few crystals sticking out of it.
static func _lump(kind := 0) -> ArrayMesh:
	return PropFx.made("golem_lump_%d" % kind, func(st: SurfaceTool) -> void:
		Wild.rock(st, Vector3.ZERO, 0.5, 11 + kind * 5, Color("2C2834", 0))
		for i in 3:
			var a := i * 2.2 + kind
			var way := Vector3(cos(a), 0.5 - 0.6 * (i % 2), sin(a)).normalized()
			Wild.crystal(st, Transform3D(RiftFx.turned(way), way * 0.30), 0.34, 0.09, Color("8E2A9A", 0.4), Color("FFC0F4", 0.9)))


## A slab of black crust 1 m tall with a lit seam up its face.
static func _crust() -> ArrayMesh:
	return PropFx.made("golem_crust", func(st: SurfaceTool) -> void:
		var low := Color("26222C", 0)
		var high := Color("4A4454", 0)
		var o := [Vector2(-0.42, 0), Vector2(0.40, 0), Vector2(0.46, 0.5), Vector2(0.20, 1.0), Vector2(-0.12, 0.82), Vector2(-0.44, 0.55)]
		PropFx.sheet(st, PackedVector2Array(o), 0.30, high, Vector3.ZERO, low)
		var seam := [Vector2(-0.06, 0.02), Vector2(0.10, 0.3), Vector2(-0.04, 0.52), Vector2(0.14, 0.84)]
		for i in 3:
			var a: Vector2 = seam[i]
			var b: Vector2 = seam[i + 1]
			var n := (b - a).orthogonal().normalized() * 0.03
			PropFx.sheet(st, PackedVector2Array([a + n, b + n, b - n, a - n]), 0.33, Color("FF8AE4", 1.0)))


static func _dust(root: Node3D, count: int, r: float, size: float, out: float, up := 0.5, life := 0.7) -> void:
	PuffFx.burst(root, ASH[0], ASH[1], PuffFx.ring(count, r, size, out, up), life, 0.45)


static func _crystals(root: Node3D, pieces: Array, life: float) -> void:
	Wild.stand(root, _shard(), pieces, life, {"rough": 0.2}, 0.0, 0.1)


## Rock breaking up round `at`, pink light in the breaks.
static func _break(root: Node3D, at: Vector3, count: int, size: float, out: float, up: float) -> void:
	Wild.scatter(root, _lump(1), count, at, out, up, size, 0.9)
	Wild.scatter(root, _shard(), ceili(count * 0.6), at, out * 1.2, up * 1.1, size * 1.2, 0.8)


static func _ring_out(root: Node3D, r: float, y: float, life: float, width := 0.34, swell := Vector2(0.1, 1.0)) -> void:
	StrandFx.up(root, StrandFx.hoop(), PINK, [[Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3(0, y, 0)), 0.0, width]], life, {"swell": swell, "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"lodestone":
			Wild.stand(root, _crust(), Wild.ring(7, 0.8 * sc, Vector3.ONE * 0.6 * sc, 0.55), 0.55, {}, 0.0, 0.1)
			_break(root, Vector3(0, 0.5, 0), 7, 0.24 * sc, 2.2, 4.0)
			_dust(root, 8, 0.6 * sc, 0.75 * sc, 1.6)
		"polarity":
			_ring_out(root, 1.5 * sc, 1.0 * sc, 0.4)
			_crystals(root, Wild.ring(9, 1.0 * sc, Vector3(1.4, 0.8, 1.4) * sc, 0.55), 0.6)
		"rail":
			_dust(root, 8, 0.5 * sc, 0.8 * sc, 1.8)
			_crystals(root, Wild.ring(7, 0.7 * sc, Vector3(1.3, 0.6, 1.3) * sc, 0.7), 0.45)
		"iron_slam":
			# Every stone round him leaps up and hangs as he draws himself in.
			PropFx.play(root, _lump(2), 11, 0.6, 4.0 * sc, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / 11.0 + 3.0 * t
				var k := sin(clampf(t / 0.6, 0.0, 1.0) * PI)
				return Transform3D(Basis(Vector3(0.4, 1, RiseFx.odd(i)).normalized(), t * 7.0 + i) * Basis.from_scale(Vector3.ONE * (0.2 + 0.16 * RiseFx.odd(i * 3)) * sc * minf(1.0, k * 4.0)), Vector3(sin(a) * 1.3, 0.1 + (1.2 + 0.9 * RiseFx.odd(i * 5)) * k, cos(a) * 1.3) * sc))
			_crystals(root, Wild.ring(9, 0.85 * sc, Vector3(1.4, 0.9, 1.4) * sc, 0.4), 0.6)
		_:
			_crystals(root, Wild.ring(7, 0.85 * sc, Vector3(1.3, 0.6, 1.3) * sc, 0.3), 0.6)


## Polarity Shield: a coat of pink crystal, each one pointing out, held for as
## long as he slows whoever hits him.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	_own()
	if rec.ground != "polarity":
		return
	var sc := AbilityFx._scale(u)
	var coat := OrbitFx.wear(u, "PolarityShield", maxf(float(ev.get("dur", 3.0)), 0.3))
	coat.on_break = func(at: Node3D) -> void:
		_own()
		Wild.scatter(at, _shard(), 16, Vector3(0, 0.9 * sc, 0), 3.2, 2.8, 0.55 * sc, 0.7)
		_ring_out(at, 1.3 * sc, 0.9 * sc, 0.35, 0.2)
	PropFx.play(coat, _shard(), 24, 600.0, 3.0 * sc, func(i: int, t: float) -> Transform3D:
		var row := i % 3
		var a: float = TAU * (i / 3 + 0.33 * row) / 8.0 + [0.6, -0.6, 0.6][row] * t
		var k := 1.0 - pow(1.0 - clampf((t - 0.05 * row) / 0.22, 0.0, 1.0), 3.0)
		var r: float = lerpf(1.9, [0.86, 0.90, 0.62][row], k) * sc
		var lean: float = [1.45, 1.1, 0.6][row]
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3(1.1, 0.62, 1.1) * sc * maxf(k, 0.02) * (1.0 - 0.3 * maxf(cos(a), 0.0))), Vector3(sin(a) * r, [0.5, 1.1, 1.7][row] * sc, cos(a) * r)), {"rough": 0.2})
	StrandFx.up(coat, StrandFx.hoop(), PINK, [[Transform3D(Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3.ONE * 1.2 * sc), Vector3(0, 0.95 * sc, 0)), 0.1, 0.14]], 600.0,
		{"taper": 0.0, "beads": 3.0, "bead_speed": 1.4, "spin": 1.0})


## Slam winding up: pebbles streak down inside the circle, crystal buds show.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	_own()
	var r: float = area.radius
	var wait: float = maxf(area.delay, 0.1)
	var buds := Wild.ring(9, r * 0.36, Vector3.ONE * 0.45, 0.4, wait * 0.2) + Wild.ring(15, r * 0.82, Vector3.ONE * 0.36, 0.5, wait * 0.05)
	_crystals(tel, buds, wait + 0.1)
	PropFx.play(tel, _lump(1), 10, wait + 0.05, 7.0, func(i: int, t: float) -> Transform3D:
		var a := i * 2.4
		var far := r * (0.25 + 0.65 * RiseFx.odd(i * 3))
		var k := clampf((t - wait * 0.35 * RiseFx.odd(i)) / (wait * 0.6), 0.0, 1.0)
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		return Transform3D(Basis(Vector3(1, 0.3, 0.2).normalized(), t * 12.0 + i) * Basis.from_scale(Vector3.ONE * 0.3), Vector3(sin(a) * far + 1.2 * (1.0 - k), 4.5 * (1.0 - k), cos(a) * far)))


## The impact: a crater of black crust, crystal running out to the rim.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	_own()
	var r: float = area.radius
	Wild.stand(root, _crust(), Wild.ring(9, 1.5, Vector3.ONE * 1.25, 0.6), 0.85, {}, 0.0, 0.1)
	Wild.stand(root, _crust(), Wild.ring(15, r * 0.62, Vector3.ONE * 1.05, 0.7, 0.10), 0.8, {}, 0.0, 0.1)
	_crystals(root, Wild.ring(12, r * 0.40, Vector3(1.9, 1.5, 1.9), 0.55, 0.05), 0.65)
	_crystals(root, Wild.ring(20, r * 0.86, Vector3(1.6, 1.0, 1.6), 0.65, 0.2), 0.6)
	_break(root, Vector3(0, 0.5, 0), 14, 0.42, 5.5, 6.5)
	_ring_out(root, r * 0.94, 0.3, 0.5, 0.55)
	RayFx.light(root, PINK, [RayFx.column(Vector3(0, 0, -0.2), r * 0.45, r * 1.2)], 0.35, {"flow": -8.0, "tip": 0.9, "floor": r * 0.6, "power": 0.7})
	_dust(root, 14, 1.5, 2.0, r * 1.5, 0.8, 0.9)


## A meteor: a black lump with lit crystals, its pebbles, and the long tail.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	_own()
	PropFx.play(node, _lump(0), 1, 60.0, w * 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3(1, 0.35, 0.2).normalized(), t * 9.0) * Basis.from_scale(Vector3(1.25, 1.15, 1.35) * w * minf(1.0, 0.3 + t / 0.06)), Vector3.ZERO))
	PropFx.play(node, _lump(1), 6, 60.0, w * 3.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 6.0 + t * 7.0
		return Transform3D(Basis(Vector3(0.3, 1, 0.4).normalized(), t * 6.0 + i) * Basis.from_scale(Vector3.ONE * w * (0.22 + 0.12 * RiseFx.odd(i))), Vector3(cos(a) * w * 0.95, sin(a) * w * 0.7, -0.4 * w * (i % 3))))
	RayFx.light(node, PINK, [[Vector3(0, 0, 0.1), Vector3(0, 0, -3.0 * w - 1.0), w * 1.0, 0.0], [Vector3(0, 0, 0.1), Vector3(0, 0, -1.6 * w - 0.6), w * 0.5, 0.0]], 60.0, {"flow": 9.0, "tip": 0.9, "taper": 0.8, "foot": 0.05})
	TrackFx.shot(node, 1.0, func(root: Node3D, _way: Vector3, n: int) -> void:
		Wild.scatter(root, _lump(2) if n % 2 == 0 else _shard(), 2, Vector3(0, 0.8, 0), 0.8, 1.2, 0.2, 0.7), 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_own()
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	match rec.ground:
		"lodestone":
			_break(feet, Vector3(0, 1.0, 0) * sc, 11, 0.34, 3.2, 3.6)
			HandShots.burst(root, PINK, 7, 1.0 * sc, 0.2, 0.24, -1.0)
			_dust(feet, 8, 0.3, 0.8, 2.0, 0.8, 0.6)
		"iron_slam":
			# Only the magnetized are held: crystal closes over their feet.
			_crystals(feet, Wild.ring(9, 0.85 * sc, Vector3(1.7, 1.15, 1.7) * sc, -0.42), 1.05)
			_ring_out(feet, 1.4 * sc, 0.7 * sc, 0.35, 0.28, Vector2(1.0, 0.35))
		"rail":
			_break(feet, Vector3(0, 0.3, 0), 7, 0.26, 3.0, 3.0)


## Magnetized: shards snap onto their legs. Repel: crystal shoots off him.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	_own()
	var sc := AbilityFx._scale(target)
	match str(ev.get("pe", "")):
		"magnetized":
			PropFx.play(root, _shard(), 9, 0.5, 3.0, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / 9.0 + t
				var k := clampf(t / 0.14, 0.0, 1.0)
				return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -1.2) * Basis.from_scale(Vector3(0.7, 0.42, 0.7) * sc * PropFx.pop(t, 0.5, 0.05, 0.15)), Vector3(sin(a), 0, cos(a)) * lerpf(1.6, 0.62, k * k) * sc + Vector3(0, 0.35 + 0.3 * RiseFx.odd(i), 0) * sc))
			return true
		"repel":
			StrandFx.cord(u, target, 0.3, PINK, [], 0.34)
			var way: Vector3 = target.global_position - u.global_position
			way.y = 0.0
			var to := Vector3.FORWARD if way.is_zero_approx() else way.normalized()
			var from := -to * minf(way.length(), 1.6) + Vector3(0, 0.9, 0)
			PropFx.play(root, _shard(), 7, 0.35, 5.0, func(i: int, t: float) -> Transform3D:
				var d := to.rotated(Vector3.UP, 0.16 * (i - 3))
				return Transform3D(RiftFx.turned(d) * Basis.from_scale(Vector3(0.8, 0.5, 0.8) * PropFx.pop(t, 0.35, 0.04, 0.12)), from + d * 7.0 * t + Vector3(0, 0.1 * (i % 3), 0)))
			return true
	return false


## Rail Slide: he ploughs in like a landing, black crust thrown up on both
## sides and crystal left standing in the furrow.
func dash(u, rec: Dictionary) -> bool:
	_own()
	if rec.ground != "rail":
		return false
	TrackFx.dash(u, 0.6, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var face := Basis(Vector3.UP, atan2(way.x, way.z))
		var crusts := []
		var buds := []
		for s: float in [-1.0, 1.0]:
			crusts.append([Transform3D(Basis(way, 0.75 * -s) * face * Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(0.6, 0.45 + 0.2 * RiseFx.odd(n), 0.5)), side * 0.6 * s), 0.0])
			buds.append([Transform3D(Basis(way, 0.45 * -s) * Basis.from_scale(Vector3.ONE * (0.35 + 0.25 * RiseFx.odd(n * 3 + int(s)))), side * 0.34 * s - way * 0.2), 0.05])
		Wild.stand(root, _crust(), crusts, 0.75, {}, 0.0, 0.08)
		_crystals(root, buds, 0.7)
		RayFx.light(root, PINK, [[Vector3(0, 0.08, 0) - way * 0.4, way * 0.8, 0.3, 0.0]], 0.6, {"tip": 0.2, "taper": 0.2})
		PuffFx.burst(root, ASH[0], ASH[1], [[side * 0.4, side * 1.2 - way, 0.8, 0.0], [-side * 0.4, -side * 1.2 - way, 0.8, 0.03]], 0.6, 0.4)
		Wild.scatter(root, _lump(2), 2, Vector3(0, 0.3, 0), 1.6, 2.6, 0.18, 0.6))
	return true


# --------------------------------------------------------- leaving and dying

## He has shot up the way he came, pebbles and all (the model's own recall):
## crust stands where the deck cracked under him, and dust rolls out.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	RayFx.light(root, PINK, [RayFx.column(Vector3.ZERO, 0.9 * sc, 7.0)], 0.7, {"floor": 1.4 * sc, "flow": 9.0, "tip": 0.7})
	Wild.stand(root, _crust(), Wild.ring(9, 1.0 * sc, Vector3.ONE * 0.42 * sc, 0.8), 1.1, {}, 0.0, 0.1)
	_ring_out(root, 1.5 * sc, 0.12, 0.7, 0.28)
	_dust(root, 12, 0.7 * sc, 1.0 * sc, 2.4, 0.4, 0.9)
	return true


## Splinters as the crystal goes dark at 0.35 s, and dust when his weight comes
## down at 1.1. The rocks lie where they dropped (the model's own death), and
## the pebble that rolled out stays after them, still lit.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	var body := Wild.body(root)
	Wild.scatter(root, _shard(), 8, Vector3(0, 1.3, 0) * sc, 1.4, 1.4, 0.26 * sc, 0.7, 0.33)
	MomentKit.later(root, 1.1, func() -> void:
		_own()
		_dust(root, 11, 0.7 * sc, 0.8 * sc, 1.5, 0.3, 0.8))
	var at := [Vector3.ZERO]
	MomentKit.later(root, Wild.SETTLED, func() -> void:
		_own()
		at[0] = Wild.lies(root, body, func(m) -> Node3D: return m._pebbles[2], Transform3D(Basis.IDENTITY, Vector3(1.1, 0.07, 0.8) * sc)).origin
		_dust(root, 11, 0.6 * sc, 0.9 * sc, 1.0, 0.4, 0.9)
		_ring_out(root, 1.1 * sc, 0.1, 0.9, 0.14))
	MomentKit.later(root, Wild.GONE, func() -> void:
		_own()
		PropFx.play(root, _lump(0), 1, 1.15, 3.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis.from_scale(Vector3.ONE * 0.22 * sc * clampf((1.15 - t) / 0.3, 0.001, 1.0)), at[0])))
	return true
