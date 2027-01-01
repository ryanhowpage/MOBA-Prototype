extends "res://visuals/fx_kits/skins/sapper_works.gd"
## Siege Engineer (Sapper): black powder. Kegs with rope fuses, white powder
## smoke, iron nails and broken staves, a portcullis that falls in front of him
## for Blast Mat, and a burning rope laid round whoever is to be demolished.

const Wild := preload("res://visuals/wild_shapes.gd")
const POWDER := ["C87410", "FFAC3A", "FFF2C4"]
const SMOKE := [Color("5C5750"), Color("DCD6C8")]
const DUSTY := [Color("4E463C"), Color("B0A48E")]


# ----------------------------------------------------------------- pieces

## A small powder keg one unit tall, standing. `old` is the dark oak of the
## three on his back.
static func keg(old := false) -> ArrayMesh:
	return PropFx.made("sg_keg_old" if old else "sg_keg", func(st: SurfaceTool) -> void:
		var wood := PropFx.paint("4E3420" if old else "9A6636")
		var pale := PropFx.paint("64452B" if old else "B98048")
		var iron := PropFx.paint("4A4C50")
		PropFx.lathe(st, [[0.0, 0.05, pale], [0.29, 0.05, PropFx.paint("6E4622")], [0.32, 0.0, iron], [0.35, 0.10, iron], [0.35, 0.12, wood], [0.39, 0.32, iron], [0.4, 0.40, pale], [0.41, 0.5, pale], [0.4, 0.60, iron],
			[0.39, 0.68, wood], [0.35, 0.88, iron], [0.35, 0.90, iron], [0.32, 1.0, PropFx.paint("6E4622")], [0.29, 0.95, pale], [0.0, 0.95, pale]], 14)
		PropFx.box(st, Vector3(0, 1.02, 0), Vector3(0.07, 0.18, 0.07), PropFx.paint("E0CFA0")))


## One stave of a burst keg, one unit long, bent.
static func stave() -> ArrayMesh:
	return PropFx.made("sg_stave", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, -0.02), Vector2(-0.2, -0.10), Vector2(0.2, -0.10), Vector2(0.46, -0.03), Vector2(0.5, 0.05), Vector2(0.2, 0.0), Vector2(-0.2, 0.0), Vector2(-0.44, 0.08)]), 0.2, PropFx.paint("A8703C"), Vector3.ZERO, PropFx.paint("7A4E28")))


static func nail() -> ArrayMesh:
	return PropFx.made("sg_nail", func(st: SurfaceTool) -> void:
		var iron := PropFx.paint("8A8E94")
		PropFx.box(st, Vector3(0, 0, 0), Vector3(0.09, 0.9, 0.09), iron, 0.25)
		PropFx.box(st, Vector3(0, -0.46, 0), Vector3(0.26, 0.07, 0.26), PropFx.paint("B8BCC0")))


## A panel of the portcullis one unit wide and tall, its spikes on the deck.
static func grate() -> ArrayMesh:
	return PropFx.made("sg_grate", func(st: SurfaceTool) -> void:
		var iron := PropFx.paint("4E5056")
		var worn := PropFx.paint("7C7F86")
		for i in 3:
			var x := -0.34 + 0.34 * i
			PropFx.box(st, Vector3(x, 0.58, 0), Vector3(0.12, 0.84, 0.16), iron)
			PropFx.box(st, Vector3(x, 0.09, 0), Vector3(0.13, 0.18, 0.17), worn, 0.12)
		# The spikes point down.
		for y: float in [0.28, 0.58, 0.88]:
			PropFx.box(st, Vector3(0, y, 0), Vector3(1.04, 0.10, 0.10), iron)
			for i in 3:
				PropFx.box(st, Vector3(-0.34 + 0.34 * i, y, 0.10), Vector3(0.07, 0.07, 0.05), worn))


