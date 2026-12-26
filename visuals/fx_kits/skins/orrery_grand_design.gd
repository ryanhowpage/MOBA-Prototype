extends "res://visuals/fx_kits/orrery.gd"
## Grand Design's effects: planets on brass arms, gears under everything and a
## tiny bright sun. A model on a bench first, then a cathedral's clockwork, and
## at last worlds with no arms to hold them.

const Sig := preload("res://visuals/fx_kits/skins/signals.gd")
const GILT := ["B06A0C", "FFC45A", "FFF6DC"]
const SKY := ["5A48C8", "B0A0FF", "F6F2FF"]
const SUN := ["E8780A", "FFC03A", "FFF6CC"]
## What a gear is made of, by form: brass, dark iron with brass teeth, gold.
const GEAR := [["9A6A2A", "CF9440"], ["2E3148", "C08A34"], ["B87E24", "E8B048"]]

static var _painted: StandardMaterial3D
static var _next := 0


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/orrery_grand_design.gdshader")


static func _gear_of(f: int, teeth := 12) -> ArrayMesh:
	return Sig.gear(teeth, GEAR[f][0], GEAR[f][1])


static func _sun(root: Node3D, at: Vector3, r: float, life: float, delay := 0.0) -> void:
	OrbFx.hang(root, OrbFx.SUN, SUN, [[at, r, delay]], life, {"dawn": 0.15, "dusk": 0.3, "boil": 1.6})


## Worlds that run round `at`; on brass arms until her last form.
func _system(root: Node3D, f: int, at: Vector3, r: float, count: int, size: float, life: float, rate := 2.6, delay := 0.0) -> void:
	var step := 0.16 * r if f == 2 else 0.0
	Sig.worlds(root, count, r, at, size, life, rate, step, delay)
	var rows := []
	for i in (count if f == 2 else 1):
		rows.append([Sig.flat(r - step * i, 0.0, at), delay + 0.05 * i, 0.09])
	Sig.hoops(root, SKY if f == 2 else GILT, rows, life, {"draw_time": 0.2, "beads": 3.0, "bead_speed": 0.8})
	if f == 2:
		return
	var spin := AbilityFx.Spin.new()
	spin.rate = rate
	spin.position = at
	root.add_child(spin)
	var arms := []
	for i in count:
		var a := TAU * i / count
		arms.append([Sig.span(Vector3.ZERO, Vector3(sin(a), 0, cos(a)) * r), delay + 0.05 * i, 0.12])
	StrandFx.up(spin, StrandFx.line(), GILT, arms, life, {"taper": 0.0, "draw_time": 0.15})


## A train of gears lying round her feet, meshed and turning.
func _train(root: Node3D, f: int, r: float, count: int, life: float, rate := 4.0, delay := 0.0) -> void:
	var rows := []
	var size := minf(TAU * r / count * 1.02, r * 1.2)
	for i in count:
		var a := TAU * i / count
		rows.append([Transform3D(Basis.from_scale(Vector3(size, size * 0.35, size)), Vector3(sin(a) * r, 0.01, cos(a) * r)), delay + 0.03 * i])
	Sig.gears(root, _gear_of(f, 10), rows, life, rate)


