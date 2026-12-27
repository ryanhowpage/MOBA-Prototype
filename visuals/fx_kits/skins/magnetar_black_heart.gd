extends "res://visuals/fx_kits/magnetar.gd"
## Black Heart (Magnetar, Flagship): bent light, pulled iron bars and a cold
## white core. Form 1 is the iron cage with an ember in it, form 2 bends the
## bars, form 3 crushes the star and bends the light itself. The reach, timing
## and warnings are Magnetar's own.

const Orbits := preload("res://visuals/fx_kits/skins/orbits.gd")
## Halo, body and heart of the star, by form.
const STAR := [["A8661A", "FFA94A", "FFF0D0"], ["B8741A", "FFC060", "FFF8E6"], ["5A6AA8", "D2DEFF", "FFFFFF"]]
const RUST := [Color("3A3438"), Color("A89C98")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/orbits_ground.gdshader")
	grounds = ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "fluxline", "field_line", "repulse", "attract", "neutron"]
	motes = false


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## The star itself, `r` wide: a dim ember, a hot one, or a crushed white point
## with light bent round it.
static func _star(root: Node3D, f: int, at: Vector3, r: float, life: float) -> void:
	if f == 2:
		HoleFx.open(root, at, r * 0.5, STAR[2], life, {"star": true, "open": minf(0.15, life * 0.3), "shut": 0.08, "tilt": 0.3, "spin": 2.0})
		Orbits.bend(root, at, r * 2.6, life)
	else:
		OrbFx.hang(root, OrbFx.SUN, STAR[f], [[at, r * (0.75 + 0.2 * f), 0.0]], life, {"dawn": minf(0.12, life * 0.3), "dusk": 0.1, "boil": 1.6 + f})


## Rings that close on `at` (or open from it), as if light went round it.
static func _bent(root: Node3D, f: int, y: float, r: float, life: float, open := false, count := 2) -> void:
	var rows := []
	for i in count + mini(f, 1):
		rows.append([r * (1.0 - 0.13 * i), y, 0.05 * i, Vector3(0.22 * (i - 1), 0, 0.12 * i)])
	Orbits.hoops(root, STAR[f], rows, life, Vector2(0.12, 1.0) if open else Vector2(1.0, 0.1), 0.2, {"spin": 2.0 + f})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	match rec.ground:
		"field_line":
			Orbits.cage(root, 6 + f, 0.75 * sc, 0.9 * sc, 0.5, 0.5, 0.2)
			_bent(root, f, 1.2 * sc, 1.1 * sc, 0.4, true)
		"repulse":
			_star(root, f, Vector3(0, 1.3 * sc, 0), 0.42 * sc, 0.3)
		"attract":
			_bent(root, f, 1.2 * sc, 1.5 * sc, 0.5)
			Orbits.dragged(root, 7 + 3 * f, Vector3(0, 1.2 * sc, 0), 1.6 * sc, 0.5 * sc, 0.5)
		"neutron":
			# The cage opens, and the star is let out.
			Orbits.cage(root, 8 + 2 * f, 0.9 * sc, 1.9 * sc, 0.95, 0.95, 0.25)
			_star(root, f, Vector3(0, 2.0 * sc, -0.2), 0.6 * sc, 0.8)
			RayFx.light(root, STAR[f], [[Vector3(0, 1.2 * sc, -0.2), Vector3(0, 3.4 * sc, 0), 0.36 * sc, 0.12]], 0.7, {"flow": 6.0, "tip": 0.8})
		_:
			_bent(root, f, 1.5 * sc, 1.1 * sc, 0.55, false, 1)
			Orbits.dragged(root, 3 + 2 * f, Vector3(0, 1.5 * sc, 0), 1.1 * sc, 0.32 * sc, 0.45)


