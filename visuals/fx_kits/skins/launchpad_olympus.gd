extends "res://visuals/fx_kits/skins/rides.gd"
## Olympus, which grows with its forms: dust and olive leaves off a hill altar,
## then bronze fire and laurel, then golden sunbursts and a column of light
## under everyone who is sent up.

const Rig := preload("res://entities/models/launchpad.gd")
const BRONZE := ["C85A08", "FFA02A", "FFEFB8"]
const LIGHT := ["C88A18", "FFDA78", "FFFDF2"]
const EARTH := [Color("6E5C40"), Color("D8C49C")]
const SMOKE_ := [Color("4A3C30"), Color("B8A48A")]
const CLOUD := [Color("CDBB98"), Color("FFFBF0")]
const OLIVE := [Color("55602E"), Color("B4BC78")]
const LAUREL := [Color("A66E14"), Color("FFD66A")]
const STONE := ["8C8272", "B4A98F", "F0E8DA", "FFFFFF"]


func cloud(rec: Dictionary) -> Array:
	return [EARTH, SMOKE_, CLOUD][form(rec) - 1]


static func _burn(f: int) -> Array:
	return LIGHT if f == 3 else BRONZE


func fence_light(rec: Dictionary) -> Array:
	return _burn(form(rec))


## Olive leaves first, gold laurel after that, let go to drift down.
static func _leaves(root: Node3D, f: int, count: int, at: Vector3, opts := {}) -> void:
	var paint: Array = OLIVE if f == 1 else LAUREL
	M.drift(root, M.leaf(), paint[0], paint[1], count, at, {"size": 0.30 if f == 1 else 0.36}.merged(opts, true))


## A burst of the sun lying on the deck, `r` wide.
static func _sunburst(root: Node3D, r: float, life: float, delay := 0.0) -> void:
	var rays := []
	for i in 16:
		var a := TAU * i / 16.0
		rays.append([Vector3(sin(a), 0, cos(a)) * r * 0.16 + Vector3(0, 0.14, 0), Vector3(sin(a), 0.03, cos(a)) * r * (0.86 if i % 2 == 0 else 0.58), 0.34 if i % 2 == 0 else 0.24, delay + 0.01 * (i % 4)])
	RayFx.light(root, LIGHT, rays, life, {"foot": 0.05, "tip": 0.7, "taper": 0.75})
	E.ring_out(root, LIGHT, r * 0.92, 2, life, 0.12, delay)


## Light standing on the deck and out of sight above.
static func _column(root: Node3D, wide: float, life: float, tall := 9.0, delay := 0.0) -> void:
	RayFx.light(root, LIGHT, [RayFx.column(Vector3(0, 0.05, 0), wide, tall, delay)], life, {"foot": 0.05, "tip": 0.85, "taper": 0.15, "power": 0.75, "flow": 1.4})


## Broken blocks: field stone, then marble.
static func _blocks(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size: float) -> void:
	Deep.toss(root, _block(f), count, at, out, up, size, 0.95, 0.0, {"rough": 0.8})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := form(rec)
	var puffs := cloud(rec)
	match rec.ground:
		"trench":
			PuffFx.burst(root, puffs[0], puffs[1], PuffFx.ring(6, 0.7 * sc, 0.55, 1.8, 0.4), 0.6, 0.42)
			_leaves(root, f, 5, Vector3(0, 0.8, 0) * sc)
		"pad_mark":
			PuffFx.burst(root, puffs[0], puffs[1], PuffFx.ring(8, 0.75 * sc, 0.5, 1.6, 0.5), 0.65, 0.45)
			_leaves(root, f, 6, Vector3(0, 1.0, 0) * sc)
			if f == 3:
				E.ring_out(root, LIGHT, 1.4 * sc, 2, 0.5)
		"scorch":
			lift(root, sc, 1.0, rec)
		"clock":
			PuffFx.burst(root, puffs[0], puffs[1], PuffFx.ring(10, 0.8 * sc, 0.55, 2.0, 0.4), 0.7, 0.45)
			if f == 1:
				_leaves(root, f, 9, Vector3(0, 1.2, 0) * sc, {"ring": 0.8})
			elif f == 2:
				FlameFx.light(root, BRONZE, FlameFx.ring(8, 0.9 * sc, 0.6 * sc, 1.2 * sc), 0.6)
				_leaves(root, f, 8, Vector3(0, 1.4, 0) * sc)
			else:
				_sunburst(root, 2.2 * sc, 0.8)
		_:
			guard(root, 1.3, sc, true, rec)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "pad_mark":
		return
	var f := form(rec)
	var puffs := cloud(rec)
	PuffFx.burst(root, puffs[0], puffs[1], PuffFx.ring(5, 0.25 * sc, 0.45, 1.4, 0.9), 0.5, 0.42)
	_leaves(root, f, 4, Vector3.ZERO, {"out": 1.8, "up": 2.0, "life": 0.8})
	if f == 3:
		RayFx.light(root, LIGHT, range(6).map(func(i: int) -> Array:
			var a := TAU * (i + 0.3) / 6.0
			return [Vector3.ZERO, Vector3(sin(a), 0.35, cos(a)) * 1.1 * sc, 0.26, 0.0]), 0.32, {"foot": 0.02, "tip": 0.8, "taper": 0.7})
	else:
		FlameFx.light(root, BRONZE, FlameFx.ring(4, 0.3 * sc, 0.45, (0.5 + 0.2 * f) * sc).map(
			func(t: Array) -> Array: return [t[0] - Vector3(0, 0.55, 0), t[1], t[2], t[3]]), 0.4)


