extends "res://visuals/fx_kits/capcom.gd"
## Mission Zero's effects: green screen lines, orbit tracks and small
## satellites. His first form works from one flickering screen, his second from
## a room of them, and his third has the satellites themselves come down to his
## baton.

const Sig := preload("res://visuals/fx_kits/skins/signals.gd")
const GREEN := ["12805C", "4DF5B8", "ECFFF7"]
const GOLD := ["A8740E", "F0B840", "FFF8DC"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/capcom_mission_zero.gdshader")


## A trace on a screen: flat, one tall beat, flat again. One unit wide.
static func _trace() -> ArrayMesh:
	return Sig.strand("mission_trace", func() -> Array:
		return range(49).map(func(i: int) -> Vector3:
			var x := i / 48.0 - 0.5
			return Vector3(x, 0.30 * sin(x * 30.0) * exp(-x * x * 38.0), 0)))


## A CRT hung in the air, turned to the camera: `size` wide, a green line
## beating across it.
static func _screen(root: Node3D, at: Vector3, size: float, life: float, delay := 0.0, colors := GREEN) -> void:
	var face := StrandFx.facing(at, size)
	PaneFx.up(root, PaneFx._made("mission_screen", [Vector2(-0.44, -0.36), Vector2(0.44, -0.36), Vector2(0.5, -0.28), Vector2(0.5, 0.28), Vector2(0.44, 0.36), Vector2(-0.44, 0.36), Vector2(-0.5, 0.28), Vector2(-0.5, -0.28)], 0.05),
		["0A3A2C", colors[1], "FFFFFF"], [[face, delay]], life, {"unfold": 1.0, "glass": 0.34, "edge": 1.2, "leave": 0.15})
	StrandFx.up(root, _trace(), colors, [[face * Transform3D(Basis.from_scale(Vector3(0.9, 0.9, 0.9)), Vector3(0, 0, 0.03)), delay + 0.08, 0.16 * size]], life - 0.1, {"taper": 0.0, "draw_time": 0.25, "beads": 1.0, "bead_speed": 2.0})


## Orbit tracks around `at`, `count` of them, and the satellites that fly them.
static func _orbits(root: Node3D, f: int, at: Vector3, r: float, size: float, life: float, delay := 0.0) -> void:
	var count := f + 1
	for i in count:
		var tilt: float = [0.35, -0.5, 0.05][i]
		var far := r * (1.0 - 0.1 * i)
		StrandFx.up(root, StrandFx.hoop(), GOLD if i % 2 else GREEN, [Sig.orbit(far, at, 0.09 + 0.03 * size, tilt, delay + 0.05 * i)], life, {"taper": 0.0, "draw_time": 0.22, "beads": 5.0, "bead_speed": 1.2})
		Sig.orbiters(root, Sig.satellite(), 1 + mini(f, 1), far, at, size, life, 3.2 * (1.0 if i % 2 == 0 else -1.0), tilt, delay + 0.05 * i)


func _static(root: Node3D, rec: Dictionary, at: Vector3, size: float, count: int, life := 0.35) -> void:
	# Lines of a picture that won't hold: flat dashes, not lightning.
	var rows := []
	for i in count:
		var y := size * (1.6 * RiseFx.odd(i * 3) - 0.8)
		var x := size * (0.8 * RiseFx.odd(i * 7) - 0.4)
		var half := size * (0.35 + 0.5 * RiseFx.odd(i))
		rows.append([Sig.span(at + Vector3(x - half, y, 0.1), at + Vector3(x + half, y, 0.1)), 0.02 * i, size * 0.18])
	StrandFx.up(root, StrandFx.line(), StrandFx.tint(rec.color), rows, life, {"taper": 0.0, "draw_time": 0.05})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Sig.form(rec)
	match rec.ground:
		"manifest":
			# What comes next, in the crates' own colors, over the screen that lists it.
			super(root, rec, sc)
			Sig.hoops(root, GREEN, [[Sig.flat(0.9 * sc), 0.0, 0.12]], 0.7, {"swell": Vector2(0.4, 1.0), "beads": 6.0})
		"comms":
			_screen(root, Vector3(0, 2.6, -0.2) * sc, (0.9 + 0.2 * f) * sc, 0.55)
			_waves(root, rec, Vector3(0.25, 2.0, -0.1) * sc, 0.9 * sc, 3, 0.45)
		"beacon":
			_screen(root, Vector3(0, 2.6, -0.2) * sc, (0.9 + 0.2 * f) * sc, 0.7)
			_orbits(root, mini(f, 1), Vector3(0, 1.1, 0) * sc, 1.1 * sc, 0.4 * sc, 0.8)
		"resupply":
			_mission(root, f, sc)
		_:
			for i in f + 1:
				var x: float = [0.0, -1.05, 1.05][i]
				_screen(root, Vector3(x, 2.7 - 0.45 * absf(x), -0.1) * sc, (0.95 if i == 0 else 0.7) * sc, 0.8, 0.07 * i, GREEN if i == 0 else GOLD)
			Sig.sight(root, GREEN, 0.95 * sc, 0.6, 0.1)


## Resupply: the whole room calls it. Screens light around him, the tracks of
## the mission draw themselves over his head and the satellites run them.
func _mission(root: Node3D, f: int, sc: float) -> void:
	var count := 3 + f
	for i in count:
		var x := (i - (count - 1) * 0.5) * 1.05
		_screen(root, Vector3(x, 3.0 - 0.16 * x * x, -0.5) * sc, 0.95 * sc, 1.15, 0.06 * i, GREEN if i % 2 == 0 else GOLD)
	_orbits(root, f, Vector3(0, 1.3, 0) * sc, (1.7 + 0.35 * f) * sc, (0.5 + 0.1 * f) * sc, 1.2)
	Sig.hoops(root, GREEN, [[Sig.flat(1.3 * sc), 0.0, 0.16], [Sig.flat(2.1 * sc), 0.08, 0.14], [Sig.flat(2.9 * sc), 0.16, 0.12]], 0.9, {"swell": Vector2(0.2, 1.0), "beads": 8.0})
	StrandFx.up(root, StrandFx.line(), GREEN, [[Transform3D(Basis.from_scale(Vector3(1, 8.0, 1)), Vector3(0, 0, -0.3)), 0.05, 0.5]], 0.8, {"draw_time": 0.25, "beads": 5.0, "bead_speed": 2.5})
	if f == 2:
		RayFx.light(root, GOLD, [RayFx.column(Vector3(0, 0, -0.3), 1.0 * sc, 9.0)], 0.8, {"flow": -5.0, "floor": 1.6 * sc})


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	super(root, rec, sc, u, src)
	var f := Sig.form(rec)
	_orbits(root, mini(f, 1), Vector3(0, 1.1, 0) * sc, 1.05 * sc, (0.34 + 0.05 * f) * sc, 0.85)
	return true


## Comms Burst: a satellite sent down the line, its signal opening ahead of it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := Sig.form(rec)
	var nose := Basis(Vector3.RIGHT, PI / 2.0)
	PropFx.play(node, Sig.satellite(), 1, 60.0, w * 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, 0.4 * sin(t * 5.0)) * Basis.from_scale(Vector3.ONE * w * (0.85 + 0.2 * f)), Vector3(0, 0.05, -0.1)))
	var rings := []
	for i in 3 + f:
		rings.append([Transform3D(nose * Basis.from_scale(Vector3.ONE * w * (0.3 + 0.17 * i)), Vector3(0, 0, w * (0.75 - 0.45 * i))), 0.0, 0.17 * w])
	Sig.hoops(node, GREEN, rings, 60.0, {"beads": 2.0, "bead_speed": 3.0})
	HandShots.streak(node, GREEN, 1.4 * w, 0.3 * w)


