extends "res://visuals/fx_kits/glass.gd"
## Midnight Masquerade: every knife is a playing card with a razor's edge.
## Slipstream is a swirl of the cape that drops empty, Shatter bursts the mask
## into gold diamonds that fly back together, and Thousand Edges fans out the
## whole deck. Reach, width and timing are the Voyager's own.

const IVORY := "F2E9DA"
const GOLD := "E3B04B"
const WINE := "8E1C48"
const INK := "1C1822"
const GILT := ["B8801E", "FFD27A", "FFF6DC"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"slipstream":
			_swirl(root, sc)
		"shatterpoint":
			_diamonds(root, 8, Vector3(0, 1.2, 0) * sc, 1.6, 2.6, 0.16 * sc, 0.6)
		"thousand_edges":
			# The deck riffles up around the hand before it is thrown.
			PropFx.play(root, _card(1), 14, 0.7, 4.0, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / 14.0 + t * 5.0
				var up := PropFx.pop(t - 0.012 * i, 0.62, 0.1, 0.12)
				var way := Vector3(cos(a), 0, sin(a))
				return Transform3D(Basis(Vector3.UP, -a + PI * 0.5) * Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(Vector3.ONE * 0.55 * sc * up), (way * 0.95 + Vector3(0, 0.45 + 1.3 * t + 0.12 * sin(i * 2.0), 0)) * sc))
			StrokeFx.sweep(root, GILT, 4.2, 0.4, [[StrokeFx.at(Vector3(0, 1.0, 0) * sc, 1.5 * sc, 0.0, 0.15), 0.0]], 0.4)
		_:
			StrokeFx.sweep(root, GILT, 2.6, 0.4, [[StrokeFx.at(Vector3(0, 1.0, 0) * sc, 0.95 * sc, 0.6, 0.3), 0.0]], 0.3)


## Shatter: the mask hangs over the spot, trembling, and gold diamonds stand
## up under it. It hangs behind her head: in front, the game would draw her
## through it as hidden.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var wait := maxf(area.delay, 0.1)
	PropFx.play(tel, _mask(), 1, wait + 0.05, 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, 0.06 * sin(t * 60.0)) * Basis.from_scale(Vector3.ONE * 1.5 * PropFx.pop(t, wait + 0.2, 0.08)), Vector3(0, 3.0, -0.9)), {"metal": 0.0, "glow": 1.2})


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	# Out to the real edge of the burst, a breath, and back into one mask.
	PropFx.play(root, _diamond(), 34, 0.95, r + 3.0, func(i: int, t: float) -> Transform3D:
		var a := i * 2.39996
		var far := r * 0.96 * sqrt((i + 0.6) / 34.0)
		var out := 1.0 - pow(1.0 - clampf(t / 0.24, 0.0, 1.0), 3.0)
		var back := smoothstep(0.52, 0.92, t)
		var go := out * (1.0 - back)
		var high := 0.35 + 1.4 * RiseFx.odd(i * 3) * sin(PI * clampf(t / 0.6, 0.0, 1.0)) + 1.3 * back
		var big := (0.30 + 0.20 * RiseFx.odd(i * 5)) * (1.0 - smoothstep(0.88, 0.95, t))
		return Transform3D(Basis(Vector3(RiseFx.odd(i) - 0.5, 1, 0.3).normalized(), t * (9.0 + 6.0 * RiseFx.odd(i * 7)) + a) * Basis.from_scale(Vector3.ONE * big), Vector3(cos(a) * far * go, high, sin(a) * far * go)), {"metal": 0.5, "rough": 0.3, "glow": 1.2})
	PropFx.play(root, _mask(), 1, 1.35, 4.0, func(_i: int, t: float) -> Transform3D:
		var up := PropFx.pop(t - 0.86, 0.48, 0.1, 0.2)
		return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3.ONE * 1.35 * up), Vector3(0, 2.9 + 0.5 * maxf(t - 0.86, 0.0), -0.9)), {"metal": 0.0, "glow": 1.2})
	StrokeFx.sweep(root, GILT, 5.6, 0.22, [[StrokeFx.at(Vector3(0, 0.55, 0), r * 0.92), 0.02], [StrokeFx.at(Vector3(0, 1.0, 0), r * 0.7, 2.0, 0.0, true), 0.05]], 0.45)
	_diamonds(root, 14, Vector3(0, 0.8, 0), 4.4, 4.6, 0.2, 0.8)


