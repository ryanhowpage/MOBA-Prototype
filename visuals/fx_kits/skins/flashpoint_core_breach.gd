extends "res://visuals/fx_kits/flashpoint.gd"
## Core Breach: no fire at all. Control rods lift out of the deck one by one,
## quicker and quicker, until blue-white light stands in the hole; the bolt is
## a piece of the core inside its rings, and the shield is the rings
## themselves. Form 2 leaks at the seams, form 3 has nothing left to hold it.

const Burning := preload("res://visuals/fx_kits/skins/burning.gd")
## The light of a core under water: edge, body, heart.
const BLUE := [["1488A8", "6CDCF4", "F4FFFF"], ["129AC0", "7CE6FF", "FFFFFF"], ["2AB4D8", "A4F2FF", "FFFFFF"]]
const HAZARD := ["A86A08", "FFC83C", "FFF4C8"]
const VAPOR := [Color("5C7480"), Color("DCF4FA")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/flashpoint_core_breach.gdshader")


static func rod() -> ArrayMesh:
	return Burning.rod("C8D2DA", "F2B830", "8CEBFF")


static func plate(count: int) -> ArrayMesh:
	return Burning.ring_plate(TAU / count * 0.80, "EEF3F6", "F2B830", "8CEBFF")


## A moment on the counter: n clicks between 0 and `wait`, closer together the
## nearer it gets.
static func _click(i: int, n: int, wait: float) -> float:
	return wait * sqrt((i + 0.4) / float(n))


## Rods standing in a ring that come up on the counter's clicks and, when
## `wait` is over, are thrown out by `thrown` m/s.
func _rods(root: Node3D, count: int, r: float, tall: float, wait: float, life: float, thrown := 0.0) -> void:
	PropFx.play(root, rod(), count, life, r + 5.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i * 11 % count) / count + 0.2
		var way := Vector3(cos(a), 0, sin(a))
		var up := smoothstep(0.0, 0.07, t - _click(i, count, wait))
		if up <= 0.0:
			return PropFx.GONE
		var low := 1.0 - 0.4 * maxf(way.z, 0.0)
		var fly := maxf(t - wait, 0.0) if thrown > 0.0 else 0.0
		var lift := thrown * (0.8 + 0.6 * RiseFx.odd(i)) * fly - 7.0 * fly * fly
		var turn := Basis(way.cross(Vector3.UP).normalized(), -fly * (4.0 + 5.0 * RiseFx.odd(i * 3)))
		var gone := 1.0 - smoothstep(life - 0.2, life, t)
		return Transform3D(turn * Basis.from_scale(Vector3(0.75, tall * low, 0.75) * maxf(gone, 0.001)), way * (r + thrown * 0.35 * fly) + Vector3(0, (up - 1.0) * tall * low + lift, 0)), {"rough": 0.35, "metal": 0.3, "glow": 2.0})