## The jammed one's screen goes to static.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "comms":
		return
	_screen(root, Vector3(0, 1.0, 0.2) * sc, (0.95 + 0.15 * Sig.form(rec)) * sc, 0.7)
	_static(root, rec, Vector3(0, 0.9 * sc, 0.25), 0.55 * sc, 10, 0.6)
	_waves(root, rec, Vector3(0, 0.4 * sc, 0), 0.9 * sc, 3, 0.45)


## Every crate comes down on a tracked line with a satellite over it that lets
## it go and flies on.
func _crate(crate: Pickup, body: Node3D, rec: Dictionary) -> void:
	super(crate, body, rec)
	var spot := body.get_parent() as Node3D
	var air: float = crate.delay
	if air <= 0.0:
		return
	var f := Sig.form(rec)
	Sig.sight(spot, GREEN, 0.95, air + 0.25, 0.1, 2.0)
	PropFx.play(body, Sig.satellite(), 1, air + 0.6, 8.0, func(_i: int, t: float) -> Transform3D:
		var off := maxf(t - air * 0.75, 0.0)
		return Transform3D(Basis(Vector3.UP, 0.6 + 1.5 * off) * Basis.from_scale(Vector3.ONE * (1.0 + 0.2 * f) * clampf((air + 0.6 - t) / 0.25, 0.0, 1.0)), Vector3(off * 3.0, 1.0 + off * 5.0, -off)))


