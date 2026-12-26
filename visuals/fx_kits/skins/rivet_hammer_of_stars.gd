extends "res://visuals/fx_kits/rivet.gd"
## Hammer Of Stars: anvil sparks, square runes and a small sun's glow. Runes
## are stamped into the deck where the hammer lands. In the first form there is
## one, in the last a ring of them round a sun.

const E := preload("res://visuals/fx_kits/skins/engines_works.gd")
const GOLD := ["C88A14", "FFD257", "FFFAE4"]
const STAR := Color(1.9, 1.5, 0.7)


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/rivet_hammer_of_stars.gdshader")


static func _hammer(f: int) -> ArrayMesh:
	return E.hammer("star%d" % f, ["8A8278", "5A6478", "D8A83C"][f - 1], ["FFC24A", "FFE08A", "FFF2B8"][f - 1], ["7A5A3A", "4A3A34", "2A2C58"][f - 1])


static func _stars(root: Node3D, count: int, at: Vector3, r: float, speed := 1.6) -> void:
	AbilityFx.particles(root, {"tex": "star", "col": STAR, "ring": [r * 0.3, r], "pos": at, "amount": count, "life": 0.8, "speed": speed, "dir": Vector3.UP, "spread": 60.0,
		"damping": 1.0, "size": 0.16, "once": true})


## A small sun at `at`.
static func _sun(root: Node3D, at: Vector3, r: float, life: float, look := {}) -> OrbFx.Orbs:
	return OrbFx.hang(root, OrbFx.SUN, GOLD, [[at, r, 0.0]], life, {"reach": 2.6, "power": 0.75}.merged(look, true))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := E.form(rec)
	match rec.ground:
		"work_hardened":
			E.sparks(root, STAR, Vector3(0, 1.0, 0) * sc, 4 + 2 * f, 2.6)
		"rivet_slam":
			E.sparks(root, STAR, Vector3(0, 1.4, 0) * sc, 10 + 4 * f, 4.0)
			E.ring_out(root, GOLD, 1.2 * sc, f, 0.45, 0.2)
			if f > 1:
				_stars(root, 5 * f, Vector3(0, 0.8, 0), 0.8 * sc)
		"overtime":
			E.runes(root, GOLD, E.rune_ring(2 + 2 * f, 1.25 * sc, 0.5 * sc, 0.0, 0.25), 0.8, 0.10)
			E.ring_out(root, GOLD, 1.6 * sc, f, 0.55, 0.25)
			_steam(root, PuffFx.ring(6, 0.6 * sc, 0.8 * sc, 2.0, 0.5))
		_:
			E.sparks(root, STAR, Vector3(0, 0.4, 0), 10 + 4 * f, 4.0)
			_steam(root, PuffFx.ring(6, 0.5 * sc, 0.8 * sc, 1.8, 0.7), 0.6, 0.35)


