extends "res://visuals/fx_kits/breach.gd"
## Titan Unchained's effects: the mountain he was chained to, and the chains.
## Links burst, rock cracks along bright bronze seams, and all of it runs hotter
## with each form. Reach, timing and warnings are Breach's own.

const Myths := preload("res://visuals/fx_kits/skins/myths.gd")
const FireRock := preload("res://visuals/fx_kits/skins/fire_rock.gd")
const BRONZE := ["B8661A", "FFB347", "FFF1CC"]
const ROCK := Color("5E564E")
const PALE := Color("B8A88E")
const IRON := Color("6A5A48")
const HOT := Color("FFC05A")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/breach_titan_unchained.gdshader")


## How far his chains are broken: 1 to 3.
func _form(by) -> int:
	return Myths.form("breach", by)


func _rock(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.crag(), ROCK, PALE, pieces, life, 0.25)


func _links(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, Myths.broken(), IRON, HOT, count, at, {"size": 0.34, "out": 4.0, "up": 5.0, "heat": 0.55, "life": 1.0, "metal": 0.6}.merged(opts, true))


func _stones(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, RiseFx.rock(), ROCK, HOT, count, at, {"size": 0.22, "out": 4.0, "up": 4.5, "heat": 0.35, "life": 0.9, "metal": 0.0, "rough": 0.9}.merged(opts, true))


## Bronze light in the cracks: `n` of them from `r0` out to `r1`.
func _cracks(root: Node3D, n: int, r0: float, r1: float, life: float, delay := 0.0) -> void:
	FireRock.crack(root, FireRock.star(n, r0, r1, delay), life, 0.17, BRONZE)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"charge_ring":
			_cracks(root, 5, 0.2 * sc, 1.2 * sc, 0.6)
			_links(root, 4, Vector3(0, 1.0 * sc, 0), {"up": 3.0})
			_dust(root, PuffFx.ring(8, 0.6 * sc, 0.9, 2.6, 0.7), 0.7, 0.45)
		"ripple":
			_rock(root, RiseFx.ring(7, 0.65 * sc, Vector3(0.42, 0.55, 0.42) * sc, 0.5), 0.45)
			_stones(root, 6, Vector3(0, 0.2, 0))
		"hull_plating":
			_cracks(root, 6, 0.3 * sc, 1.3 * sc, 0.8)
			_dust(root, PuffFx.ring(9, 1.0 * sc, 0.8, 1.6, 0.6, 0.1), 0.7)
		"torn_hull":
			# Both wrists tear free.
			_links(root, 10, Vector3(0, 1.1 * sc, 0), {"up": 5.5, "out": 4.5, "size": 0.42})
			_rock(root, RiseFx.ring(8, 0.9 * sc, Vector3(0.55, 0.75, 0.55) * sc, 0.7), 0.6)
			FlameFx.light(root, BRONZE, FlameFx.ring(7, 0.8 * sc, 0.8, 1.4 * sc), 0.45)
			_dust(root, PuffFx.ring(12, 0.8 * sc, 1.2, 3.4, 1.0), 0.9, 0.5)
		_:
			_rock(root, RiseFx.ring(6, 0.85 * sc, Vector3(0.40, 0.55, 0.40) * sc, 0.2), 0.55)
			_links(root, 3, Vector3(0, 0.9 * sc, 0), {"up": 3.0, "out": 2.0, "size": 0.26})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	var f := _form(area)
	match rec.ground:
		"ripple":
			# The ground rolls away from his stamp, ridge after ridge.
			for i in 3:
				_rock(root, RiseFx.ring(8 + 4 * i, r * (0.34 + 0.27 * i), Vector3(r * 0.20, r * (0.34 - 0.05 * i), r * 0.20), 0.45, 0.08 * i, 0.4), 0.55)
			_cracks(root, 4 + 2 * f, r * 0.15, r * 0.92, 0.75)
			_dust(root, PuffFx.ring(18, r * 0.35, r * 0.45, r * 2.0, 0.8), 0.75, 0.55)
			_stones(root, 12, Vector3(0, 0.2, 0), {"out": r * 1.8, "up": 3.4, "ring": r * 0.3})
			if f > 1:
				_links(root, 3 * f, Vector3(0, 0.3, 0), {"out": r * 1.6, "up": 3.6})
		"torn_hull":
			# The mountain opens under him and the chains that held it fly.
			_rock(root, RiseFx.ring(10, r * 0.58, Vector3(r * 0.26, r * 0.52, r * 0.26), 0.55, 0.02, 0.4), 1.15)
			_rock(root, RiseFx.ring(15, r * 0.86, Vector3(r * 0.17, r * 0.26, r * 0.17), 0.85, 0.08, 0.5, 0.2), 1.05)
			_cracks(root, 7 + 2 * f, r * 0.10, r * 0.95, 1.25)
			for i in 2 + f:
				# Chains pulled up out of the rock, still taut for a moment.
				var a := TAU * i / (2 + f) + 0.5
				var out := Vector3(sin(a), 0, cos(a))
				Myths.chain(root, Myths.hang(out * r * 0.18 + Vector3(0, r * 0.55, 0), out * r * 0.84, r * 0.115, 0.12), r * 0.15, IRON, HOT, 0.42, 0.0, 0.01)
			FlameFx.light(root, BRONZE, FlameFx.ring(7 + 3 * f, r * 0.45, r * 0.34, r * (0.35 + 0.12 * f)), 0.6)
			_links(root, 8 + 5 * f, Vector3(0, 0.7, 0), {"out": r * 1.5, "up": 7.5, "size": 0.46, "life": 1.2, "delay": 0.18, "ring": r * 0.3})
			_stones(root, 18, Vector3(0, 0.5, 0), {"out": r * 1.4, "up": 7.0, "size": 0.34, "ring": r * 0.3})
			_dust(root, PuffFx.ring(16, r * 0.7, r * 0.5, r * 1.1, 1.6, 0.1), 1.1, 0.45)
		_:
			# Both fists come down with the chain behind them.
			_rock(root, RiseFx.ring(11, r * 0.72, Vector3(r * 0.24, r * 0.46, r * 0.24), 0.6, 0.0, 0.45), 0.8)
			_cracks(root, 4 + 2 * f, r * 0.1, r * 0.95, 0.9)
			FlameFx.light(root, BRONZE, FlameFx.ring(4 + 2 * f, r * 0.4, r * 0.36, r * (0.4 + 0.14 * f)), 0.5)
			_links(root, 4 + 3 * f, Vector3(0, 0.6, 0), {"out": r * 2.0, "size": 0.38})
			_stones(root, 12, Vector3(0, 0.4, 0), {"out": r * 2.0})
			_dust(root, PuffFx.ring(12, r * 0.7, r * 0.55, r * 1.4, 0.8), 0.9)