func _ticks(root: Node3D, f: int, count: int, r: float, wait: float) -> void:
	var rows := []
	for i in count:
		rows.append([0.12, r * lerpf(0.35, 0.95, float(i) / count), _click(i, count, wait), 0.12])
	Burning.hoops(root, BLUE[f], rows, 0.28, Vector2(0.75, 1.0))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Burning.form(rec)
	var chest := Vector3(0, 1.15 * sc, 0)
	match rec.ground:
		"flare":
			Burning.hoops(root, BLUE[f], [[0.3, 1.0 * sc, 0.0, 0.18], [0.9, 0.9 * sc, 0.05, 0.14]], 0.4)
		"plasma":
			Burning.hoops(root, BLUE[f], [[1.0 * sc, 0.8 * sc, 0.0, 0.2]], 0.3, Vector2(1.0, 0.2))
			Burning.rays(root, BLUE[f], 6 + 2 * f, chest, 0.2, 0.8 * sc, 0.2, 0.5, 0.3)
		"jacket":
			# The rings drop round her from above and lock.
			Burning.hoops(root, BLUE[f], [[0.4 * sc, 1.05 * sc, 0.10, 0.2], [1.1 * sc, 1.15 * sc, 0.05, 0.24], [1.8 * sc, 1.0 * sc, 0.0, 0.2]], 0.45, Vector2(1.7, 1.0))
			PuffFx.burst(root, VAPOR[0], VAPOR[1], PuffFx.ring(8, 0.8 * sc, 0.5, 1.8, 0.3, 0.1), 0.6, 0.35)
		"meltdown":
			_rods(root, 6 + 2 * f, 0.8 * sc, 1.0 * sc, 0.25, 0.7)
			Burning.hoops(root, HAZARD, [[0.2, 1.5 * sc, 0.0, 0.2]], 0.5)
			OrbFx.hang(root, OrbFx.SUN, BLUE[f], [[chest, 0.32 * sc, 0.0]], 0.6, {"dawn": 0.1, "swell": Vector2(1.4, 0.4), "boil": 2.5})
		_:
			# Pilot Light: one click of the counter, and the lamp on her pack.
			Burning.hoops(root, BLUE[f], [[1.1 * sc, 0.85 * sc, 0.0, 0.15]], 0.35)
			Burning.hoops(root, HAZARD, [[1.55 * sc, 0.45 * sc, 0.03, 0.12]], 0.3)
			if f == 2:
				Burning.rays(root, BLUE[f], 7, chest, 0.2, 0.7 * sc, 0.16, 0.6, 0.35)


## The rods come out, click by click, over a light that grows underneath.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var f := Burning.form(rec)
	var r: float = area.radius
	var wait := maxf(area.delay, 0.1)
	var big: bool = rec.ground == "meltdown"
	_rods(tel, (14 if big else 8) + 2 * f, r * (0.62 if big else 0.58), 0.95 if big else 0.7, wait, wait + 0.3)
	_ticks(tel, f, 9 if big else 5, r * 0.8, wait * 0.96)
	var glow := RayFx.light(tel, BLUE[f], [[Vector3.ZERO, Vector3(0, 1.0 + 0.3 * f, 0), r * 0.8, 0.0]], 60.0, {"flow": 3.0, "tip": 0.9, "taper": 0.2, "floor": r * 0.55})
	glow.power = 0.1
	glow.create_tween().tween_property(glow, "power", 0.8, wait).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if not big:
		return
	# The core comes down to meet them.
	var core := Node3D.new()
	tel.add_child(core)
	OrbFx.hang(core, OrbFx.SUN, BLUE[f], [[Vector3.ZERO, 0.34 + 0.08 * f, 0.0]], 60.0, {"dawn": 0.2, "boil": 2.5})
	for i in 3:
		StrandFx.up(core, StrandFx.hoop(), BLUE[f] if i != 1 else HAZARD, [[Transform3D(Basis(Vector3.RIGHT, 0.5 * (i - 1)) * Basis(Vector3.BACK, 0.4 * (i - 1)) * Basis.from_scale(Vector3.ONE * (0.6 + 0.14 * i)), Vector3.ZERO), 0.1 * i, 0.12]], 60.0, {"spin": 3.0 - 3.0 * i, "taper": 0.0, "beads": 3.0})
	core.position = Vector3(0, 3.0, -0.2)
	core.create_tween().tween_property(core, "position:y", 0.8, wait).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := Burning.form(rec)
	var r: float = area.radius
	if rec.ground == "meltdown":
		# Everything in the core leaves at once, straight up, and its rings go out.
		RayFx.light(root, BLUE[f], [RayFx.column(Vector3.ZERO, r * (0.55 + 0.08 * f), 11.0), RayFx.column(Vector3.ZERO, r * 0.95, 3.2, 0.04)], 0.8, {"flow": 11.0, "taper": 0.15, "tip": 0.6, "floor": r * 0.8})
		_rods(root, 16 + 2 * f, r * 0.55, 0.95, 0.0, 0.95, 7.0)
		Burning.hoops(root, BLUE[f], [[0.2, r * 0.95, 0.0, 0.5], [0.8, r * 0.85, 0.06, 0.36], [1.4, r * 0.72, 0.12, 0.26]], 0.6, Vector2(0.12, 1.0))
		Burning.rays(root, BLUE[f], 10 + 3 * f, Vector3(0, 0.5, 0), r * 0.2, r * 0.68, 0.36, 0.35, 0.5, 0.02)
		_shards(root, 14 + 5 * f, 5.0)
		if f == 2:
			# The rings she no longer needs, thrown wide and turning.
			_shield(root, 0.75, r * 0.80, 0.7, 2, 1.0, 5.0)
		PuffFx.burst(root, VAPOR[0], VAPOR[1], PuffFx.ring(14, r * 0.55, 1.1, 3.6, 0.7, 0.08), 0.9, 0.4)
		return
	RayFx.light(root, BLUE[f], [[Vector3.ZERO, Vector3(0, r * 1.6, 0), r * 0.75, 0.0], [Vector3(r * 0.35, 0, -0.2), Vector3(0, r * 1.1, 0), r * 0.4, 0.04], [Vector3(-r * 0.35, 0, 0.1), Vector3(0, r * 1.0, 0), r * 0.4, 0.06]], 0.6, {"flow": 9.0, "tip": 0.7, "taper": 0.25, "floor": r * 0.7})
	_rods(root, 8 + 2 * f, r * 0.55, 0.7, 0.0, 0.8, 5.0)
	Burning.hoops(root, BLUE[f], [[0.15, r * 0.92, 0.0, 0.3], [0.55, r * 0.75, 0.05, 0.2]], 0.45, Vector2(0.15, 1.0))
	if f > 0:
		Burning.rays(root, BLUE[f], 6 + 3 * f, Vector3(0, 0.4, 0), r * 0.2, r * 0.6, 0.24, 0.5, 0.4, 0.02)
		_shards(root, 5 + 4 * f, 3.5)