## Her planets: a painted world with the team's light round it. It sits in a
## brass cup on the bench, in an iron cage in the cathedral, and flies free
## with a moon of its own at the end.
func model(thing: String, team_col: Color, rec: Dictionary) -> Node3D:
	if thing != "planet":
		return null
	if _painted == null:
		_painted = StandardMaterial3D.new()
		_painted.vertex_color_use_as_albedo = true
		_painted.vertex_color_is_srgb = true
		_painted.roughness = 0.45
		_painted.rim_enabled = true
		_painted.rim = 0.6
		_painted.emission_enabled = true
		_painted.emission = Color("3A3850")
		_painted.emission_energy_multiplier = 0.35
	var f := Sig.form(rec)
	var pick := _next % 3
	_next += 1
	var root := Node3D.new()
	AbilityFx._mesh(root, Sig.world(pick), _painted, Vector3.ZERO, Vector3(0, 0, 18)).scale = Vector3.ONE * (0.40 + 0.03 * f)
	var hoop := AbilityFx._mesh(root, _torus(0.16), DarkRelay.glow_mat(team_col, ArtDirection.TEAM_ENERGY), Vector3.ZERO, Vector3(20, 0, 14))
	hoop.scale = Vector3.ONE * 0.27
	if f == 0:
		AbilityFx._mesh(root, _torus(0.2), _brass(), Vector3(0, -0.17, 0), Vector3.ZERO).scale = Vector3.ONE * 0.13
		AbilityFx._mesh(root, AbilityFx._cyl(0.02, 0.16), _brass(), Vector3(0, -0.27, 0), Vector3.ZERO)
	elif f == 1:
		for i in 2:
			AbilityFx._mesh(root, _torus(0.09), _brass(), Vector3.ZERO, Vector3(90, 90 * i, 0)).scale = Vector3.ONE * 0.27
	else:
		AbilityFx._mesh(root, Sig.world(4), _painted, Vector3(0.33, 0.08, 0), Vector3.ZERO).scale = Vector3.ONE * 0.12
	return root


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Sig.form(rec)
	match rec.key:
		"orrery:Q":
			_system(root, f, Vector3(0, 1.25, 0) * sc, 0.95 * sc, 2 + mini(f, 1), 0.26 * sc, 0.65, 7.0)
			_train(root, f, 0.6 * sc, 3, 0.6)
		"orrery:W":
			# Everything falls into one line over her.
			RayFx.light(root, SUN, [RayFx.column(Vector3(0, 0, -0.2), 0.45 * sc, 8.0)], 0.5, {"flow": 6.0, "floor": 0.8 * sc})
			for i in 3 + f:
				var y := 2.5 + 0.5 * i
				PropFx.play(root, Sig.world(i), 1, 0.75, 6.0, func(_k: int, t: float) -> Transform3D:
					var u := 1.0 - pow(1.0 - minf(t / 0.28, 1.0), 3.0)
					var a := 2.1 * i + 3.0 * (1.0 - u)
					return Transform3D(Basis.from_scale(Vector3.ONE * (0.40 - 0.03 * i) * sc * PropFx.pop(t, 0.75, 0.1, 0.2)), Vector3(sin(a) * 1.4 * (1.0 - u), y, cos(a) * 1.4 * (1.0 - u) - 0.2) * sc))
			_train(root, f, 0.7 * sc, 4, 0.55, 7.0)
		"orrery:E":
			_train(root, f, 1.0 * sc, 5, 1.1, 8.0)
			_system(root, f, Vector3(0, 1.3, 0) * sc, 1.2 * sc, 3, 0.24 * sc, 1.0, 9.0)
		"orrery:R":
			_grand(root, f, sc)
		_:
			_system(root, f, Vector3(0, 1.3, 0) * sc, 0.85 * sc, 2, 0.2 * sc, 0.65, 5.0)


## Grand Orrery: the sun comes up over her head, every world she has takes its
## place round it, and the train that drives them runs on the deck.
func _grand(root: Node3D, f: int, sc: float) -> void:
	var over := Vector3(0, 3.3, -0.5) * sc
	_sun(root, over, (0.28 + 0.05 * f) * sc, 1.3, 0.05)
	_system(root, f, over, (1.75 + 0.3 * f) * sc, 4 + f, (0.36 + 0.04 * f) * sc, 1.35, 3.0, 0.08)
	# One great wheel, and small ones driven round its edge. All lie under
	# the rings that show whose side each Voyager is on.
	var big := (2.4 + 0.4 * f) * sc
	Sig.gears(root, _gear_of(f, 24), [[Transform3D(Basis.from_scale(Vector3(big, 0.3 * sc, big)), Vector3(0, 0.005, 0)), 0.0]], 1.2, 1.2)
	var rim := []
	for i in 4 + f:
		var a := TAU * i / (4 + f) + 0.4
		rim.append([Transform3D(Basis.from_scale(Vector3(0.85, 0.35, 0.85) * sc), Vector3(sin(a), 0, cos(a)) * (big * 0.5 + 0.36 * sc) + Vector3(0, 0.01, 0)), 0.05 * i])
	Sig.gears(root, _gear_of(f, 9), rim, 1.15, -4.0)
	RayFx.light(root, SUN, [RayFx.column(Vector3(0, 0, -0.2), (0.7 + 0.2 * f) * sc, 9.0)], 0.7, {"flow": 3.0, "floor": 1.3 * sc})
	_stars(root, 1.3 * sc, 16 + 10 * f)