## The loaded hammer (Rivet Slam) or the whole forge running (Overtime): runes
## that turn round him, and from the second form on a star or a sun over them.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	GearFx.tie(root)
	var f := E.form(rec)
	var hub := AbilityFx.Spin.new()
	var long_: bool = rec.ground == "overtime"
	hub.rate = 1.6 if long_ else 3.6
	hub.position.y = (0.95 if long_ else 0.85) * sc
	root.add_child(hub)
	var n := 2 + f if not long_ else 3 + f
	var spots := []
	for i in n:
		var a := TAU * i / n
		spots.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * (0.62 if long_ else 0.52) * sc), Vector3(sin(a), -0.25, cos(a)) * (1.22 if long_ else 1.08) * sc), 0.05 * i])
	E.runes(hub, GOLD, spots, life, 0.07, 1)
	if long_:
		StrandFx.up(root, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(1.15, 1, 1.15) * sc), Vector3(0, 0.1, 0)), 0.1, 0.12 + 0.03 * f]], life - 0.1, {"taper": 0.0, "beads": 6.0, "bead_speed": 1.5})
		AbilityFx.particles(root, {"tex": "spark", "col": STAR, "size": 0.09, "amount": 6 + 5 * f, "life": 0.6, "ring": [0.7 * sc, 1.1 * sc], "pos": Vector3(0, 0.2, 0), "dir": Vector3.UP, "spread": 20.0, "speed": 2.6, "gravity": Vector3(0, -2, 0)})
	if f > 2:
		_sun(root, Vector3(0, 2.8 * sc, -0.2), (0.24 if long_ else 0.17) * sc, life)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := E.form(rec)
	match rec.ground:
		"rivet_slam":
			# The hammer's face: a rune stamped on the air, and its ring.
			E.runes(root, GOLD, [[StrandFx.facing(Vector3(0, 0.25, 0.35) * sc, (1.0 + 0.18 * f) * sc), 0.0]], 0.5, 0.15, f, {"draw_time": 0.03})
			E.sparks(root, STAR, Vector3.ZERO, 14 + 6 * f, 5.4)
			E.ring_out(root, GOLD, (1.2 + 0.2 * f) * sc, 1 + f, 0.42, 0.0)
			if f > 1:
				_stars(root, 6 * f, Vector3.ZERO, 0.6 * sc, 2.4)
			if f > 2:
				_sun(root, Vector3(0, 0.1, 0.2), 0.42 * sc, 0.4, {"swell": Vector2(0.4, 1.2)})
		"shoulder_check", "driver":
			E.sparks(root, STAR, Vector3.ZERO, 8 + 3 * f, 4.4)


func dash(u, rec: Dictionary) -> bool:
	var f := E.form(rec)
	var front := WakeFx.lead(u, 0.95)
	if front != null:
		RayFx.light(front, GOLD, [[Vector3(0, 0, 0.7), Vector3(0, 0, -1.6 - 0.35 * f), 0.7 + 0.15 * f, 0.0]], 1.2, {"tip": 0.9, "taper": 0.7, "flow": 8.0, "power": 0.55})
	GearFx.wake(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		E.runes(root, GOLD, [[Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * E.FLAT * Basis.from_scale(Vector3.ONE * 0.6), Vector3(0, 0.07, 0)), 0.0]], 0.6, 0.11, n)
		_steam(root, [[Vector3(0, 0.4, 0), -way * 1.2, 0.8, 0.0]], 0.5, 0.3)
		if f > 1:
			_stars(root, 2 * f, Vector3(0, 0.6, 0), 0.4))
	return true


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := E.form(rec)
	var r: float = area.radius
	if rec.ground == "driver":
		_fall(root, r, f)
		return
	RiseFx.up(root, RiseFx.boulder(), DECK, Color("9AA4BC"), RiseFx.ring(8, r * 0.75, Vector3(0.45, 0.35, 0.45), 0.4), 0.65, 0.0)
	E.runes(root, GOLD, E.rune_ring(3 + f, r * 0.55, 0.7), 0.7, 0.13)
	E.ring_out(root, GOLD, r, f, 0.45, 0.25)
	E.sparks(root, STAR, Vector3(0, 0.4, 0), 12 + 5 * f, 5.0)


## The hammer falls out of the sky, head first. Runes light up round it one
## after another; in the last form it is a sun that lands.
func _fall(root: Node3D, r: float, f: int) -> void:
	var spot := Vector3(-0.1, 0, -0.7)
	E.strike(root, _hammer(f), spot, 1.5 + 0.25 * f, 3.6, 1.15, 0.0, 0.35)
	MomentKit.later(root, 0.09, func() -> void:
		RiseFx.up(root, RiseFx.boulder(), DECK, Color("9AA4BC"), RiseFx.ring(9, r * 0.6, Vector3(0.55, 0.42, 0.55), 0.3), 0.95, 0.0)
		E.ring_out(root, GOLD, r, 1 + f, 0.6, 0.2)
		E.runes(root, GOLD, E.rune_ring(5 + f, r * 0.80, 0.95, 0.0, 0.30), 0.95, 0.15)
		if f > 1:
			E.runes(root, GOLD, E.rune_ring(4 + f, r * 0.42, 0.5, 0.12, 0.2), 0.8, 0.10, 2)
			_stars(root, 9 * f, Vector3(0, 0.5, 0), r * 0.5, 3.0)
		E.sparks(root, STAR, Vector3(0, 0.6, -0.4), 22 + 8 * f, 7.0)
		_steam(root, PuffFx.ring(10, r * 0.5, 1.1, 3.4, 0.6), 0.75, 0.35)
		if f > 2:
			_sun(root, spot + Vector3(0, 0.75, 0.1), 0.62, 0.75, {"swell": Vector2(0.7, 1.15)})
		RayFx.light(root, GOLD, [RayFx.column(spot, 0.7 + 0.2 * f, 3.4)], 0.3, {"floor": r * 0.7, "power": 0.7}))


