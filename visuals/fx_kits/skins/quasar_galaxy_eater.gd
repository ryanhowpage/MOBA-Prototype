extends "res://visuals/fx_kits/quasar.gd"
## Galaxy Eater (Quasar, Flagship): spiral arms, stars pulled inward and a dark
## middle. Form 1 is a small hungry spark, form 2 eats stars by the handful,
## form 3 opens a whole galaxy with a mouth in it. The reach, timing and
## warnings are Quasar's own.

const Orbits := preload("res://visuals/fx_kits/skins/orbits.gd")
## Halo, body and heart of what she has eaten, by form, and the pink beside it.
const FOOD := [["A8701A", "FFC24A", "FFF6DC"], ["B06A2A", "FFCB6A", "FFF6E8"], ["A8701A", "FFD27A", "FFFBEE"]]
const PINK := ["B03A8C", "FF86C8", "FFF0FA"]
const VEIL := [Color("3A2440"), Color("D88AB8")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/orbits_ground.gdshader")
	grounds = ["", "", "", "", "", "", "", "", "", "", "feed", "jet_pulse", "lens", "recoil", "jets"]
	motes = false


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## Spiral arms that wind in to `at`: `f` + 2 of them, gold and pink in turn.
static func _arms_in(root: Node3D, f: int, at: Vector3, r: float, life: float, tip := 0.2) -> void:
	var gold := []
	var pink := []
	for i in f + 2:
		var arm := [Transform3D(Basis(Vector3.RIGHT, tip) * Basis(Vector3.UP, TAU * i / (f + 2)) * Basis.from_scale(Vector3.ONE * r), at), 0.02 * i, 0.26 + 0.05 * f]
		(gold if i % 2 == 0 else pink).append(arm)
	var look := {"spin": 9.0, "swell": Vector2(1.0, 0.12), "beads": 2.0, "bead_speed": 2.0}
	StrandFx.up(root, _spiral(), FOOD[f], gold, life, look)
	StrandFx.up(root, _spiral(), PINK, pink, life, look)


## She eats: stars from `r` around go down into `at`.
static func _bite(root: Node3D, f: int, at: Vector3, r: float, life: float, count := 6) -> void:
	Orbits.swallowed(root, at, r, count + 4 * f, 0.24 + 0.03 * f, life, 0.35 * r)
	_arms_in(root, f, at, r, life)


## A dark mouth with a bright rim, and in form 3 a galaxy round it.
static func _mouth(root: Node3D, f: int, at: Vector3, wide: float, life: float, look := {}) -> void:
	QuasarCoreFx.open(root, at, wide, FOOD[f], life, look)
	if f == 2:
		Orbits.disc(root, at, wide * 0.85, life, Orbits.FACING, Orbits.FEAST, {"opens": minf(life * 0.4, 0.35), "rate": -4.0, "power": 1.3})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	var at := CHEST * sc
	match rec.ground:
		"jet_pulse":
			_bite(root, f, at, 1.5 * sc, 0.45)
		"lens":
			_bite(root, f, at, 1.2 * sc, 0.45, 4)
		"recoil":
			_bite(root, f, at, 1.0 * sc, 0.3, 4)
		"jets":
			_bite(root, f, at, 2.4 * sc, 0.6, 12)
			if f > 0:
				Orbits.disc(root, Vector3(0, 0.15, 0), (1.5 + 0.35 * f) * sc, 0.9, Orbits.FLAT, Orbits.FEAST, {"opens": 0.25, "rate": -5.0})
		_:
			_feed_of(root, rec.get("cue", ""), f, sc)


func _feed_of(root: Node3D, cue: String, f: int, sc: float) -> void:
	var at := CHEST * sc
	match cue:
		"core_full":
			# Full: the mouth opens over her head and she burps a star.
			var high := at + Vector3(0, 0.8 * sc, -0.3)
			_mouth(root, f, high, 1.6 * sc, 0.95, {"open": 0.15})
			_bite(root, f, high, 1.7 * sc, 0.6, 9)
			Orbits.stars(root, high, Color(FOOD[f][1]), 8 + 5 * f, 3.0, 0.2, 0.8)
		"core_spent":
			Orbits.hoops(root, FOOD[f], [[1.7 * sc, at.y, 0.0, Vector3(0.35, 0, 0)]], 0.4, Vector2(0.15, 1.0), 0.36)
			AbilityFx.flash(root, at, Color(FOOD[f][1]), 0.9 * sc, 0.18)
		_:
			Orbits.swallowed(root, at, 1.2 * sc, 3 + 2 * f, 0.26 * sc, 0.55, 0.5)
			Orbits.hoops(root, FOOD[f], [[1.0 * sc, at.y, 0.0, Vector3(0.3, 0, 0)]], 0.45, Vector2(1.0, 0.15), 0.18)


func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	_mouth(tel, f, Vector3(0, 0.9, 0), area.radius * 1.2, area.delay + 0.4, {"open": maxf(area.delay * 0.8, 0.05), "speed": 5.0})
	_bite(tel, f, Vector3(0, 0.8, 0), area.radius, area.delay + 0.2, 6)


## Too much at once: everything comes back out, arms and all.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := _f(rec)
	var r: float = area.radius
	Orbits.disc(root, Vector3(0, 0.25, 0), r * 0.98, 0.6, Orbits.FLAT, Orbits.FEAST, {"opens": 0.1, "shuts": 0.35, "rate": 7.0, "power": 1.4 + 0.5 * f})
	var arms := []
	for i in f + 3:
		arms.append([Transform3D(Basis(Vector3.UP, TAU * i / (f + 3)) * Basis.from_scale(Vector3(r, 1, r) * 0.95), Vector3(0, 0.45, 0)), 0.0, 0.34])
	StrandFx.up(root, _spiral(), FOOD[f], arms, 0.45, {"spin": -8.0, "swell": Vector2(0.15, 1.0)})
	Orbits.rays(root, FOOD[f] if f != 1 else PINK, Vector3(0, 0.6, 0), 8 + 2 * f, r * 0.9, 0.36, 0.4)
	Orbits.stars(root, Vector3(0, 0.7, 0), Color(FOOD[f][1]), 14 + 10 * f, r * 2.6, 0.2, 0.7)
	PuffFx.burst(root, VEIL[0], VEIL[1], PuffFx.ring(10, r * 0.4, r * 0.45, 4.0, 0.8, 0.03), 0.7, 0.3, {"glow": 0.4})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "recoil":
		super(ev, u, root, rec)
	elif rec.ground == "lens":
		var to := AbilityFx.aim_dir(ev, u) * Vector2(float(ev.get("px", 0.0)) - u.global_position.x, float(ev.get("pz", 0.0)) - u.global_position.z).limit_length(float(ev.get("rng", 8.0))).length()
		if to.length() > 0.6:
			RayFx.light(root, FOOD[_f(rec)], [[CHEST, to, 0.34]], 0.3, {"tip": 0.1, "taper": 0.0})


## She comes together again where she stops (all forms: a kit hears no form here).
func _arrive(root: Node3D, sc: float) -> void:
	_bite(root, 1, CHEST * sc, 1.9 * sc, 0.5, 8)
	Orbits.hoops(root, FOOD[1], [[1.5 * sc, 0.25, 0.0], [1.2 * sc, 1.3, 0.06]], 0.45, Vector2(1.0, 0.25), 0.28)


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if thing is BeamEffect:
		var j := Gulp.new()
		j.beam = thing
		j.kit = self
		j.rec = rec
		j.f = _f(rec)
		root.add_child(j)
		return true
	if thing is LensEffect:
		var l := Maw.new()
		l.lens = thing
		l.kit = self
		l.rec = rec
		l.f = _f(rec)
		root.add_child(l)
		return true
	return false


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _f(rec)
	if rec.ground in ["jet_pulse", "recoil", "jets"]:
		Orbits.hoops(root, FOOD[f], [[1.05 * sc, 0.0, 0.0, Vector3(0.6, 0, 0)]], 0.32, Vector2(1.0, 0.15), 0.26)
		Orbits.stars(root, Vector3.ZERO, Color(FOOD[f][1]), 6 + 4 * f, 3.0, 0.15, 0.45)


## Basic attack: a spark, then a star with its crumbs, then a tiny galaxy.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	PropFx.play(node, Orbits.star(0), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Orbits.FACING * Basis(Vector3.BACK, t * 12.0) * Basis.from_scale(Vector3.ONE * (0.34 + 0.05 * f)), Vector3.ZERO), {"glow": 2.2})
	if f == 1:
		PropFx.play(node, Orbits.star(1), 2, HandShots.FLIGHT, 1.0, func(i: int, t: float) -> Transform3D:
			var a := t * 13.0 + PI * i
			return Transform3D(Basis(Vector3.UP, t * 9.0) * Basis.from_scale(Vector3.ONE * 0.18), Vector3(cos(a) * 0.24, sin(a) * 0.24, -0.1)), {"glow": 2.0})
	elif f == 2:
		Orbits.disc(node, Vector3.ZERO, 0.42, HandShots.FLIGHT, Orbits.FACING, Orbits.FEAST, {"opens": 0.03, "rate": 12.0, "power": 2.6})
	HandShots.streak(node, FOOD[f], 1.1 + 0.15 * f, 0.22)


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	HandShots.hoop(at, FOOD[_f(rec)], 0.32, 0.24)
	HandShots.burst(at, PINK, 5, 0.38, 0.11, 0.18)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	Orbits.hoops(root, FOOD[f], [[0.6, 0.0, 0.0, Vector3(0.4, 0, 0)]], 0.32, Vector2(1.1, 0.15), 0.14)
	HandShots.burst(root, FOOD[f], 5, 0.42, 0.1, 0.24, -0.6)
	Orbits.stars(root, Vector3.ZERO, Color(FOOD[f][1]), 4 + 3 * f, 2.2, 0.13, 0.4)


## The spark she went down into has floated up: it pops, a small burp of light.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	var at := Vector3(0, 2.85 * sc, 0)
	Orbits.stars(root, at, Color(FOOD[f][1]), 8 + 4 * f, 2.2, 0.16, 0.7)
	RayFx.light(root, FOOD[f], [[at, at + Vector3(0, 2.6 * sc, 0), 0.26 * sc, 0.12]], 0.45, {"flow": 8.0, "tip": 0.8, "taper": 0.7})
	Orbits.hoops(root, FOOD[f], [[0.45 * sc, at.y, 0.0], [0.32 * sc, at.y + 0.35, 0.08]], 0.5, Vector2(0.1, 1.0), 0.12)
	return true


## She swells and bursts at 0.66 s, and the arms fly apart. The small spark
## that is left is the model's own: it lands at 1.26 s and goes out with her.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	MomentKit.later(root, 0.66, func() -> void:
		var arms := []
		for i in f + 3:
			arms.append([Transform3D(Basis(Vector3.RIGHT, 0.15) * Basis(Vector3.UP, TAU * i / (f + 3)) * Basis.from_scale(Vector3.ONE * 1.9 * sc), Vector3(0, 1.3 * sc, 0)), 0.0, 0.3])
		StrandFx.up(root, _spiral(), FOOD[f], arms, 0.55, {"spin": -5.0, "swell": Vector2(0.15, 1.0)})
		Orbits.stars(root, Vector3(0, 1.3 * sc, 0), Color(FOOD[f][1]), 14 + 8 * f, 3.4, 0.2, 0.8))
	MomentKit.later(root, 1.26, func() -> void:
		Orbits.hoops(root, PINK, [[0.7 * sc, 0.12, 0.0]], 0.7, Vector2(0.15, 1.0), 0.12))
	MomentKit.later(root, 1.62, func() -> void:
		Orbits.stars(root, Vector3(0, 0.15, 0), Color(FOOD[f][1]), 6, 0.9, 0.14, 1.0))
	return true


