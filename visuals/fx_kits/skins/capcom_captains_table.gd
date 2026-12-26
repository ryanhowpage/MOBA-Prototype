extends "res://visuals/fx_kits/capcom.gd"
## Captain's Table (Capcom): orders from a ship's bridge. Compass roses are
## drawn in brass light where he sends things, the wheel spins out as his
## silence, spray follows every crate and his parrots fly the big deliveries.
## Presentation only.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const Deep := preload("res://visuals/fx_kits/skins/deep.gd")
const WATER := [Color("0E4468"), Color("4AA8D4"), Color("F0FBFF")]
const BRASS := ["8A5A10", "F0C058", "FFF8E0"]
const SEA := ["10587C", "5AC0EC", "F0FCFF"]
const GOLD := Color("E8B85A")
const WOOD := Color("7A4E2A")


## An eight-pointed compass rose lying on the deck, one unit across: every point
## is half light brass and half dark, as on a chart.
static func _rose() -> ArrayMesh:
	return PropFx.made("captain:rose", func(st: SurfaceTool) -> void:
		for i in 8:
			var a := TAU * i / 8.0
			var long: float = 0.5 if i % 2 == 0 else 0.31
			var y: float = 0.012 if i % 2 == 0 else 0.0
			var tip := Vector3(sin(a), 0, cos(a)) * long + Vector3(0, y, 0)
			for s: float in [-1.0, 1.0]:
				var side := Vector3(sin(a + s * PI / 8.0), 0, cos(a + s * PI / 8.0)) * 0.135 + Vector3(0, y, 0)
				var v := [Vector3(0, y, 0), side, tip] if s > 0.0 else [Vector3(0, y, 0), tip, side]
				PropFx.face(st, v, PropFx.paint("FFD98A", 0.75) if s > 0.0 else PropFx.paint("B07A28", 0.45)))


## A compass drawn on the deck, `r` wide: the rose, its two rings and the
## twelve short marks between them.
static func _compass(root: Node3D, r: float, life: float, at := Vector3(0, 0.08, 0), spin := 0.5, delay := 0.0) -> void:
	PropFx.play(root, _rose(), 1, delay + life, r * 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, spin * t) * Basis.from_scale(Vector3.ONE * r * 1.62 * PropFx.pop(t - delay, life, 0.14, 0.25)), at))
	StrandFx.up(root, StrandFx.hoop(), BRASS, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), at), delay, 0.05 + 0.05 * r], [Transform3D(Basis.from_scale(Vector3(r * 0.88, 1, r * 0.88)), at), delay + 0.04, 0.03 + 0.03 * r]],
		life, {"taper": 0.0, "swell": Vector2(0.5, 1.0)})
	var marks := []
	for i in 12:
		var a := TAU * i / 12.0
		marks.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * r * 0.12), at + Vector3(sin(a), 0, cos(a)) * r * 0.88), delay + 0.012 * i, 0.03 + 0.04 * r])
	StrandFx.up(root, StrandFx.line(), BRASS, marks, life)