# ------------------------------------------------------------ Flame Trench

func trench(root: Node3D, half: float, far: float, rec: Dictionary) -> void:
	var f := form(rec)
	var puffs := cloud(rec)
	var clouds := []
	for s in spots(half, far, 5):
		clouds.append([s[0] * 0.85 + Vector3(0, 0.3, 0), s[2] * (3.0 + 1.6 * s[1]) + Vector3(0, 0.9, 0), (1.35 if f == 1 else 0.95) * (0.7 + 0.5 * s[1]), 0.02 + 0.18 * s[1]])
	PuffFx.burst(root, puffs[0], puffs[1], clouds, 0.75, 0.55 if f == 1 else 0.3)
	_leaves(root, f, 14, Vector3(0, 0.5, far * 0.5), {"ring": far * 0.3, "out": 1.8, "up": 2.8})
	if f == 3:
		# The sun comes up under the front step and its rays run down the floor.
		var rays := []
		for i in 9:
			var a := half * 0.94 * (i - 4) / 4.0
			rays.append([Vector3(0, 0.32, 0.5), Vector3(sin(a), -0.02, cos(a)) * (far - 0.5) * (1.0 if i % 2 == 0 else 0.82), 0.95 if i % 2 == 0 else 0.6, 0.012 * absi(i - 4)])
		RayFx.light(root, LIGHT, rays, 0.55, {"foot": 0.02, "tip": 0.85, "taper": -0.35, "flow": 2.0})
		var arcs := []
		for k in 3:
			var r := far * (0.45 + 0.24 * k)
			arcs.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.16, 0)), 0.06 + 0.07 * k, 0.22])
		StrandFx.up(root, StrandFx.arc(2.0 * half * 0.94), LIGHT, arcs, 0.45, {"taper": 0.0})
		return
	var mid := Vector3(0, 0, far * 0.55)
	var tongues := []
	for s in spots(half, far, 5 if f == 2 else 3, 3 if f == 2 else 2, 0.24):
		var odd := RiseFx.odd(tongues.size() * 3)
		var near := clampf((root.global_basis * (s[0] as Vector3)).z / far, 0.0, 1.0)
		tongues.append([s[0] - mid, 0.8 + 0.3 * odd, (0.55 if f == 1 else 1.15) * (0.7 + 0.7 * odd) * (1.0 - 0.3 * near), 0.17 * s[1] + 0.03 * odd])
	var fire := FlameFx.light(root, BRONZE, tongues, 0.5, Vector2(sin(half) * far * 0.6, far * 0.4))
	fire.position = mid
	if f == 2:
		var jets := []
		for i in 5:
			var a := half * 0.4 * (i - 2)
			jets.append([Vector3((i - 2) * 0.15, 0.42, 0.7), 1.0, far * (0.76 - 0.07 * absi(i - 2)), 0.015 * i, Vector3(sin(a), -0.03, cos(a)).normalized()])
		FlameFx.light(root, ["E08A12", "FFCB62", "FFFBEC"], jets, 0.42, Vector2.ZERO, false)
	else:
		_blocks(root, 1, 9, Vector3(0, 0.2, far * 0.4), 3.0, 3.2, 0.2)


