extends "res://visuals/fx_kits/skins/rides.gd"
## Ski Lodge: powder snow for every blast, ski tracks where it goes, snowbanks
## where it lands and a warm window left on.

const SNOW := [Color("8FA6C6"), Color("FFFFFF")]
const COCOA := [Color("A8A09A"), Color("FAF2E8")]
const WARM := ["D87A10", "FFC25A", "FFF6DC"]
const SPOUT := ["8FB2DC", "E4F0FF", "FFFFFF"]
const BANK := Color("B9CCE6")
const WOOD := "8A5A34"
const WOOD_DARK := "5E3A20"
const CAP := "F4F8FF"


func cloud(_rec: Dictionary) -> Array:
	return SNOW


## Loose snow thrown up from `at`.
static func _clumps(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.17, ring := 0.0) -> void:
	TossFx.fling(root, RiseFx.boulder(), BANK, Color(CAP), count, at, {"out": out, "up": up, "size": size, "life": 0.8, "heat": 0.0, "ring": ring, "metal": 0.0})
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.3, 1.35, 1.45), "size": 0.07, "amount": count * 2, "life": 0.9, "pos": at, "ring": [0.0, maxf(ring, 0.2)],
		"dir": Vector3.UP, "spread": 60.0, "speed": up, "gravity": Vector3(0, -5, 0), "once": true})


static func _warm(root: Node3D, r: float, life := 0.5) -> void:
	OrbFx.hang(root, OrbFx.SUN, WARM, [[Vector3(0, 0.45, 0), 0.34 * r, 0.0]], life, {"reach": 2.8, "boil": 0.2})


## The mark of one ski, one unit long down +Z.
static func _groove() -> ArrayMesh:
	return PropFx.made("lodge_groove", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.02, 0), Vector3(0.30, 0.03, 1.0), _c("EAF2FF"))
		PropFx.box(st, Vector3(0, 0.03, 0), Vector3(0.15, 0.03, 0.98), _c("6F8DB8")))


## Ski tracks lying at `places` ([Transform3D, delay]).
static func _tracks(root: Node3D, places: Array, life: float) -> void:
	PropFx.play(root, _groove(), places.size(), life + 0.2, 9.0, func(i: int, t: float) -> Transform3D:
		var at: Transform3D = places[i][0]
		var on: float = t - places[i][1]
		if on <= 0.0 or on >= life:
			return PropFx.GONE
		var k := smoothstep(0.0, 0.1, on) * (1.0 - smoothstep(life - 0.25, life, on))
		at.basis = at.basis * Basis.from_scale(Vector3(maxf(k, 0.01), maxf(k, 0.01), 1.0))
		return at, {"rough": 0.9})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"trench":
			PuffFx.burst(root, SNOW[0], SNOW[1], PuffFx.ring(6, 0.7 * sc, 0.6, 1.8, 0.5), 0.6, 0.5)
		"pad_mark":
			PuffFx.burst(root, SNOW[0], SNOW[1], PuffFx.ring(8, 0.75 * sc, 0.5, 1.6, 0.6), 0.65, 0.5)
		"scorch":
			lift(root, sc, 1.0, rec)
		"clock":
			PuffFx.burst(root, COCOA[0], COCOA[1], PuffFx.ring(10, 0.8 * sc, 0.5, 2.0, 0.4), 0.7, 0.5)
			_warm(root, 1.4 * sc)
		_:
			guard(root, 1.3, sc, true, rec)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "pad_mark":
		return
	PuffFx.burst(root, SNOW[0], SNOW[1], PuffFx.ring(6, 0.25 * sc, 0.55, 2.0, 1.0), 0.5, 0.55)
	_clumps(root, 6, Vector3.ZERO, 2.6, 2.8, 0.13)