## A beam of hers: a mouthful of stars at one end, one long swallow in the middle.
class Gulp extends "res://visuals/fx_kits/quasar.gd".Jet:
	var f := 0
	var _round: MeshInstance3D

	func _ready() -> void:
		var big: bool = beam.channel
		_hole = QuasarCoreFx.open(self, _start(), 2.1 if big else 1.4, FOOD[f], beam.delay + (beam.duration if big else 0.25) + 0.35, {"open": maxf(beam.delay * 0.8, 0.08), "speed": 5.0 if big else 3.5})
		if f > 0:
			_round = kit.Orbits.disc(self, Vector3.ZERO, 1.0, _hole.life, Basis.IDENTITY, kit.Orbits.FEAST, {"opens": maxf(beam.delay * 0.8, 0.08), "shuts": 0.3, "rate": 0.0, "power": 1.3 + 0.3 * f})

	func _process(delta: float) -> void:
		super(delta)
		if not is_instance_valid(_round) or not is_instance_valid(beam) or beam.points.size() < 2:
			return
		if beam.ended:
			_round.close(0.3)
		var way: Vector3 = beam.points[1] - beam.points[0]
		way.y = 0.0
		if way.length() < 0.01:
			return
		# Square to the beam, tipped back so the arms show from above.
		var front := (way.normalized() + Vector3.UP * 0.5).normalized()
		var side := Vector3.UP.cross(front).normalized()
		var wide: float = (1.15 if beam.channel else 0.75) * (1.0 + 0.25 * f)
		_round.global_transform = Transform3D(Basis(side, front.cross(side), front) * Basis(Vector3.BACK, -_round.age * 5.0) * Basis.from_scale(Vector3.ONE * wide), _start() + way.normalized() * 0.1)

	func _light() -> void:
		var big: bool = beam.channel
		var life: float = 600.0 if big else BeamEffect.LINGER
		var w: float = beam.width
		for i in beam.points.size() - 1:
			var a: Vector3 = beam.points[i]
			var b: Vector3 = beam.points[i + 1]
			var far := a.distance_to(b)
			if far < 0.05:
				continue
			var leg := Node3D.new()
			add_child(leg)
			_place(leg, a, b)
			_legs.append(leg)
			_rays.append(RayFx.light(leg, FOOD[f], [[Vector3.ZERO, Vector3(0, far, 0), w * 1.5]], life, {"foot": 0.02, "tip": 0.05, "flow": -9.0, "boil": 1.0}))
			var wound := Basis.from_scale(Vector3(w * 0.52, far, w * 0.52))
			var strands := []
			for k in f + 1:
				strands.append([Transform3D(Basis(Vector3.UP, TAU * k / (f + 1)) * wound, Vector3.ZERO), 0.0, 0.26])
			_strands.append(StrandFx.up(leg, StrandFx.helix(maxf(far * 0.3, 1.0)), PINK, strands, life, {"spin": 11.0, "strength": 0.8}))
			# Stars run along it, back to her mouth.
			var count := clampi(int(far * (0.7 + 0.5 * f)), 3, 26)
			var run := PropFx.play(leg, kit.Orbits.star(2 if f == 1 else 0), count, life, far + 1.0, func(n: int, t: float) -> Transform3D:
				var u := fposmod(float(n) / count + 0.4 * RiseFx.odd(n * 3) - t * 9.0 / far, 1.0)
				var turn := n * 2.4 + t * 5.0
				var size := 0.26 * minf(u * 8.0, 1.0) * minf((1.0 - u) * 8.0, 1.0)
				if not big:
					size *= clampf((life - t) / life, 0.0, 1.0)
				return Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(1, 1.8, 1) * maxf(size, 0.0001)), Vector3(cos(turn) * w * 0.4, u * far, sin(turn) * w * 0.4)), {"glow": 2.0})
			run.name = "Stars"
			var end := AbilityFx.spawn_root(b + LIFT, 0.7)
			if end != null:
				AbilityFx.flash(end, Vector3.ZERO, Color(FOOD[f][1]), w * 1.4, 0.18)
				kit.Orbits.stars(end, Vector3.ZERO, Color(FOOD[f][1]), 10 + 6 * f, 4.0, 0.18, 0.5)
		_disc = Node3D.new()
		add_child(_disc)
		if not _legs.is_empty():
			_disc.global_transform = _legs[0].global_transform
		if big:
			_end = AbilityFx.particles(self, {"tex": "star", "col": Color(2.0, 1.5, 0.8), "amount": 20 + 8 * f, "life": 0.4, "speed": 4.5, "spread": 180.0, "gravity": Vector3.ZERO, "size": 0.15, "world": true})


