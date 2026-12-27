extends "res://visuals/fx_kits/skins/rides.gd"
## Turtle Island: every launch is a blowhole and every landing a crown of
## water. Shells and wet sand lie where it has been.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const Water := preload("res://visuals/fx_kits/skins/deep_water.gd")
const WATER := [Color("16808C"), Color("6FDCD0"), Color("FFFFFF")]
const JET := ["23959C", "A6F0E4", "FFFFFF"]
const SPRAY := [Color("7CC4C4"), Color("F4FFFC")]
const SAND := "E8CF9C"
const SAND_DARK := "B9945C"
const SHELLS := ["F6C9A8", "FFF0DA", "F0B27C"]
const WOOD := "8E6B48"


func cloud(_rec: Dictionary) -> Array:
	return SPRAY


func fence_light(_rec: Dictionary) -> Array:
	return JET


## Half a scallop in one of three colors, one unit tall, its ribs up.
static func _shell(k := 0) -> ArrayMesh:
	return Deep.painted("turtle_shell_%d" % k, Sea.scallop(), Color(SHELLS[k]).darkened(0.35), Color(SHELLS[k]), 0.1)


static func _shells(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.26, delay := 0.0) -> void:
	for k in 3:
		Deep.toss(root, _shell(k), maxi(count / 3, 1), at, out * (0.8 + 0.2 * k), up * (1.1 - 0.1 * k), size, 0.9, delay)


## Wet sand in a ring: it is pushed out and slumps.
static func _sand(root: Node3D, r: float, tall: float, life: float, delay := 0.0) -> void:
	Deep.stand(root, berm("sand", SAND_DARK, "F6E3B8", 0.24 if r > 2.5 else 0.36), [[Transform3D(Basis.from_scale(Vector3(r, tall, r)), Vector3.ZERO), delay]], life, 0.14, 0.4, {"rough": 0.95})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"trench":
			Sea.splash(root, WATER, Vector3(0, 0.4, 0.5) * sc, 0.9 * sc, 14)
			PuffFx.burst(root, SPRAY[0], SPRAY[1], PuffFx.ring(6, 0.7 * sc, 0.55, 1.8, 0.4), 0.55, 0.4)
		"pad_mark":
			Sea.splash(root, WATER, Vector3(0, 0.3, 0), 0.8 * sc, 12)
			Sea.bubbles(root, WATER[1], 14, 1.0 * sc, 1.4, 0.9)
		"scorch":
			lift(root, sc, 1.0, rec)
		"clock":
			# Shallow water comes up round its feet.
			Sea.pool(root, WATER, 2.0 * sc, 1.3, {"thick": 0.55, "spread": 0.35})
			Sea.bubbles(root, WATER[1], 20, 1.5 * sc, 1.8, 1.0)
		_:
			guard(root, 1.3, sc, true, rec)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "pad_mark":
		return
	Sea.splash(root, WATER, Vector3.ZERO, 0.85 * sc, 14)
	JetFx.burst(root, JET, JetFx.ring(4, 0.3 * sc, 0.3, 0.9 * sc).map(func(j: Array) -> Array:
		j[0] -= Vector3(0, 0.6, 0)
		return j), 0.45)