func trench(root: Node3D, half: float, far: float, _rec: Dictionary) -> void:
	# The snow goes out in a rush, and three pairs of skis go out under it.
	var puffs := []
	for s in spots(half, far, 5):
		var way: Vector3 = s[2]
		puffs.append([s[0] * 0.8 + Vector3(0, 0.35, 0), way * (3.6 + 2.0 * s[1]) + Vector3(0, 1.0, 0), 1.0 + 0.75 * s[1], 0.16 * s[1]])
	PuffFx.burst(root, SNOW[0], SNOW[1], puffs, 0.75, 0.55, {"dense": 0.3})
	FlameFx.light(root, SPOUT, [[Vector3(-0.3, 0.42, 0.7), 1.0, far * 0.62, 0.0, Vector3(-sin(half * 0.5), 0.05, cos(half * 0.5))], [Vector3(0, 0.42, 0.7), 1.1, far * 0.72, 0.0, Vector3(0, 0.05, 1).normalized()],
		[Vector3(0.3, 0.42, 0.7), 1.0, far * 0.62, 0.0, Vector3(sin(half * 0.5), 0.05, cos(half * 0.5))]], 0.4, Vector2.ZERO, false)
	var lines := []
	for i in 3:
		var a := (i - 1) * half * 0.58
		var way := Vector3(sin(a), 0, cos(a))
		var side := way.cross(Vector3.UP) * 0.16
		for k in 4:
			for s in [-1.0, 1.0]:
				lines.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.7, 1, far * 0.19)), way * far * (0.26 + 0.195 * k) + side * s), 0.05 + 0.05 * k])
	_tracks(root, lines, 1.1)
	_clumps(root, 14, Vector3(0, 0.2, far * 0.6), 2.4, 3.4, 0.2, far * 0.3)
	# A bank thrown up along the far edge.
	var bank := []
	for i in 7:
		var a := lerpf(-half, half, (i + 0.5) / 7.0)
		bank.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1.3, 0.34 + 0.18 * RiseFx.odd(i * 3), 0.8)), Vector3(sin(a), 0, cos(a)) * far * 0.93), 0.16])
	Deep.stand(root, _drift(), bank, 0.7, 0.14, 0.25, {"rough": 0.9})


func bed_floor(_rec: Dictionary) -> Array:
	return [Color(0.95, 0.97, 1.0, 0.75), Color(0.62, 0.72, 0.88, 0.55)]


func bed(node: Node3D, half: float, far: float, secs: float, _rec: Dictionary) -> void:
	# Small enough that both edges of the trench stay in sight.
	var piles := []
	for s in spots(half, far, 6, 2, 0.34):
		var odd := RiseFx.odd(piles.size() * 5)
		piles.append([Transform3D(Basis(Vector3.UP, odd * TAU) * Basis.from_scale(Vector3(0.55 + 0.25 * odd, 0.16 + 0.10 * odd, 0.45 + 0.2 * odd)), s[0]), 0.1 + 0.15 * s[1]])
	Deep.stand(node, _drift(), piles, secs, 0.2, 0.3, {"rough": 0.9})


func beat(node: Node3D, half: float, far: float, burns: bool, _rec: Dictionary) -> void:
	var puffs := []
	for s in spots(half, far, 4, 2, 0.32):
		puffs.append([s[0] + Vector3(0, 0.15, 0), s[2] * 1.6 + Vector3(0, 1.1 if burns else 0.4, 0), 0.95 if burns else 0.7, 0.08 * s[1]])
	PuffFx.burst(node, SNOW[0], SNOW[1], puffs, 0.7, 0.5 if burns else 0.32)


func stream(node: Node3D, nozzles: Array, high: float, size: float, secs: float, _rec: Dictionary) -> Array:
	var vents := []
	var core := []
	for at: Vector3 in nozzles:
		vents.append([at + Vector3(0, high, 0), Vector3(at.x * 0.6, -1.0, -1.5) * size, 0.75 * size, 0.0])
		core.append([at + Vector3(0, high, 0), 0.6 * size, 1.2 * size, 0.0, Vector3(0, -1, -0.65).normalized()])
	VentFx.open(node, SNOW[0], SNOW[1], vents, maxf(secs, 0.2), 0.5, 5)
	return [FlameFx.light(node, SPOUT, core, 60.0, Vector2.ZERO, false)]


## A white trail with two ski tracks in it.
func track(root: Node3D, way: Vector3, size: float, _n: int, _rec: Dictionary) -> void:
	var go := way.normalized()
	var side := go.cross(Vector3.UP) * 0.2
	var turn := Basis.looking_at(-go, Vector3.UP) * Basis.from_scale(Vector3(0.8, 1, way.length()))
	_tracks(root, [[Transform3D(turn, side + way * 0.5), 0.0], [Transform3D(turn, -side + way * 0.5), 0.0]], 1.0)
	PuffFx.burst(root, SNOW[0], SNOW[1], [[side * 2.0 + Vector3(0, 0.3, 0), side * 3.4 - way * 0.5 + Vector3(0, 0.6, 0), 0.85 * size, 0.0],
		[-side * 2.0 + way * 0.5 + Vector3(0, 0.3, 0), -side * 3.4 - way * 0.5 + Vector3(0, 0.6, 0), 0.8 * size, 0.03], [way * 0.3 + Vector3(0, 0.5, 0), Vector3(0, 0.7, 0), 0.7 * size, 0.05]], 0.9, 0.5)
	_clumps(root, 3, Vector3(0, 0.3, 0), 1.2, 1.8, 0.1)