## A twist of rope one unit long along X.
static func rope() -> ArrayMesh:
	return PropFx.made("sg_rope", func(st: SurfaceTool) -> void:
		for i in 2:
			var c := PropFx.paint(["D8BE88", "9A7A48"][i])
			PropFx.box(st, Vector3(-0.25 + 0.5 * i, 0, 0), Vector3(0.52, 0.11, 0.13), c))


static func thrown(root: Node3D, mesh: Mesh, n: int, at: Vector3, out: float, up: float, size: float, life: float, way := Vector3.ZERO, look := {"rough": 0.85}) -> void:
	PropFx.play(root, mesh, n, life, 9.0, func(i: int, t: float) -> Transform3D:
		var pose := PropFx.thrown(i, n, t, at, out, up, size, life)
		pose.origin += way * t * (0.5 + 0.7 * RiseFx.odd(i * 5 + 3))
		return pose, look)


static func shrapnel(root: Node3D, nails: int, staves: int, at: Vector3, out: float, up: float, way := Vector3.ZERO) -> void:
	thrown(root, nail(), nails, at, out * 1.3, up, 0.26, 0.9, way, {"rough": 0.35, "metal": 0.6})
	if staves > 0:
		thrown(root, stave(), staves, at, out, up * 1.1, 0.44, 1.05, way)


func _charge(fuse: float, size: float, _f: int) -> Charge:
	var c := Charge.new()
	c.fuse = fuse
	c.scale = Vector3.ONE * size
	c.tip = Vector3(0, 0.60, 0)
	solid(c, keg(), Transform3D(Basis.from_scale(Vector3.ONE * 0.5), Vector3.ZERO), {"rough": 0.8})
	AbilityFx.particles(c, {"tex": "spark", "col": Color(2.0, 1.4, 0.6), "amount": 10, "life": 0.3, "speed": 1.6, "dir": Vector3.UP, "spread": 60.0, "size": 0.05, "gravity": Vector3(0, -5, 0), "pos": c.tip})
	return c


func _ring(_f: int) -> FuseRing:
	var ring := FuseRing.new()
	ring.mesh = rope()
	ring.beads = 34
	ring.lit = func(node: Node3D, secs: float) -> void:
		FlameFx.light(node, POWDER, [[Vector3.ZERO, 0.32, 0.55, 0.0], [Vector3(0.05, 0, 0), 0.22, 0.38, 0.04]], secs, Vector2.ZERO, false)
		AbilityFx.particles(node, {"tex": "spark", "col": Color(2.0, 1.45, 0.6), "amount": 16, "life": 0.3, "speed": 2.2, "dir": Vector3.UP, "spread": 70.0, "size": 0.07, "gravity": Vector3(0, -6, 0), "world": true})
	return ring


# ------------------------------------------------------------- casts, events

func _slam(root: Node3D, _f: int) -> void:
	PuffFx.burst(root, DUSTY[0], DUSTY[1], PuffFx.ring(8, 0.4, 0.55, 1.9, 0.4), 0.7, 0.5)
	thrown(root, stave(), 3, Vector3(0, 0.1, 0), 1.6, 2.6, 0.26, 0.6)


## A keg under his boots.
func _jump(u, _f: int) -> void:
	var root := AbilityFx.spawn_root(SapperFx._ground({}, u), 1.5)
	if root != null:
		FlameFx.light(root, POWDER, FlameFx.ring(7, 0.5, 0.75, 1.2), 0.36)
		PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(12, 0.4, 0.95, 3.2, 0.5, 0.02), 1.1, 0.75)
		shrapnel(root, 8, 6, Vector3(0, 0.2, 0), 2.4, 3.6)
		SapperFx._scorch(root, 0.95, 180.0, 0.9, false)
	var ride := AbilityFx.attach_root(u, 0.75)
	if ride == null:
		return
	var soot := PuffFx.trail(u, SMOKE[0], SMOKE[1], 0.5)
	if soot != null:
		soot.size = 0.6
		soot.up = 1.4
		soot.life = 0.9
		soot.dashing = true
		soot.keeper = ride