## Flux: bars slam shut round the enemy, and the star hauls on them.
func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	Orbits.cage(root, 7 + f, 0.95, 1.5, 0.7, -0.45 - 0.1 * f, 0.15)
	_bent(root, f, 1.0, 1.25, 0.5)
	StrandFx.cord(target, u, 0.5, STAR[f], [], 0.24)
	return true


func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var r: float = area.radius
	var wait: float = maxf(area.delay, 0.1)
	if rec.ground == "attract":
		# Bars stand up all round the rim and lean in, further and further.
		Orbits.cage(tel, 10 + 2 * f, r * 0.9, 1.15 + 0.12 * f, wait + 0.1, -0.75, 0.25)
		_star(tel, f, Vector3(0, 0.7, 0), 0.32 + 0.05 * f, wait + 0.1)
		return
	# Neutron Core: the star hangs in a cage that it bends, bar by bar, until
	# there is no cage any more.
	var at := Vector3(0, 2.5, -0.3)
	_star(tel, f, at, 0.62 + 0.08 * f, wait + 0.05)
	var bars := 8 + f
	var home := at - Vector3(0, 0.95, 0)
	PropFx.play(tel, Orbits.bar(), bars, wait + 0.05, 4.5, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / bars + 0.35 * t
		var u := clampf((t / wait - 0.25 - 0.4 * RiseFx.odd(i * 3)) / 0.35, 0.0, 1.0)
		var grown := PropFx.pop(t, wait + 0.05, 0.25, 0.05)
		if grown <= 0.0 or u >= 1.0:
			return PropFx.GONE
		var way := Vector3(cos(a), 0, sin(a))
		var base := home + way * 0.62 * (1.0 - u) + Vector3(0, 0.95 * u, 0)
		return Transform3D(Basis(Vector3.UP, PI / 2.0 - a) * Basis(Vector3.RIGHT, -1.3 * u) * Basis.from_scale(Vector3(2.2, 1.9 * (1.0 - 0.8 * u), 2.2) * grown), base), {"metal": 0.5, "rough": 0.4})
	for i in 3 + f:
		var beat := Node3D.new()
		tel.add_child(beat)
		MomentKit.later(beat, wait * (0.12 + 0.8 * i / (3.0 + f)), func() -> void:
			_bent(beat, f, 0.25, r * 0.95, 0.7, false, 1)
			Orbits.dragged(beat, 5 + 2 * f, at - Vector3(0, 0.3, 0), r * 0.75, 0.5, wait * 0.26))


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := _f(rec)
	var r: float = area.radius
	match rec.ground:
		"repulse":
			# The cage flies open: every bar is thrown to the rim.
			Orbits.dragged(root, 12 + 4 * f, Vector3(0, 0.8, 0), r * 0.92, 0.75, 0.5, true)
			_bent(root, f, 0.5, r * 0.96, 0.42, true)
			Orbits.rays(root, STAR[f], Vector3(0, 0.8, 0), 9, r * 0.75, 0.26, 0.3)
			PuffFx.burst(root, RUST[0], RUST[1], PuffFx.ring(9, 0.6, r * 0.32, r * 1.5, 0.5), 0.5, 0.3)
		"attract":
			Orbits.dragged(root, 14 + 4 * f, Vector3(0, 0.6, 0), r * 0.95, 0.7, 0.42)
			_bent(root, f, 0.5, r * 0.96, 0.42, false, 3)
			_star(root, f, Vector3(0, 0.75, 0), 0.5 + 0.1 * f, 0.42)
		"neutron":
			# Dead silence, one thin white ring, and iron everywhere.
			_star(root, f, Vector3(0, 1.1, -0.2), r * 0.3, 0.45)
			RayFx.light(root, STAR[f], [RayFx.column(Vector3(0, 0.05, -0.2), r * (0.4 if f < 2 else 0.24), 9.0)], 0.6, {"floor": r * 0.6})
			Orbits.hoops(root, STAR[f], [[r * 0.97, 0.2, 0.0], [r * 0.97, 0.9, 0.05], [r * 0.8, 1.6, 0.1]].slice(0, f + 1), 0.6, Vector2(0.08, 1.0), 0.4)
			Orbits.dragged(root, 16 + 5 * f, Vector3(0, 0.9, -0.2), r * 0.95, 1.0, 0.65, true)
			Orbits.cage(root, 9 + 2 * f, r * 0.72, 1.5, 0.95, 0.85, 0.05, 0.06, 1.3)
			PuffFx.burst(root, RUST[0], RUST[1], PuffFx.ring(12, r * 0.45, r * 0.42, r * 1.4, 0.6), 0.85, 0.35)
			if f == 2:
				Orbits.bend(root, Vector3(0, 1.2, -0.2), r * 0.85, 0.75)