func lift(root: Node3D, sc: float, big: float, _rec: Dictionary) -> void:
	var n := roundi(12 * sqrt(big))
	FlameFx.light(root, SPOUT, FlameFx.ring(3, 0.2 * sc, 0.95 * sc * big, 2.6 * sc * big) + FlameFx.ring(7, 0.6 * sc * big, 0.7 * sc, 1.3 * sc * big, 0.03), 0.5, Vector2.ZERO, false)
	PuffFx.burst(root, SNOW[0], SNOW[1], PuffFx.ring(n, 0.7 * sc * big, 1.35 * sc, 4.6 * big, 0.5, 0.03) + PuffFx.ring(n, 0.4 * sc * big, 1.15 * sc, 1.8 * big, 2.4, 0.08), 0.95, 0.55)
	_clumps(root, roundi(10 * big), Vector3(0, 0.3, 0), 3.2 * big, 4.6, 0.18)
	_warm(root, sc * big)


func coming(tel: Node3D, r: float, delay: float, _rec: Dictionary) -> void:
	var vents := []
	for i in 9:
		var a := TAU * i / 9.0
		var way := Vector3(cos(a), 0, sin(a))
		vents.append([way * r * 0.25 + Vector3(0, 0.15, 0), way * r * 0.5 + Vector3(0, 0.1, 0), 1.0, delay * 0.35 + 0.02 * i])
	VentFx.open(tel, SNOW[0], SNOW[1], vents, maxf(delay * 0.6, 0.2), 0.4, 5)


## It comes down in deep snow: a bank rolls out toward the edge and stands there.
func down(root: Node3D, r: float, big: bool, _rec: Dictionary) -> void:
	var tall := 1.45 if big else 1.0
	Deep.stand(root, berm("snow", "9DB6DC", "FFFFFF", 0.26 if big else 0.4), [[Transform3D(Basis.from_scale(Vector3(r * 0.80, 0.62 * tall, r * 0.80)), Vector3.ZERO), 0.05]], 1.1, 0.16, 0.35, {"rough": 0.9})
	PuffFx.burst(root, SNOW[0], SNOW[1], PuffFx.ring(22 if big else 12, r * 0.4, 1.35 * tall, r * 1.7, 0.7, 0.02) + PuffFx.ring(14 if big else 8, r * 0.25, 1.2 * tall, 1.6, 2.6 * tall, 0.05), 1.0, 0.55)
	FlameFx.light(root, SPOUT, FlameFx.ring(16 if big else 9, r * 0.6, 0.9 * tall, 1.5 * tall, 0.03), 0.5, Vector2.ZERO, false)
	_clumps(root, 22 if big else 11, Vector3(0, 0.2, 0), r * 1.1, 6.5 if big else 4.8, 0.24 if big else 0.18, r * 0.4)
	_warm(root, 2.2 if big else 1.4)


## Its fists are skis: a swipe of powder with two tracks in it.
func swung(root: Node3D, _rec: Dictionary, gap: float) -> bool:
	var reach := clampf(gap, 1.6, 3.0)
	E.chop(root, SPOUT, reach, 0.3, 1, -0.2)
	E.chop(root, SPOUT, reach, 0.3, 1, 0.2)
	var at := Vector3(0, 0.1, reach * 0.85)
	PuffFx.burst(root, SNOW[0], SNOW[1], PuffFx.ring(8, 0.3, 0.85, 2.4, 1.2, 0.04).map(func(p: Array) -> Array: return [p[0] + at, p[1], p[2], p[3]]), 0.55, 0.6)
	_clumps(root, 6, at, 2.2, 3.0, 0.14)
	return true


func fence_light(_rec: Dictionary) -> Array:
	return WARM


# ------------------------------------------------------------------- meshes

## A soft snowdrift, one unit wide and tall.
static func _drift() -> ArrayMesh:
	return PropFx.made("lodge_drift", func(st: SurfaceTool) -> void:
		var rows := []
		for i in 13:
			var k := i / 12.0
			rows.append([0.62 * (1.0 - k), 0.5 - 0.5 * cos(PI * k), Color(Color("BCD0EC").lerp(Color("FFFFFF"), smoothstep(0.0, 0.5, k)), 0.0)])
		PropFx.lathe(st, rows, 18))