## Every third blow drives a rune into them.
func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := E.form(rec)
	var sc := AbilityFx._scale(target)
	var to: Vector3 = u.global_position - target.global_position
	to.y = 0.0
	to = to.normalized() if to.length() > 0.05 else Vector3.BACK
	E.runes(root, GOLD, [[StrandFx.facing(Vector3(0, 1.15, 0.3) * sc + to * 0.3, (0.62 + 0.10 * f) * sc), 0.0]], 0.5, 0.11, f + 1, {"draw_time": 0.04})
	E.sparks(root, STAR, Vector3(0, 1.0, 0) + to * 0.3, 8 + 3 * f, 3.8)
	E.ring_out(root, GOLD, 0.95 * sc, f, 0.4, 0.12)
	return true


## Basic attack: the hammer's arc, one star's trail wider with each form.
func swung(root: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := E.form(rec)
	var reach := clampf(gap - 0.2, 0.9, 1.8)
	E.chop(root, GOLD, reach, 0.34, f)
	E.sparks(root, STAR, Vector3(0, -0.15, reach), 7 + 3 * f, 4.0)
	if f > 1:
		_stars(root, 3 * f, Vector3(0, 0, reach * 0.8), 0.35)
	return true


## He held on to the hammer and it took him up (the model's own recall): its
## trail stands a moment, with one bright point at the top.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := E.form(rec)
	RayFx.light(root, GOLD, [RayFx.column(Vector3.ZERO, 0.35 * sc, 7.0)], 0.6, {"floor": 0.9 * sc, "power": 0.6, "tip": 0.9})
	_sun(root, Vector3(0, 4.0 * sc, -0.4), (0.12 + 0.05 * f) * sc, 1.0, {"reach": 3.4, "swell": Vector2(1.0, 0.3)})
	E.runes(root, GOLD, E.rune_ring(2 + 2 * f, 1.1 * sc, 0.5 * sc, 0.0, 0.2), 1.0, 0.09)
	_stars(root, 6 * f, Vector3(0, 0.8, 0), 0.7 * sc)
	_steam(root, PuffFx.ring(7, 0.5 * sc, 0.7 * sc, 1.6, 0.4), 0.7, 0.3)
	return true


## The hammer stands where it fell and he has slid down along it. It stays
## when he is gone, and its light goes out last.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := E.form(rec)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		PropFx.play(root, _hammer(f), 1, 1.4, 3.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, 0.4) * Basis.from_scale(Vector3.ONE * 1.35 * sc * minf(1.0, clampf((1.4 - t) / 0.2, 0.001, 1.0))), Vector3(0, 0, 0.25) * sc), {"rough": 0.4, "metal": 0.4})
		E.runes(root, GOLD, E.rune_ring(2 + 2 * f, 0.95 * sc, 0.42 * sc, 0.0, 0.3), 1.2, 0.08)
		E.sparks(root, STAR, Vector3(0, 0.4, 0.2), 8 + 2 * f, 2.6)
		_steam(root, PuffFx.ring(8, 0.6 * sc, 0.8 * sc, 1.3, 0.6), 0.9, 0.35)
		if f > 2:
			_sun(root, Vector3(0, 0.35, 0.3) * sc, 0.36 * sc, 1.3, {"swell": Vector2(1.1, 0.4)}))
	return true