## White pieces of the suit, thrown out.
func _shards(root: Node3D, count: int, speed: float) -> void:
	TossFx.fling(root, TossFx.shard(), Color("E8EEF2"), Color(BLUE[0][1]), count, Vector3(0, 0.6, 0), {"size": 0.28, "out": speed, "up": speed * 0.9, "life": 0.85, "heat": 0.6, "metal": 0.1})


## `rows` round ring shields made of plates, one above the other from `low` to
## `high`, `r` wide. They drop in, turn against each other and spring open.
func _shield(root: Node3D, low: float, r: float, high: float, rows: int, life: float, whirl := 1.5) -> void:
	var each := 5
	PropFx.play(root, plate(each), rows * each, life, r + high + 2.0, func(i: int, t: float) -> Transform3D:
		var row := i / each
		var into := smoothstep(0.05 * row, 0.05 * row + 0.22, t)
		if into <= 0.0:
			return PropFx.GONE
		var out := smoothstep(life - 0.25, life, t)
		var spin := t * whirl * (1.0 if row % 2 == 0 else -1.2) + TAU * i / each + 0.6 * row
		var y := low if rows == 1 else lerpf(low, high, float(row) / (rows - 1))
		var wide := r * (1.0 if row % 2 == 0 else 0.90) * (1.0 + 0.5 * out)
		var tip := Basis(Vector3.RIGHT, 0.10 * sin(t * 1.7 + row * 2.0)) * Basis(Vector3.UP, spin)
		return Transform3D(tip * Basis.from_scale(Vector3(wide, 1.15, wide) * maxf(1.0 - out, 0.001)), Vector3(0, y + (1.0 - into) * 1.4, 0)), {"rough": 0.35, "metal": 0.15, "glow": 2.2})


