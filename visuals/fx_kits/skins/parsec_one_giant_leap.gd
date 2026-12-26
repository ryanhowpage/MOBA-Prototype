extends "res://visuals/fx_kits/parsec.gd"
## One Giant Leap (Parsec, Flagship): a high jumper. Form 1 kicks up track dust
## and leaves glowing prints of his shoes, form 2 steps on sheets of folded
## space, form 3 leaves footprints like small spiral galaxies. The reach,
## timing and warnings are Parsec's own.

const Orbits := preload("res://visuals/fx_kits/skins/orbits.gd")
## Halo, body and heart of his light, by form, and the gold of a medal.
const GLOW := [["A8661A", "FFB45A", "FFF4DE"], ["4A3AC8", "9FB0FF", "F2F6FF"], ["5A3AD8", "C0B0FF", "FFFFFF"]]
const GOLD := ["B07A1A", "FFD98A", "FFFBEA"]
const TRACK := [[Color("7A6450"), Color("E8CFA8")], [Color("4A4680"), Color("C9C6F2")], [Color("2A2660"), Color("A99EE8")]]
## Which folds each form uses (Orbits.fold).
const PAPER := [2, 0, 1]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/orbits_ground.gdshader")
	grounds = ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "ram", "provoke", "hop", "parsec_jump", "distance", "dash_guard"]
	motes = false


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


static func _dust(root: Node3D, f: int, count: int, r: float, size: float, out: float, life := 0.7) -> void:
	PuffFx.burst(root, TRACK[f][0], TRACK[f][1], PuffFx.ring(count, r, size, out, 0.5), life, 0.35)


## A ring of footprints round the middle, laid one after the other.
static func _lap(root: Node3D, f: int, count: int, r: float, size: float, life: float, over: float) -> void:
	for i in count:
		var a := TAU * i / count
		Orbits.print_at(root, Vector3(cos(a), 0, sin(a)) * r * (1.0 if i % 2 == 0 else 0.86), Vector3(-sin(a), 0, cos(a)), f, size, life, over * i / count)


## A push off the deck: folds open under his feet and a ring runs out.
static func _kick(root: Node3D, f: int, sc: float, power: float) -> void:
	Orbits.flower(root, PAPER[f], 5 + 2 * f, 0.5 * sc, 0.42 * sc * power, 0.45, 0.8)
	Orbits.hoops(root, GLOW[f], [[1.0 * sc * power, 0.12, 0.0], [0.7 * sc * power, 0.2, 0.06]], 0.4, Vector2(0.2, 1.0), 0.16)
	_dust(root, f, 8, 0.4 * sc, 0.65 * sc, 2.6)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	match rec.ground:
		"ram":
			# The starting pistol: one crack of light, and he is off.
			Orbits.rays(root, GOLD, Vector3(0, 1.0 * sc, 0), 7, 1.1 * sc, 0.2, 0.2)
			_kick(root, f, sc, 1.1)
		"provoke":
			Orbits.flower(root, PAPER[f], 6 + f, 0.85 * sc, 0.8 * sc, 0.6, 0.25)
			_dust(root, f, 7, 0.6 * sc, 0.6 * sc, 2.4)
		"hop":
			_kick(root, f, sc, 0.9)
		"parsec_jump":
			# He crouches, everything holds its breath, and he goes.
			_lap(root, f, 7, 1.35 * sc, 0.55 * sc, 0.8, 0.4)
			for i in 2 + f:
				Orbits.flower(root, PAPER[f], 5, (0.7 + 0.18 * i) * sc, (0.95 - 0.14 * i) * sc, 0.8, -0.3 + 0.3 * i, 0.09 * i, 0.25 * i)
			RayFx.light(root, GLOW[f], [RayFx.column(Vector3.ZERO, (0.8 + 0.25 * f) * sc, 11.0, 0.25)], 0.7, {"flow": 11.0, "floor": 1.1 * sc})
			if f == 2:
				Orbits.disc(root, Vector3(0, 0.1, 0), 1.9 * sc, 1.0, Orbits.FLAT, Orbits.LEAP, {"opens": 0.35, "rate": 5.0, "power": 2.0})
			_dust(root, f, 11, 0.7 * sc, 0.9 * sc, 3.6, 1.0)
		_:
			# Distance: a warm-down lap, and he is hard to move.
			_lap(root, f, 5, 0.95 * sc, 0.42 * sc, 0.7, 0.25)
			Orbits.hoops(root, GLOW[f], [[1.0 * sc, 0.5 * sc, 0.0]], 0.6, Vector2(1.3, 0.95), 0.12)


