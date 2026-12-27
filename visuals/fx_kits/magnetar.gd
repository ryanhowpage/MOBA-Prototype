extends FxKit
## Magnetar's effects: magnetic field lines that loop up off the deck, a
## neutron star, and loose iron that goes wherever her field sends it.

## Outer glow, body and heart of her field lines and her star.
const FIELD := ["C46A08", "FFC23A", "FFF6DC"]
const PINK := ["A83A92", "FF8CD8", "FFF0FA"]
const IRON := Color("3E434F")

static var _loops := {}


func _init() -> void:
	shader = preload("res://visuals/fx_kits/magnetar.gdshader")
	grounds = ["fluxline", "field_line", "repulse", "attract", "neutron"]
	shapes = ["starcore"]


## Half a dipole's field line: from the pole at the origin out to 1 m and back,
## in the plane of +X and +Y, 0.77 m tall and centered.
static func _loop() -> ArrayMesh:
	if not _loops.has("loop"):
		var pts := []
		for i in 33:
			var a := PI * i / 32.0
			var r := pow(sin(a), 2.0)
			pts.append(Vector3(sin(a) * r, cos(a) * r, 0))
		_loops["loop"] = StrandFx.strip(pts)
	return _loops["loop"]


## An arch one meter wide and one tall, feet on the deck at x = -0.5 and 0.5.
static func _arch() -> ArrayMesh:
	if not _loops.has("arch"):
		var pts := []
		for i in 25:
			var a := PI * i / 24.0
			pts.append(Vector3(-cos(a) * 0.5 * (1.0 + 0.25 * sin(a) * absf(cos(a))), pow(sin(a), 0.8), 0))
		_loops["arch"] = StrandFx.strip(pts)
	return _loops["arch"]


## `count` field lines round a pole at height `y`, reaching `r` out and `tall`
## as high as a real one.
static func _dipole(count: int, r: float, y: float, tall := 1.0, width := 0.14, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(r, r * tall, r)), Vector3(0, y, 0)), delay + 0.02 * (i % 3), width])
	return out


## Bits of iron pulled in to `at` from a circle `r` wide.
static func _pull(root: Node3D, at: Vector3, r: float, count: int, life: float, delay := 0.0) -> void:
	OrbitFx.hang(root, TossFx.shard(), IRON, Color(FIELD[1]), OrbitFx.ring(count, r, at.y + 0.1, Vector3.ONE * 0.42, delay, 0.8, 0.35),
		life, {"spin": 0.6, "enter": 0.12, "from_y": -at.y, "leave": life * 0.75, "to_r": 0.05, "to_y": 0.0, "whirl": 1.6, "tumble": 7.0, "glow": 1.2, "metal": 0.6, "rough": 0.35})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"field_line":
			# The field snaps into line behind the shot.
			StrandFx.up(root, _loop(), FIELD, _dipole(6, 1.25 * sc, 1.35 * sc, 1.1), 0.5, {"swell": Vector2(0.35, 1.0), "beads": 2.0, "bead_speed": 2.0, "spin": 2.0})
		"repulse":
			# land() throws the field out to its real reach.
			StrandFx.up(root, _loop(), PINK, _dipole(6, 1.0 * sc, 1.2 * sc, 1.5, 0.18), 0.3, {"swell": Vector2(1.2, 0.4), "spin": 3.0})
		"attract":
			StrandFx.up(root, _loop(), FIELD, _dipole(8, 1.5 * sc, 1.3 * sc, 1.0), 0.5, {"swell": Vector2(1.0, 0.25), "beads": 3.0, "bead_speed": -2.0, "spin": -2.0})
			_pull(root, Vector3(0, 1.3 * sc, 0), 1.6 * sc, 10, 0.45)
		"neutron":
			StrandFx.up(root, _loop(), FIELD, _dipole(10, 1.7 * sc, 1.3 * sc, 1.25, 0.16), 0.8, {"swell": Vector2(0.3, 1.0), "beads": 2.0, "bead_speed": 1.5, "spin": 1.5})
			StrandFx.up(root, StrandFx.line(), FIELD, [[Transform3D(Basis.from_scale(Vector3(1, 3.4 * sc, 1)), Vector3(0, 0.6 * sc, 0)), 0.0, 0.4]], 0.6, {"draw_time": 0.1})
		_:
			# Flux: her field flares as the pull goes out.
			StrandFx.up(root, _loop(), FIELD, _dipole(6, 1.3 * sc, 1.6 * sc, 1.2, 0.13), 0.6, {"swell": Vector2(1.1, 0.4), "beads": 2.0, "bead_speed": -2.0, "spin": 2.0})


