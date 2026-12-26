extends "res://visuals/fx_kits/accretor.gd"
## World Builder (Accretor): he builds with small moons and pieces of crust.
## They come gray and bare at first. As an ocean world every landing splashes,
## and as a garden world green shoots come up where it has been. Presentation
## only: reach, timing and warnings are Accretor's own.

const W := preload("res://visuals/fx_kits/skins/worlds.gd")
const Wild := preload("res://visuals/wild_shapes.gd")
## Deep teal water with pale foam, so no wave looks like a team ring.
const SEA := [Color("0E4A50"), Color("2C9A94"), Color("F4F6E6")]
const DAWN := ["8A5A14", "F2C060", "FFF6DE"]
const SOIL := [[Color("4A4E5A"), Color("C4C8D2")], [Color("8A7A58"), Color("F6EBCB")], [Color("6E5C40"), Color("E6DCB4")]]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/accretor_world_builder.gdshader")
	motes = false


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


static func _puffs(root: Node3D, f: int, puffs: Array, life := 0.7, thick := 0.42) -> void:
	PuffFx.burst(root, SOIL[f - 1][0], SOIL[f - 1][1], puffs, life, thick)


## Water thrown up out of a spot: drops of it, and foam that hangs a moment.
static func _splash(root: Node3D, count: int, at: Vector3, r: float, out: float, up: float, size := 0.16, delay := 0.0) -> void:
	TossFx.fling(root, MomentKit.mesh("drop"), SEA[1], SEA[2], count, at, {"ring": r, "out": out, "up": up, "size": size, "life": 0.75, "heat": 0.35, "metal": 0.0, "rough": 0.15, "delay": delay})
	var foam := PuffFx.ring(maxi(count / 2, 5), maxf(r, 0.3), size * 3.6, out * 0.6, up * 0.35, delay)
	for p: Array in foam:
		p[0] += at
	PuffFx.burst(root, SEA[1], SEA[2], foam, 0.55, 0.4)


static func _shoots(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0) -> void:
	Wild.stand(root, W.shoot(), Wild.ring(count, r, Vector3.ONE * size, 0.18, delay, 0.3, 0.12), life, {}, 0.07, 0.24)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	match rec.ground:
		"gather":
			W.gather(root, W.planet(f), 8, 3.0 * sc, 0.42 * sc, 0.65, 1.0 * sc)
			W.gather(root, W.crust(f), 9, 2.4 * sc, 0.5 * sc, 0.6, 1.0 * sc, 0.06)
			W.hoops(root, DAWN, 2.4 * sc, 0.5, Vector2(1.0, 0.2), 0.2, [0.25, 0.9])
			_puffs(root, f, PuffFx.ring(10, 2.6 * sc, 1.0 * sc, -5.0 * sc, 0.4), 0.6, 0.38)
			if f >= 2:
				TideFx.wave(root, SEA, 2.7 * sc, 0.6 * sc, 0.5 * sc, 0.6, {"spray": false})
		"bedrock":
			W.hoops(root, DAWN, 2.0 * sc, 0.35, Vector2(1.0, 0.4), 0.3, [0.3 * sc, 1.2 * sc])
			_puffs(root, f, PuffFx.ring(9, 0.8 * sc, 0.8 * sc, 2.2, 0.4), 0.6, 0.42)
			if f >= 2:
				_splash(root, 12, Vector3(0, 0.3, 0), 0.8 * sc, 2.4, 3.0, 0.15 * sc)
		"roll":
			_puffs(root, f, PuffFx.ring(10, 0.5 * sc, 1.0 * sc, 2.4, 0.7), 0.7, 0.45)
			Wild.stand(root, W.crust(f), Wild.ring(6, 0.8 * sc, Vector3.ONE * 0.55 * sc, 0.8), 0.45, {}, 0.0, 0.08)
			if f >= 2:
				_splash(root, 10, Vector3(0, 0.2, 0), 0.6 * sc, 2.4, 3.0, 0.15 * sc)
		"collapse":
			# His moons climb over his head and grow. land() brings them down.
			PropFx.play(root, W.planet(f), 3, 0.5, 4.0 * sc, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / 3.0 + t * 6.0
				var k := clampf(t / 0.35, 0.0, 1.0)
				return Transform3D(Basis(Vector3.UP, t * 4.0) * Basis.from_scale(Vector3.ONE * (0.25 + 0.45 * k) * sc * minf(1.0, (0.5 - t) / 0.08)), Vector3(sin(a) * 0.75, lerpf(1.2, 2.9, k), cos(a) * 0.75 - 0.2) * sc))
			W.hoops(root, DAWN, 0.9 * sc, 0.5, Vector2(0.4, 1.0), 0.16, [2.6 * sc])
			Wild.stand(root, W.crust(f), Wild.ring(8, 0.95 * sc, Vector3.ONE * 0.6 * sc, -0.5), 0.45, {}, 0.0, 0.1)
		"plating":
			W.gather(root, W.crust(f), 7, 1.7 * sc, 0.5 * sc, 0.45, 0.8 * sc)
			W.hoops(root, DAWN, 1.4 * sc, 0.35, Vector2(1.0, 0.5), 0.18, [0.7 * sc])
			if f == 3:
				_shoots(root, 5, 0.75 * sc, 0.4 * sc, 0.8, 0.2)
		"knocked_loose":
			Wild.scatter(root, W.planet(f), 6, Vector3(0, 0.9, 0) * sc, 2.4, 2.6, 0.3 * sc, 0.7)
			_puffs(root, f, PuffFx.ring(6, 0.4 * sc, 0.6 * sc, 1.6, 0.5), 0.5, 0.35)
		_:
			Wild.swirl(root, W.planet(f), 6, 1.0 * sc, 1.15 * sc, 0.5 * sc, 1.1 * sc, 0.28 * sc, 0.8, 3.0, false)
			W.hoops(root, DAWN, 1.0 * sc, 0.5, Vector2(0.6, 1.0), 0.14, [0.4 * sc])