func bed_floor(rec: Dictionary) -> Array:
	match form(rec):
		1: return [Color(0.50, 0.32, 0.12, 0.62), Color(0.30, 0.22, 0.12, 0.5)]
		2: return [Color(0.52, 0.22, 0.03, 0.62), Color(0.20, 0.10, 0.03, 0.5)]
	return [Color(1.0, 0.82, 0.42, 0.60), Color(0.62, 0.44, 0.14, 0.45)]


func bed(node: Node3D, half: float, far: float, secs: float, rec: Dictionary) -> void:
	var f := form(rec)
	if f == 3:
		# Lines of sunlight lie on the floor the whole time.
		var rays := []
		for i in 7:
			var a := half * 0.9 * (i - 3) / 3.0
			rays.append([Vector3(sin(a), 0, cos(a)) * 0.6 + Vector3(0, 0.1, 0), Vector3(sin(a), 0, cos(a)) * (far * 0.92 - 0.6), 0.5 if i % 2 == 1 else 0.32, 0.03 * i])
		RayFx.light(node, LIGHT, rays, secs, {"foot": 0.04, "tip": 0.9, "taper": -0.4, "power": 0.55, "flow": 0.6})
		return
	var mid := Vector3(0, 0, far * 0.58)
	var tongues := []
	for s in spots(half, far, 5 if f == 2 else 4, 3 if f == 2 else 1):
		var odd := RiseFx.odd(tongues.size() * 3)
		tongues.append([s[0] - mid, 0.5 + 0.2 * odd, (0.9 if f == 2 else 0.5) * (0.6 + 0.6 * odd), 0.1 * s[1]])
	var fire := FlameFx.light(node, BRONZE, tongues, secs + 0.4, Vector2(sin(half) * far * 0.75, far * 0.42))
	fire.position = mid


func beat(node: Node3D, half: float, far: float, burns: bool, rec: Dictionary) -> void:
	var f := form(rec)
	if not burns:
		return
	var puffs := cloud(rec)
	var clouds := []
	var shafts := []
	for s in spots(half, far, 4, 2, 0.32):
		clouds.append([s[0] + Vector3(0, 0.15, 0), s[2] * 1.2 + Vector3(0, 1.1, 0), 0.8, 0.08 * s[1]])
		if f == 3 and (clouds.size() % 2) == 0:
			shafts.append(RayFx.column(s[0], 0.5, 1.7, 0.08 * s[1]))
	PuffFx.burst(node, puffs[0], puffs[1], clouds, 0.65, 0.42 if f == 1 else 0.26)
	if f == 3:
		RayFx.light(node, LIGHT, shafts, 0.45, {"foot": 0.02, "tip": 0.8, "taper": 0.3})
	else:
		_leaves(node, f, 5, Vector3(0, 0.3, far * 0.55), {"ring": far * 0.3, "life": 1.0})


# --------------------------------------------------------------- the flight

func stream(node: Node3D, nozzles: Array, high: float, size: float, secs: float, rec: Dictionary) -> Array:
	var f := form(rec)
	var core := []
	var body := []
	var vents := []
	for at: Vector3 in nozzles:
		core.append([at + Vector3(0, high, 0), 0.6 * size, 1.25 * size, 0.0, Vector3(0, -1, -0.65).normalized()])
		body.append([at + Vector3(0, high, -0.1), 0.85 * size, 1.8 * size, 0.03, Vector3(at.x * 0.3, -0.8, -1).normalized()])
		vents.append([at + Vector3(0, high, 0), Vector3(at.x * 0.6, -0.9, -1.4) * size, 0.7 * size, 0.0])
	if f == 1:
		VentFx.open(node, EARTH[0], EARTH[1], vents, maxf(secs, 0.2), 0.5, 5)
		return [FlameFx.light(node, BRONZE, core, 60.0, Vector2.ZERO, false)]
	if f == 3:
		VentFx.open(node, CLOUD[0], CLOUD[1], vents, maxf(secs, 0.2), 0.3, 4)
	return [FlameFx.light(node, _burn(f), body, 60.0, Vector2.ZERO, false), FlameFx.light(node, _burn(f).map(func(c: String) -> Color: return Color(c).lightened(0.25)), core, 60.0, Vector2.ZERO, false)]


