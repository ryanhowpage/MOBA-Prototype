extends "res://visuals/fx_kits/matriarch.gd"
## Topiary (Matriarch): a garden that got up. Clipped leaves and white petals
## fly where the violet dust did, rose bushes spring up in place of torn deck,
## and small hedge animals run in her Stampede. Presentation only: reach,
## timing and team lines are Matriarch's own.

const Stone := preload("res://visuals/fx_kits/skins/stone_snow.gd")
const Wild := preload("res://visuals/wild_shapes.gd")
const HEDGE := ["56633E", "7C8A5A", "A8B07E"]


func _init() -> void:
	super()
	night = [Color("6E6430"), Color("CFC07A"), Color("FFFBEA")]
	sound = [Color("7C6A34"), Color("E6D696"), Color("FFFDF0")]
	gold = [Color("7C6A34"), Color("F0DCA0"), Color("FFFFF4")]


# --------------------------------------------------------------- the garden

static func leaf() -> ArrayMesh:
	return PropFx.made("topi_leaf", func(st: SurfaceTool) -> void:
		Wild.leaf(st, Transform3D.IDENTITY, 1.0, 0.62, PropFx.paint(HEDGE[0]), PropFx.paint(HEDGE[2], 0.06)))


static func petal() -> ArrayMesh:
	return PropFx.made("topi_petal", func(st: SurfaceTool) -> void:
		Wild.leaf(st, Transform3D.IDENTITY, 0.8, 0.7, PropFx.paint("EBD9C4", 0.1), PropFx.paint("FFFFFF", 0.3), 0.6))


## A clipped lump of hedge round `at`, with light and dark leaves in it.
static func _lump(st: SurfaceTool, at: Vector3, r: float, squash := 1.0) -> void:
	Stone._ball(st, func(e: float, a: float) -> Array:
		var k := sin(a * 7.0 + at.x * 31.0 + e * 3.0) * cos(e * 6.0 + at.y * 17.0)
		var c := Color(HEDGE[1]).lerp(Color(HEDGE[2]), clampf(0.35 + 0.35 * sin(e) + 0.45 * k, 0.0, 1.0))
		if k < -0.45:
			c = Color(HEDGE[0])
		return [r * (1.0 + 0.07 * k), Color(c, 0.03)], squash, at, 12, 7)


static func _bloom(st: SurfaceTool, at: Vector3, way: Vector3, r: float) -> void:
	var turn := Basis(Quaternion(Vector3.UP, way.normalized())) if way.normalized().dot(Vector3.UP) > -0.99 else Basis.IDENTITY
	Wild.flower(st, Transform3D(turn, at), r, PropFx.paint("F0DCCB", 0.12), PropFx.paint("FFFFFF", 0.35), 6, PropFx.paint("F6E3A8", 0.5))


## A rose bush one unit tall, white roses all round it.
static func bush(kind := 0) -> ArrayMesh:
	return PropFx.made("topi_bush%d" % kind, func(st: SurfaceTool) -> void:
		if kind == 0:
			_lump(st, Vector3(0, 0.4, 0), 0.42, 0.95)
			_lump(st, Vector3(0.05, 0.76, 0), 0.26, 0.9)
		else:
			# A standard: one round head on a stem, in a terracotta pot.
			PropFx.lathe(st, [[0.12, 0.0, PropFx.paint("A8663E")], [0.17, 0.2, PropFx.paint("C98552")], [0.2, 0.21, PropFx.paint("C98552")], [0.2, 0.27, PropFx.paint("A8663E")], [0.0, 0.25, PropFx.paint("5A4030")]], 12)
			PropFx.box(st, Vector3(0, 0.38, 0), Vector3(0.05, 0.3, 0.05), PropFx.paint("7A5C3A"))
			_lump(st, Vector3(0, 0.74, 0), 0.29, 0.95)
		for i in 11:
			var up := 0.95 - 1.35 * (i + 0.5) / 11.0
			var a := i * 2.39996
			var way := Vector3(sin(a) * sqrt(1.0 - up * up), up, cos(a) * sqrt(1.0 - up * up))
			_bloom(st, (Vector3(0, 0.46, 0) + way * Vector3(0.41, 0.5, 0.41)) if kind == 0 else (Vector3(0, 0.74, 0) + way * 0.29), way, 0.1 + 0.04 * RiseFx.odd(i)))