## A ship's wheel, one unit across, in X and Y.
static func _wheel() -> ArrayMesh:
	return PropFx.made("captain:wheel", func(st: SurfaceTool) -> void:
		var wood := Color(WOOD.lightened(0.12), 0.0)
		var brass := Color(GOLD, 0.35)
		for i in 16:
			var a := TAU * i / 16.0
			var b := TAU * (i + 1) / 16.0
			var at := func(x: float, r: float, z: float) -> Vector3: return Vector3(sin(x) * r, cos(x) * r, z)
			for row: Array in [[0.27, 0.36, 0.045, wood], [0.30, 0.33, 0.06, brass]]:
				for s: float in [-1.0, 1.0]:
					var q := [at.call(a, row[0], row[2] * s), at.call(b, row[0], row[2] * s), at.call(b, row[1], row[2] * s), at.call(a, row[1], row[2] * s)]
					if s < 0.0:
						q.reverse()
					PropFx.face(st, q, row[3])
			PropFx.face(st, [at.call(a, 0.36, -0.045), at.call(b, 0.36, -0.045), at.call(b, 0.36, 0.045), at.call(a, 0.36, 0.045)], wood)
			PropFx.face(st, [at.call(a, 0.27, 0.045), at.call(b, 0.27, 0.045), at.call(b, 0.27, -0.045), at.call(a, 0.27, -0.045)], wood)
		for i in 8:
			var way := Vector2(sin(TAU * i / 8.0), cos(TAU * i / 8.0))
			var side := Vector2(way.y, -way.x)
			for part: Array in [[0.05, 0.29, 0.022, wood], [0.34, 0.41, 0.018, brass], [0.40, 0.5, 0.03, wood]]:
				PropFx.sheet(st, PackedVector2Array([way * part[0] - side * part[2], way * part[1] - side * part[2], way * part[1] + side * part[2], way * part[0] + side * part[2]]), part[2] * 2.0, part[3])
		PropFx.sheet(st, PropFx.round_(0.085), 0.14, brass))


## A blue and gold parrot, nose toward +Z, about 1 m from beak to tail.
static func _parrot() -> ArrayMesh:
	return PropFx.made("captain:parrot", func(st: SurfaceTool) -> void:
		var blue := PropFx.paint("2F78DC", 0.15)
		var gold := PropFx.paint("FFC83A", 0.2)
		var dark := PropFx.paint("20304A")
		PropFx.box(st, Vector3(0, 0.0, 0.02), Vector3(0.2, 0.2, 0.4), blue)
		PropFx.box(st, Vector3(0, -0.07, 0.06), Vector3(0.17, 0.12, 0.34), gold)
		PropFx.box(st, Vector3(0, 0.1, 0.27), Vector3(0.18, 0.18, 0.18), blue, 0.8)
		PropFx.box(st, Vector3(0, 0.08, 0.33), Vector3(0.15, 0.1, 0.08), PropFx.paint("FFF6E0", 0.1))
		PropFx.face(st, [Vector3(-0.05, 0.12, 0.36), Vector3(0.05, 0.12, 0.36), Vector3(0, 0.0, 0.47)], dark)
		PropFx.face(st, [Vector3(-0.05, 0.03, 0.36), Vector3(-0.05, 0.12, 0.36), Vector3(0, 0.0, 0.47)], dark)
		PropFx.face(st, [Vector3(0.05, 0.12, 0.36), Vector3(0.05, 0.03, 0.36), Vector3(0, 0.0, 0.47)], dark)
		PropFx.face(st, [Vector3(-0.09, 0.02, -0.16), Vector3(0.09, 0.02, -0.16), Vector3(0.05, 0.0, -0.62), Vector3(-0.05, 0.0, -0.62)], blue)
		for s: float in [-1.0, 1.0]:
			PropFx.face(st, [Vector3(0.09 * s, 0.07, 0.16), Vector3(0.36 * s, 0.13, 0.14), Vector3(0.36 * s, 0.11, -0.12), Vector3(0.09 * s, 0.05, -0.14)], blue)
			PropFx.face(st, [Vector3(0.36 * s, 0.13, 0.14), Vector3(0.68 * s, 0.07, -0.08), Vector3(0.36 * s, 0.11, -0.12)], gold))


## Parrots that wheel up and away from `at`.
static func _flock(root: Node3D, count: int, r: float, high: float, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, _parrot(), count, life + delay, r + high + 1.0, func(i: int, t: float) -> Transform3D:
		var k := (t - delay - 0.05 * i) / (life - 0.05 * count)
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var a := TAU * i / count + k * 5.0
		var far := r * (0.35 + 0.65 * k)
		var flap := 0.62 + 0.38 * sin(t * 30.0 + i * 1.7)
		var face := Basis(Vector3.UP, a + PI * 0.5) * Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.BACK, 0.3)
		return Transform3D(face * Basis.from_scale(Vector3(flap, 1.0, 1.0) * size * PropFx.pop(k, 1.0, 0.12, 0.2)), Vector3(sin(a) * far, 0.7 + high * k, cos(a) * far)))