## Lensing: a small mouth that hangs open and nibbles stars until a beam comes.
class Maw extends "res://visuals/fx_kits/quasar.gd".Lens:
	var f := 0
	var _round: MeshInstance3D
	var _next := 0.5

	func _ready() -> void:
		var left: float = maxf(lens.time_left(), 0.4)
		_hole = QuasarCoreFx.open(self, HIGH, 2.2, FOOD[f], left, {"open": 0.35})
		_round = kit.Orbits.disc(self, HIGH, 0.95 + 0.2 * f, left, kit.Orbits.FACING, kit.Orbits.FEAST, {"opens": 0.35, "rate": -2.0, "power": 0.9 + 0.35 * f})
		var arms := []
		for i in f + 2:
			arms.append([Transform3D(Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.UP, TAU * i / (f + 2)) * Basis.from_scale(Vector3(0.88, 1, 0.88)), Vector3(0, 0.3, 0)), 0.1, 0.22])
		_arms = StrandFx.up(self, kit._spiral(), FOOD[f], arms, left, {"spin": 2.4, "strength": 0.6, "beads": 2.0})

	func _process(delta: float) -> void:
		if not is_instance_valid(lens):
			return
		_next -= delta
		if not _spent and _next < 0.0 and lens.time_left() > 0.7:
			_next = 1.2 - 0.25 * f
			kit.Orbits.swallowed(self, HIGH, 1.15, 3 + 2 * f, 0.22, 0.8, 0.25)
		if _spent or not lens.used:
			return
		_spent = true
		_hole.close(0.28)
		_round.close(0.28)
		_arms.mat.set_shader_parameter("strength", 0.0)
		var root := AbilityFx.spawn_root(lens.global_position, 0.8)
		if root != null:
			AbilityFx.flash(root, HIGH, Color(FOOD[f][1]), 1.4, 0.18)
			kit.Orbits.stars(root, HIGH, Color(FOOD[f][1]), 12 + 6 * f, 3.6, 0.2, 0.6)
			kit.Orbits.hoops(root, PINK, [[1.6, HIGH.y, 0.0, Vector3(0.3, 0, 0)], [1.2, HIGH.y, 0.05, Vector3(-0.5, 0, 0)]], 0.4, Vector2(0.2, 1.0), 0.3)
