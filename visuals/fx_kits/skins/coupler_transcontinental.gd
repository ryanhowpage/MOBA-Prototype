extends "res://visuals/fx_kits/coupler.gd"
## Transcontinental: laid track, gold sparks and a long headlamp beam. A loop
## of track closes round his shield with an engine running on it, the hook flies
## down its own rails, and Runaway Train pulls cars: none at first, one behind
## the express, three glass ones with stars in them in his last form.

const Works := preload("res://visuals/fx_kits/skins/clockwork.gd")
const Ghosts := preload("res://visuals/fx_kits/skins/coupler_ghost_train.gd")
const E := preload("res://visuals/fx_kits/skins/engines_works.gd")
const GOLD := ["B87A14", "FFC24A", "FFF6DC"]
const SPARK := Color(1.9, 1.3, 0.5)
const RAIL := "E8C068"
const TIE := "6A4A30"


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/coupler_transcontinental.gdshader")


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	var f := E.form(rec)
	match rec.ground:
		"rail_bed":
			E.sparks(root, SPARK, Vector3(0, 0.15, 0), 16 + 6 * f, 5.0)
			E.ring_out(root, GOLD, (1.6 + 0.4 * f) * sc, f, 0.55)
		"slack_links":
			E.sparks(root, SPARK, Vector3(0, 0.9, 0), 8, 3.4)
		_:
			E.sparks(root, SPARK, Vector3(0, 0.15, 0), 8 + 4 * f, 4.0)
	if f == 3:
		_stars(root, 10, 0.8 * sc)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var f := E.form(rec)
	var sc := AbilityFx._scale(u)
	match rec.ground:
		"buffer_stops":
			_loop(u, float(ev.get("dur", 3.0)), sc, f)
			return
		"hitch_plate":
			super(ev, u, root, rec)
			_beam(u, 0.45, 3.4 + 0.7 * f, 0.7)
		"drawbar":
			super(ev, u, root, rec)
			# The driving wheels bite and throw it into reverse.
			var d := AbilityFx.aim_dir(ev, u)
			var side := d.cross(Vector3.UP).normalized()
			var rows := []
			for s: float in [-1.0, 1.0]:
				for k in f + 1:
					rows.append([Transform3D(Basis(d, Vector3.UP, side * s).orthonormalized() * Basis.from_scale(Vector3.ONE * 0.8), side * s * 0.95 + d * (k - f * 0.5) * 0.85 + Vector3(0, 0.42, 0)), 2.2 * s, 0.03 * k])
			Works.spin(root, _wheel(), rows, 0.6)
		"rail_bed":
			super(ev, u, root, rec)
			_beam(u, 1.1, 5.0 + 1.2 * f, 0.9 + 0.2 * f)
			if f > 1:
				var cars := Ghosts.Cars.new()
				cars.rider = u
				cars.car = _car(f)
				cars.left = 1.7
				AbilityFx.spawn_into_world(cars, u.global_position)
				cars._iron.multimesh.visible_instance_count = 1 if f == 2 else 3


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	super(node, rec, w)
	if rec.shape != "coupling_hook":
		return
	var f := E.form(rec)
	# A small headlamp over the hook, its beam down the line.
	RayFx.light(node, StrandFx.tint(LAMP), [[Vector3(0, 0.1 * w, w * 0.5), Vector3(0, -0.25, 1.7 + 0.4 * f), w * 0.9, 0.0]], 60.0, {"taper": -0.5, "tip": 0.9, "power": 0.55, "boil": 0.2})
	# Sleepers and rails drop into place under it.
	WakeFx.after(node, 0.62, func(root: Node3D, way: Vector3, n: int) -> void:
		PropFx.play(root, _bed(), 1, 0.62, 1.5, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3(0.62, 1.0, 0.62) * PropFx.pop(t, 0.62, 0.07, 0.2)), Vector3.ZERO), {"rough": 0.45, "metal": 0.3})
		if n % 2 == 0:
			E.sparks(root, SPARK, Vector3(0, 0.12, 0), 3 + f, 2.6)
		if f == 3:
			_stars(root, 3, 0.3))


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	if rec.ground in ["hitch_plate", "drawbar"]:
		E.sparks(root, SPARK, Vector3.ZERO, 8 + 4 * E.form(rec), 4.5)
		E.ring_out(root, GOLD, 1.2 * sc, E.form(rec), 0.4, -0.6)