## Provoke holds: folds stand round him like hurdles that he dares them to try.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "provoke":
		return
	var f := _f(rec)
	var long := clampf(float(ev.get("dur", 3.0)), 0.8, 4.0)
	var on := PilotFx.held(u, long + 0.3)
	if on == null:
		return
	var sc := AbilityFx._scale(u)
	var count := 4 + f
	PropFx.play(on, Orbits.fold(PAPER[f]), count, long, 3.0 * sc, func(i: int, t: float) -> Transform3D:
		var s := PropFx.pop(t - 0.1 - 0.05 * i, long - 0.35, 0.2, 0.25)
		if s <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count + t * 1.3
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3(0.5, 0.62 * s, 0.5) * sc), Vector3(sin(a) * 1.02, 0.55 + 0.05 * sin(t * 4.0 + i * 2.0), cos(a) * 1.02) * sc))
	Orbits.hoops(on, GLOW[f], [[1.02 * sc, 0.5 * sc, 0.1]], long, Vector2.ONE, 0.09, {"beads": 5.0, "bead_speed": 1.0})


## Ram is a sprint with a prow of folded space, Hop a single long step. Both
## leave his footprints.
func dash(u, rec: Dictionary) -> bool:
	var ram: bool = rec.ground == "ram"
	if not ram and rec.ground != "hop":
		return false
	var f := _f(rec)
	var on := PilotFx.dash(u, 0.0)
	if on == null:
		return true
	var jets := []
	for s in [-1.0, 1.0]:
		jets.append([Vector3(s * 0.12, 1.1, -0.3), Vector3(s * 0.1, -0.25, -1.3 if ram else -0.9), 0.24, 0.0])
	RayFx.light(on, GLOW[f], jets, 60.0, {"flow": 11.0, "foot": 0.02, "tip": 0.85, "taper": 0.7})
	if ram:
		# Folds laid one over the other like the head of an arrow.
		PropFx.play(on, Orbits.fold(PAPER[f]), 5 + 2 * f, 60.0, 3.0, func(i: int, t: float) -> Transform3D:
			var row := (i + 1) / 2
			var side := 0.0 if i == 0 else (1.0 if i % 2 == 1 else -1.0)
			var s := minf(t / 0.06, 1.0) * (0.95 - 0.12 * row)
			return Transform3D(Basis(Vector3.UP, -side * 0.55) * Basis(Vector3.RIGHT, 1.0) * Basis.from_scale(Vector3.ONE * maxf(s, 0.0001)), Vector3(side * 0.34 * row, 0.95 - 0.1 * row, 0.95 - 0.42 * row)))
		var edge := []
		for s in [-1.0, 1.0]:
			for i in 1 + f:
				edge.append([Vector3(s * 0.2, 0.5 + 0.5 * i, 1.1), Vector3(s * (0.8 - 0.2 * i), 0, -2.6), 0.34 - 0.06 * i, 0.0])
		RayFx.light(on, GLOW[f], edge, 60.0, {"flow": 13.0, "foot": 0.05, "tip": 0.7, "taper": 0.6})
	else:
		var rings := []
		for i in 2 + f:
			rings.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * (0.5 + 0.16 * i)), Vector3(0, 0.95, 0.4 - 0.32 * i)), 0.0, 0.12])
		StrandFx.up(on, StrandFx.hoop(), GLOW[f], rings, 60.0, {"taper": 0.0})
	PilotFx.path(on, 0.72, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.2 if n % 2 == 0 else -0.2)
		Orbits.print_at(root, side, way, f, 0.62 + 0.08 * f, 0.95)
		_dust(root, f, 3, 0.15, 0.45, 0.9, 0.55), 1.1)
	return true