## Heat Shield: the ring shields themselves, one more for each form, as long as
## the shield holds.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var f := Burning.form(rec)
	_shield(root, [1.05, 0.65, 0.45][f] * sc, 1.02 * sc, [1.05, 1.45, 1.75][f] * sc, f + 1, life + 0.2)
	Burning.hoops(root, BLUE[f], [[0.12, 1.0 * sc, 0.1, 0.16]], maxf(life, 0.3), Vector2.ONE, {"beads": 4.0, "bead_speed": 1.6, "spin": 0.8})


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := Burning.form(rec)
	OrbFx.hang(node, OrbFx.SUN, BLUE[f], [[Vector3.ZERO, w * (0.30 + 0.03 * f), 0.0]], 60.0, {"dawn": 0.03, "boil": 3.0, "reach": 2.2})
	var spin := HandShots.spinner(node, 5.0)
	for i in 2 + mini(f, 1):
		StrandFx.up(spin, StrandFx.hoop(), HAZARD if i == 1 else BLUE[f], [[Transform3D(Basis(Vector3.RIGHT, 0.7 * (i - 1) + 0.3) * Basis(Vector3.BACK, 0.8 * (i - 1)) * Basis.from_scale(Vector3.ONE * w * (0.52 + 0.08 * i)), Vector3.ZERO), 0.0, w * 0.16]], 60.0, {"taper": 0.0})
	RayFx.light(node, BLUE[f], [[Vector3.ZERO, Vector3(0, 0, -w * (3.0 + 0.5 * f)), w * 1.0, 0.0], [Vector3(w * 0.3, 0, 0), Vector3(0, 0, -w * 2.0), w * 0.3, 0.0], [Vector3(-w * 0.3, 0, 0), Vector3(0, 0, -w * 2.2), w * 0.3, 0.0]], 60.0, {"flow": 9.0, "foot": 0.05, "tip": 0.8, "taper": 0.7})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := Burning.form(rec)
	Burning.hoops(root, BLUE[f], [[0.0, 0.8 * sc, 0.0, 0.18]], 0.3)
	HandShots.burst(root, BLUE[f], 6 + 2 * f, 0.6 * sc, 0.15, 0.25, 0.0)


## Basic attack: a pellet of the core in one ring.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := Burning.form(rec)
	OrbFx.hang(node, OrbFx.SUN, BLUE[f], [[Vector3(0, 0, 0.12), 0.11 + 0.012 * f, 0.0]], HandShots.FLIGHT, {"dawn": 0.02, "boil": 2.6})
	var spin := HandShots.spinner(node, 8.0)
	StrandFx.up(spin, StrandFx.hoop(), HAZARD if f == 0 else BLUE[f], [[Transform3D(Basis(Vector3.RIGHT, 0.8) * Basis.from_scale(Vector3.ONE * 0.23), Vector3(0, 0, 0.12)), 0.0, 0.08]], HandShots.FLIGHT, {"taper": 0.0})
	if f == 2:
		StrandFx.up(spin, StrandFx.hoop(), HAZARD, [[Transform3D(Basis(Vector3.RIGHT, -0.8) * Basis.from_scale(Vector3.ONE * 0.30), Vector3(0, 0, 0.12)), 0.0, 0.07]], HandShots.FLIGHT, {"taper": 0.0})
	HandShots.streak(node, BLUE[f], 0.9 + 0.2 * f, 0.22, Vector3(0, 0, 0.1))


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	HandShots.hoop(at, BLUE[Burning.form(rec)], 0.30)
	HandShots.burst(at, BLUE[Burning.form(rec)], 5, 0.4, 0.11, 0.18)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := Burning.form(rec)
	HandShots.burst(root, BLUE[f], 7 + f, 0.5, 0.13, 0.26, -0.6)
	StrandFx.up(root, StrandFx.hoop(), BLUE[f], [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.45), Vector3.ZERO), 0.0, 0.12]], 0.26, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