# --------------------------------------------------------------- effects

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var skin := SkinKit.painting
	if rec.ground == "manifest":
		# The three signs keep the crates' own colors.
		super(root, rec, sc)
	SkinKit.painting = null
	var ear := Vector3(0.25, 2.0, -0.1) * sc
	match rec.ground:
		"manifest":
			_compass(root, 0.9 * sc, 0.8)
		"comms":
			_whistle(root, ear, 1.0 * sc, 3, 0.45)
			_compass(root, 0.95 * sc, 0.5)
		"resupply":
			_all_hands(root, sc)
		_:
			_compass(root, 1.05 * sc, 0.75)
			_whistle(root, ear, 0.9 * sc, 3)
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 0.6 * sc, 9)
	SkinKit.painting = skin


## The pipe whistle: short arcs blown up and to both sides.
func _whistle(root: Node3D, at: Vector3, size: float, count := 4, life := 0.7) -> void:
	var up := []
	for side in [0.0, 1.0, -1.0]:
		for i in count:
			var r := size * (0.3 + 0.7 * (i + 1.0) / count)
			up.append([Transform3D(Basis(Vector3.BACK, -side * 1.75) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * r), at), 0.07 * i, 0.2 * size])
	StrandFx.up(root, StrandFx.arc(0.95), BRASS, up, life, {"swell": Vector2(0.55, 1.1)})


## Resupply: a great compass opens on the deck, the wheel comes up over him and
## spins, spray stands up all round and the parrots carry the order off.
func _all_hands(root: Node3D, sc: float) -> void:
	_compass(root, 2.6 * sc, 1.1)
	TideFx.wave(root, WATER, 0.8 * sc, 3.0 * sc, 0.75 * sc, 0.85, {"swirl": 0.5, "thick": 0.6})
	var lean := Basis(Vector3.RIGHT, -0.55)
	PropFx.play(root, _wheel(), 1, 1.2, 5.0, func(_i: int, t: float) -> Transform3D:
		var up := 1.0 - pow(1.0 - clampf(t / 0.35, 0.0, 1.0), 2.0) if t < 0.35 else 1.0
		return Transform3D(lean * Basis(Vector3.BACK, -t * 5.0) * Basis.from_scale(Vector3.ONE * 1.7 * sc * PropFx.pop(t, 1.2, 0.2, 0.25)), Vector3(0, lerpf(1.2, 3.0, up), -0.5) * sc))
	_flock(root, 6, 2.4 * sc, 2.8 * sc, 0.75 * sc, 1.2, 0.1)
	_whistle(root, Vector3(0, 2.3, 0) * sc, 1.6 * sc, 4, 0.8)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	super(root, rec, sc, u, src)
	SkinKit.painting = null
	_compass(root, 0.9 * sc, 0.7)
	Sea.splash(root, WATER, Vector3(0, 0.15, 0), 0.6 * sc, 8)
	return true


## Comms Burst: the ship's wheel, thrown spinning, with the bow wave under it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	PropFx.play(node, _wheel(), 1, 60.0, w * 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.75) * Basis(Vector3.BACK, -t * 13.0) * Basis.from_scale(Vector3.ONE * w * 1.35), Vector3.ZERO))
	var rings := []
	for i in 3:
		rings.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * w * (0.5 + 0.17 * i)), Vector3(0, 0, w * (-0.55 + 0.5 * i))), 0.0, 0.15 * w])
	StrandFx.up(node, StrandFx.hoop(), BRASS, rings, 60.0, {"taper": 0.0, "beads": 4.0, "bead_speed": 3.0})
	node.add_child(AbilityFx.sprite(Color(GOLD, 0.6), 0.6 * w, "dot", Vector3.ZERO))
	AbilityFx.particles(node, {"tex": "dot", "col": Color(WATER[2], 0.9), "size": 0.13, "amount": 26, "life": 0.45,
		"dir": Vector3(0, 0.7, -1), "spread": 40.0, "speed": 3.0, "gravity": Vector3(0, -9, 0), "pos": Vector3(0, -0.4, 0), "world": true})