## Gather: moons start in from as far out as it reaches. Dense: a crust closes
## round him in two courses for as long as he is hardened.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	if rec.ground == "gather":
		var reach := maxf(float(ev.get("rng", 8.0)), 2.0)
		W.gather(root, W.planet(f), 12, reach * 0.95, 0.55, 0.55, 0.9, 0.0, 0.5)
		W.gather(root, W.crust(f), 10, reach * 0.8, 0.6, 0.55, 0.9, 0.04, 0.6)
		W.hoops(root, DAWN, reach, 0.5, Vector2(1.0, 0.1), 0.24, [0.25])
		return
	if rec.ground != "bedrock":
		return
	var sc := AbilityFx._scale(u)
	var coat := OrbitFx.wear(u, "Dense", maxf(float(ev.get("dur", 3.0)), 0.3))
	coat.on_break = func(at: Node3D) -> void:
		SkinKit.painting = null
		Wild.scatter(at, W.crust(f), 9, Vector3(0, 0.8 * sc, 0), 2.4, 2.4, 0.42 * sc, 0.75)
		_puffs(at, f, PuffFx.ring(9, 0.8 * sc, 0.8 * sc, 1.8, 0.5))
		if f >= 2:
			_splash(at, 10, Vector3(0, 0.6 * sc, 0), 0.6 * sc, 2.4, 2.6, 0.14 * sc)
	W.wear(coat, W.crust(f), 8, 1.0 * sc, 0.8 * sc, 0.4)
	W.wear(coat, W.crust(mini(f, 2)), 6, 0.92 * sc, 0.55 * sc, -0.45, 0.4, 0.62 * sc)
	W.wear(coat, W.planet(f), 5, 1.2 * sc, 0.24 * sc, -1.2, 0.0, 0.95 * sc)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	if rec.ground != "collapse":
		return
	# Core Collapse: the moons come down one after another and sink half way in,
	# and the ground stands up round each of them.
	var f := _f(rec)
	var r: float = area.radius
	var spots := [[Vector3(0, 0.3, -r * 0.36), r * 0.32, 0.13]]
	for i in 5:
		var a := TAU * (i + 0.25) / 5.0
		spots.append([Vector3(sin(a) * r * 0.62, 0.16, cos(a) * r * 0.62), r * (0.17 + 0.07 * RiseFx.odd(i * 3)), 0.16 + 0.05 * i])
	W.drop(root, W.planet(f), spots, 6.0, 0.16, 0.95)
	Wild.stand(root, W.crust(f), Wild.ring(9, r * 0.36, Vector3(1.1, 1.0, 1.1), 0.5, 0.13), 1.0, {}, 0.0, 0.08)
	Wild.stand(root, W.crust(f), Wild.ring(15, r * 0.80, Vector3(1.05, 0.7, 1.0), 0.75, 0.2), 0.95, {}, 0.0, 0.1)
	W.hoops(root, DAWN, r * 0.95, 0.4, Vector2(1.0, 0.15), 0.4, [0.3, 1.1])
	W.hoops(root, DAWN, r * 0.92, 0.45, Vector2(0.12, 1.0), 0.4, [0.25], 0.16)
	_puffs(root, f, PuffFx.ring(14, 1.2, r * 0.36, r * 1.1, 0.8, 0.15), 0.85, 0.42)
	for i in range(1, spots.size()):
		_puffs(root, f, [[spots[i][0], Vector3(0, 1.4, 0), 1.2, spots[i][2]]], 0.6, 0.35)
	if f == 1:
		TossFx.fling(root, OrbitFx.rock(1), Color("868C9A"), Color("D2D6E0"), 16, Vector3(0, 0.4, 0), {"out": r * 1.2, "up": 5.5, "size": 0.3, "life": 0.9, "heat": 0.1, "metal": 0.0, "delay": 0.13})
		return
	TideFx.wave(root, SEA, r * 0.18, r * 0.88, 1.0 if f == 2 else 0.7, 0.75)
	_splash(root, 20, Vector3(0, 0.4, 0), r * 0.25, r * 1.0, 6.0, 0.22, 0.13)
	if f == 3:
		_shoots(root, 16, r * 0.90, 0.95, 1.25, 0.24)
		_shoots(root, 9, r * 0.52, 0.8, 1.2, 0.34)
		Wild.scatter(root, Wild.leaf_mesh("amber"), 12, Vector3(0, 0.6, 0), r * 0.9, 5.0, 0.3, 1.2, 0.15)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground != "gather" and rec.ground != "roll":
		return
	var f := _f(rec)
	Wild.scatter(root, W.planet(f), 4 if rec.ground == "gather" else 6, Vector3.ZERO, 2.8, 2.8, 0.24 * sc, 0.65)
	_puffs(root, f, PuffFx.ring(7, 0.3, 0.7, 1.8, 0.6), 0.55, 0.4)
	if f >= 2:
		_splash(root, 9, Vector3.ZERO, 0.2, 2.6, 2.4, 0.13 * sc)
	if f == 3:
		Wild.scatter(root, Wild.leaf_mesh(), 5, Vector3.ZERO, 2.0, 2.4, 0.24 * sc, 0.8)