func track(root: Node3D, way: Vector3, size: float, n: int, rec: Dictionary) -> void:
	var f := form(rec)
	var puffs := cloud(rec)
	var side := way.normalized().cross(Vector3.UP) * (0.2 if n % 2 == 0 else -0.2)
	PuffFx.burst(root, puffs[0], puffs[1], [[side * 2.0 + Vector3(0, 0.3, 0), side * 3.0 - way * 0.6 + Vector3(0, 0.5, 0), 0.75 * size, 0.02],
		[-side * 2.0 + way * 0.5 + Vector3(0, 0.3, 0), -side * 3.0 - way * 0.6 + Vector3(0, 0.6, 0), 0.65 * size, 0.05]], 0.8, 0.5 if f == 1 else 0.34)
	_leaves(root, f, 2 if f < 3 else 3, Vector3(0, 0.8, 0), {"out": 0.8, "up": 1.0, "life": 1.1})
	if f == 2:
		FlameFx.light(root, BRONZE, [[side, 0.6 * size, 0.8 * size, 0.0], [-side + way * 0.4, 0.5 * size, 0.6 * size, 0.04]], 0.45)
	elif f == 3:
		# A small sun burns where each step would have been.
		StrandFx.up(root, StrandFx.hoop(), LIGHT, [[Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62) * size), Vector3(0, 0.1, 0)), 0.0, 0.2]], 0.8, {"swell": Vector2(0.4, 1.0), "taper": 0.0})
		_column(root, 0.5 * size, 0.45, 1.6)


func lift(root: Node3D, sc: float, big: float, rec: Dictionary) -> void:
	var f := form(rec)
	var puffs := cloud(rec)
	var n := roundi(11 * sqrt(big))
	PuffFx.burst(root, puffs[0], puffs[1], PuffFx.ring(n, 0.7 * sc * big, (1.45 if f == 1 else 1.15) * sc, 4.4 * big, 0.4, 0.03) + PuffFx.ring(n, 0.45 * sc * big, 1.1 * sc, 2.0 * big, 1.1, 0.1), 0.95, 0.55 if f == 1 else 0.36)
	_leaves(root, f, roundi((9 + 2 * f) * big), Vector3(0, 0.8, 0) * sc, {"out": 2.6 * big, "up": 4.0, "life": 1.5})
	if f == 1:
		FlameFx.light(root, BRONZE, FlameFx.ring(3, 0.25 * sc, 0.7 * sc * big, 1.6 * sc * big) + FlameFx.ring(6, 0.6 * sc * big, 0.5 * sc, 0.7 * sc * big, 0.03), 0.5)
		_blocks(root, 1, 8, Vector3(0, 0.2, 0), 2.6 * big, 3.8, 0.19)
	elif f == 2:
		FlameFx.light(root, ["E08A12", "FFCB62", "FFFBEC"], FlameFx.ring(3, 0.2 * sc, 1.0 * sc * big, 2.8 * sc * big), 0.5)
		FlameFx.light(root, BRONZE, FlameFx.ring(9, 0.65 * sc * big, 0.75 * sc, 1.4 * sc * big, 0.03), 0.6)
		E.ring_out(root, BRONZE, 1.7 * sc * big, 2, 0.5)
	else:
		_column(root, 1.5 * sc * big, 0.85)
		_sunburst(root, 2.3 * sc * big, 0.65)
		AbilityFx.flash(root, Vector3(0, 0.5, 0), Color(LIGHT[2]), 1.5 * sc, 0.2)


func coming(tel: Node3D, r: float, delay: float, rec: Dictionary) -> void:
	var f := form(rec)
	var puffs := cloud(rec)
	if f == 3:
		# The light finds the place before they do.
		RayFx.light(tel, LIGHT, [RayFx.column(Vector3(0, 0.05, 0), r * 0.7, 9.0, 0.0)], maxf(delay, 0.1) * 1.1, {"foot": 0.02, "tip": 0.9, "taper": 0.1, "power": 0.35, "flow": 1.0})
	var vents := []
	for i in 9:
		var a := TAU * i / 9.0
		var way := Vector3(cos(a), 0, sin(a))
		vents.append([way * r * 0.25 + Vector3(0, 0.15, 0), way * r * 0.5 + Vector3(0, 0.1, 0), 1.0, delay * 0.35 + 0.02 * i])
	VentFx.open(tel, puffs[0], puffs[1], vents, maxf(delay * 0.6, 0.2), 0.34, 5)