func rim() -> Color:
	return HOT


## Assault Plating: the slab he was chained to, two smaller ones beside it and
## his own chain across them.
func door_model() -> Node3D:
	var out := Node3D.new()
	for side: float in [0.0, -1.0, 1.0]:
		var tall := 0.78 if side == 0.0 else 0.6
		GearFx.prop(out, RiseFx.crag(), ROCK if side == 0.0 else ROCK.lightened(0.12), Transform3D(Basis(Vector3.UP, side * 0.6) * Basis.from_scale(Vector3(0.46, tall, 0.26)), Vector3(side * 0.33, 0, -0.08 * absf(side))))
		GearFx.prop(out, GearFx._box(0.26, 0.03, 0.03), HOT, Transform3D(Basis(Vector3.UP, side * 0.6) * Basis(Vector3.BACK, 0.5 - 0.7 * side), Vector3(side * 0.33, tall * 0.45, 0.13 - 0.08 * absf(side))), 2.4, HOT)
	for i in 9:
		var k := i / 8.0
		GearFx.prop(out, Myths.link(), IRON, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3.ONE * 0.13), Vector3(lerpf(-0.46, 0.46, k), 0.34 - 0.1 * sin(PI * k), 0.17 - 0.12 * absf(k * 2.0 - 1.0))))
	return out


func breaks(root: Node3D, r: float, _fire: Array) -> void:
	_rock(root, RiseFx.ring(6, r * 0.65, Vector3(r * 0.4, r * 0.7, r * 0.4), 0.5), 0.6)
	_stones(root, 9, Vector3(0, 0.6, 0), {"out": r * 2.6, "size": 0.26})
	_links(root, 4, Vector3(0, 0.8, 0), {"out": r * 2.0})
	_dust(root, PuffFx.ring(9, r * 0.5, r * 0.7, r * 2.0, 1.0), 0.8, 0.5)


func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	_rock(root, RiseFx.ring(6, 0.85 * sc, Vector3(0.34, 0.46, 0.34) * sc, 0.2), 0.6)
	return false


## His fist: a loose chain cracks after it like a whip and stone chips fly. The
## last form's knuckles leave a bronze ring.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := int(rec.get("skin_form", 1))
	var reach := clampf(gap - 0.1, 1.0, 1.9)
	Myths.chain(pivot, Myths.hang(Vector3(0.55, 0.15, -0.5), Vector3(0.05, 0.0, reach), 0.17, 0.22), 0.24, IRON, HOT, 0.28, 0.0, 0.006)
	_stones(pivot, 3 + f, Vector3(0, 0, reach), {"size": 0.14, "up": 2.4, "out": 2.4, "life": 0.5})
	if f > 1:
		StrandFx.up(pivot, StrandFx.hoop(), BRONZE, [[Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * (0.3 + 0.12 * f)), Vector3(0, 0, reach)), 0.04, 0.12]], 0.28, {"swell": Vector2(0.3, 1.0)})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_stones(root, 5, Vector3.ZERO, {"size": 0.16, "up": 3.0})
	if rec.ground in ["charge_ring", "torn_hull"]:
		_links(root, 5, Vector3.ZERO, {"size": 0.28, "up": 3.4, "out": 3.4})
		StrandFx.up(root, StrandFx.hoop(), BRONZE, [[Transform3D(Basis(Vector3.RIGHT, 1.0) * Basis.from_scale(Vector3.ONE * 0.7 * sc), Vector3.ZERO), 0.0, 0.16]], 0.3, {"swell": Vector2(0.3, 1.0)})