## Roll: moons and crust stand up into a wheel round him. A gray world tears
## up the floor, an ocean one splashes, a garden one leaves a green verge.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "roll":
		return false
	SkinKit.painting = null
	var f := _f(rec)
	var sc := AbilityFx._scale(u)
	var lead := WakeFx.lead(u, 0.95 * sc)
	if lead != null:
		for set_: Array in [[W.crust(f), 9, 0.74, 0.62], [W.planet(f), 7, 1.12, 0.3]]:
			PropFx.play(lead, set_[0], set_[1], 60.0, 2.5 * sc, func(i: int, t: float) -> Transform3D:
				var a: float = TAU * i / float(set_[1]) + 13.0 * t
				var side := 0.32 if i % 2 == 0 else -0.32
				return Transform3D(Basis(Vector3.RIGHT, a) * Basis.from_scale(Vector3.ONE * float(set_[3]) * sc * minf(1.0, t / 0.08 + 0.1)), Vector3(side, cos(a) * float(set_[2]), sin(a) * float(set_[2])) * sc))
	WakeFx.behind(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		var side := way.cross(Vector3.UP)
		var face := atan2(way.x, way.z)
		var torn := []
		for s: float in [-1.0, 1.0]:
			torn.append([Transform3D(Basis(Vector3.UP, face + s * 1.2) * Basis(Vector3.RIGHT, 0.75) * Basis.from_scale(Vector3.ONE * (0.45 + 0.25 * RiseFx.odd(n * 2 + int(s)))), side * 0.5 * s), 0.0])
		Wild.stand(root, W.crust(f), torn, 0.6, {}, 0.0, 0.08)
		_puffs(root, f, [[Vector3(0.25, 0.3, 0), -way * 1.5 + Vector3(0.6, 1.0, 0), 0.95, 0.0], [Vector3(-0.25, 0.25, 0.1), -way * 1.2 + Vector3(-0.6, 0.7, 0), 0.8, 0.03]], 0.6, 0.4)
		if f >= 2:
			_splash(root, 5, Vector3(0, 0.1, 0), 0.5, 1.6, 3.0, 0.14)
		if f == 3:
			Wild.stand(root, W.shoot(), [[Transform3D(Basis(Vector3.UP, n * 1.3) * Basis.from_scale(Vector3.ONE * 0.6), side * (0.62 if n % 2 == 0 else -0.62)), 0.12], [Transform3D(Basis(Vector3.UP, n * 2.3) * Basis.from_scale(Vector3.ONE * 0.45), side * (-0.42 if n % 2 == 0 else 0.42)), 0.2]], 0.95, {}, 0.07, 0.22), 1.1)
	return true


