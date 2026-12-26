extends "res://visuals/fx_kits/strafe.gd"
## Double Trouble (Flagship, Strafe): playing cards, gold shells and six bright
## muzzle lines. Form 1 has two guns and an ace, form 2 shuffles, and form 3
## fires the whole wheel. Every reach, width and time is Strafe's own.

const Shapes := preload("res://visuals/fx_kits/skins/oaths_crowds.gd")
## Halo, body and heart of her fire: lamp gold.
const LAMP := ["B0740E", "FFCB5E", "FFF6D6"]
const STEAM := [Color("6E6A66"), Color("F0EBE2")]
const SHINE := Color("F2BE48")

var _form := 1


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/strafe_double_trouble.gdshader")


func _grown(rec: Dictionary) -> void:
	_form = clampi(int(rec.get("skin_form", 1)), 1, 3)


func _brass(root: Node3D, count: int, at: Vector3, up: float, size := 0.26, side := 0.0, delay := 0.0) -> void:
	TossFx.fling(root, TossFx.casing(), SHINE, Color(LAMP[1]), count, at,
		{"size": size, "out": 2.0, "up": up, "life": 0.95, "heat": 0.45, "metal": 0.35, "delay": delay, "aim": Vector3(side, 0, -0.25) if side != 0.0 else Vector3.ZERO})


func _steam(root: Node3D, puffs: Array, life := 0.75, thick := 0.4) -> void:
	PuffFx.burst(root, STEAM[0], STEAM[1], puffs, life, thick, {"rise": 0.7})


func _hoop(root: Node3D, r: float, y: float, wide: float, life: float) -> void:
	StrandFx.up(root, StrandFx.hoop(), LAMP, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, y, 0)), 0.0, wide]], life, {"swell": Vector2(0.25, 1.05), "taper": 0.0})


## Bright lines out of the wheel behind her, `n` of them, one after another.
## `ahead` is a node whose +Z is where she aims.
func _lines(ahead: Node3D, sc: float, n: int, long: float, step := 0.05) -> void:
	var rays := []
	for i in n:
		var a := TAU * (i + 0.5) / n
		var at := Vector3(sin(a) * 0.62, 1.25 + 0.5 * cos(a), 0.3) * sc
		rays.append([at, Vector3(-sin(a) * 0.12, -0.02, 1.0) * long * sc, 0.2 * sc, step * i])
		rays.append([at, Vector3(sin(a), cos(a), 0.5) * 0.42 * sc, 0.26 * sc, step * i])
	RayFx.light(ahead, LAMP, rays, 0.22, {"flow": 16.0, "tip": 0.75, "taper": 0.6, "foot": 0.03})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_grown(rec)
	var chest := Vector3(0, 1.1, 0.1) * sc
	match rec.ground:
		"slide_step":
			_steam(root, PuffFx.ring(9, 0.4 * sc, 0.75 * sc, 2.6, 0.4))
			Shapes.deal(root, chest, 3 * _form, 2.4, 1.6, 0.34, 0.9)
		"hot_mags":
			# She shuffles: the cards go round once and back into the guns.
			Shapes.table(root, 4 + 4 * _form, 0.95 * sc, 1.05 * sc, 0.42 * sc, 0.7, 9.0)
			if _form > 1:
				Shapes.table(root, 4 + 4 * _form, 0.8 * sc, 1.5 * sc, 0.34 * sc, 0.65, -9.0, 0.05)
			_brass(root, 8, chest, 4.5)
			_hoop(root, 1.1 * sc, 0.3, 0.2, 0.4)
		"pin_down":
			_brass(root, 3 + 2 * _form, chest, 4.5, 0.28)
			_steam(root, PuffFx.ring(8, 0.5 * sc, 0.6 * sc, 2.4, 0.3), 0.7, 0.35)
		"overclock":
			# The whole deck goes up, the wheel turns, and the shells rain.
			Shapes.deal(root, Vector3(0, 0.9, 0) * sc, 8 + 6 * _form, 3.4, 5.0, 0.42, 1.5)
			Shapes.table(root, 6 + 2 * _form, 1.25 * sc, 1.2 * sc, 0.55 * sc, 1.0, 6.0)
			_brass(root, 10 + 6 * _form, Vector3(0, 1.2, 0) * sc, 6.5, 0.3)
			_steam(root, PuffFx.ring(11, 0.7 * sc, 0.95 * sc, 3.4, 0.8), 1.0, 0.45)
			_hoop(root, 2.0 * sc, 0.25, 0.26, 0.5)
			var rays := []
			for i in 6:
				var a := TAU * i / 6.0
				rays.append([Vector3(sin(a), 0, cos(a)) * 0.7 * sc + Vector3(0, 1.2, 0) * sc, Vector3(sin(a), 0.28, cos(a)) * (1.2 + 0.5 * _form) * sc, 0.32 * sc, 0.05 * i])
			RayFx.light(root, LAMP, rays, 0.26, {"flow": 12.0, "tip": 0.4, "taper": 0.7})
		"true_shot":
			# The ace goes up over her head before the shot.
			PropFx.play(root, Shapes.card(2), 1, 0.7, 4.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.UP, 9.0 * exp(-7.0 * t)) * Basis.from_scale(Vector3.ONE * (0.75 + 0.1 * _form) * sc * PropFx.pop(t, 0.7, 0.1, 0.18)), Vector3(0, 2.3 + 0.25 * minf(t * 4.0, 1.0), 0) * sc), {"glow": 1.0})
			_brass(root, 5 + 2 * _form, chest, 5.5, 0.28)
			_hoop(root, 1.0 * sc, 0.6 * sc, 0.18, 0.45)
		_:
			# A tally: a card and a shell flicked up.
			Shapes.deal(root, Vector3(0, 1.5, 0.2) * sc, _form, 0.8, 2.6, 0.36, 0.8)
			_brass(root, 1 + _form, Vector3(0, 1.4, 0.2) * sc, 4.6, 0.28)
			PilotFx.sparks(root, Color(LAMP[1]), Vector3(0, 1.4, 0.2) * sc, Vector3.ZERO, 6, 2.6, 0.12)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_grown(rec)
	var sc := AbilityFx._scale(u)
	if rec.ground in ["pin_down", "true_shot"]:
		var ahead := PilotFx.aimed(root, u.global_basis.z)
		_lines(ahead, sc, 2 * _form, 1.7, 0.09 / _form)
		return
	super(ev, u, root, rec)