func _stars(root: Node3D, r: float, count: int) -> void:
	AbilityFx.particles(root, {"tex": "star", "col": Color(1.8, 1.45, 0.8, 1.0), "sphere": r, "pos": Vector3(0, 1.1, 0), "amount": count, "life": 0.8,
		"speed": 0.8, "dir": Vector3.UP, "spread": 60.0, "size": 0.15, "once": true})


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var f := Sig.form(rec)
	if rec.key == "orrery:Q" and rec.cue != "healed":
		# The orbit closes round them and locks.
		var held := AbilityFx.attach_root(u, 1.7)
		if held != null:
			_system(held, f, Vector3(0, 1.1, 0) * sc, 1.12 * sc, 3, 0.26 * sc, 1.6, 3.0)
			Sig.hoops(held, GILT, [Sig.orbit(1.12 * sc, Vector3(0, 1.1, 0) * sc, 0.14, 0.7), Sig.orbit(1.12 * sc, Vector3(0, 1.1, 0) * sc, 0.14, -0.7, 0.06)], 1.5, {"swell": Vector2(1.8, 1.0), "beads": 2.0})
		_train(root, f, 0.8 * sc, 5, 0.8, 4.0)
	elif rec.key == "orrery:R":
		_train(root, f, 0.95 * sc, 6, 1.0, 5.0)
		_sun(root, Vector3(0, 2.6, -0.2) * sc, (0.16 + 0.04 * f) * sc, 0.9)
		_stars(root, 0.8 * sc, 10)
	else:
		_train(root, f, 0.85 * sc, 5, 0.75, 8.0)
	if u != src and AbilityFx._ok(src) and AbilityFx._ok(u):
		StrandFx.cord(src, u, 0.45, GILT, [], 0.24)
	return true


## A world let off its arm: it spins as it flies, with its orbit's light behind.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := Sig.form(rec)
	var pick := _next % 3
	_next += 1
	PropFx.play(node, Sig.world(pick), 1, 60.0, w * 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, 0.4) * Basis(Vector3.UP, 9.0 * t) * Basis.from_scale(Vector3.ONE * w * (0.95 + 0.1 * f)), Vector3.ZERO))
	OrbFx.hang(node, OrbFx.SUN, SUN, [[Vector3(0, 0, -w * 0.25), w * (0.32 + 0.06 * f), 0.0]], 60.0, {"dawn": 0.03, "boil": 2.0})
	AbilityFx._mesh(node, _torus(0.09), _brass(), Vector3.ZERO, Vector3(24, 0, 18)).scale = Vector3.ONE * w * 0.85
	HandShots.streak(node, GILT, w * (2.4 + 0.5 * f), w * 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key != "orrery:W" and rec.key != "orrery:E":
		return
	var f := Sig.form(rec)
	Sig.hoops(root, GILT, [[Transform3D(Basis(Vector3.RIGHT, 0.6) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3.ZERO), 0.0, 0.26],
		[Transform3D(Basis(Vector3.BACK, 1.0) * Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3.ZERO), 0.03, 0.18]], 0.4, {"swell": Vector2(0.2, 1.0)})
	_sun(root, Vector3.ZERO, (0.3 + 0.05 * f) * sc, 0.3)
	_cogs(root, 4 + f, Vector3.ZERO, 0.32 * sc, f)


## Small gears thrown out of a broken machine.
func _cogs(root: Node3D, count: int, at: Vector3, size: float, f: int, out := 2.6, up := 3.2) -> void:
	PropFx.play(root, _gear_of(f, 8), count, 0.8, 4.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, count, t, at, out, up, size, 0.8), {"metal": 0.6, "rough": 0.35})


## Basic attack: a tiny sun with one world on a short arm.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := Sig.form(rec)
	OrbFx.hang(node, OrbFx.SUN, SUN, [[Vector3.ZERO, 0.10 + 0.015 * f, 0.0]], HandShots.FLIGHT, {"dawn": 0.02, "boil": 2.0})
	PropFx.play(node, Sig.world(f), 1 + mini(f, 1), HandShots.FLIGHT, 1.0, func(i: int, t: float) -> Transform3D:
		var a := 12.0 * t + PI * i
		return Transform3D(Basis.from_scale(Vector3.ONE * 0.17), Vector3(cos(a) * 0.33, 0.04, sin(a) * 0.33)))
	Sig.hoops(node, GILT, [[Sig.flat(0.33, 0.04), 0.0, 0.07]], HandShots.FLIGHT)
	if f == 0:
		var arm := AbilityFx._mesh(node, _torus(0.12), _brass(), Vector3.ZERO, Vector3(24, 0, 18))
		arm.scale = Vector3.ONE * 0.2
	HandShots.streak(node, GILT, 0.9 + 0.15 * f, 0.24)