## The hedge animals, running toward +Z: an elephant, a rabbit, a swan and a
## squirrel, about 1.7 m tall at size 1.
static func animal(kind: int) -> ArrayMesh:
	return PropFx.made("topi_animal%d" % kind, func(st: SurfaceTool) -> void:
		var pot := func(z: float, r: float) -> void:
			PropFx.lathe(st, [[r * 0.75, 0.0, PropFx.paint("A8663E")], [r, 0.22, PropFx.paint("C98552")], [r * 1.12, 0.23, PropFx.paint("C98552")], [r * 1.12, 0.3, PropFx.paint("A8663E")], [0.0, 0.3, PropFx.paint("5A4030")]], 12, 0.0, TAU, Vector3(0, 0, z))
		match kind:
			0:
				_lump(st, Vector3(0, 0.98, -0.15), 0.56, 0.86)
				_lump(st, Vector3(0, 1.28, 0.55), 0.38)
				for s: float in [-1.0, 1.0]:
					_lump(st, Vector3(0.44 * s, 1.36, 0.42), 0.3, 1.1)
					for z: float in [-0.45, 0.2]:
						_lump(st, Vector3(0.28 * s, 0.42, z), 0.2, 1.7)
					PropFx.box(st, Vector3(0.16 * s, 1.06, 0.96), Vector3(0.07, 0.07, 0.34), PropFx.paint("EFE8DA", 0.15), 0.6)
				for i in 4:
					_lump(st, Vector3(0, 1.12 - 0.2 * i, 0.92 + 0.05 * i), 0.15 - 0.015 * i)
			1:
				_lump(st, Vector3(0, 0.62, -0.15), 0.5, 0.95)
				_lump(st, Vector3(0, 1.05, 0.34), 0.33)
				_lump(st, Vector3(0, 0.7, -0.68), 0.18)
				for s: float in [-1.0, 1.0]:
					_lump(st, Vector3(0.15 * s, 1.55, 0.2), 0.13, 2.6)
					_lump(st, Vector3(0.27 * s, 0.2, 0.2), 0.16)
			2:
				_lump(st, Vector3(0, 0.62, -0.1), 0.52, 0.72)
				_lump(st, Vector3(0, 0.8, -0.62), 0.24, 0.8)
				for i in 5:
					_lump(st, Vector3(0, 0.78 + 0.2 * i, 0.36 + 0.16 * sin(i * 1.0)), 0.16 - 0.01 * i)
				_lump(st, Vector3(0, 1.68, 0.5), 0.18)
				PropFx.box(st, Vector3(0, 1.66, 0.74), Vector3(0.1, 0.07, 0.24), PropFx.paint("E8B050", 0.15), 0.5)
				pot.call(-0.1, 0.42)
			3:
				_lump(st, Vector3(0, 0.62, 0.05), 0.4, 1.2)
				_lump(st, Vector3(0, 1.16, 0.26), 0.28)
				for i in 5:
					_lump(st, Vector3(0, 0.45 + 0.27 * i, -0.52 - 0.14 * sin(i * 0.9)), 0.23 + 0.02 * sin(i * 0.9))
				for s: float in [-1.0, 1.0]:
					_lump(st, Vector3(0.14 * s, 1.44, 0.2), 0.09, 1.4)
				pot.call(0.05, 0.36)
		for i in 5:
			var a := i * 1.3 - 0.4
			_bloom(st, Vector3(sin(a) * 0.45, 0.95 + 0.1 * (i % 2), cos(a) * 0.45 - 0.1), Vector3(sin(a), 0.5, cos(a)), 0.12)
		for s: float in [-1.0, 1.0]:
			# Two buttons for eyes.
			var eye: Vector3 = [Vector3(0.3, 1.38, 0.82), Vector3(0.22, 1.14, 0.58), Vector3(0.14, 1.72, 0.62), Vector3(0.18, 1.22, 0.47)][kind]
			PropFx.box(st, eye * Vector3(s, 1, 1), Vector3.ONE * 0.09, PropFx.paint("2E2A20")))


# --------------------------------------------------------------- her pieces

func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.55) -> void:
	PuffFx.burst(root, Color("9A8C5C"), Color("F2EAD0"), puffs, life, thick * 0.55, {"dense": 0.2, "rise": 0.5})
	# Every third puff takes leaves along.
	PropFx.play(root, leaf(), puffs.size() * 2, life + 0.35, 8.0, func(i: int, t: float) -> Transform3D:
		var p: Array = puffs[i / 2]
		var s: float = t - p[3]
		var last := life + 0.3 - 0.2 * RiseFx.odd(i * 3)
		if s <= 0.0 or s >= last:
			return PropFx.GONE
		var way: Vector3 = (p[1] as Vector3) + Vector3(RiseFx.odd(i) - 0.5, 1.4 * RiseFx.odd(i * 7) + 0.6, RiseFx.odd(i * 5) - 0.5)
		var at: Vector3 = p[0] + way * (1.0 - exp(-2.6 * s)) / 2.6 + Vector3(0, -0.9 * s * s, 0)
		at.y = maxf(at.y, 0.04)
		return Transform3D(Basis(Vector3(RiseFx.odd(i * 3) - 0.5, 1, RiseFx.odd(i * 9) - 0.5).normalized(), i + s * 7.0) * Basis(Vector3.RIGHT, 1.0) * Basis.from_scale(Vector3.ONE * 0.27 * clampf(s / 0.06, 0.001, 1.0) * clampf((last - s) / 0.2, 0.001, 1.0)), at))


func _earth(root: Node3D, puffs: Array, life := 0.7, thick := 0.5) -> void:
	PuffFx.burst(root, Color("5C4A36"), Color("B8A282"), puffs, life, thick, {"dense": 0.3, "rise": 0.3})