## Slipstream: at every step a turn of the cape is left standing. It holds its
## shape for a moment, and then there is nobody in it.
func dash(u, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(u)
	TrackFx.dash(u, 1.15, func(root: Node3D, way: Vector3, n: int) -> void:
		var face := atan2(way.x, way.z)
		PropFx.play(root, _drape(), 1, 0.62, 3.0, func(_i: int, t: float) -> Transform3D:
			var drop := smoothstep(0.24, 0.62, t)
			var up := clampf(t / 0.06, 0.0, 1.0)
			return Transform3D(Basis(Vector3.UP, face + t * 5.0 * (1.0 if n % 2 == 0 else -1.0)) * Basis.from_scale(Vector3(0.62 + 0.5 * drop, maxf(1.55 * (1.0 - drop * 0.97), 0.02), 0.62 + 0.5 * drop) * sc * up * (1.0 - smoothstep(0.55, 0.62, t))), Vector3.ZERO))
		_diamonds(root, 3, Vector3(0, 0.9, 0) * sc, 1.4, 1.8, 0.13 * sc, 0.5), 0.95)
	var f := AbilityFx.Follow.new()
	f.target = u
	f.offset = Vector3(0, 0.95 * sc, 0)
	f.until_not_dashing = true
	f.max_time = 1.5
	f.face_motion = true
	f.linger = 0.1
	if AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		RayFx.light(f, GILT, [[Vector3(0.28, 0.25, 0) * sc, Vector3(0, 0, -2.0), 0.24, 0.0], [Vector3(-0.28, 0.1, 0) * sc, Vector3(0, 0, -2.0), 0.24, 0.0]],
			60.0, {"flow": 12.0, "tip": 0.8, "taper": 0.8, "foot": 0.05})
	return true


## One card, flat and spinning, its edges lit; or a deck fanned out as wide as
## the ability.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	if rec.shape == "edge_storm":
		_deck(node, w)
		return
	PropFx.play(node, _card(0), 1, 60.0, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, 0.35 + 0.1 * sin(t * 8.0)) * Basis(Vector3.UP, t * 22.0) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * w * 1.75), Vector3(0, 0, 0)))
	RayFx.light(node, GILT, [[Vector3(w * 0.3, 0, w * 0.1), Vector3(0, 0, -2.6), w * 0.45, 0.0], [Vector3(-w * 0.3, 0, w * 0.1), Vector3(0, 0, -2.6), w * 0.45, 0.0]], 60.0, {"flow": 10.0, "tip": 0.8, "taper": 0.8, "foot": 0.08})
	TrackFx.shot(node, 1.6, func(root: Node3D, _way: Vector3, _n: int) -> void:
		_diamonds(root, 2, Vector3(0, 1.0, 0), 0.8, 0.8, 0.12, 0.5), 0.7)