## Blast Mat: a portcullis comes down in front of him, the middle first.
func _mat(root: Node3D, sc: float, _f: int) -> void:
	var places := SapperFx._mat_places(sc, 0.05)
	var life := SapperFx.MAT_SECS
	PropFx.play(root, grate(), places.size(), life, 4.0, func(i: int, t: float) -> Transform3D:
		var on: Transform3D = places[i][0]
		var at: float = t - places[i][1]
		if at <= 0.0:
			return PropFx.GONE
		var drop := clampf(at / 0.13, 0.0, 1.0)
		var shake := 0.05 * sin(at * 60.0) * exp(-maxf(at - 0.13, 0.0) * 12.0) if at > 0.13 else 0.0
		var sink := smoothstep(life - 0.18, life, t)
		return Transform3D(on.basis * Basis.from_scale(Vector3(1.92, 1.05, 1.92)), on.origin + Vector3(0, (2.3 * (1.0 - drop * drop) + shake - 1.1 * sink) * sc, 0)), {"rough": 0.45, "metal": 0.55})
	MomentKit.later(root, 0.12, func() -> void:
		PuffFx.burst(root, DUSTY[0], DUSTY[1], places.map(func(p: Array) -> Array:
			var at: Vector3 = p[0].origin
			return [at * 1.05 + Vector3(0, 0.1, 0), at.normalized() * 1.4 + Vector3(0, 0.4, 0), 0.5, p[1]]), 0.7, 0.5)
		AbilityFx.particles(root, {"tex": "spark", "col": Color(1.9, 1.3, 0.6), "amount": 12, "life": 0.35, "speed": 2.6, "dir": Vector3(0, 0.6, 1).normalized(), "spread": 70.0, "size": 0.07,
			"gravity": Vector3(0, -9, 0), "once": true, "explosive": 1.0, "pos": Vector3(0, 0.1, 1.0) * sc}))


func _throw_mat(at: Vector3, d: Vector3, _f: int) -> void:
	var root := AbilityFx.spawn_root(at + d * 0.9, 1.4)
	if root != null:
		thrown(root, grate(), 5, Vector3(0, 0.5, 0), 1.0, 3.4, 0.62, 1.1, d * 3.4, {"rough": 0.45, "metal": 0.55})


func _slap(root: Node3D, _f: int) -> void:
	SapperFx._sparks(root, Vector3(0, 1.0, 0.7), 14, 0.9)
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(7, 0.45, 0.5, 1.3, 0.3), 0.7, 0.45)


## The ram's iron face glows and spits.
func _primed(head_: Node3D, secs: float, _f: int) -> void:
	FlameFx.light(head_, POWDER, [[Vector3(0, -0.1, 0), 0.46, 0.7, 0.0], [Vector3(0.09, -0.06, 0.05), 0.32, 0.5, 0.05], [Vector3(-0.09, -0.06, -0.05), 0.32, 0.55, 0.08]], secs * 1.2, Vector2.ZERO, false)
	AbilityFx.particles(head_, {"tex": "spark", "col": Color(1.9, 1.3, 0.5), "amount": 12, "life": 0.4, "speed": 1.4, "dir": Vector3.UP, "spread": 60.0, "size": 0.06, "gravity": Vector3(0, -4, 0), "sphere": 0.1, "world": true})


func _blow(root: Node3D, d: Vector3, sc: float, _f: int) -> void:
	SapperFx._turn(root, d)
	var chest := Vector3(0, 0.95 * sc, 0)
	AbilityFx.flash(root, chest, Color(POWDER[2]), 0.8, 0.12)
	FlameFx.light(root, POWDER, [-40.0, -14.0, 14.0, 40.0].map(func(a: float) -> Array:
		return [chest, 0.42, 1.05, 0.0, Vector3(sin(deg_to_rad(a)), 0.4, cos(deg_to_rad(a))).normalized()]), 0.34, Vector2.ZERO, false)
	SapperFx._sparks(root, chest, 20, 1.2, Vector3(0, 0.4, 1))
	shrapnel(root, 6, 2, chest, 1.4, 2.2, Vector3(0, 0, 2.6))
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(6, 0.4 * sc, 0.55, 1.4, 0.5), 0.8, 0.5)