## While Hot Mags or Overclock lasts: a hand of cards goes round her, more of
## them with each form, and the wheel lets off steam.
func _hands(root: Node3D, sc: float, big: float, life: float) -> void:
	Shapes.table(root, 2 * _form, 0.92 * sc, 0.95 * sc, 0.4 * sc * clampf(big + 0.2, 0.8, 1.1), life, 2.6)
	if life < 0.8:
		return
	PilotFx.beat(root, 0.5, life, 0.8, func(at: Node3D, n: int) -> void:
		var s := 1.0 if n % 2 == 0 else -1.0
		_brass(at, 1, Vector3(0.3 * s, 1.1, 0.2) * sc, 3.0, 0.24, s)
		if _form > 1:
			_steam(at, [[Vector3(0.45 * s, 1.5, -0.3) * sc, Vector3(0.5 * s, 1.3, -0.2), 0.4 * sc, 0.0]], 0.7, 0.35))


## Slide Step: cards slip out of her sleeves the whole way.
func dash(u, rec: Dictionary) -> bool:
	_grown(rec)
	if rec.ground != "slide_step":
		return false
	var f := PilotFx.dash(u, 0.12)
	if f == null:
		return true
	RayFx.light(f, LAMP, [[Vector3(-0.28, 0.12, 0.2), Vector3(0, 0, -1.6), 0.2, 0.0], [Vector3(0.28, 0.12, 0.2), Vector3(0, 0, -1.6), 0.2, 0.0]], 60.0, {"flow": 10.0, "tip": 0.9, "taper": 0.7})
	PilotFx.path(f, 0.45, func(root: Node3D, _way: Vector3, n: int) -> void:
		var s := 1.0 if n % 2 == 0 else -1.0
		Shapes.deal(root, Vector3(0.2 * s, 0.9, 0), 1 + _form, 1.0, 0.8, 0.36, 1.0)
		_steam(root, [[Vector3(-0.3 * s, 0.15, 0), Vector3(-0.9 * s, 0.6, -0.5), 0.65, 0.0], [Vector3(0.3 * s, 0.12, -0.2), Vector3(0.8 * s, 0.4, -0.4), 0.45, 0.02]], 0.75, 0.35)
		if n % 2 == 1:
			_brass(root, 1, Vector3(-0.2, 0.9, 0), 3.2, 0.26, -1.0), 1.1)
	return true