## Flux at four stacks: field lines close round the enemy and iron streaks off
## toward her.
func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	StrandFx.up(root, _loop(), FIELD, _dipole(8, 1.35, 1.0, 1.35, 0.16), 0.65, {"swell": Vector2(1.15, 0.3), "beads": 3.0, "bead_speed": -2.5, "spin": -3.0})
	_pull(root, Vector3(0, 1.0, 0), 1.4, 9, 0.4)
	StrandFx.cord(target, u, 0.5, FIELD, [], 0.26)
	return true


## Attract gathers and Neutron Core burns in the air for its whole charge.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var r: float = area.radius
	var wait: float = area.delay
	if rec.ground == "attract":
		# Field lines rise all round the rim and reach over to the middle.
		var arches := []
		for i in 10:
			var a := TAU * i / 10.0
			var way := Basis(Vector3.UP, a) * Basis.from_scale(Vector3(r * 0.95, r * 0.5, 1))
			arches.append([Transform3D(way, Basis(Vector3.UP, a) * Vector3(-r * 0.475, 0, 0)), 0.02 * (i % 4), 0.17])
		StrandFx.up(tel, _arch(), FIELD, arches, wait * 1.8, {"draw_time": wait * 0.55, "beads": 2.0, "bead_speed": 2.4, "taper": 0.4})
		return
	# Neutron Core: a star crushed smaller and brighter over the spot, its
	# field turning round it and the deck's loose iron climbing into it.
	var at := Vector3(0, 2.65, -0.3)
	HoleFx.open(tel, at, 0.5, FIELD, wait + 0.06, {"star": true, "open": 0.35, "shut": 0.05, "swell": 0.5, "spin": 1.6, "tilt": 0.3})
	StrandFx.up(tel, _loop(), FIELD, _shift(_dipole(9, r * 0.62, 0.0, 1.0, 0.15), at), wait * 1.8,
		{"swell": Vector2(0.4, 1.0), "beads": 2.0, "bead_speed": -1.2, "spin": 0.9, "taper": 0.7})
	# Its two poles shine like a lighthouse.
	StrandFx.up(tel, StrandFx.line(), FIELD, [[Transform3D(Basis(Vector3.BACK, -0.3) * Basis.from_scale(Vector3(1, 3.0, 1)), at), 0.2, 0.42],
		[Transform3D(Basis(Vector3.BACK, PI - 0.3) * Basis.from_scale(Vector3(1, 2.6, 1)), at), 0.2, 0.42]], wait * 1.8, {"beads": 1.0, "bead_speed": 3.0, "taper": 0.6})
	for wave in 3:
		OrbitFx.hang(tel, TossFx.shard(), IRON, Color(FIELD[1]), OrbitFx.ring(8, r * 0.8, 0.35, Vector3.ONE * 0.45, wait * wave / 3.2, 0.7, 0.2, wave * 0.4),
			wait * 0.42, {"spin": 0.9, "enter": wait * 0.12, "from_y": -0.4, "leave": wait * 0.3, "to_r": 0.06, "to_y": at.y - 0.3, "whirl": 2.6, "tumble": 5.0, "glow": 1.2, "metal": 0.6, "rough": 0.35})