## Its shot: a bar of the cage with a chip of the star on it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := _f(rec)
	_star(node, f, Vector3(0, 0, 0.1), w * 0.42, 60.0)
	PropFx.play(node, Orbits.bar(), 3 + f, 60.0, 2.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / (3.0 + f) + t * 9.0
		return Transform3D(HandShots.FORE * Basis.from_scale(Vector3(1.1, 0.95, 1.1) * w * 1.1), Vector3(cos(a) * w * 0.36, sin(a) * w * 0.36, -w * 0.9)), {"metal": 0.5, "rough": 0.4})
	HandShots.streak(node, STAR[f], 1.7, w * 0.6)


## Field Line's lasting line: bars stand along it, bent toward its middle.
func dress(zone, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "field_line":
		return super(zone, root, rec)
	var f := _f(rec)
	var far: float = zone.a.distance_to(zone.b)
	var w: float = zone.width
	var life: float = maxf(zone.duration, 0.3)
	var m := clampi(int(far * (1.6 + 0.4 * f)), 4, 26)
	PropFx.play(root, Orbits.bar(), m, life + 0.05, far + 2.0, func(i: int, t: float) -> Transform3D:
		var u := float(i) / (m - 1)
		var s := PropFx.pop(t - 0.14 * u, life - 0.14 * u, 0.1, 0.35)
		if s <= 0.0:
			return PropFx.GONE
		var side := 1.0 if i % 2 == 0 else -1.0
		var tall := 0.62 + 0.2 * RiseFx.odd(i * 11 + 3)
		# They sag a little further inward the whole time.
		var bow := side * (0.35 + 0.25 * f * 0.5 + 0.3 * minf(t / life, 1.0))
		return Transform3D(Basis(Vector3.BACK, bow) * Basis.from_scale(Vector3(1.5, s, 1.5) * tall), Vector3(side * w * 0.42, -0.02, (u - 0.5) * far)), {"metal": 0.5, "rough": 0.4})
	var along := Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, far + w * 0.4, 1)), Vector3(0, 0.12, -far * 0.5 - w * 0.2))
	var lines: Array = [StrandFx.up(root, StrandFx.line(), STAR[f], [[along, 0.0, 0.26 + 0.05 * f]], 600.0, {"draw_time": 0.12, "beads": maxf(far / 2.0, 1.0), "bead_speed": 1.0, "wriggle": 0.05})]
	if f > 0:
		var rings := []
		var n := clampi(int(far / 1.3), 1, 9)
		for i in n:
			rings.append([Transform3D(Basis.from_scale(Vector3.ONE * w * 0.45), Vector3(0, 0.14, ((i + 0.5) / n - 0.5) * far)), 0.02 * i, 0.1])
		lines.append(StrandFx.up(root, StrandFx.hoop(), STAR[f], rings, 600.0, {"taper": 0.0, "spin": 1.5}))
	var fade := LineFade.new()
	fade.zone = zone
	fade.lines = lines
	root.add_child(fade)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _f(rec)
	_bent(root, f, 0.0, 0.95 * sc, 0.34, rec.ground in ["repulse", "neutron"], 1)
	Orbits.dragged(root, 5 + 2 * f, Vector3.ZERO, 0.9 * sc, 0.34 * sc, 0.4, rec.ground in ["repulse", "neutron", "field_line"])