func _deck(node: Node3D, w: float) -> void:
	var count := clampi(int(w * 9.0), 16, 26)
	for kind in 2:
		var mine := (count + 1 - kind) / 2
		PropFx.play(node, _card(kind), mine, 60.0, w + 2.5, func(k: int, t: float) -> Transform3D:
			var i := k * 2 + kind
			var u := ((i + 0.5) / count - 0.5) * 2.0
			# Fanned like a hand of cards: the middle leads, the ends lag.
			var spread := clampf(t / 0.12, 0.25, 1.0)
			var at := Vector3(u * w * 0.47 * spread, 0.14 * sin(t * 9.0 + i) + 0.3 * (RiseFx.odd(i * 5) - 0.4), -absf(u) * 0.8 - 0.35 * (i % 3) * 0.5)
			var turn := Basis(Vector3.UP, u * 0.65 * spread) * Basis(Vector3.BACK, 0.35 * sin(t * 12.0 + i * 1.7)) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.35)
			return Transform3D(turn * Basis.from_scale(Vector3.ONE * (0.72 + 0.16 * RiseFx.odd(i * 3))), at))
	var tails := []
	for i in 7:
		var u := (i / 6.0 - 0.5) * 2.0
		tails.append([Vector3(u * w * 0.45, 0, -absf(u) * 0.8), Vector3(0, 0, -2.2), 0.22, 0.0])
	RayFx.light(node, GILT, tails, 60.0, {"flow": 12.0, "tip": 0.85, "taper": 0.8, "foot": 0.05})
	# Cards stick in the deck along both sides of its path.
	TrackFx.shot(node, 1.15, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var face := atan2(way.x, way.z)
		PropFx.play(root, _card(n % 2), 2, 0.75, w + 1.0, func(i: int, t: float) -> Transform3D:
			var s := -1.0 if i == 0 else 1.0
			var shake := 0.16 * sin(t * 45.0) * exp(-t * 9.0)
			return Transform3D(Basis(Vector3.UP, face + 0.6 * RiseFx.odd(n + i)) * Basis(Vector3.BACK, 0.35 * s + shake) * Basis.from_scale(Vector3.ONE * 0.52 * PropFx.pop(t, 0.72, 0.05, 0.18)), side * s * w * 0.42 * (0.7 + 0.3 * RiseFx.odd(n * 3 + i)) + Vector3(0, 0.22, 0))), 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground == "shatterpoint":
		_diamonds(root, 5, Vector3.ZERO, 2.4, 2.4, 0.16 * sc, 0.6, -0.95 * sc)
		return
	var many := 7 if rec.ground == "thousand_edges" else 3
	PropFx.play(root, _card(0), many, 0.7, 4.0, func(i: int, t: float) -> Transform3D:
		var at := PropFx.thrown(i, many, t, Vector3(0, 0.95, 0) * sc, 2.6, 2.6, 0.42 * sc, 0.65)
		at.origin.y -= 0.95 * sc
		return at)
	StrokeFx.sweep(root, GILT, 2.2, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.1), 1.4 * sc, 0.6), 0.0], [StrokeFx.across(Vector3(0, 0, 0.1), 1.2 * sc, 2.3, true), 0.05]], 0.35, {"cover": 0.4})
	_diamonds(root, 5, Vector3.ZERO, 3.0, 2.8, 0.15 * sc, 0.6, -0.95 * sc)


## Refraction: the hit turns over a winning hand. Three cards fan out of it,
## and a gold ray goes back to Glass.
func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	var away: Vector3 = target.global_position - u.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else Vector3.RIGHT
	PropFx.play(root, _card(0), 3, 0.7, 4.0, func(i: int, t: float) -> Transform3D:
		var open := smoothstep(0.0, 0.16, t)
		var up := PropFx.pop(t, 0.7, 0.08, 0.18)
		return Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, (1 - i) * 0.45 * open) * Basis.from_scale(Vector3.ONE * 0.5 * sc * up), (Vector3((i - 1) * 0.30 * open, 0.75 + 0.3 * t - 0.06 * absf(i - 1), 0.02 * i) - away * 0.75 + Vector3(0, 0, 0.45)) * sc))
	RayFx.light(root, GILT, [[Vector3(0, 1.05, 0) * sc - away * 1.3 * sc, away * 1.35 * sc, 0.2 * sc, 0.0]], 0.35, {"boil": 0.2, "tip": 0.05})
	_diamonds(root, 6, Vector3(0, 1.05, 0) * sc, 2.6, 2.8, 0.15 * sc, 0.65)
	return true


## The cape thrown round once, on the spot she leaves.
func _swirl(root: Node3D, sc: float) -> void:
	PropFx.play(root, _drape(), 1, 0.75, 3.0, func(_i: int, t: float) -> Transform3D:
		var drop := smoothstep(0.30, 0.75, t)
		var up := clampf(t / 0.06, 0.0, 1.0)
		return Transform3D(Basis(Vector3.UP, t * 9.0 * (1.0 - 0.5 * t)) * Basis.from_scale(Vector3(0.8 + 0.6 * drop, maxf(1.8 * (1.0 - drop * 0.97), 0.02), 0.8 + 0.6 * drop) * sc * up * (1.0 - smoothstep(0.68, 0.75, t))), Vector3.ZERO))