## Three breakers roll out from under the shell, each wider than the last.
func trench(root: Node3D, half: float, far: float, _rec: Dictionary) -> void:
	for i in 3:
		var w := Sea.curl(root, WATER, 0.01, 0.01)
		var from := far * (0.16 + 0.10 * i)
		var to := far * (0.58 + 0.17 * i)
		var wide := func(z: float) -> float: return 1.9 * z * sin(half)
		var tall := 0.95 + 0.12 * i
		w.life = 0.75
		w.position = Vector3(0, 0, from)
		var tw := w.create_tween()
		tw.tween_interval(0.09 * (2 - i) + 0.001)
		tw.tween_property(w, "scale", Vector3(wide.call(from) + 0.6, tall, tall * 0.95), 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(w, "position", Vector3(0, 0, to), 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(w, "scale", Vector3(wide.call(to), tall * 1.05, tall), 0.3)
		tw.tween_property(w, "scale", Vector3(wide.call(to), 0.02, tall * 0.7), 0.16).set_ease(Tween.EASE_IN)
	var puffs := []
	for s in spots(half, far, 5):
		puffs.append([s[0] * 0.85 + Vector3(0, 0.3, 0), s[2] * (2.6 + 1.6 * s[1]) + Vector3(0, 1.0, 0), 0.7 + 0.5 * s[1], 0.05 + 0.22 * s[1]])
	PuffFx.burst(root, SPRAY[0], SPRAY[1], puffs, 0.6, 0.34, {"dense": 0.2})
	for i in 5:
		var a := lerpf(-half, half, (i + 0.5) / 5.0) * 0.9
		Sea.splash(root, WATER, Vector3(sin(a), 0.03, cos(a)) * far * 0.86, 0.75, 8, 0.3)
	_shells(root, 9, Vector3(0, 0.3, far * 0.45), 2.6, 3.0, 0.26, 0.1)


func bed_floor(_rec: Dictionary) -> Array:
	return [Color(0.36, 0.86, 0.82, 0.62), Color(0.10, 0.48, 0.54, 0.55)]


func bed(node: Node3D, half: float, far: float, secs: float, _rec: Dictionary) -> void:
	var left := []
	for s in spots(half, far, 3, 1, 0.42):
		var odd := RiseFx.odd(left.size() * 7)
		left.append([Transform3D(Basis(Vector3.UP, odd * TAU) * Basis(Vector3.RIGHT, -1.0) * Basis.from_scale(Vector3.ONE * (0.36 + 0.12 * odd)), s[0] + Vector3(0, 0.05, 0)), 0.15 + 0.1 * s[1]])
	Deep.stand(node, _shell(0), left, secs, 0.15, 0.3)
	Sea.bubbles(node, WATER[1], 16, far * 0.35, 0.9, 1.0).position = Vector3(0, 0, far * 0.55)


## Small waterspouts all over it, taller on the beats that hurt.
func beat(node: Node3D, half: float, far: float, burns: bool, _rec: Dictionary) -> void:
	var jets := []
	for s in spots(half, far, 4, 2, 0.32):
		var odd := RiseFx.odd(jets.size() * 3)
		jets.append([s[0], 0.42, (1.25 if burns else 0.6) * (0.75 + 0.5 * odd), 0.12 * odd, Vector3(0, 1, 0)])
	JetFx.burst(node, JET, jets, 0.55)
	if burns:
		var puffs := jets.map(func(j: Array) -> Array: return [j[0] + Vector3(0, 0.3, 0), Vector3(0, 1.0, 0), 0.6, 0.1 + float(j[3])])
		PuffFx.burst(node, SPRAY[0], SPRAY[1], puffs, 0.5, 0.3)


func stream(node: Node3D, nozzles: Array, high: float, size: float, secs: float, _rec: Dictionary) -> Array:
	var core := []
	var vents := []
	for at: Vector3 in nozzles:
		core.append([at + Vector3(0, high, 0), 0.7 * size, 1.5 * size, 0.0, Vector3(0, -1, -0.6).normalized()])
		vents.append([at + Vector3(0, high - 0.2, 0), Vector3(at.x * 0.6, -0.8, -1.3) * size, 0.55 * size, 0.03])
	VentFx.open(node, SPRAY[0], SPRAY[1], vents, maxf(secs, 0.2), 0.35, 4)
	return [FlameFx.light(node, JET, core, 60.0, Vector2.ZERO, false)]


## Puddles, drops and bubbles.
func track(root: Node3D, way: Vector3, size: float, n: int, _rec: Dictionary) -> void:
	Sea.pool(root, WATER, 0.75 * size, 0.95, {"thick": 0.5, "spread": 0.2})
	Sea.splash(root, WATER, Vector3(0, 0.25, 0), 0.6 * size, 8)
	Sea.bubbles(root, WATER[1], 6, 0.5, 1.1, 0.8, 0.13)
	if n % 3 == 0:
		Deep.toss(root, _shell(n % 2), 1, way * 0.4 + Vector3(0, 0.4, 0), 0.8, 2.2, 0.26, 0.8)


func lift(root: Node3D, sc: float, big: float, _rec: Dictionary) -> void:
	Sea.pool(root, WATER, 1.5 * sc * big, 0.95, {"thick": 0.55, "spread": 0.3})
	JetFx.burst(root, JET, JetFx.ring(3, 0.22 * sc, 0.62 * sc * big, 3.0 * sc * big, 0.0, 0.03) + JetFx.ring(7, 0.75 * sc * big, 0.4 * sc, 1.6 * sc * big, 0.03, 0.35), 0.65)
	Sea.splash(root, WATER, Vector3(0, 0.5, 0), 1.25 * sc * big, 20)
	PuffFx.burst(root, SPRAY[0], SPRAY[1], PuffFx.ring(roundi(10 * big), 0.7 * sc * big, 1.0 * sc, 3.6 * big, 0.5, 0.03), 0.7, 0.36)
	_sand(root, 1.05 * sc * big, 0.32 * sc, 0.8, 0.02)
	_shells(root, 6, Vector3(0, 0.3, 0), 2.4 * big, 4.2, 0.24)


func coming(tel: Node3D, r: float, delay: float, _rec: Dictionary) -> void:
	var pool := Sea.pool(tel, WATER, 0.1, delay + 0.1, {"thick": 0.5})
	pool.create_tween().tween_property(pool, "scale", Vector3(r * 0.8, 1, r * 0.8), maxf(delay * 0.9, 0.05)).set_ease(Tween.EASE_IN)
	Sea.bubbles(tel, WATER[1], 20, r * 0.7, 1.2, maxf(delay, 0.3))


## The crown: the water is thrown up all round at once and curls over outward.
func down(root: Node3D, r: float, big: bool, _rec: Dictionary) -> void:
	var tall := 1.5 if big else 1.0
	Sea.pool(root, WATER, r * 0.95, 1.4, {"thick": 0.6, "spread": 0.25})
	JetFx.burst(root, JET, JetFx.ring(16 if big else 10, r * 0.62, 0.6 * tall, 1.9 * tall, 0.02, 0.42) + JetFx.ring(5, r * 0.2, 0.55 * tall, 1.5 * tall, 0.1, 0.05), 0.7)
	Water.breakers(root, WATER, 9 if big else 7, r * 0.55, r * 0.62, 0.85 * tall, 0.8, 0.05)
	for i in 6:
		var a := TAU * i / 6.0
		Sea.splash(root, WATER, Vector3(sin(a), 0.1, cos(a)) * r * 0.6, 0.85 * tall, 8, 0.04)
	PuffFx.burst(root, SPRAY[0], SPRAY[1], PuffFx.ring(16 if big else 10, r * 0.5, 1.05 * tall, r * 1.2, 0.8, 0.04), 0.75, 0.34)
	_sand(root, r * 0.80, 0.4 * tall, 1.25, 0.12)
	_shells(root, 15 if big else 9, Vector3(0, 0.4, 0), r * 1.1, 5.4 if big else 4.2, 0.32 if big else 0.27)


## A flipper comes down: one small wave over whoever is in reach.
func swung(root: Node3D, _rec: Dictionary, gap: float) -> bool:
	var reach := clampf(gap, 1.6, 3.0)
	E.chop(root, JET, reach, 0.32, 2)
	Sea.splash(root, WATER, Vector3(0, 0.1, reach * 0.85), 1.1, 16, 0.04)
	JetFx.burst(root, JET, JetFx.ring(6, 0.5, 0.4, 1.2, 0.04, 0.4).map(func(j: Array) -> Array:
		j[0] += Vector3(0, -0.45, reach * 0.85)
		return j), 0.4)
	Deep.toss(root, _shell(0), 1, Vector3(0, 0.3, reach), 1.4, 2.8, 0.26, 0.7, 0.05)
	return true


# ------------------------------------------------- recall and death

## The island is under and the water has just closed: rings run in to where it
## was, one last spout, and bubbles.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	StrandFx.up(root, StrandFx.hoop(), JET, [[Transform3D(Basis.from_scale(Vector3(2.0, 1, 2.0) * sc), Vector3(0, 0.08, 0)), 0.0, 0.26], [Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3(0, 0.1, 0)), 0.1, 0.2]], 0.45, {"swell": Vector2(1.0, 0.15), "taper": 0.0})
	Sea.pool(root, WATER, 1.3 * sc, 1.2, {"thick": 0.5, "spread": 0.35})
	Sea.bubbles(root, WATER[1], 18, 0.8 * sc, 1.6, 1.1)
	MomentKit.later(root, 0.32, func() -> void:
		JetFx.burst(root, JET, JetFx.ring(3, 0.12 * sc, 0.5 * sc, 2.2 * sc, 0.0, 0.02), 0.6)
		Sea.splash(root, WATER, Vector3(0, 0.3, 0), 1.0 * sc, 16)
		_shells(root, 3, Vector3(0, 0.3, 0), 1.0, 3.6, 0.24))
	return true


## The island settles until 1.47 s: sand is pushed out from under it all the
## way down, water runs off, and with the weight comes one long breath.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var low := Color(SAND_DARK)
	var high := Color("F6E3B8")
	PuffFx.burst(root, low, high, PuffFx.ring(9, 0.8 * sc, 0.75 * sc, 1.3, 0.25, 0.3), 1.0, 0.5, {"dense": 0.25})
	_sand(root, 1.4 * sc, 0.19 * sc, 1.7, 0.55)
	MomentKit.later(root, 0.55, func() -> void:
		Sea.pool(root, WATER, 1.7 * sc, 1.7, {"thick": 0.45, "spread": 0.3})
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			Sea.splash(root, WATER, Vector3(sin(a), 0.1, cos(a)) * 1.0 * sc, 0.55 * sc, 7))
	MomentKit.later(root, 0.95, func() -> void:
		PuffFx.burst(root, low, high, PuffFx.ring(14, 1.0 * sc, 1.0 * sc, 2.4, 0.4), 1.0, 0.5, {"dense": 0.3})
		Deep.toss(root, _shell(1), 5, Vector3(0, 0.2, 0), 2.0 * sc, 2.4, 0.26, 0.9))
	# The breath: spray that rises slowly and thins out over it.
	MomentKit.later(root, 1.15, func() -> void:
		PuffFx.burst(root, SPRAY[0], SPRAY[1], PuffFx.ring(7, 0.35 * sc, 0.8 * sc, 0.5, 1.7), 1.5, 0.3, {"dense": 0.15})
		Sea.bubbles(root, WATER[1], 16, 0.9 * sc, 2.2 * sc, 1.3))
	return true


# ------------------------------------------------------------------- meshes

## Scallops standing up out of the sand.
func fence(_rec: Dictionary) -> ArrayMesh:
	return PropFx.made("turtle_fence", func(st: SurfaceTool) -> void:
		_scallop(st, Transform3D(Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3(0.78, 0.66, 0.6)), Vector3(0, 0.02, 0)), SHELLS[0], SHELLS[1])
		for x in [-0.26, 0.26]:
			_scallop(st, Transform3D(Basis(Vector3.RIGHT, 0.05) * Basis.from_scale(Vector3(0.40, 0.32, 0.4)), Vector3(x, 0.01, 0.12)), SHELLS[2], SHELLS[1]))


## Ribs fanning up from a small foot, front and back.
static func _scallop(st: SurfaceTool, at: Transform3D, low: String, high: String) -> void:
	var n := 9
	var edge := func(i: int) -> Array:
		var a := lerpf(-1.12, 1.12, i / float(n))
		var far := 0.92 + 0.08 * cos(a * 1.3)
		var bow := 0.16 * cos(a)
		return [Vector3(sin(a * 0.8) * 0.13, 0.05, 0.02), Vector3(sin(a) * 0.36, 0.52 * cos(a * 0.75) + 0.04, 0.10 + bow), Vector3(sin(a) * 0.56, far * cos(a * 0.62), bow)]
	for i in n:
		var a: Array = edge.call(i)
		var b: Array = edge.call(i + 1)
		var col := _c(low if i % 2 == 0 else high)
		for k in 2:
			# A ridge down the middle of each rib.
			var ridge0: Vector3 = (a[k] + b[k]) * 0.5 + Vector3(0, 0, 0.035)
			var ridge1: Vector3 = (a[k + 1] + b[k + 1]) * 0.5 + Vector3(0, 0.02 * k, 0.035)
			for v: Array in [[a[k], ridge0, ridge1, a[k + 1]], [ridge0, b[k], b[k + 1], ridge1]]:
				faced(st, v.map(func(p: Vector3) -> Vector3: return at * p), col)
			faced(st, [b[k], a[k], a[k + 1], b[k + 1]].map(func(p: Vector3) -> Vector3: return at * p), _c(low).darkened(0.12))


## A ring of sand with a pool in it, scallops lying round the rim and four big
## ones standing guard.
func pad_parts(_rec: Dictionary) -> Dictionary:
	return {"glow": Color("5CD8CC"), "glow_r": 0.50, "glow_y": 0.085,
		"plate": PropFx.made("turtle_pad", func(st: SurfaceTool) -> void:
			PropFx.lathe(st, [[1.0, 0.0, _c(SAND_DARK)], [0.95, 0.08, _c("D2B178")], [0.82, 0.16, _c(SAND)], [0.64, 0.15, _c(SAND)], [0.54, 0.07, _c(SAND_DARK)], [0.0, 0.06, _c("1B7F88")]], 32)
			for i in 12:
				var a := TAU * i / 12.0
				var way := Vector3(sin(a), 0, cos(a))
				_scallop(st, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 1.15) * Basis.from_scale(Vector3(0.24, 0.24, 0.24)), way * 0.66 + Vector3(0, 0.17, 0)), SHELLS[i % 2 * 2], SHELLS[1])),
		"stand": PropFx.made("turtle_stand", func(st: SurfaceTool) -> void:
			PropFx.lathe(st, [[0.34, 0.0, _c("D2B178")], [0.24, 0.10, _c(SAND)], [0.0, 0.14, _c(SAND)]], 9)
			_scallop(st, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3(0.74, 0.74, 0.7)), Vector3(0, 0.04, 0)), SHELLS[0], SHELLS[1]))}


