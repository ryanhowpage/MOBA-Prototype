extends "res://visuals/fx_kits/flashpoint.gd"
## Wood-Fired: the vents are an oven floor, the plasma bolt a pizza, the shield
## a folded crust, and the meltdown a pizza as wide as its blast, stretched,
## topped and baked while the ground warning runs. The real edges stay clear
## of all of it.

const CRUST := "D89A4E"
const BAKED := "9A5A26"
const CHEESE := "F6D27A"
const SAUCE := "C87A22"
const TOP := "7A5230"
const OLIVE := "3A3428"
const BASIL := "9C9A3C"
const BRICK := "A87858"
const FLOUR := [Color("CDBFA8"), Color("FFF6E4")]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"jacket":
			_calzone(root, sc)
		"plasma":
			_flour(root, 7, 0.45 * sc, 0.6, Vector3(0, 0.9, 0) * sc)
		"meltdown":
			_flour(root, 12, 0.7 * sc, 0.8)


## Vent Flare: the oven's brick floor lifts in the circle and glows hotter.
## Core Meltdown: dough stretched out, sauced, topped and baked.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	super(area, tel, rec)
	var r: float = area.radius
	var wait := maxf(area.delay, 0.1)
	if rec.ground == "flare":
		PropFx.play(tel, _brick(), 14, wait + 0.6, r + 1.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * i / 14.0
			var up := PropFx.pop(t - 0.018 * i, wait + 0.45 - 0.018 * i, 0.16, 0.2)
			return Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(0.24, 0.2 * up + 0.001, r * 0.24)), Vector3(cos(a), 0, sin(a)) * r * 0.62), {"glow": 2.2})
		return
	# Everything stays inside 86% of the blast, so the warning's own edge shows.
	var wide := r * 0.86
	PropFx.play(tel, _pie(), 1, wait + 0.1, r + 0.5, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / (wait * 0.42), 0.0, 1.0)
		var grown := 1.0 - pow(1.0 - k, 3.0)
		var wobble := 1.0 + 0.05 * sin(t * 30.0) * (1.0 - k)
		return Transform3D(Basis(Vector3.UP, 5.0 * (1.0 - grown)) * Basis.from_scale(Vector3(wide * lerpf(0.16, 1.0, grown) * wobble, lerpf(1.6, 0.75, grown), wide * lerpf(0.16, 1.0, grown) / wobble)), Vector3(0, 0.03, 0)))
	PropFx.play(tel, _topping(), 34, wait + 0.1, r + 3.0, func(i: int, t: float) -> Transform3D:
		var a := i * 2.39996
		var far := wide * 0.80 * sqrt((i + 0.5) / 34.0)
		var fall := clampf((t - wait * (0.35 + 0.35 * RiseFx.odd(i))) / 0.2, 0.0, 1.0)
		if fall <= 0.0:
			return PropFx.GONE
		var big := (0.34 if i % 3 == 0 else 0.22) * (0.8 + 0.4 * RiseFx.odd(i * 7)) * r / 3.2
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, (1.0 - fall) * 3.0) * Basis.from_scale(Vector3(big, big, big)), Vector3(cos(a) * far, 0.14 + 2.4 * (1.0 - fall * fall), sin(a) * far)))
	_flour(tel, 16, r * 0.4, 1.0)


## The flames stay the vents' and the core's own; bricks and slices fly.
func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	super(area, root, rec, mat)
	var r: float = area.radius
	if rec.ground == "meltdown":
		# Done: it jumps off the deck once and comes apart.
		PropFx.play(root, _pizza(), 1, 0.24, r + 2.0, func(_i: int, t: float) -> Transform3D:
			var wide := r * 0.86 * (1.0 - 0.75 * smoothstep(0.10, 0.24, t))
			return Transform3D(Basis(Vector3.UP, t * 4.0) * Basis.from_scale(Vector3(wide, 0.8, wide)), Vector3(0, 0.05 + 6.0 * t, 0)), {"glow": 3.0})
		PropFx.play(root, _slice(), 10, 1.15, r + 4.0, func(i: int, t: float) -> Transform3D:
			return PropFx.thrown(i, 10, t, Vector3(0, 0.4, 0), 4.6, 7.0, r * 0.34, 1.1))
	else:
		PropFx.play(root, _brick(), 9, 0.85, r + 2.5, func(i: int, t: float) -> Transform3D:
			var at := PropFx.thrown(i, 9, t, Vector3(0, 0.3, 0), 2.4, 4.2, 0.3, 0.8)
			at.basis = at.basis * Basis.from_scale(Vector3(0.7, 0.6, 1.1))
			return at, {"glow": 2.2})


## A crust half as high as he is stays folded up around his feet, on the fire.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	super(root, rec, life, sc)
	PropFx.play(root, _rim(), 1, life, 2.0, func(_i: int, t: float) -> Transform3D:
		var up := PropFx.pop(t - 0.75, maxf(life - 0.75, 0.3), 0.25, 0.3)
		return Transform3D(Basis(Vector3.UP, t * 0.5) * Basis.from_scale(Vector3(0.98 * sc, 0.42 * sc * up + 0.001, 0.98 * sc)), Vector3.ZERO))