static func _shift(pieces: Array, by: Vector3) -> Array:
	for p: Array in pieces:
		p[0].origin += by
	return pieces


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	match rec.ground:
		"repulse":
			# The whole field is thrown outward, iron and dust with it.
			StrandFx.up(root, _loop(), PINK, _dipole(12, r * 0.98, 0.95, 0.95, 0.24), 0.5, {"swell": Vector2(0.25, 1.0), "taper": 0.4})
			StrandFx.up(root, _loop(), FIELD, _dipole(8, r * 0.7, 0.95, 1.4, 0.2), 0.45, {"swell": Vector2(0.2, 1.0), "taper": 0.4, "spin": 1.0})
			StrandFx.up(root, StrandFx.hoop(), FIELD, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.95), Vector3(0, 0.35, 0)), 0.0, 0.34]], 0.4, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
			TossFx.fling(root, TossFx.shard(), IRON, Color(FIELD[1]), 16, Vector3(0, 0.7, 0), {"out": r * 3.4, "up": 3.0, "ring": 0.5, "size": 0.28, "life": 0.6, "heat": 1.0, "drag": 2.5})
		"attract":
			# The lines snap shut and drag everything to one point.
			StrandFx.up(root, _loop(), FIELD, _dipole(12, r, 0.8, 0.8, 0.22), 0.45, {"swell": Vector2(1.0, 0.08), "taper": 0.5, "spin": -2.0})
			StrandFx.up(root, StrandFx.hoop(), FIELD, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.95), Vector3(0, 0.3, 0)), 0.0, 0.32], [Transform3D(Basis.from_scale(Vector3.ONE * r * 0.9), Vector3(0, 0.9, 0)), 0.05, 0.22]],
				0.42, {"swell": Vector2(1.0, 0.1), "taper": 0.0})
			_pull(root, Vector3(0, 0.7, 0), r * 0.95, 18, 0.45)
			AbilityFx.flash(root, Vector3(0, 0.8, 0), Color(FIELD[1]), 1.6, 0.4)
		"neutron":
			# The star lets go: light up both poles, its field torn open and a
			# shell of hot iron.
			HoleFx.open(root, Vector3(0, 1.2, -0.2), r * 0.42, FIELD, 0.4, {"star": true, "open": 0.09, "shut": 0.28, "spin": 4.0})
			RayFx.light(root, [FIELD[0], FIELD[1], FIELD[2]], [RayFx.column(Vector3(0, 0.05, -0.2), r * 0.5, 8.0)], 0.6, {"floor": r * 0.7})
			StrandFx.up(root, _loop(), FIELD, _dipole(14, r * 0.98, 1.0, 1.15, 0.3), 0.7, {"swell": Vector2(0.15, 1.0), "taper": 0.3})
			StrandFx.up(root, _loop(), PINK, _dipole(7, r * 0.7, 1.2, 1.9, 0.22), 0.6, {"swell": Vector2(0.15, 1.0), "taper": 0.3, "spin": 1.2})
			StrandFx.up(root, StrandFx.hoop(), FIELD, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.96), Vector3(0, 0.25, 0)), 0.0, 0.5]], 0.5, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
			TossFx.fling(root, TossFx.shard(), IRON, Color(FIELD[1]), 24, Vector3(0, 1.0, -0.2), {"out": r * 2.4, "up": 6.0, "ring": 0.4, "size": 0.34, "life": 1.0, "heat": 1.4, "drag": 1.6})
			PuffFx.burst(root, Color("5A4A38"), Color("E8C890"), PuffFx.ring(12, r * 0.45, r * 0.5, r * 1.6, 0.6), 0.9, 0.45, {"glow": 0.2})


## A chip of the star in her collar, with its own two rings, drawing a field
## line out behind it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	HoleFx.open(node, Vector3.ZERO, w * 0.3, FIELD, 60.0, {"star": true, "open": 0.05, "tilt": 0.9, "spin": 5.0})
	StrandFx.up(node, _loop(), FIELD, _dipole(4, w * 0.95, 0.0, 1.0, 0.09), 600.0, {"spin": 9.0, "taper": 0.6})
	var back := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(1, 1.7, 1)), Vector3.ZERO)
	StrandFx.up(node, StrandFx.line(), FIELD, [[back, 0.0, w * 0.6]], 600.0, {"wriggle": 0.06, "beads": 2.0, "bead_speed": 4.0, "taper": 0.6})