## Pin Down lands: the lines go through, and a card is nailed to them.
func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	_grown(rec)
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	var f := PilotFx.aimed(root, way)
	var n := 2 * _form
	var rays := []
	for i in n:
		var a := TAU * (i + 0.5) / n
		rays.append([Vector3(sin(a) * 0.45, cos(a) * 0.4, -1.1) * sc, Vector3(-sin(a) * 0.5, -cos(a) * 0.3, 2.6) * sc, 0.2 * sc, 0.035 * i])
	RayFx.light(f, LAMP, rays, 0.26, {"flow": 18.0, "foot": 0.2, "tip": 0.5, "taper": 0.6})
	PilotFx.sparks(f, Color(LAMP[1]), Vector3.ZERO, Vector3(0, 0.5, 1), 10 + 4 * _form, 6.5)
	Shapes.deal(f, Vector3(0, 0.1, 0.2) * sc, 1 + _form, 1.3, 1.4, 0.36, 0.9, Vector3(0, 0, 1.2))
	if not rec.ground == "pin_down" or not AbilityFx._ok(u):
		return
	var skid := AbilityFx.Follow.new()
	skid.target = u
	skid.max_time = 0.32
	if AbilityFx.spawn_into_world(skid, u.global_position):
		PilotFx.path(skid, 0.45, func(at: Node3D, _way: Vector3, _n: int) -> void:
			_steam(at, [[Vector3(0.3, 0.15, 0), Vector3(0.9, 0.7, 0), 0.75, 0.0], [Vector3(-0.3, 0.15, 0), Vector3(-0.9, 0.7, 0), 0.7, 0.02]], 0.7, 0.4))


## Pin Down in flight: two gold slugs, and a card spinning between them.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	_grown(rec)
	var back := Vector3(0, 0, -1)
	var rays := []
	for s: float in [1.0, -1.0]:
		var at := Vector3(w * 0.34 * s, 0, 0.1 * s)
		rays.append([at + back * 0.1, back * (1.6 + 0.35 * _form), w * 0.36, 0.0])
	PropFx.play(node, Shapes.shell(), 2, 60.0, 2.0, func(i: int, t: float) -> Transform3D:
		var s := 1.0 if i == 0 else -1.0
		return Transform3D(HandShots.FORE * Basis(Vector3.UP, t * 14.0) * Basis.from_scale(Vector3.ONE * w * 0.85), Vector3(w * 0.34 * s, 0, 0.1 * s)), {"glow": 1.0})
	PropFx.play(node, Shapes.card(2), 1, 60.0, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.25) * Basis(Vector3.BACK, t * 16.0) * Basis.from_scale(Vector3.ONE * w * 1.0), Vector3(0, 0.12, -0.35)), {"glow": 0.8})
	RayFx.light(node, LAMP, rays, 60.0, {"flow": 16.0, "tip": 0.55, "taper": 0.75})


## She is not at the table: five cards face up where she stood.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_grown(rec)
	_steam(root, PuffFx.ring(11, 0.4 * sc, 0.95 * sc, 1.6, 1.4), 1.1, 0.6)
	Shapes.deal(root, Vector3(0, 1.0, 0) * sc, 5 * _form, 2.0, 3.0, 0.38, 1.4)
	_brass(root, 4 * _form, Vector3(0, 1.0, 0) * sc, 4.0)
	_hoop(root, 1.2 * sc, 0.25, 0.18, 0.5)
	for i in 5:
		PropFx.play(root, Shapes.card([2, 1, 3, 0, 2][i]), 1, 1.8, 3.0, func(_n: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, -0.22 * (i - 2)) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.55 * sc * PropFx.pop(t, 1.8, 0.1, 0.3)), Vector3(0.34 * (i - 2), 0.06 + 0.012 * i, 0.55 + 0.05 * absf(i - 2)) * sc), {"glow": 0.8})
	return true


## The deck goes up out of her coat. One card stays, an ace, and the hat is on it.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_grown(rec)
	Shapes.deal(root, Vector3(0, 1.0, 0) * sc, 6 + 4 * _form, 1.8, 2.6, 0.38, 1.5)
	_brass(root, 4 * _form, Vector3(0, 0.9, 0) * sc, 4.0)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		_steam(root, PuffFx.ring(9, 0.35 * sc, 0.8 * sc, 1.4, 0.9), 0.9, 0.5)
		_hoop(root, 1.0 * sc, 0.15, 0.16, 0.5)
		PropFx.play(root, Shapes.card(2), 1, 1.2, 3.0, func(_n: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.95 * sc * PropFx.pop(t, 1.2, 0.12, 0.3)), Vector3(0, 0.07, 0.25) * sc), {"glow": 0.9}))
	return true