## Two halves of dough fold up from the deck, close over him and open again.
func _calzone(root: Node3D, sc: float) -> void:
	PropFx.play(root, _shell(), 2, 0.95, 3.0, func(i: int, t: float) -> Transform3D:
		var side := 1.0 if i == 0 else -1.0
		var shut := smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.62, 0.95, t))
		var big := PropFx.pop(t, 0.95, 0.1, 0.12)
		# The hinge is on the deck beside him; the camera's side stays lower.
		return Transform3D(Basis(Vector3.UP, 0.0 if i == 0 else PI) * Basis(Vector3.BACK, -1.35 * (1.0 - shut)) * Basis.from_scale(Vector3(1.0, 1.72, 1.0) * sc * big), Vector3(side * 1.05 * sc * (1.0 - shut), 0.02, 0)))


## The pizza flies flat and spinning, as wide as the bolt, dripping fire.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	if rec.shape != "plasmoid":
		super(node, rec, w)
		return
	PropFx.play(node, _pizza(), 1, 60.0, w * 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, 0.30 + 0.06 * sin(t * 9.0)) * Basis(Vector3.UP, t * 15.0) * Basis.from_scale(Vector3(w * 0.66, w * 0.8, w * 0.66)), Vector3.ZERO))
	var back := Vector3.FORWARD
	FlameFx.light(node, PLASMA, [[Vector3(0, -0.02, -w * 0.25), w * 1.1, w * 2.8, 0.0, back],
		[Vector3(w * 0.42, 0, 0), w * 0.6, w * 2.1, 0.0, back], [Vector3(-w * 0.42, 0, 0), w * 0.6, w * 2.3, 0.0, back]], 60.0)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	if rec.ground != "plasma":
		return
	PropFx.play(root, _slice(), 6, 0.8, 4.0, func(i: int, t: float) -> Transform3D:
		var at := PropFx.thrown(i, 6, t, Vector3(0, 0.95, 0) * sc, 3.0, 3.4, 0.46 * sc, 0.75)
		at.origin.y -= 0.95 * sc
		return at)
	FlameFx.light(root, FIRE, FlameFx.ring(5, 0.3 * sc, 0.45, 0.9 * sc), 0.4)


## Basic attack: a slap of dough, alight.
func bolt(node: Node3D, rec: Dictionary, u) -> void:
	super(node, rec, u)
	PropFx.play(node, _dough(), 1, 60.0, 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3(0.6, 1, 0).normalized(), t * 17.0) * Basis.from_scale(Vector3(0.2, 0.13, 0.2)), Vector3(0, 0, 0.12)))


func landed(root: Node3D, rec: Dictionary, u) -> void:
	super(root, rec, u)
	_flour(root, 6, 0.12, 0.45)


func _flour(root: Node3D, count: int, r: float, life: float, at := Vector3(0, 0.15, 0)) -> void:
	var puffs := PuffFx.ring(count, r, 0.55, 1.5, 0.5)
	for p: Array in puffs:
		p[0] += at
	PuffFx.burst(root, FLOUR[0], FLOUR[1], puffs, life, 0.34, {"rise": 0.2})


# ----------------------------------------------------------------- shapes

## A bare round of dough with its lip, sauce and cheese, one unit in radius.
static func _pie() -> ArrayMesh:
	return PropFx.made("wood_fired_pie", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[1.0, 0.0, PropFx.paint(BAKED)], [1.0, 0.09, PropFx.paint(CRUST)], [0.95, 0.15, PropFx.paint(CRUST)], [0.88, 0.09, PropFx.paint(SAUCE, 0.12)],
			[0.80, 0.10, PropFx.paint(CHEESE, 0.16)], [0.0, 0.11, PropFx.paint(CHEESE)]], 40)
		# Where the cheese browned.
		for i in 26:
			var a := i * 2.39996
			var far := 0.74 * sqrt((i + 0.5) / 26.0)
			_blob(st, Vector3(cos(a) * far, 0.112, sin(a) * far), 0.05 + 0.05 * RiseFx.odd(i), 0.006, "E0A448" if i % 2 == 0 else "FFE6A4")
		for i in 14:
			var a := TAU * (i + 0.6 * RiseFx.odd(i * 3)) / 14.0
			_blob(st, Vector3(cos(a), 0.11, sin(a)) * Vector3(0.96, 1, 0.96), 0.05 + 0.03 * RiseFx.odd(i), 0.04, BAKED))