## Basic attack: a moon swings round on its orbit and into them.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	var reach := clampf(gap - 0.1, 0.9, 1.9)
	SlashFx.cut(pivot, DAWN, 2.0, [[SlashFx.at(0.0, reach, 0.0, 0.18), 0.0, 1.0]], 0.28, {"swell": Vector2(0.85, 1.0), "body": 0.45})
	PropFx.play(pivot, W.planet(f), 1, 0.3, 3.0, func(_i: int, t: float) -> Transform3D:
		var a := lerpf(-1.1, 0.7, clampf(t / 0.16, 0.0, 1.0))
		return Transform3D(Basis(Vector3.UP, t * 9.0) * Basis.from_scale(Vector3.ONE * 0.42 * PropFx.pop(t + 0.05, 0.36, 0.06, 0.12)), Vector3(sin(a) * reach, 0.1 * a, cos(a) * reach)))
	var at := Vector3(0.1, 0, reach)
	Wild.scatter(pivot, W.planet(1), 5, at, 1.8, 1.6, 0.14, 0.5, 0.1)
	if f >= 2:
		_splash(pivot, 8, at, 0.15, 1.8, 1.8, 0.1, 0.1)
	if f == 3:
		Wild.scatter(pivot, Wild.leaf_mesh(), 5, at, 1.6, 1.8, 0.22, 0.7, 0.1)
	return true


# ----------------------------------------------------- recall and death

## The marble has shot up out of sight: a gold ring opens where it left, and
## what the world shook off comes down.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	W.hoops(root, DAWN, 1.1 * sc, 0.8, Vector2(0.15, 1.0), 0.14, [0.1, 0.7 * sc])
	RayFx.light(root, DAWN, [RayFx.column(Vector3.ZERO, 0.28 * sc, 9.0)], 0.45, {"floor": 0.8 * sc})
	_puffs(root, f, PuffFx.ring(9, 0.5 * sc, 0.7 * sc, 1.5, 0.3), 0.8, 0.35)
	if f >= 2:
		_splash(root, 9, Vector3(0, 1.5 * sc, 0), 0.3, 1.0, 0.8, 0.11 * sc)
	if f == 3:
		Wild.fall(root, Wild.leaf_mesh(), 9, 0.6 * sc, 2.2 * sc, 1.4, 0.2 * sc, 0.4)
	return true


## His moons drop at 0.37 and 0.46 s, he sits at 0.9 s and is bare rock at
## 1.18 s. The seas run off him and the grass goes brown on the way. The rock
## itself goes in a cloud of its own dust.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	_puffs(root, f, PuffFx.ring(7, 0.7 * sc, 0.5 * sc, 1.1, 0.3, 0.38), 0.6, 0.35)
	_puffs(root, f, PuffFx.ring(10, 0.5 * sc, 0.8 * sc, 1.6, 0.4, 0.88), 0.8, 0.4)
	if f >= 2:
		TideFx.wave(root, SEA, 0.35 * sc, 1.7 * sc, 0.32 * sc, 1.1, {"spray": false})
		_splash(root, 14, Vector3(0, 1.0 * sc, 0), 0.5 * sc, 1.4, 1.2, 0.13 * sc)
	if f == 3:
		Wild.fall(root, Wild.leaf_mesh("amber"), 14, 0.8 * sc, 1.6 * sc, 1.5, 0.22 * sc, 0.7)
	MomentKit.later(root, W.AFTER, func() -> void:
		SkinKit.painting = null
		_puffs(root, 1, PuffFx.disc(7, 0.3 * sc, 0.7 * sc, 0.5, 0.3), 0.9, 0.55)
		_puffs(root, 1, PuffFx.ring(10, 0.45 * sc, 0.7 * sc, 1.3, 0.35), 0.9, 0.42)
		Wild.scatter(root, W.crust(1), 7, Vector3(0, 0.35, 0) * sc, 1.3, 1.4, 0.16 * sc, 0.9, 0.12)
		W.hoops(root, DAWN, 1.0 * sc, 0.8, Vector2(0.3, 1.0), 0.1, [0.1]))
	return true