## White petals that come down slowly.
func _stars(root: Node3D, count: int, at: Vector3, ring: float, _speed := 1.2, life := 0.9) -> void:
	Wild.fall(root, petal(), maxi(count, 3), ring + 0.2, at.y + 0.5, life + 0.4, 0.2, 0.7)


func _slabs(root: Node3D, pieces: Array, life: float) -> void:
	for k in 2:
		var mine := []
		for i in pieces.size():
			if i % 2 == k:
				var p: Array = pieces[i]
				var at: Transform3D = p[0]
				var big := at.basis.get_scale().y
				# Upright: a bush doesn't lie down like a slab.
				mine.append([Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3.ONE * big * 1.35), at.origin), p[1]])
		if not mine.is_empty():
			Wild.stand(root, bush(k), mine, life + 0.25, {}, 0.07, 0.12)


func _chips(root: Node3D, count: int, at: Vector3, way: Vector3) -> void:
	var side := Vector3.UP.cross(way)
	PropFx.play(root, bush(0), 4, 0.85, 7.0, func(i: int, t: float) -> Transform3D:
		var s := t - 0.1
		if s <= 0.0:
			return PropFx.GONE
		var p := PropFx.thrown(i, 4, s, Vector3.ZERO, 0.6, 2.8, 0.3, 0.75)
		return Transform3D(p.basis, p.origin + at + way * 5.0 * s + side * (i - 1.5) * 1.2 * s))
	Wild.scatter(root, petal(), count, at, 2.2, 3.2, 0.2, 0.9, 0.1)


# ------------------------------------------------------------- the stampede

func herd_bodies(_rec: Dictionary) -> Array:
	return [animal(0), animal(1), animal(2), animal(3)]


func herd_paint(_rec: Dictionary) -> ShaderMaterial:
	return Wild.paint(0.8)


## They hop, one after the other.
func herd_step(i: int, t: float, _rec: Dictionary) -> Transform3D:
	var beat := t * 9.5 + i * 2.1
	var hop := absf(sin(beat))
	return Transform3D(Basis(Vector3.RIGHT, 0.24 * cos(beat) * signf(sin(beat))) * Basis.from_scale(Vector3(1.05 - 0.1 * hop, 0.9 + 0.16 * hop, 1.05 - 0.1 * hop)), Vector3(0, 0.42 * hop, 0))


func herd_dust(root: Node3D, ahead: Vector3, side: Vector3, w: float, n: int, rec: Dictionary) -> void:
	_earth(root, [[side * w * 0.3 + Vector3(0, 0.2, 0), ahead * 1.6 + Vector3(0, 0.7, 0), 0.8, 0.0], [side * w * -0.3 + Vector3(0, 0.2, 0), ahead * 1.6 + Vector3(0, 0.7, 0), 0.8, 0.05]], 0.65, 0.35)
	Wild.fall(root, leaf() if n % 2 == 0 else petal(), 7, w * 0.42, 1.5, 1.0, 0.24, 0.3)
	if n % 4 == 1:
		# Roses come up where they have passed.
		var s := 1.0 if n % 8 == 1 else -1.0
		Wild.stand(root, bush(0), [[Transform3D(Basis(Vector3.UP, n) * Basis.from_scale(Vector3.ONE * 0.6), side * w * 0.4 * s), 0.15]], 1.3)


func ear_dust(root: Node3D, ahead: Vector3, side: Vector3, _rec: Dictionary) -> void:
	_dust(root, [[side * 0.75 + ahead * 0.55 + Vector3(0, 1.7, 0), -ahead * 1.8 + side * 0.4, 0.4, 0.0], [side * -0.75 + ahead * 0.55 + Vector3(0, 1.7, 0), -ahead * 1.8 - side * 0.4, 0.4, 0.0]], 0.75, 0.4)
	_stars(root, 3, ahead * 0.4 + Vector3(0, 1.5, 0), 0.8)


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	if what == "call":
		var r := float(ev.get("r", 3.0))
		Wild.swirl(root, petal(), 18, r * 0.25, r * 0.9, 0.4, 1.7, 0.24, 1.0, 3.0)
	elif what == "lift" and target != null:
		var on := AbilityFx.attach_root(target, 1.0)
		if on != null:
			Wild.swirl(on, petal(), 9, 0.9, 0.55, 0.3, 1.9, 0.2, 0.9, 5.0)


func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var reach := clampf(gap - 0.1, 0.9, 2.2)
	StrokeFx.sweep(pivot, night, 1.6, 0.22, [[StrokeFx.at(Vector3.ZERO, reach, 0.0, 0.35), 0.0]], 0.28)
	Wild.scatter(pivot, leaf(), 5, Vector3(0, 0, reach), 1.8, 2.0, 0.22, 0.65, 0.05)
	Wild.scatter(pivot, petal(), 4, Vector3(0, 0, reach), 1.5, 2.2, 0.18, 0.75, 0.05)
	return rec.has("skin")