## Basic attack: a rod drives forward and the blow lands in gold sparks.
func swung(root: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := E.form(rec)
	var reach := clampf(gap - 0.2, 0.9, 1.8)
	E.chop(root, GOLD, reach, 0.34, 1 if f == 1 else 2)
	E.sparks(root, SPARK, Vector3(0, -0.2, reach), 6 + 3 * f, 3.6)
	if f > 1:
		CouplerFx.steam(root, 4, 0.2, 0.4, 1.4, 0.3, 0.45)
	if f == 3:
		var ahead := Node3D.new()
		ahead.position.z = reach
		root.add_child(ahead)
		_stars(ahead, 5, 0.3)
	return true


# ------------------------------------------------------------------ pieces

## The headlamp's beam ahead of him: `ride` turns with him, so +Z is ahead.
static func _beam(u, secs: float, far: float, wide: float) -> void:
	var ride := AbilityFx.attach_root(u, secs)
	if ride == null:
		return
	var lamp := Vector3(0, 1.35 * AbilityFx._scale(u), 0.5)
	RayFx.light(ride, StrandFx.tint(LAMP), [[lamp, Vector3(0, -0.9, far), wide, 0.0]], secs, {"taper": -0.7, "tip": 0.92, "power": 0.34, "boil": 0.2})
	ride.add_child(AbilityFx.sprite(Color(LAMP, 0.9), wide, "dot", lamp))


static func _stars(root: Node3D, count: int, r: float) -> void:
	AbilityFx.particles(root, {"tex": "star", "col": Color(1.7, 1.45, 0.9), "ring": [r * 0.3, r], "pos": Vector3(0, 0.5, 0), "amount": count, "life": 0.9,
		"speed": 1.2, "dir": Vector3.UP, "spread": 40.0, "damping": 0.8, "size": 0.15, "once": true})


## A closed loop of track round him, laid piece by piece, for as long as the
## shield holds, with a small engine running on it (and its cars, later on).
static func _loop(u, life: float, sc: float, f: int) -> void:
	var ward := OrbitFx.wear(u, "TrackLoop", life, true)
	var r := 1.3 * sc
	var n := 18
	PropFx.play(ward, _bed(), n, life, r + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / n
		var big := PropFx.pop(t - 0.012 * i, life - 0.012 * i, 0.1, 0.2)
		return Transform3D(Basis(Vector3.UP, a + PI / 2.0) * Basis.from_scale(Vector3(0.5 * sc, 1.0, TAU * r / n * 1.04) * maxf(big, 0.001)), Vector3(sin(a), 0, cos(a)) * r), {"rough": 0.45, "metal": 0.3})
	var on := func(back: float, t: float) -> Transform3D:
		var a := t * 3.4 - back
		var big := PropFx.pop(t - 0.2, life - 0.2, 0.12, 0.2)
		return Transform3D(Basis(Vector3.UP, a + PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.55 * sc * maxf(big, 0.001)), Vector3(sin(a) * r, 0.1, cos(a) * r))
	PropFx.play(ward, _engine_mesh(), 1, life, r + 1.0, func(_i: int, t: float) -> Transform3D: return on.call(0.0, t), {"rough": 0.4, "metal": 0.4, "glow": 2.0})
	if f > 1:
		PropFx.play(ward, _car(f), f - 1, life, r + 1.0, func(i: int, t: float) -> Transform3D: return on.call(0.48 * (i + 1), t), {"rough": 0.4, "glow": 1.6})
	StrandFx.up(ward, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(r, 1, r))), 0.1, 0.12], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.93), Vector3(0, 0.95 * sc, 0)), 0.15, 0.07 + 0.03 * f]],
			life - 0.15, {"taper": 0.0, "beads": 5.0, "bead_speed": 2.0})


## Track one unit wide and one long (+Z), standing on the deck.
static func _bed() -> ArrayMesh:
	return PropFx.made("tc_bed", func(st: SurfaceTool) -> void:
		for z: float in [-0.25, 0.25]:
			PropFx.box(st, Vector3(0, 0.03, z), Vector3(1.0, 0.06, 0.2), PropFx.paint(TIE))
		for x: float in [-0.3, 0.3]:
			PropFx.box(st, Vector3(x, 0.1, 0), Vector3(0.09, 0.09, 1.0), PropFx.paint(RAIL, 0.25)))


static func _wheel() -> ArrayMesh:
	return Works.wheel("D8A040", 8, false, true)