## The one it silences gets a face full of sea, and a ring of whistle.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "comms":
		return
	SkinKit.painting = null
	Sea.splash(root, WATER, Vector3(0, 0.3 * sc, 0), 1.1 * sc, 16)
	_compass(root, 0.8 * sc, 0.55, Vector3(0, 0.9 * sc, 0), 3.0)
	_static_brass(root, Vector3(0, 0.6 * sc, 0), 0.7 * sc, 8, 0.5)


func _static_brass(root: Node3D, at: Vector3, size: float, count: int, life: float) -> void:
	var bolts := []
	for i in count:
		var way := Basis(Vector3.UP, TAU * i / count) * Basis(Vector3.RIGHT, 0.5 + 1.6 * RiseFx.odd(i * 3))
		bolts.append([Transform3D(way * Basis.from_scale(Vector3.ONE * size * (0.8 + 0.5 * RiseFx.odd(i))), at), 0.02 * i, size * 0.2])
	StrandFx.up(root, StrandFx.line(), SEA, bolts, life, {"wriggle": size * 0.28, "wriggle_size": 6.0})


## The spot is marked with a compass, and the crate lands in a burst of spray.
func _crate(crate: Pickup, body: Node3D, rec: Dictionary) -> void:
	var skin := SkinKit.painting
	SkinKit.painting = null
	var c := Pickup.kind_color(crate.kind, rec.color)
	var spot := body.get_parent() as Node3D
	var air: float = crate.delay
	if air > 0.0:
		_compass(spot, 1.0, air + 0.3, Vector3(0, 0.09, 0), 1.2)
		# A ring in the crate's own color closes on it, as for everyone.
		StrandFx.up(spot, StrandFx.hoop(), StrandFx.tint(c), [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1), Vector3(0, 0.1, 0)), 0.0, 0.2],
			[Transform3D(Basis.from_scale(Vector3.ONE * 1.1), Vector3(0, 0.1, 0)), air * 0.4, 0.2]], air * 0.75, {"taper": 0.0, "swell": Vector2(1.0, 0.35)})
		# Two parrots carry it down and let go.
		PropFx.play(body, _parrot(), 2, air + 0.5, 4.0, func(i: int, t: float) -> Transform3D:
			var s := 1.0 if i == 0 else -1.0
			var off := maxf(t - air, 0.0)
			var flap := 0.62 + 0.38 * sin(t * 32.0 + i * 1.7)
			return Transform3D(Basis(Vector3.UP, 0.5 * s) * Basis.from_scale(Vector3(flap, 1, 1) * 0.6 * clampf((air + 0.5 - t) / 0.2, 0.0, 1.0)), Vector3(0.36 * s + off * 2.6 * s, 0.95 + off * 3.4, off * 1.2)))
		Sea.splash(spot, WATER, Vector3(0, 0.15, 0), 1.0, 16, maxf(air - 0.04, 0.0))
	var signs := []
	var stay: float = crate.duration + air
	var beat := 0.9
	for i in mini(ceili(stay / beat), 12):
		signs.append([StrandFx.facing(Vector3(0, 0.95, 0), 0.5), air + 0.1 + beat * i, 0.17])
	StrandFx.up(spot, _sign(crate.kind), StrandFx.tint(c), signs, beat * 1.5, {"taper": 0.0, "climb": 0.5})
	SkinKit.painting = skin