## Basic attack: a short bar, point first, pulled along by a spark of the star.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	var spin := HandShots.spinner(node, 10.0)
	PropFx.play(spin, Orbits.bar(), 1 + f, HandShots.FLIGHT, 1.2, func(i: int, _t: float) -> Transform3D:
		var a := TAU * i / (1.0 + f)
		var off := 0.0 if f == 0 else 0.09
		return Transform3D(HandShots.FORE * Basis.from_scale(Vector3(1.5, 1.0, 1.5) * 0.52), Vector3(cos(a) * off, sin(a) * off, -0.32)), {"metal": 0.5, "rough": 0.4})
	if f == 2:
		HoleFx.open(node, Vector3(0, 0, 0.24), 0.07, STAR[2], HandShots.FLIGHT, {"star": true, "open": 0.03, "spin": 5.0})
	else:
		OrbFx.hang(node, OrbFx.SUN, STAR[f], [[Vector3(0, 0, 0.24), 0.09 + 0.02 * f, 0.0]], HandShots.FLIGHT, {"dawn": 0.02, "boil": 2.0})
	HandShots.streak(node, STAR[f], 1.0, 0.17)


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	HandShots.hoop(at, STAR[_f(rec)], 0.24, 0.24, 0.0)
	if _f(rec) > 0:
		HandShots.hoop(at, STAR[_f(rec)], 0.34, 0.26, 0.12, 0.08, 0.03)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	Orbits.dragged(root, 4 + f, Vector3.ZERO, 0.6, 0.24, 0.35, true)
	Orbits.hoops(root, STAR[f], [[0.5, 0.0, 0.0, Vector3(0.5, 0, 0)], [0.38, 0.0, 0.05, Vector3(-0.4, 0, 0)]].slice(0, 1 + mini(f, 1)), 0.3, Vector2(1.0, 0.1), 0.11)
	HandShots.burst(root, STAR[f], 5, 0.42, 0.1, 0.24, -0.6)


## The star has pulled the whole cage in and winked out high up: one thin line
## of its light goes on, and one ring shuts after it. Nothing is left.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	var at := Vector3(0, 2.27 * sc, 0)
	_bent(root, f, at.y, 0.8 * sc, 0.35, false, 1)
	RayFx.light(root, STAR[f], [[at, Vector3(0, 6.0 * sc, 0), 0.14, 0.0]], 0.3, {"flow": 12.0, "tip": 0.9, "taper": 0.8})
	return true


## One last push at 0.4 s and the star goes out. The cage (the model's own prop)
## lands at 1.06 s and rocks on its rim, and every knock sends a ring out.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	MomentKit.later(root, 0.4, func() -> void:
		_bent(root, f, 1.4 * sc, 1.1 * sc, 0.35, true, 1)
		Orbits.dragged(root, 5 + 2 * f, Vector3(0, 1.4 * sc, 0), 1.1 * sc, 0.35 * sc, 0.45, true))
	MomentKit.later(root, 1.06, func() -> void:
		Orbits.hoops(root, STAR[f], [[1.5 * sc, 0.1, 0.0], [1.1 * sc, 0.1, 0.19], [0.8 * sc, 0.1, 0.36]], 0.5, Vector2(0.3, 1.0), 0.12)
		PuffFx.burst(root, RUST[0], RUST[1], PuffFx.ring(7, 0.5 * sc, 0.5 * sc, 1.2, 0.3), 0.7, 0.3))
	MomentKit.later(root, 1.65, func() -> void:
		PuffFx.burst(root, RUST[0], RUST[1], PuffFx.ring(6, 0.3 * sc, 0.55 * sc, 0.8, 0.4), 0.8, 0.3))
	return true