func _pop(root: Node3D, sc: float, _f: int) -> void:
	var chest := Vector3(0, 0.9 * sc, 0)
	AbilityFx.flash(root, chest, Color(POWDER[2]), 0.9, 0.12)
	FlameFx.light(root, POWDER, FlameFx.ring(6, 0.42 * sc, 0.65, 1.2 * sc), 0.4)
	SapperFx._sparks(root, chest, 14, 1.0)
	shrapnel(root, 6, 5, chest, 2.4, 2.6)
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(9, 0.35 * sc, 0.75, 1.9, 0.9, 0.04), 1.0, 0.65)


## The keg goes up in a wedge: one flash, then a wall of white smoke with nails
## in it, as far as it really reaches.
func _cone(at: Vector3, d: Vector3, r: float, _f: int) -> void:
	var root := AbilityFx.spawn_root(at, 1.8)
	if root == null:
		return
	SapperFx._turn(root, d)
	AbilityFx.flash(root, Vector3(0, 0.5, 0.2), Color(POWDER[2]), 1.0, 0.14)
	SapperFx._scorch(root, r, SapperFx.CONE_ANGLE * 0.5, 1.2)
	var tongues := []
	var puffs := []
	for k in 5:
		var out := r * (0.13 + 0.19 * k)
		for i in 2 + k:
			var odd := RiseFx.odd(k * 11 + i * 3)
			var a := deg_to_rad(SapperFx.CONE_ANGLE * 0.5 - 7.0) * ((i + 0.5) / (2 + k) * 2.0 - 1.0)
			var way := Vector3(sin(a), 0, cos(a))
			var near := maxf((root.global_basis * way).z, 0.0)
			if k < 4:
				tongues.append([way * out, 0.9 + 0.1 * k, (1.6 - 0.25 * k) * (0.8 + 0.4 * odd) * (1.0 - 0.18 * near), 0.03 * k + 0.02 * odd, (way * 0.9 + Vector3.UP).normalized()])
			puffs.append([way * out * 0.6 + Vector3(0, 0.25, 0), way * r * (0.8 + 0.5 * odd) + Vector3(0, 0.8 * odd, 0), 0.75 + 0.4 * odd, 0.05 + 0.035 * k])
	FlameFx.light(root, POWDER, tongues, 0.4, Vector2.ZERO, false)
	PuffFx.burst(root, SMOKE[0], SMOKE[1], puffs, 1.25, 0.72, {"drag": 2.6})
	shrapnel(root, 14, 8, Vector3(0, 0.35, 0.3), 1.2, 3.0, Vector3(0, 0, r * 0.95))
	SapperFx._sparks(root, Vector3(0, 0.4, 0.2), 22, 0.5 * r, Vector3(0, 0.45, 1), 42.0)


func _boom(at: Vector3, r: float, sc: float, _f: int) -> void:
	var root := AbilityFx.spawn_root(at, 2.1)
	if root == null:
		return
	var big := sc >= 1.4
	AbilityFx.flash(root, Vector3(0, 0.6, 0), Color(POWDER[2]), 1.0, 0.14)
	SapperFx._scorch(root, r, 180.0, 1.3 if big else 0.9)
	FlameFx.light(root, POWDER, FlameFx.ring(4, r * 0.18, r * 0.65, 1.4 * sc + 0.35 * r) + FlameFx.ring(8, r * 0.55, r * 0.45, 0.85 * sc + 0.2 * r, 0.04), 0.6 if big else 0.42)
	PuffFx.burst(root, SMOKE[0], SMOKE[1], PuffFx.ring(16 if big else 11, r * 0.45, 0.45 * r + 0.25, 1.7 * r, 0.5, 0.05), 1.25, 0.75)
	shrapnel(root, 16 if big else 8, 12 if big else 6, Vector3(0, 0.35, 0), 1.3 * r + 0.5, 3.2 + 1.2 * sc)
	SapperFx._sparks(root, Vector3(0, 0.5, 0), 24 if big else 12, 1.2 * sc)
	if big:
		# One deep thump: a column of powder smoke with a cap on it.
		var column := []
		for i in 11:
			var odd := RiseFx.odd(i * 7 + 2)
			var a := i * 2.4
			column.append([Vector3(cos(a) * 0.3, 0.5, sin(a) * 0.3 - 0.2), Vector3(cos(a) * (0.7 + 0.9 * odd), 3.6 + 4.6 * odd, sin(a) * 0.5 - 0.6), 0.9 + 0.7 * odd, 0.12 + 0.1 * odd])
		PuffFx.burst(root, SMOKE[0], SMOKE[1], column, 1.4, 0.7, {"drag": 3.4, "rise": 0.6})