## The ground takes it: field stones heave up, or marble, or the sun itself
## opens on the floor with columns of light round it.
func down(root: Node3D, r: float, big: bool, rec: Dictionary) -> void:
	var f := form(rec)
	var puffs := cloud(rec)
	var tall := 1.45 if big else 1.0
	PuffFx.burst(root, puffs[0], puffs[1], PuffFx.ring(22 if big else 12, r * 0.5, (1.35 if f == 1 else 1.05) * tall, r * 1.5, 0.5, 0.03) + PuffFx.ring(10 if big else 6, r * 0.25, 1.15 * tall, 1.6, 1.2, 0.08), 1.0, 0.52 if f == 1 else 0.36)
	_leaves(root, f, (18 if big else 10) + 3 * f, Vector3(0, 0.8, 0), {"out": r * 0.9, "up": 5.0 if big else 3.8, "ring": r * 0.3, "life": 1.7})
	# Paving that breaks up round the edge.
	Deep.stand(root, _block(f), Deep.ring(13 if big else 8, r * 0.84, Vector3(0.85, 0.62 * tall, 0.5), -0.55, 0.06, 0.0, 0.4), 0.95, 0.12, 0.3, {"rough": 0.8})
	_blocks(root, f, 14 if big else 8, Vector3(0, 0.2, 0), r * 1.1, 6.5 if big else 4.8, 0.3 if big else 0.22)
	if f < 3:
		var front := FlameFx.ring(7, r * 0.3, 0.9 * tall, (0.8 if f == 1 else 1.4) * tall)
		if f == 2:
			front += FlameFx.ring(20 if big else 12, r * 0.72, 0.95 * tall, 1.1 * tall, 0.06)
			E.ring_out(root, BRONZE, r * 0.95, 2, 0.5)
		FlameFx.light(root, BRONZE, front, 0.6)
		AbilityFx.flash(root, Vector3(0, 0.4, 0), Color(BRONZE[2]), 1.0, 0.18)
		return
	_sunburst(root, r * 0.98, 0.85)
	var shafts := []
	var count := 12 if big else 7
	for i in count:
		var a := TAU * (i + 0.5) / count
		var near := maxf(cos(a), 0.0)
		shafts.append(RayFx.column(Vector3(sin(a), 0, cos(a)) * r * 0.74, 0.55 * tall, 3.4 * tall * (1.0 - 0.5 * near), 0.05 + 0.02 * i))
	RayFx.light(root, LIGHT, shafts, 0.7, {"foot": 0.02, "tip": 0.85, "taper": 0.1, "power": 0.8})
	_column(root, r * 0.55, 0.6)
	AbilityFx.flash(root, Vector3(0, 0.5, 0), Color(LIGHT[2]), 1.6, 0.22)