func loose(at: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(at, GILT, 0.32, 0.26)
	HandShots.hoop(at, SKY, 0.2, 0.26, 0.18, 0.1, 0.03)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := Sig.form(rec)
	for i in 2 + mini(f, 1):
		Sig.hoops(root, GILT if i % 2 == 0 else SKY, [[Transform3D(Basis(Vector3.UP, 1.1 * i) * Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * (0.36 + 0.1 * i)), Vector3.ZERO), 0.03 * i, 0.1]], 0.36, {"swell": Vector2(0.3, 1.0)})
	HandShots.burst(root, SUN, 6, 0.46, 0.12, 0.26, -0.6)
	_cogs(root, 2 + mini(f, 1), Vector3.ZERO, 0.17, f, 1.6, 2.0)


## Wound to the top: the planets line up over where she stood, close into one
## bright point, and it is gone.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Sig.form(rec)
	for i in 4 + mini(f, 1):
		PropFx.play(root, Sig.world(i), 1, 0.85, 6.0, func(_k: int, t: float) -> Transform3D:
			var u := smoothstep(0.35, 0.8, t)
			return Transform3D(Basis(Vector3.UP, 4.0 * t) * Basis.from_scale(Vector3.ONE * (0.42 - 0.04 * i) * sc * PropFx.pop(t, 0.85, 0.08, 0.06)), Vector3(0, lerpf(0.95 + 0.45 * i, 1.9, u), -0.05) * sc))
	_sun(root, Vector3(0, 1.9, 0) * sc, (0.34 + 0.05 * f) * sc, 0.4, 0.62)
	_train(root, f, 0.85 * sc, 6, 0.8, 10.0)
	Sig.hoops(root, GILT, [[Sig.flat(1.2 * sc, 1.9 * sc), 0.1, 0.12], [Sig.flat(0.9 * sc, 1.9 * sc), 0.16, 0.1]], 0.6, {"swell": Vector2(1.0, 0.05)})
	return true


## The spring runs down with her: gears and planets turn on by the same four
## steps she sinks in (ending 0.27, 0.56, 0.82 and 1.04 s), less each time, and
## stand still from her last tick. Her own sun drops and rolls at 1.33 s.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Sig.form(rec)
	var coast := func(t: float) -> float:
		return 1.7 * smoothstep(0.0, 0.27, t) + 1.1 * smoothstep(0.35, 0.56, t) + 0.6 * smoothstep(0.66, 0.82, t) + 0.3 * smoothstep(0.91, 1.04, t)
	var n := 5 + f
	PropFx.play(root, _gear_of(f, 10), n, 2.0, 3.0 * sc, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / n
		return Transform3D(Basis(Vector3.UP, coast.call(t) * (1.0 if i % 2 == 0 else -1.0)) * Basis.from_scale(Vector3(0.95, 0.35, 0.95) * sc * PropFx.pop(t - 0.04 * i, 1.9, 0.2, 0.3)), Vector3(sin(a) * 0.95 * sc, 0.01, cos(a) * 0.95 * sc)), {"metal": 0.6, "rough": 0.35})
	for i in 3 + mini(f, 1):
		PropFx.play(root, Sig.world(i), 1, 2.0, 3.0 * sc, func(_k: int, t: float) -> Transform3D:
			var a: float = TAU * i / (3 + mini(f, 1)) + 0.9 * coast.call(t)
			var low: float = coast.call(t) / 3.7
			return Transform3D(Basis.from_scale(Vector3.ONE * 0.3 * sc * PropFx.pop(t, 2.0, 0.15, 0.3)), Vector3(sin(a) * 1.25, lerpf(1.3, 0.16, low), cos(a) * 1.25) * sc))
	Sig.hoops(root, GILT, [[Sig.flat(1.25 * sc, 1.3 * sc), 0.0, 0.09]], 0.5, {"strength": 0.7})
	return true