func _diamonds(root: Node3D, count: int, at: Vector3, out: float, up: float, size: float, life: float, floor_ := 0.0) -> void:
	PropFx.play(root, _diamond(), count, life, 5.0, func(i: int, t: float) -> Transform3D:
		var it := PropFx.thrown(i, count, t, at - Vector3(0, floor_, 0), out, up, size, life)
		it.origin.y += floor_
		return it, {"metal": 0.5, "rough": 0.3})


# ----------------------------------------------------------------- shapes

const HEART := [[0.0, -0.5], [0.24, -0.22], [0.44, 0.06], [0.46, 0.28], [0.34, 0.44], [0.16, 0.44], [0.0, 0.26], [-0.16, 0.44], [-0.34, 0.44], [-0.46, 0.28], [-0.44, 0.06], [-0.24, -0.22]]
const SPADE := [[0.13, -0.5], [0.05, -0.2], [0.22, -0.27], [0.42, -0.18], [0.43, 0.02], [0.24, 0.24], [0.0, 0.5], [-0.24, 0.24], [-0.43, 0.02], [-0.42, -0.18], [-0.22, -0.27], [-0.05, -0.2], [-0.13, -0.5]]


static func _outline(points: Array, big: float, at := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in points:
		out.append(at + Vector2(p[0], p[1]) * big)
	return out


## A card standing in X and Y, one unit tall, its face at +Z: a heart or a spade.
static func _card(kind: int) -> ArrayMesh:
	return PropFx.made("masquerade_card_%d" % kind, func(st: SurfaceTool) -> void:
		var edge := PropFx.paint("FFE2A0", 1.0)
		var red := kind == 0
		PropFx.sheet(st, _outline([[-0.32, -0.5], [0.32, -0.5], [0.36, -0.46], [0.36, 0.46], [0.32, 0.5], [-0.32, 0.5], [-0.36, 0.46], [-0.36, -0.46]], 1.0), 0.022, PropFx.paint(IVORY, 0.12), Vector3.ZERO, edge)
		var mark := PropFx.paint(WINE if red else INK)
		var shape: Array = HEART if red else SPADE
		PropFx.sheet(st, _outline(shape, 0.46), 0.008, mark, Vector3(0, 0, 0.012))
		for s in [-1.0, 1.0]:
			PropFx.sheet(st, _outline(shape, 0.15 * s, Vector2(-0.24 * s, 0.36 * s)), 0.008, mark, Vector3(0, 0, 0.012))
		PropFx.sheet(st, _outline([[-0.29, -0.43], [0.29, -0.43], [0.29, 0.43], [-0.29, 0.43]], 1.0), 0.006, PropFx.paint(INK), Vector3(0, 0, -0.012))
		PropFx.sheet(st, _outline([[0, -0.36], [0.23, 0], [0, 0.36], [-0.23, 0]], 1.0), 0.010, PropFx.paint(GOLD, 0.2), Vector3(0, 0, -0.014)))


## A cut gold diamond, one unit tall.
static func _diamond() -> ArrayMesh:
	return PropFx.made("masquerade_diamond", func(st: SurfaceTool) -> void:
		var ring := [Vector3(0.32, 0, 0), Vector3(0, 0.5, 0), Vector3(-0.32, 0, 0), Vector3(0, -0.5, 0)]
		for s in [1.0, -1.0]:
			var top := Vector3(0, 0, 0.13 * s)
			for i in 4:
				var a: Vector3 = ring[i]
				var b: Vector3 = ring[(i + 1) % 4]
				PropFx.face(st, [top, b, a] if s > 0.0 else [top, a, b], PropFx.paint(GOLD if i % 2 else "FFD98A", 0.25)))


## The gold half mask, one unit wide, facing +Z.
static func _mask() -> ArrayMesh:
	return PropFx.made("masquerade_mask", func(st: SurfaceTool) -> void:
		var gold := PropFx.paint(GOLD, 0.15)
		var pale := PropFx.paint("FFE3A0", 0.4)
		var at := func(x: float, y: float, lift := 0.0) -> Vector3:
			var nose := 0.10 * exp(-pow(x / 0.08, 2.0)) * smoothstep(0.16, -0.1, y)
			return Vector3(x, y, 0.22 - 0.85 * x * x + nose + lift)
		var top := func(x: float) -> float: return 0.17 + 0.17 * smoothstep(0.18, 0.5, absf(x)) - 0.04 * exp(-pow(x / 0.05, 2.0))
		var low := func(x: float) -> float: return -0.10 - 0.13 * exp(-pow(x / 0.09, 2.0)) - 0.06 * exp(-pow((absf(x) - 0.28) / 0.1, 2.0)) + 0.14 * smoothstep(0.3, 0.5, absf(x))
		for i in 20:
			var x0 := lerpf(-0.5, 0.5, i / 20.0)
			var x1 := lerpf(-0.5, 0.5, (i + 1) / 20.0)
			for j in 4:
				var v := func(x: float, k: float) -> Vector3: return at.call(x, lerpf(low.call(x), top.call(x), k / 4.0))
				PropFx.face(st, [v.call(x0, j + 1), v.call(x1, j + 1), v.call(x1, j), v.call(x0, j)], gold)
			for f: Callable in [top, low]:
				PropFx.face(st, [at.call(x0, f.call(x0) + 0.014, 0.012), at.call(x1, f.call(x1) + 0.014, 0.012), at.call(x1, f.call(x1) - 0.014, 0.012), at.call(x0, f.call(x0) - 0.014, 0.012)], pale)
		for s in [-1.0, 1.0]:
			var eye := [[0.09, 0.04], [0.18, 0.11], [0.30, 0.13], [0.39, 0.14], [0.32, 0.05], [0.20, 0.01]].map(func(p: Array) -> Vector3: return at.call(p[0] * s, p[1], 0.014))
			if s < 0.0:
				eye.reverse()
			PropFx.face(st, eye, PropFx.paint("140E16"))
		var stone := [Vector3(0, 0.20, 0.27), Vector3(0.035, 0.13, 0.27), Vector3(0, 0.06, 0.29), Vector3(-0.035, 0.13, 0.27)]
		PropFx.face(st, stone, PropFx.paint(WINE, 0.5)))


## The cape with nobody in it: cloth wound one and a quarter turns, one unit
## tall and wide at the foot, gold inside and along the hem.
static func _drape() -> ArrayMesh:
	return PropFx.made("masquerade_drape", func(st: SurfaceTool) -> void:
		var n := 44
		var rows := 5
		var at := func(i: int, j: int, off := 0.0) -> Vector3:
			var k := float(i) / n
			var y := float(j) / rows
			var a := k * TAU * 1.2
			var r := lerpf(0.98, 0.34, pow(y, 0.75)) * lerpf(1.0, 0.62, k) + 0.05 * cos(k * 70.0) * (1.0 - y) + off
			return Vector3(cos(a) * r, y * lerpf(1.0, 0.82, k), sin(a) * r)
		for i in n:
			for j in rows:
				var shade := 0.72 + 0.28 * cos(float(i) / n * 70.0)
				var red := Color(WINE) * shade
				red.a = 0.06
				PropFx.face(st, [at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1), at.call(i, j + 1)], red)
				PropFx.face(st, [at.call(i, j + 1, -0.02), at.call(i + 1, j + 1, -0.02), at.call(i + 1, j, -0.02), at.call(i, j, -0.02)], PropFx.paint("B98A34"))
			PropFx.face(st, [at.call(i, 0, 0.02) + Vector3(0, 0.05, 0), at.call(i + 1, 0, 0.02) + Vector3(0, 0.05, 0), at.call(i + 1, 0, 0.02), at.call(i, 0, 0.02)], PropFx.paint("FFD98A", 0.5)))