## The jump comes in: three great steps down out of the sky, each a footprint,
## and the last is the landing.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	if rec.ground != "parsec_jump":
		return
	var f := _f(rec)
	var r: float = area.radius
	var fall := maxf(area.delay, 0.2)
	var shaft := RayFx.light(tel, GLOW[f], [RayFx.column(Vector3.ZERO, r * 0.34, 11.0)], 60.0, {"flow": -8.0, "floor": r * 0.4})
	shaft.power = 0.1
	shaft.create_tween().tween_property(shaft, "power", 1.0, fall).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	# Sheets of folded space, a stair that comes down to the deck.
	var steps := 5 + 2 * f
	PropFx.play(tel, Orbits.fold(PAPER[f]), steps, fall + 0.05, 9.0, func(i: int, t: float) -> Transform3D:
		var u := (i + 0.5) / steps
		var s := PropFx.pop(t - fall * 0.75 * u, fall * 0.42, 0.12, 0.2)
		if s <= 0.0:
			return PropFx.GONE
		var a := 0.9 + 4.2 * u
		return Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.3) * Basis.from_scale(Vector3.ONE * 1.35 * s), Vector3(cos(a) * r * 0.45 * (1.0 - 0.7 * u), 6.4 * (1.0 - u) + 0.3, sin(a) * r * 0.32 * (1.0 - 0.7 * u) - 0.8 * (1.0 - u))))
	_lap(tel, f, 9 + 2 * f, r * 0.84, 0.85, fall * 0.9, fall * 0.7)
	if f == 2:
		Orbits.disc(tel, Vector3(0, 0.1, 0), r * 0.62, fall + 0.1, Orbits.FLAT, Orbits.LEAP, {"opens": fall * 0.9, "shuts": 0.1, "rate": 2.5, "power": 1.6})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := _f(rec)
	var r: float = area.radius
	match rec.ground:
		"provoke":
			Orbits.flower(root, PAPER[f], 8 + 2 * f, r * 0.78, r * 0.36, 0.65, 0.55)
			Orbits.hoops(root, GLOW[f], [[r * 0.96, 0.15, 0.0], [r * 0.7, 0.3, 0.07]], 0.45, Vector2(0.2, 1.0), 0.28)
			_dust(root, f, 10, r * 0.45, r * 0.36, 3.6, 0.8)
		"parsec_jump":
			# One giant footprint, and the deck opens round it like a flower.
			Orbits.print_at(root, Vector3.ZERO, Vector3.BACK, f, r * (0.6 if f == 0 else 0.8 if f == 1 else 1.15), 1.1)
			RayFx.light(root, GLOW[f], [RayFx.column(Vector3.ZERO, r * 0.36, 11.0)], 0.45, {"flow": 12.0, "floor": r * 0.5})
			Orbits.flower(root, PAPER[f], 7 + f, r * 0.42, 1.35, 0.95, 0.7)
			Orbits.flower(root, PAPER[f], 12 + 3 * f, r * 0.82, 1.05, 0.95, 0.85, 0.09)
			Orbits.hoops(root, GLOW[f], [[r * 0.97, 0.15, 0.0], [r * 0.75, 0.3, 0.08], [r * 0.5, 0.45, 0.16]], 0.55, Vector2(0.1, 1.0), 0.38)
			Orbits.stars(root, Vector3(0, 0.6, 0), Color(GLOW[f][1]), 16 + 14 * f, 7.0, 0.2, 0.9)
			_dust(root, f, 15, r * 0.42, r * 0.34, 4.8, 1.1)
			_torn(root, 9, r * 0.6, Vector3(0.7, 0.7, 0.65), 0.9, 0.04)
		"ram":
			Orbits.flower(root, PAPER[f], 7 + f, r * 0.55, r * 0.55, 0.55, 0.65)
			Orbits.rays(root, GLOW[f], Vector3(0, 0.6, 0), 8, r * 0.95, 0.24, 0.3)
			Orbits.hoops(root, GLOW[f], [[r * 0.95, 0.2, 0.0]], 0.4, Vector2(0.15, 1.0), 0.3)
			_dust(root, f, 9, r * 0.4, r * 0.5, 3.0)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _f(rec)
	Orbits.flower(root, PAPER[f], 4 + f, 0.5 * sc, 0.5 * sc, 0.42, 0.9, 0.0, -0.4 * sc)
	Orbits.rays(root, GLOW[f] if rec.ground != "provoke" else GOLD, Vector3.ZERO, 6, 0.85 * sc, 0.16, 0.24)
	if f == 2:
		Orbits.stars(root, Vector3.ZERO, Color(GLOW[2][1]), 7, 2.6, 0.15, 0.5)


## He has gone over the bar and out of the picture. His last print stays, and
## dust and stars stand up where the bar was, so it never just blinks out. (They
## go all the way round: an effect does not know which way he faced.)
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	Orbits.print_at(root, Vector3.ZERO, Vector3.BACK, f, 0.7 * sc, 1.2)
	for y: float in [0.1, 0.7, 1.3]:
		var up := Node3D.new()
		up.position.y = y * sc
		root.add_child(up)
		_dust(up, f, 8, 0.75 * sc, 0.5 * sc, 0.5, 0.8)
	Orbits.stars(root, Vector3(0, 1.4 * sc, 0), Color(GLOW[f][1]), 10 + 5 * f, 2.6, 0.13, 0.8)
	RayFx.light(root, GLOW[f], [[Vector3(0, 2.6 * sc, 0), Vector3(0, 8.0, 0), 0.24 * sc, 0.0]], 0.4, {"flow": 13.0, "tip": 0.9, "taper": 0.7, "foot": 0.1})
	return true


## He trips and is down at 0.83 s. The model's own three prints walk on ahead,
## and when he is gone the rest of them jog a last lap round where he lay.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	MomentKit.later(root, 0.83, func() -> void: _dust(root, f, 8, 0.4 * sc, 0.6 * sc, 1.5))
	MomentKit.later(root, 1.55, func() -> void: _lap(root, f, 7, 1.0 * sc, 0.36 * sc, 0.7, 0.55))
	return true