## A stone fist, then bronze, then a stroke of sunlight.
func swung(root: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := form(rec)
	var puffs := cloud(rec)
	var reach := clampf(gap, 1.6, 3.0)
	var at := Vector3(0, 0.1, reach * 0.85)
	E.chop(root, _burn(f) if f > 1 else ["6E5C40", "D8C49C", "FFF3D8"], reach, 0.3, f)
	PuffFx.burst(root, puffs[0], puffs[1], PuffFx.ring(7, 0.3, 0.75, 2.2, 0.9, 0.04).map(func(p: Array) -> Array: return [p[0] + at, p[1], p[2], p[3]]), 0.5, 0.45)
	_leaves(root, f, 3 + f, at, {"out": 1.6, "up": 2.4, "life": 0.9})
	if f == 1:
		_blocks(root, 1, 4, at, 2.2, 2.8, 0.15)
	elif f == 2:
		FlameFx.light(root, BRONZE, FlameFx.ring(5, 0.35, 0.55, 0.9, 0.04).map(func(t: Array) -> Array: return [t[0] + at - Vector3(0, 0.5, 0), t[1], t[2], t[3]]), 0.4)
	else:
		RayFx.light(root, LIGHT, range(8).map(func(i: int) -> Array:
			var a := TAU * (i + 0.3) / 8.0
			return [at, Vector3(sin(a), 0.35, cos(a)) * 1.3, 0.3, 0.04]), 0.34, {"foot": 0.02, "tip": 0.8, "taper": 0.7})
	return true


# ------------------------------------------------- recall and death

## It rose on its column for the last 1.5 s: the light goes on up without it,
## and what grew on it comes down.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := form(rec)
	var puffs := cloud(rec)
	_column(root, (0.7 + 0.2 * f) * sc, 0.55 + 0.1 * f, 6.0 + 1.5 * f)
	PuffFx.burst(root, puffs[0], puffs[1], PuffFx.ring(9, 0.6 * sc, 0.75 * sc, 2.2, 0.3), 0.8, 0.45)
	_leaves(root, f, 6 + 3 * f, Vector3(0, 2.3, 0) * sc, {"ring": 0.7, "life": 1.5})
	if f == 2:
		FlameFx.light(root, BRONZE, FlameFx.ring(8, 0.85 * sc, 0.5 * sc, 1.1 * sc), 0.6)
	elif f == 3:
		_sunburst(root, 2.2 * sc, 0.75, 0.05)
	return true


## The fire goes out and the four columns come down one after another, each in
## its own dust. One lamp is still burning when the rest has gone.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := form(rec)
	var puffs := cloud(rec)
	var turn := _turned(root)
	var corners: Array = Rig.LEG_SPOTS.map(func(p: Vector3) -> Vector3: return turn * p * 1.25 * sc)
	PuffFx.burst(root, SMOKE_[0], SMOKE_[1], [[Vector3(0, 1.5, 0) * sc, Vector3(0, 1.2, 0), 0.55 * sc, 0.1], [Vector3(0.1, 1.6, 0) * sc, Vector3(0.2, 1.5, 0), 0.45 * sc, 0.25]], 0.9, 0.35)
	for i in 4:
		MomentKit.later(root, [0.56, 0.79, 1.01, 1.24][i], func() -> void: _landed(root, f, puffs, corners[i], (1.0 + 0.12 * i) * sc))
	MomentKit.later(root, 1.3, func() -> void:
		PuffFx.burst(root, puffs[0], puffs[1], PuffFx.ring(12, 0.9 * sc, 0.8 * sc, 1.7, 0.25), 1.0, 0.45)
		_leaves(root, f, 5 + 2 * f, Vector3(0, 1.5, 0) * sc, {"ring": 0.7, "life": 1.4}))
	MomentKit.later(root, 1.6, func() -> void:
		OrbFx.hang(root, OrbFx.SUN, _burn(f), [[corners[3] * 0.8 + Vector3(0, 0.45, 0) * sc, 0.13 * sc, 0.0]], 1.2, {"reach": 3.0}))
	return true


## One column is down at `at`: dust out from its foot, and chips.
static func _landed(root: Node3D, f: int, puffs: Array, at: Vector3, size: float) -> void:
	var out := Vector3(at.x, 0, at.z).normalized()
	var clouds := PuffFx.ring(6, 0.18 * size, 0.62 * size, 1.3, 0.45).map(func(p: Array) -> Array:
		p[0] += at
		p[1] += out * 1.1
		return p)
	PuffFx.burst(root, puffs[0], puffs[1], clouds, 0.85, 0.55, {"dense": 0.3})
	_blocks(root, f, 4, at + Vector3(0, 0.15, 0), 1.3, 2.0, 0.17 * size)


## Which way the one who fell at `root` was looking.
static func _turned(root: Node3D) -> Basis:
	for n in root.get_children():
		if n is VoyagerMoments.BodyWatch and is_instance_valid(n.c) and n.c.model != null:
			return Basis(Vector3.UP, n.c.model.global_rotation.y)
	return Basis.IDENTITY


# ------------------------------------------------------------------- meshes

## A cut block one unit wide standing on y 0: rough field stone, then marble,
## then marble with gold along the top.
static func _block(f: int) -> ArrayMesh:
	return PropFx.made("olympus_block_%d" % f, func(st: SurfaceTool) -> void:
		if f == 1:
			PropFx.box(st, Vector3(0, 0.38, 0), Vector3(1.0, 0.76, 0.72), _c(STONE[0]), 0.86)
			PropFx.box(st, Vector3(0.05, 0.86, 0.02), Vector3(0.80, 0.24, 0.56), _c(STONE[1]), 0.8)
		else:
			PropFx.box(st, Vector3(0, 0.38, 0), Vector3(1.0, 0.76, 0.66), _c(STONE[2]))
			PropFx.box(st, Vector3(0, 0.80, 0), Vector3(1.05, 0.08, 0.71), PropFx.paint("E8B440", 0.2) if f == 3 else _c("9C6430"))
			PropFx.box(st, Vector3(0, 0.92, 0), Vector3(1.0, 0.16, 0.66), _c(STONE[3])))


## A column from the deck to `tall`: fluted by eights, with a square foot and
## head. `trim` is the metal round its neck.
static func _shaft(st: SurfaceTool, at: Vector3, tall: float, r: float, trim: Color, stone := STONE[2]) -> void:
	PropFx.box(st, at + Vector3(0, 0.035, 0), Vector3(r * 3.0, 0.07, r * 3.0), _c("D8CDB8"))
	var n := 16
	for i in n:
		var p := []
		for k in 2:
			var t := TAU * (i + k) / n
			var out := r * (1.0 if (i + k) % 2 == 0 else 0.86)
			p.append(Vector3(cos(t) * out, 0, sin(t) * out))
		faced(st, [at + p[0] + Vector3(0, 0.07, 0), at + p[0] * 0.86 + Vector3(0, tall - 0.1, 0), at + p[1] * 0.86 + Vector3(0, tall - 0.1, 0), at + p[1] + Vector3(0, 0.07, 0)], _c(stone if i % 2 == 0 else "DCD2C0"))
	PropFx.lathe(st, [[r * 1.02, tall - 0.17, trim], [r * 1.06, tall - 0.12, trim], [r * 1.02, tall - 0.10, trim]], 12, 0.0, TAU, at)
	PropFx.lathe(st, [[r * 0.9, tall - 0.10, _c(STONE[2])], [r * 1.35, tall - 0.04, _c(STONE[2])]], 12, 0.0, TAU, at)
	PropFx.box(st, at + Vector3(0, tall - 0.01, 0), Vector3(r * 3.0, 0.07, r * 3.0), _c(STONE[3]))


func fence(rec: Dictionary) -> ArrayMesh:
	var f := form(rec)
	return PropFx.made("olympus_fence_%d" % f, func(st: SurfaceTool) -> void:
		if f == 1:
			# Three field stones, one leaning on the other two.
			PropFx.box(st, Vector3(-0.2, 0.18, 0), Vector3(0.36, 0.36, 0.24), _c(STONE[0]), 0.8)
			PropFx.box(st, Vector3(0.2, 0.15, 0.02), Vector3(0.38, 0.30, 0.26), _c("7C7364"), 0.82)
			PropFx.box(st, Vector3(-0.02, 0.44, 0), Vector3(0.52, 0.20, 0.24), _c(STONE[1]), 0.85)
			return
		var gold := _c("B8742E" if f == 2 else "F0BE48")
		for x in [-0.24, 0.24]:
			_shaft(st, Vector3(x, 0, 0), 0.62, 0.075, gold)
		PropFx.box(st, Vector3(0, 0.69, 0), Vector3(0.76, 0.08, 0.20), _c(STONE[3]))
		if f == 3:
			PropFx.sheet(st, PackedVector2Array([Vector2(-0.38, 0.73), Vector2(0.38, 0.73), Vector2(0, 0.92)]), 0.14, _c(STONE[2]), Vector3.ZERO, gold))


## A threshing floor of field stone, then marble with a mosaic sun, then the
## same sun in gold.
func pad_parts(rec: Dictionary) -> Dictionary:
	var f := form(rec)
	var gold := _c(["9A8A6C", "C98A34", "F2C04A"][f - 1])
	var out := {"glow": Color(BRONZE[1] if f < 3 else LIGHT[1]), "glow_r": 0.2 + 0.03 * f, "glow_y": 0.13}
	out["plate"] = PropFx.made("olympus_pad_%d" % f, func(st: SurfaceTool) -> void:
		var low := _c(STONE[0] if f == 1 else "D4C8B2")
		var top := _c(STONE[1] if f == 1 else STONE[2])
		PropFx.lathe(st, [[1.0, 0.0, low], [0.98, 0.06, top], [0.90, 0.06, low], [0.88, 0.11, top], [0.0, 0.11, top]], 12 if f == 1 else 32)
		if f == 1:
			for i in 12:
				var a := TAU * i / 12.0
				PropFx.box(st, Vector3(sin(a), 0, cos(a)) * 0.62 + Vector3(0, 0.115, 0), Vector3(0.22, 0.03, 0.20), _c("7C7364" if i % 2 == 0 else "C6BBA0"), 0.85)
			return
		# The sun: a ring, long and short rays, laid in the floor.
		PropFx.lathe(st, [[0.86, 0.112, gold], [0.86, 0.125, gold], [0.80, 0.125, gold], [0.80, 0.112, gold]], 32)
		PropFx.lathe(st, [[0.34, 0.112, gold], [0.34, 0.128, gold], [0.27, 0.128, gold], [0.27, 0.112, gold]], 24)
		for i in 16:
			var a := TAU * i / 16.0
			var way := Vector3(sin(a), 0, cos(a))
			var side := way.cross(Vector3.UP) * (0.062 if i % 2 == 0 else 0.045)
			var far := 0.76 if i % 2 == 0 else 0.58
			PropFx.face(st, [way * 0.37 - side + Vector3(0, 0.122, 0), way * far + Vector3(0, 0.122, 0), way * 0.37 + side + Vector3(0, 0.122, 0)], gold if i % 2 == 0 else _c("A8562A" if f == 2 else "FFE9A8"))
			PropFx.face(st, [way * 0.37 + side + Vector3(0, 0.122, 0), way * far + Vector3(0, 0.122, 0), way * 0.37 - side + Vector3(0, 0.122, 0)], gold if i % 2 == 0 else _c("A8562A" if f == 2 else "FFE9A8")))
	out["stand"] = PropFx.made("olympus_stand_%d" % f, func(st: SurfaceTool) -> void:
		if f == 1:
			PropFx.box(st, Vector3(0, 0.30, 0), Vector3(0.34, 0.60, 0.28), _c(STONE[0]), 0.75)
			PropFx.box(st, Vector3(0.01, 0.68, 0), Vector3(0.36, 0.17, 0.30), _c(STONE[1]), 0.85)
		else:
			_shaft(st, Vector3.ZERO, 0.86 if f == 2 else 1.0, 0.115, gold))
	return out


## Posts of the countdown: a stone with a clay lamp, a bronze torch bowl on a
## column, and twelve gods' worth of gold ones.
func count_parts(rec: Dictionary) -> Dictionary:
	var f := form(rec)
	var tall: float = [0.72, 0.95, 1.02][f - 1]
	return {"lamp": Color(BRONZE[1] if f < 3 else LIGHT[1]), "at": Vector3(0, tall + 0.17, 0), "r": [0.09, 0.12, 0.15][f - 1], "burns": _burn(f),
		"post": PropFx.made("olympus_post_%d" % f, func(st: SurfaceTool) -> void:
			if f == 1:
				PropFx.box(st, Vector3(0, 0.30, 0), Vector3(0.30, 0.60, 0.26), _c(STONE[0]), 0.78)
				PropFx.box(st, Vector3(0, 0.65, 0), Vector3(0.34, 0.12, 0.30), _c(STONE[1]), 0.9)
				PropFx.lathe(st, [[0.07, 0.71, _c("8A4E2C")], [0.16, 0.78, _c("B06A3C")], [0.13, 0.84, _c("B06A3C")], [0.0, 0.83, _c("5E3420")]], 12)
				return
			var gold := _c("B8742E" if f == 2 else "F0BE48")
			_shaft(st, Vector3.ZERO, tall, 0.10, gold)
			PropFx.lathe(st, [[0.05, tall + 0.03, gold], [0.20, tall + 0.12, gold], [0.18, tall + 0.14, gold], [0.0, tall + 0.08, gold.darkened(0.3)]], 14))}