## The one that flies: the same with its toppings baked on.
static func _pizza() -> ArrayMesh:
	return PropFx.made("wood_fired_pizza", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[0.0, 0.0, PropFx.paint(BAKED)], [0.9, 0.0, PropFx.paint(BAKED)], [1.0, 0.1, PropFx.paint(CRUST)], [0.98, 0.2, PropFx.paint(CRUST)], [0.86, 0.2, PropFx.paint(SAUCE, 0.15)],
			[0.78, 0.16, PropFx.paint(CHEESE, 0.2)], [0.0, 0.17, PropFx.paint(CHEESE)]], 24)
		for i in 8:
			var a := i * 2.39996
			var far := 0.62 * sqrt((i + 0.6) / 8.0)
			_blob(st, Vector3(cos(a) * far, 0.17, sin(a) * far), 0.15, 0.05, TOP)
		for i in 6:
			var a := i * 2.39996 + 1.0
			var far := 0.68 * sqrt((i + 0.4) / 6.0)
			_blob(st, Vector3(cos(a) * far, 0.17, sin(a) * far), 0.07, 0.05, BASIL if i % 2 == 0 else OLIVE))


static func _blob(st: SurfaceTool, at: Vector3, r: float, high: float, col: String) -> void:
	PropFx.lathe(st, [[r, 0.0, PropFx.paint(col)], [r * 0.92, high, PropFx.paint(col)], [0.0, high * 1.1, PropFx.paint(col)]], 8, 0.0, TAU, at)


static func _topping() -> ArrayMesh:
	return PropFx.made("wood_fired_topping", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[0.5, 0.0, PropFx.paint(TOP)], [0.5, 0.16, PropFx.paint("94643A")], [0.4, 0.13, PropFx.paint("94643A")], [0.0, 0.12, PropFx.paint(TOP)]], 12)
		_blob(st, Vector3(0.62, 0.0, 0.35), 0.2, 0.14, OLIVE)
		_blob(st, Vector3(-0.45, 0.0, 0.62), 0.24, 0.10, BASIL))


## A slice pointing along +X, one unit long.
static func _slice() -> ArrayMesh:
	return PropFx.made("wood_fired_slice", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[0.0, 0.0, PropFx.paint(BAKED)], [0.95, 0.0, PropFx.paint(BAKED)], [1.0, 0.1, PropFx.paint(CRUST)], [0.96, 0.18, PropFx.paint(CRUST)], [0.85, 0.13, PropFx.paint(SAUCE, 0.15)],
			[0.80, 0.10, PropFx.paint(CHEESE, 0.2)], [0.0, 0.10, PropFx.paint(CHEESE)]], 5, -0.36, 0.36, Vector3(-0.55, 0, 0))
		_blob(st, Vector3(0.12, 0.1, 0.08), 0.11, 0.05, TOP)
		_blob(st, Vector3(-0.12, 0.1, -0.03), 0.07, 0.05, OLIVE))


static func _dough() -> ArrayMesh:
	return PropFx.made("wood_fired_dough", func(st: SurfaceTool) -> void:
		var pale := PropFx.paint("F2DCB0", 0.1)
		PropFx.lathe(st, [[0.0, -0.8, pale], [0.6, -0.65, pale], [1.0, 0.0, pale], [0.65, 0.62, pale], [0.0, 0.85, pale]], 12))


## An oven brick standing on the deck, hot on top, one unit each way.
static func _brick() -> ArrayMesh:
	return PropFx.made("wood_fired_brick", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.42, 0), Vector3(1, 0.84, 1), PropFx.paint(BRICK))
		PropFx.box(st, Vector3(0, 0.92, 0), Vector3(0.94, 0.16, 0.94), PropFx.paint("FFA03A", 0.8), 0.9))


## Half of a folded crust: a quarter ball open toward -X, one unit in radius,
## its foot at the hinge, crimped along the seam.
static func _shell() -> ArrayMesh:
	return PropFx.made("wood_fired_shell", func(st: SurfaceTool) -> void:
		var rows := []
		for k in 8:
			var a := PI * 0.5 * k / 7.0
			rows.append([cos(a), sin(a), PropFx.paint(BAKED if k == 0 else CRUST if k % 3 else "E6B468")])
		PropFx.lathe(st, rows, 14, -PI * 0.5, PI * 0.5)
		for k in 13:
			var a := PI * (k + 0.5) / 13.0
			PropFx.lathe(st, [[0.0, -0.08, PropFx.paint(BAKED)], [0.085, 0.0, PropFx.paint("F0C480")], [0.0, 0.08, PropFx.paint(CRUST)]], 7, 0.0, TAU, Vector3(0.0, sin(a), cos(a))))


## The crust that stays around his feet: a rolled edge, lower at the front.
static func _rim() -> ArrayMesh:
	return PropFx.made("wood_fired_rim", func(st: SurfaceTool) -> void:
		PropFx.lathe(st, [[1.0, 0.0, PropFx.paint(BAKED)], [1.14, 0.35, PropFx.paint(CRUST)], [1.12, 0.75, PropFx.paint("E6B468")], [1.0, 0.95, PropFx.paint(CRUST)], [0.9, 0.7, PropFx.paint(SAUCE, 0.3)], [0.9, 0.0, PropFx.paint(SAUCE, 0.3)]], 28)
		for i in 16:
			var a := TAU * i / 16.0
			_blob(st, Vector3(cos(a) * 1.04, 0.86, sin(a) * 1.04), 0.10, 0.14, "F0C480" if i % 2 else BAKED))