## A little engine one unit long toward +Z, its lamp lit.
static func _engine_mesh() -> ArrayMesh:
	return PropFx.made("tc_engine", func(st: SurfaceTool) -> void:
		var iron := PropFx.paint("2A2C34")
		var brass := PropFx.paint("E0AC4A", 0.1)
		PropFx.box(st, Vector3(0, 0.16, 0), Vector3(0.44, 0.08, 1.0), iron)
		PropFx.box(st, Vector3(0, 0.36, 0.14), Vector3(0.34, 0.32, 0.62), PropFx.paint("7A2E1E").lerp(PropFx.paint("5A3A22"), 0.7), 0.7)
		for z: float in [0.0, 0.3]:
			PropFx.box(st, Vector3(0, 0.37, z), Vector3(0.36, 0.34, 0.05), brass, 0.7)
		PropFx.box(st, Vector3(0, 0.44, -0.32), Vector3(0.44, 0.48, 0.3), iron)
		PropFx.box(st, Vector3(0, 0.71, -0.32), Vector3(0.5, 0.05, 0.38), brass)
		PropFx.lathe(st, [[0.05, 0.5, iron], [0.06, 0.66, brass], [0.12, 0.78, brass], [0.09, 0.8, iron]], 10, 0.0, TAU, Vector3(0, 0, 0.34))
		PropFx.box(st, Vector3(0, 0.44, 0.49), Vector3(0.17, 0.17, 0.06), PropFx.paint("FFF2C0", 1.0))
		PropFx.box(st, Vector3(0, 0.1, 0.54), Vector3(0.44, 0.14, 0.14), brass, 0.5)
		for x: float in [-0.23, 0.23]:
			for z: float in [-0.3, 0.0, 0.3]:
				PropFx.box(st, Vector3(x, 0.11, z), Vector3(0.05, 0.2, 0.2), brass))


## A car one unit long along Z: brass and cream for the express, glass with
## stars in it for the last form.
static func _car(f: int) -> ArrayMesh:
	return PropFx.made("tc_car%d" % f, func(st: SurfaceTool) -> void:
		var hull := PropFx.paint("F2E4C4") if f < 3 else PropFx.paint("1E2350", 0.25)
		var trim := PropFx.paint("E0AC4A", 0.2)
		var lit := PropFx.paint("FFE6A0", 0.9) if f < 3 else PropFx.paint("3A4488", 0.45)
		PropFx.box(st, Vector3(0, 0.16, 0), Vector3(0.46, 0.06, 0.94), PropFx.paint("2A2C34"))
		PropFx.box(st, Vector3(0, 0.28, 0), Vector3(0.50, 0.18, 0.90), hull)
		PropFx.box(st, Vector3(0, 0.47, 0), Vector3(0.48, 0.20, 0.86), lit)
		for z: float in [-0.43, -0.14, 0.14, 0.43]:
			PropFx.box(st, Vector3(0, 0.47, z), Vector3(0.51, 0.20, 0.04), trim)
		PropFx.box(st, Vector3(0, 0.60, 0), Vector3(0.52, 0.06, 0.96), trim if f < 3 else hull, 0.8)
		if f == 3:
			for i in 14:
				var p := Vector3((RiseFx.odd(i * 3) - 0.5) * 0.44, 0.645, (RiseFx.odd(i * 5 + 1) - 0.5) * 0.86)
				var d := 0.02 + 0.02 * RiseFx.odd(i * 7)
				PropFx.box(st, p, Vector3(d, 0.02, d), PropFx.paint("FFF4CC", 1.0))
				PropFx.box(st, Vector3(0, 0.40 + 0.14 * RiseFx.odd(i), p.z), Vector3(0.505, d, d), PropFx.paint("FFF4CC", 1.0))
		for x: float in [-0.23, 0.23]:
			for z: float in [-0.3, 0.3]:
				PropFx.box(st, Vector3(x, 0.10, z), Vector3(0.05, 0.17, 0.17), trim))


# ---------------------------------------------------------- leaving, dying

## He has pulled out along the track into the sky (the model's own recall): the
## rails glow after him and go out from the bottom, and his steam is left.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var paths := []
	for x: float in [-0.28, 0.28]:
		var line := []
		for i in 14:
			var k := i / 13.0
			line.append(Vector3(x * (1.0 - 0.5 * k), 0.05 + 4.2 * k * k, 0.6 - 2.4 * k) * sc)
		paths.append(line)
	RibbonFx.strands(root, GOLD, paths, 0.10, 0.2, 0.2, 0.6)
	CouplerFx.steam(root, 12, 0.5 * sc, 0.8 * sc, 2.2, 0.4, 0.9)
	E.sparks(root, SPARK, Vector3(0, 0.1, 0), 14, 3.0)
	_stars(root, 4 + 4 * E.form(rec), 0.7 * sc)
	return true


## The boiler sighs out. Where he knelt the lamp's light burns down to a coal.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	CouplerFx.steam(root, 8, 0.5 * sc, 0.7 * sc, 1.2, 0.5, 1.0)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		CouplerFx.steam(root, 14, 0.7 * sc, 1.0 * sc, 2.0, 0.6, 1.0)
		CouplerFx.smoke(root, Vector3(0, 0.5, 0), 6, 0.8 * sc)
		E.sparks(root, SPARK, Vector3(0, 0.2, 0), 10, 2.4)
		OrbFx.hang(root, OrbFx.SUN, GOLD, [[Vector3(0, 0.45, 0.35) * sc, 0.15, 0.0]], 1.3, {"reach": 3.2, "power": 0.8, "swell": Vector2(1.2, 0.3)})
		if E.form(rec) == 3:
			_stars(root, 14, 0.7 * sc))
	return true