## Driftwood with an open shell on top and a pearl of light in it.
func count_parts(_rec: Dictionary) -> Dictionary:
	return {"lamp": Color("C8FFF0"), "at": Vector3(0, 1.0, 0), "r": 0.13, "burns": JET,
		"post": PropFx.made("turtle_post", func(st: SurfaceTool) -> void:
			PropFx.lathe(st, [[0.30, 0.0, _c("D2B178")], [0.20, 0.09, _c(SAND)], [0.0, 0.12, _c(SAND)]], 9)
			rod(st, Vector3(0.05, 0, 0), Vector3(-0.03, 0.45, 0.02), 0.085, 0.07, _c(WOOD), 7)
			rod(st, Vector3(-0.03, 0.43, 0.02), Vector3(0.0, 0.88, 0), 0.07, 0.05, _c("A58460"), 7)
			rod(st, Vector3(-0.02, 0.50, 0.02), Vector3(0.17, 0.68, 0.03), 0.035, 0.02, _c(WOOD), 6)
			_scallop(st, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.1) * Basis.from_scale(Vector3(0.42, 0.42, 0.42)), Vector3(0, 0.84, 0.10)), SHELLS[0], SHELLS[1])
			_scallop(st, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 1.35) * Basis.from_scale(Vector3(0.36, 0.36, 0.36)), Vector3(0, 0.86, 0.12)), SHELLS[2], SHELLS[1]))}