func _beacon(tag: Construct, root: Node3D, rec: Dictionary) -> void:
	super(tag, root, rec)
	var f := Sig.form(rec)
	# Whoever carries the beacon is on the map: satellites keep station on them.
	var life: float = tag.time_left()
	Sig.orbiters(root, Sig.satellite(), 1 + f, 0.95, Vector3(0, 1.75, 0), 0.36 + 0.04 * f, life, 1.5, 0.12)
	Sig.hoops(root, GREEN, [Sig.orbit(0.95, Vector3(0, 1.75, 0), 0.07, 0.12)], life, {"beads": 4.0, "bead_speed": 0.6, "strength": 0.7})


## Basic attack: one beep off his tablet, a dot with its orbit round it.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := Sig.form(rec)
	node.add_child(AbilityFx.sprite(Color(1.0, 1.6, 1.35), 0.26, "dot", Vector3(0, 0, 0.12)))
	var spin := HandShots.spinner(node, 9.0)
	for i in 1 + mini(f, 1):
		StrandFx.up(spin, StrandFx.hoop(), GREEN if i == 0 else GOLD, [[Transform3D(Basis(Vector3.BACK, 0.6 - 1.2 * i) * Basis.from_scale(Vector3.ONE * 0.26), Vector3(0, 0, 0.12)), 0.0, 0.08]], HandShots.FLIGHT, {"taper": 0.0, "beads": 1.0, "bead_speed": 3.0, "bead_power": 1.6})
	if f == 2:
		PropFx.play(spin, Sig.satellite(), 1, HandShots.FLIGHT, 1.0, func(_i: int, _t: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ONE * 0.34), Vector3(0.26, 0, 0.1)))
	# The trace it leaves on the screen.
	StrandFx.up(node, _trace(), GREEN, [[Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3(1.0, 0.6, 1.0)), Vector3(0, 0, -0.5)), 0.0, 0.1]], HandShots.FLIGHT, {"taper": 0.0})
	HandShots.streak(node, GREEN, 0.7, 0.1, Vector3(0, 0, 0.05), 10.0)


func loose(at: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(at, GREEN, 0.3, 0.24)
	HandShots.hoop(at, GOLD, 0.18, 0.24, 0.16, 0.08, 0.04)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	StrandFx.up(root, _trace(), GREEN, [[StrandFx.facing(Vector3.ZERO, 1.0 + 0.15 * Sig.form(rec)), 0.0, 0.16]], 0.34, {"taper": 0.0, "draw_time": 0.08})
	HandShots.burst(root, GREEN, 5, 0.42, 0.1, 0.24, -0.6)


## The countdown is over: he went up like a rocket. His screens go off in rows.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Sig.form(rec)
	RayFx.light(root, GREEN, [RayFx.column(Vector3.ZERO, 0.7 * sc)], 0.6, {"flow": -12.0, "floor": 1.3 * sc})
	PuffFx.burst(root, Color("6E7480"), Color("F0F4F2"), PuffFx.ring(12, 0.5 * sc, 0.8 * sc, 3.0, 0.5), 0.9, 0.6)
	for row in 2:
		for i in 3:
			_screen(root, Vector3((i - 1) * 0.95, 1.0 + 0.85 * row, -0.4) * sc, 0.8 * sc, 0.55 + 0.14 * (i + 3 * row), 0.0, GREEN if (i + row) % 2 == 0 else GOLD)
	Sig.orbiters(root, Sig.satellite(), 1 + f, 1.2 * sc, Vector3(0, 2.4, 0) * sc, 0.5 * sc, 1.0, 5.0)
	return true


## Every light on his boards turns amber and they go dark one after another
## while he folds over his desk. When his lamp is out (1.57 s) the room is
## quiet: one flat line, and out.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Sig.form(rec)
	var warn_ := ["B8560A", "FF9E2E", "FFF0D0"]
	for i in 3 + f:
		var a := PI + (i - (2 + f) * 0.5) * 0.55
		_screen(root, Vector3(sin(a) * 1.45, 1.5, cos(a) * 1.0) * sc, 0.8 * sc, 1.42 - 0.16 * i, 0.06 * i, warn_)
	Sig.hoops(root, warn_, [[Sig.flat(1.0 * sc), 0.0, 0.14], [Sig.flat(1.0 * sc), 0.45, 0.12], [Sig.flat(1.0 * sc), 0.9, 0.1]], 0.42, {"swell": Vector2(0.6, 1.1)})
	StrandFx.up(root, StrandFx.line(), GREEN, [[Sig.span(Vector3(-1.0, 0.45, 0.2) * sc, Vector3(1.0, 0.45, 0.2) * sc), 1.58, 0.12]], 0.6, {"taper": 0.0, "draw_time": 0.25})
	return true