## A clean shutdown: the core has gone up, and the deck closes ring by ring.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Burning.form(rec)
	RayFx.light(root, BLUE[f], [[Vector3(0, 0.8, 0) * sc, Vector3(0, 11.0, 0), 0.42 + 0.1 * f, 0.0]], 0.5, {"flow": 18.0, "foot": 0.4, "tip": 0.2, "taper": 0.6})
	Burning.hoops(root, BLUE[f], [[0.10, 1.3 * sc, 0.0, 0.2], [0.10, 1.0 * sc, 0.16, 0.18], [0.10, 0.7 * sc, 0.32, 0.16]], 0.4, Vector2(1.0, 0.1))
	Burning.hoops(root, HAZARD, [[0.10, 0.34 * sc, 0.55, 0.16]], 0.35, Vector2(1.0, 1.0))
	PuffFx.burst(root, VAPOR[0], VAPOR[1], PuffFx.ring(8, 0.5 * sc, 0.6, 1.4, 0.3, 0.1), 0.8, 0.3)
	return true


## The rings have dropped and the core is dark. The counter clicks slower and
## slower, and stops.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Burning.form(rec)
	PuffFx.burst(root, VAPOR[0], VAPOR[1], PuffFx.ring(9, 0.6 * sc, 0.7 * sc, 1.4, 0.2, 0.35), 0.9, 0.35)
	var rows := []
	for i in 5:
		rows.append([0.08, (0.55 + 0.12 * i) * sc, 0.05 + 0.055 * i * (i + 2), 0.13 - 0.014 * i])
	MomentKit.later(root, Burning.REST, func() -> void:
		Burning.hoops(root, BLUE[f], rows, 0.26, Vector2(0.85, 1.0), {"strength": 0.8})
		Burning.hoops(root, HAZARD, [[0.08, 0.3 * sc, 0.0, 0.14]], 1.6, Vector2.ONE, {"strength": 0.7}))
	return true


## Straight blue light over a spot, `count` beams of it.
func _beams(root: Node3D, f: int, count: int, r: float, tall: float, wide: float, life: float) -> RayFx.Rays:
	var rays := []
	for i in count:
		var a := i * 2.39996
		rays.append([Vector3(cos(a), 0, sin(a)) * r * sqrt((i + 0.5) / count), Vector3(0, tall * (0.7 + 0.6 * RiseFx.odd(i)), 0), wide, 0.0])
	return RayFx.light(root, BLUE[f], rays, life, {"flow": 5.0, "tip": 0.7, "taper": 0.3, "floor": r * 0.8})


## Coolant flashes to vapor, and the rings that held it ride out on it.
func steam(root: Node3D, r: float, hot: float) -> void:
	PuffFx.burst(root, VAPOR[0], VAPOR[1], PuffFx.ring(18 + roundi(12.0 * hot), 0.6, 1.3 + 0.6 * hot, (r - 1.2) * 3.0, 0.9), 1.0, 0.85)
	Burning.hoops(root, BLUE[1], [[0.15, r * 0.95, 0.0, 0.2], [0.35, r * 0.75, 0.06, 0.12]], 0.45, Vector2(0.2, 1.0), {"strength": 0.5 + 0.5 * hot})


func ignite(root: Node3D, r: float) -> void:
	_beams(root, 1, 9, r * 0.8, r * 1.1, 0.4, 0.4)


func burn_back(root: Node3D) -> void:
	Burning.hoops(root, HAZARD, [[0.3, 0.8, 0.0, 0.16], [0.9, 0.7, 0.05, 0.16], [1.5, 0.6, 0.1, 0.16]], 0.4, Vector2(0.4, 1.0))


func smolder(z: KitZone):
	return _beams(z, 0, 4, z.radius * 0.6, 0.4, 0.25, 60.0)


func flames(z: KitZone):
	return _beams(z, 1, 16, z.radius * 0.95, 1.1, 0.4, 60.0)


func stack_fires(root: Node3D, tops: Array) -> Array:
	return tops.map(func(at: Vector3): return RayFx.light(root, BLUE[1], [[at, Vector3(0, 1.1, -0.1), 0.24, 0.0]], 3600.0, {"flow": 7.0, "tip": 0.7, "taper": 0.4}))