## Homing Beacon: a compass that stays under the tagged ally, and a ring of
## compass needles that turns round them.
func _beacon(tag: Construct, root: Node3D, _rec: Dictionary) -> void:
	var skin := SkinKit.painting
	SkinKit.painting = null
	if AbilityFx._ok(tag.caster) and AbilityFx._ok(tag.target) and tag.caster != tag.target:
		var link := StrandFx.cord(tag.caster, tag.target, 0.5, BRASS, [], 0.24)
		if link != null:
			link.from_up = 1.9
	var life: float = tag.time_left()
	_compass(root, 1.15, life, Vector3(0, 0.09, 0), 0.7)
	var needles := []
	for i in 4:
		needles.append([Transform3D(Basis(Vector3.UP, TAU * i / 4.0) * Basis.from_scale(Vector3.ONE * 1.02), Vector3(0, 0.95, 0)), 0.0, 0.22])
	StrandFx.up(root, StrandFx.arc(0.8), SEA, needles, life, {"spin": 1.6, "swell": Vector2(1.9, 1.0), "taper": 0.6})
	var pings := []
	for i in mini(ceili(life / 0.55), 16):
		pings.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.8), Vector3(0, 0.25, 0)), 0.55 * i, 0.18])
	StrandFx.up(root, StrandFx.hoop(), BRASS, pings, 0.85, {"taper": 0.0, "climb": 2.3, "swell": Vector2(1.0, 0.55)})
	Sea.splash(root, WATER, Vector3(0, 0.15, 0), 0.8, 12)
	SkinKit.painting = skin


## Basic attack: a doubloon that spins off the chart, a wake of spray behind.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	PropFx.play(node, Deep.coin(GOLD), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, t * 17.0) * Basis(Vector3.RIGHT, 1.2) * Basis.from_scale(Vector3.ONE * 0.42), Vector3(0, 0, 0.12)))
	var bows := []
	for i in 3:
		bows.append([Transform3D(Basis.from_scale(Vector3.ONE * (0.18 + 0.12 * i)), Vector3(0, 0, 0.1 - 0.28 * i)), 0.0, 0.11 - 0.015 * i])
	StrandFx.up(node, StrandFx.arc(1.9), SEA, bows, HandShots.FLIGHT, {"taper": 0.5})
	HandShots.streak(node, BRASS, 0.8, 0.12, Vector3(0, 0, 0.1), 10.0)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, BRASS, 0.26, 0.26, 0.05, 0.1)
	HandShots.burst(f, SEA, 4, 0.3, 0.07, 0.2)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	PropFx.play(root, _rose(), 1, 0.32, 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.UP, t * 3.0) * Basis.from_scale(Vector3.ONE * 0.85 * PropFx.pop(t, 0.32, 0.1, 0.12)), Vector3.ZERO))
	Sea.splash(root, WATER, Vector3.ZERO, 0.4, 7)
	Deep.toss(root, Deep.coin(GOLD), 2, Vector3.ZERO, 1.8, 2.0, 0.2, 0.5)


# ------------------------------------------------------ leaving and dying

## His deck has just slid away with him on it: the wake closes and the compass
## he sailed by fades.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_compass(root, 1.5 * sc, 1.3, Vector3(0, 0.09, 0), 1.0)
	Sea.pool(root, WATER, 1.6 * sc, 1.3, {"thick": 0.6, "spread": 0.3})
	Sea.splash(root, WATER, Vector3(0, 0.6, 0), 1.1 * sc, 20)
	return true


## The deck goes down under him. The parrot is the model's own.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, WATER, 1.8 * sc, VoyagerMoments.BODY_GONE + 1.3, {"thick": 0.55, "spread": 1.2})
	# His back meets the floor at 1.2 and shakes the coins out of his coat.
	Sea.splash(root, WATER, Vector3(0, 0.15, -0.4) * sc, 0.9 * sc, 16, 1.17)
	Deep.toss(root, Deep.coin(GOLD), 5, Vector3(0, 0.3 * sc, 0), 1.4, 2.0, 0.16 * sc, 0.8, 1.19)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.2 * sc, 20)
		Sea.bubbles(root, Color("BFEFFF"), 12, 0.8 * sc, 1.2 * sc, 1.0))
	return true