func _tick(root: Node3D, at: Vector3, _f: int) -> void:
	SapperFx._sparks(root, at, 12, 0.8)


## Basic attack: iron on the end of a beam.
func swung(root: Node3D, _rec: Dictionary, gap: float) -> bool:
	var reach := clampf(gap - 0.2, 0.9, 2.0)
	RibbonFx.slash(root, ["6A5A44", "D8C49A", "FFF6E0"], reach + 0.3, 0.55, 0.9, -0.9, 0.09, 0.02, 0.18)
	SapperFx._sparks(root, Vector3(0, 0, reach), 8, 0.7, Vector3(0, 0.5, 1))
	thrown(root, stave(), 2, Vector3(0, 0, reach), 1.0, 1.4, 0.18, 0.45)
	return true


# ------------------------------------------------------------- departures

## The wall has folded shut to a line: dust off both ends of it, and a few
## stones that didn't fit.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	var puffs := []
	for i in 9:
		var x := lerpf(-0.9, 0.9, i / 8.0) * sc
		puffs.append([Vector3(x, 0.2 + 0.2 * RiseFx.odd(i), -0.1), Vector3(x * 0.9, 0.5, 0.5 * (RiseFx.odd(i * 3) - 0.3)), 0.5 * sc, 0.01 * i])
	PuffFx.burst(root, DUSTY[0], DUSTY[1], puffs, 1.0, 0.5)
	FireRock.masonry(root, 6, Vector3(0, 0.5, 0), 1.1, 1.6, 0.16 * sc, 1.1)
	return true


## The shield lands on its back with him on it at 1.2 s. The keg that broke
## loose has rolled to a stop beside him (entities/models/skins) and stays when
## he is gone; it is the last thing there, and its fuse smokes out.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	var who := Wild.body(root)
	MomentKit.later(root, 1.2, func() -> void:
		PuffFx.burst(root, DUSTY[0], DUSTY[1], PuffFx.ring(10, 0.7 * sc, 0.6 * sc, 1.3, 0.4), 0.9, 0.5))
	MomentKit.later(root, FireRock.SETTLED + 0.05, func() -> void:
		var stopped := Wild.lies(root, who, func(m) -> Node3D: return m.get("_keg"), Transform3D(Basis(Vector3.UP, 1.24), Vector3(0.95, 0.084, -0.2) * sc))
		var lying := stopped * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)
		var at := stopped.origin
		PropFx.play(root, keg(true), 1, 1.7, 0.0, func(_i: int, t: float) -> Transform3D:
			var size := 0.235 * maxf(1.0 - smoothstep(1.35, 1.7, t), 0.001)
			return lying * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0, -0.5 * size, 0)), {"rough": 0.8})
		var thread := []
		for i in 7:
			thread.append([at + Vector3(0, 0.08 * sc, 0), Vector3(0.05, 0.8, 0), 0.16 + 0.02 * i, 0.11 * i])
		PuffFx.burst(root, SMOKE[0], SMOKE[1], thread, 0.9, 0.5, {"drag": 0.2})
		PuffFx.burst(root, DUSTY[0], DUSTY[1], PuffFx.ring(7, 0.5 * sc, 0.5 * sc, 0.7, 0.4), 0.8, 0.35))
	return true