## Field Line's lasting line: loops of field stand along it like the arches over
## a sunspot, hopping from side to side, with iron filings bristling at their
## feet for as long as it slows.
func dress(zone, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "field_line":
		return false
	var far: float = zone.a.distance_to(zone.b)
	var w: float = zone.width
	var arches := []
	var n := clampi(int(far / 0.62), 2, 18)
	for i in n:
		var u := (i + 0.5) / n
		var odd := RiseFx.odd(i * 3 + 1)
		var way := Basis(Vector3.UP, 0.55 if i % 2 == 0 else -0.55) * Basis(Vector3.RIGHT, 0.3 * (odd - 0.5))
		arches.append([Transform3D(way * Basis.from_scale(Vector3(w * 1.02, 0.5 + 0.35 * odd, 1)), Vector3(0, 0.02, (u - 0.5) * far)), 0.14 * u, 0.2])
	var lines: Array = [StrandFx.up(root, _arch(), FIELD, arches, 600.0, {"beads": 1.0, "bead_speed": 1.3, "taper": 0.3, "wriggle": 0.02})]
	var along := Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, far + w * 0.4, 1)), Vector3(0, 0.12, -far * 0.5 - w * 0.2))
	lines.append(StrandFx.up(root, StrandFx.line(), FIELD, [[along, 0.0, 0.3]], 600.0, {"draw_time": 0.12, "beads": maxf(far / 2.0, 1.0), "bead_speed": 1.0, "wriggle": 0.05}))
	var filings := []
	var m := clampi(int(far * 3.0), 6, 34)
	for i in m:
		var x := (RiseFx.odd(i * 5 + 2) - 0.5) * w * 0.8
		var tip := Basis(Vector3.BACK, -x * 1.1) * Basis(Vector3.RIGHT, (RiseFx.odd(i * 7) - 0.5) * 0.8)
		var big := 0.24 + 0.2 * RiseFx.odd(i * 11 + 3)
		filings.append([Transform3D(tip * Basis.from_scale(Vector3(big * 0.8, big, big * 0.8)), Vector3(x, 0, (float(i) / (m - 1) - 0.5) * far)), 0.14 * i / m])
	RiseFx.up(root, OrbitFx.spike(), IRON, Color(FIELD[1]), filings, zone.duration, 0.5, 0.55)
	var fade := LineFade.new()
	fade.zone = zone
	fade.lines = lines
	root.add_child(fade)
	return true


## Basic attack: a spike of iron flung down a magnet's field lines.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	var iron := DarkRelay.hull_mat(IRON)
	var spin := HandShots.spinner(node, 12.0)
	for p in [[HandShots.FORE, Vector3(0, 0, -0.05), Vector3(0.24, 0.46, 0.24)], [HandShots.BACK, Vector3(0, 0, -0.05), Vector3(0.24, 0.24, 0.24)]]:
		AbilityFx._mesh(spin, OrbitFx.spike(), iron, p[1], Vector3.ZERO).basis = p[0] * Basis.from_scale(p[2])
	var lie := Node3D.new()
	lie.basis = HandShots.BACK
	node.add_child(lie)
	StrandFx.up(lie, _loop(), FIELD, _dipole(4, 0.34, 0.0, 1.25, 0.09), HandShots.FLIGHT, {"spin": 9.0, "taper": 0.4, "beads": 1.0, "bead_speed": 3.0})
	HandShots.streak(node, FIELD, 1.0, 0.18)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, FIELD, 0.2, 0.24, 0.0)
	HandShots.hoop(f, PINK, 0.32, 0.26, 0.12, 0.1, 0.03)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	TossFx.fling(root, OrbitFx.spike(), IRON, Color(FIELD[1]), 7, Vector3.ZERO, {"size": 0.2, "out": 2.6, "up": 2.4, "life": 0.5, "heat": 0.7, "metal": 0.8})
	StrandFx.up(root, _loop(), FIELD, _dipole(5, 0.5, 0.0, 1.0, 0.1), 0.3, {"swell": Vector2(0.3, 1.0), "taper": 0.4})
	HandShots.burst(root, FIELD, 5, 0.45, 0.12, 0.26, -0.6)



## Lets a trail's lines go with it, and not before.
class LineFade extends Node:
	var zone
	var lines := []

	func _process(_delta: float) -> void:
		var k := clampf(zone.time_left() / 0.4, 0.0, 1.0)
		for l in lines:
			l.mat.set_shader_parameter("strength", k)