func dash(u, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(u)
	var deep: bool = rec.ground == "torn_hull"
	var f := _form(u)
	var lead := WakeFx.lead(u, 0.95 * sc)
	if lead != null:
		# Two chains stream back off his wrists, and heat with them from form 2.
		for s: float in [-1.0, 1.0]:
			Myths.chain(lead, Myths.hang(Vector3(0.5 * s, 0.1, 0.5) * sc, Vector3(0.75 * s, 0.25, -1.7 - 0.25 * f) * sc, 0.21 * sc, 0.12), 0.28 * sc, IRON, HOT, 1.2)
			if f > 1:
				FlameFx.light(lead, BRONZE, [[Vector3(0.5 * s, 0, 0.6) * sc, 0.55 * sc, (0.7 + 0.45 * f) * sc, -0.3, Vector3(0.1 * s, 0.15, -1).normalized()]], 60.0, Vector2.ZERO, false)
	WakeFx.behind(u, 1.2 if deep else 0.95, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var k := 1.0 if n % 2 == 0 else -1.0
		# Every stride cracks the deck and kicks up rock.
		FireRock.crack(root, [[-way * 0.6 + side * 0.15 * k, way * 0.7 - side * 0.2 * k, 0.0], [side * 0.1 * k, side * 0.85 * k + way * 0.2, 0.04]], 0.8, 0.15, BRONZE)
		var tall := 0.75 if deep else 0.5
		var tip := Basis(Vector3.UP, atan2(side.x * k, side.z * k)) * Basis(Vector3.RIGHT, 0.55)
		_rock(root, [[Transform3D(tip * Basis.from_scale(Vector3(0.45, tall, 0.45)), side * 0.55 * k), 0.02], [Transform3D(tip * Basis.from_scale(Vector3(0.3, tall * 0.6, 0.3)), side * 0.6 * k + way * 0.4), 0.06]], 0.65)
		_dust(root, [[side * 0.4 * k + Vector3(0, 0.2, 0), side * 1.8 * k + Vector3.UP * 0.8, 1.0, 0.0]], 0.7, 0.4)
		if n % 2 == 0:
			_stones(root, 4, Vector3(0, 0.2, 0), {"size": 0.16, "out": 2.2, "up": 3.6}))
	return true


## The chains go up after him and what they were fixed to comes loose.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# He has hauled himself up out of sight: the chains swing where he was.
	for s: float in [-1.0, 1.0]:
		Myths.chain(root, Myths.hang(Vector3(0.36 * s, 2.0, 0.2) * sc, Vector3(0.36 * s, 4.6, 0.2) * sc, 0.21 * sc), 0.28 * sc, IRON, HOT, 0.55, 0.0, 0.015)
	_rock(root, RiseFx.ring(9, 0.85 * sc, Vector3(0.4, 0.6, 0.4) * sc, 0.6), 0.9)
	_cracks(root, 8, 0.2 * sc, 1.5 * sc, 1.0)
	_stones(root, 14, Vector3(0, 0.4, 0), {"up": 6.0})
	_dust(root, PuffFx.ring(14, 0.6 * sc, 1.1, 2.6, 1.0), 1.0, 0.5)
	return true


## A statue again: stone closes over him, and the light goes out of the cracks.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# His knee cracks the floor (0.70), the cuffs lock in sparks (1.07) and the
	# chain ends drop as he comes apart (1.55).
	_cracks(root, 7, 0.2 * sc, 1.3 * sc, 1.3, 0.68)
	_rock(root, RiseFx.ring(8, 0.9 * sc, Vector3(0.32, 0.36, 0.32) * sc, 0.3, 0.70), 1.1)
	_dust(root, PuffFx.ring(10, 0.6 * sc, 0.9, 1.3, 0.4, 0.70), 0.8, 0.35)
	_stones(root, 6, Vector3(0, 0.2, 0), {"delay": 0.70, "up": 2.6, "out": 2.4, "heat": 0.2})
	StrandFx.up(root, StrandFx.hoop(), BRONZE, [[Transform3D(Basis.from_scale(Vector3(0.75, 1, 0.75) * sc), Vector3(0, 0.45 * sc, 0)), 1.07, 0.12]], 0.35, {"swell": Vector2(0.3, 1.0)})
	_links(root, 7, Vector3(0, 0.6, 0), {"delay": 1.55, "up": 1.8, "out": 1.6, "heat": 0.15})
	_stones(root, 14, Vector3(0, 0.5, 0), {"delay": 1.60, "up": 2.2, "out": 1.8, "heat": 0.1, "life": 1.1})
	_dust(root, PuffFx.ring(10, 0.4 * sc, 1.0, 1.0, 0.6, 1.58), 1.0, 0.45)
	return true