## Two rails of round logs between posts, snow on top. Faces +Z.
func fence(_rec: Dictionary) -> ArrayMesh:
	return PropFx.made("lodge_fence", func(st: SurfaceTool) -> void:
		for x in [-0.28, 0.28]:
			rod(st, Vector3(x, 0, 0), Vector3(x, 0.60, 0), 0.055, 0.05, _c(WOOD_DARK))
			PropFx.box(st, Vector3(x, 0.63, 0), Vector3(0.15, 0.08, 0.15), _c(CAP), 0.6)
		for y in [0.22, 0.44]:
			rod(st, Vector3(-0.40, y, 0.05), Vector3(0.40, y, 0.05), 0.055, 0.055, _c(WOOD))
			PropFx.box(st, Vector3(0, y + 0.065, 0.05), Vector3(0.62, 0.05, 0.11), _c(CAP), 0.8))


## A round deck of logs under snow, with a window in the middle; crossed skis
## stand at its edge.
func pad_parts(_rec: Dictionary) -> Dictionary:
	return {"glow": Color(WARM[1]), "glow_r": 0.30, "glow_y": 0.10,
		"plate": PropFx.made("lodge_pad", func(st: SurfaceTool) -> void:
			PropFx.lathe(st, [[1.0, 0.0, _c(WOOD_DARK)], [1.0, 0.07, _c(CAP)], [0.94, 0.11, _c(CAP)], [0.80, 0.09, _c("D4E2F6")], [0.74, 0.08, _c(WOOD)], [0.0, 0.08, _c(WOOD)]], 28)
			# Planks, and the window's frame over the light.
			for i in 7:
				var x := (i - 3) * 0.2
				PropFx.box(st, Vector3(x, 0.085, 0), Vector3(0.17, 0.015, 2.0 * sqrt(maxf(0.52 - x * x, 0.01))), _c(WOOD if i % 2 == 0 else "9C6A40"))
			PropFx.lathe(st, [[0.38, 0.09, _c(WOOD_DARK)], [0.38, 0.14, _c(WOOD_DARK)], [0.31, 0.14, _c(WOOD_DARK)], [0.31, 0.09, _c(WOOD_DARK)]], 20)
			PropFx.box(st, Vector3(0, 0.125, 0), Vector3(0.05, 0.02, 0.62), _c(WOOD_DARK))
			PropFx.box(st, Vector3(0, 0.125, 0), Vector3(0.62, 0.02, 0.05), _c(WOOD_DARK))),
		"stand": PropFx.made("lodge_skis", func(st: SurfaceTool) -> void:
			PropFx.lathe(st, [[0.30, 0.0, _c("C6D8F0")], [0.22, 0.12, _c(CAP)], [0.0, 0.17, _c(CAP)]], 9)
			for s in [-1.0, 1.0]:
				var foot := Vector3(-0.2 * s, 0.05, 0.03 * s)
				var top := Vector3(0.2 * s, 0.98, 0.03 * s)
				var way := (top - foot).normalized()
				var side := way.cross(Vector3.BACK).normalized() * 0.062
				var deep := Vector3(0, 0, 0.02)
				var tip := top + way * 0.13
				var col := _c("E0A030" if s > 0.0 else "3E6E8E")
				faced(st, [foot - side + deep, foot + side + deep, top + side + deep, tip + deep, top - side + deep], col)
				faced(st, [top - side - deep, tip - deep, top + side - deep, foot + side - deep, foot - side - deep], col)
				faced(st, [foot + side + deep, foot + side - deep, top + side - deep, top + side + deep], col.darkened(0.3))
				faced(st, [foot - side - deep, foot - side + deep, top - side + deep, top - side - deep], col.darkened(0.3))
				var mid := foot.lerp(top, 0.6)
				PropFx.box(st, mid, Vector3(0.12, 0.07, 0.07), _c("F4F0E4")))}


## Lift posts with a lantern on each.
func count_parts(_rec: Dictionary) -> Dictionary:
	return {"lamp": Color(WARM[1]), "at": Vector3(0, 0.98, 0), "r": 0.12, "burns": SPOUT,
		"post": PropFx.made("lodge_post", func(st: SurfaceTool) -> void:
			PropFx.lathe(st, [[0.30, 0.0, _c("C6D8F0")], [0.22, 0.12, _c(CAP)], [0.0, 0.17, _c(CAP)]], 9)
			rod(st, Vector3(0, 0, 0), Vector3(0, 0.80, 0), 0.07, 0.055, _c(WOOD))
			PropFx.box(st, Vector3(0, 0.82, 0), Vector3(0.24, 0.05, 0.24), _c(WOOD_DARK))
			for x in [-0.1, 0.1]:
				for z in [-0.1, 0.1]:
					PropFx.box(st, Vector3(x, 0.98, z), Vector3(0.03, 0.28, 0.03), _c(WOOD_DARK))
			PropFx.box(st, Vector3(0, 1.17, 0), Vector3(0.34, 0.10, 0.34), _c(CAP), 0.4))}
