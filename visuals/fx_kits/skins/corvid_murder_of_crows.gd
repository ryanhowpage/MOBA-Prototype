extends "res://visuals/fx_kits/corvid.gd"
## Murder Of Crows (Flagship, Corvid): black birds with a cold white edge, and
## more of them with each form, until there are forty. Some sit down and look
## at you. Every reach, width and time is Corvid's own.

## Seconds into a death when its last effects start: the body stays until 1.75.
const LAST := 1.55
const Shapes := preload("res://visuals/fx_kits/skins/oaths_crowds.gd")
const Night := preload("res://visuals/fx_kits/skins/night.gd")
## Halo, body and heart of the cold edge.
const COLD := ["6A6E80", "E8ECF6", "FFFFFF"]
const COAT := ["0C0D14", "252834", "F4F7FF"]
const FOG := [Color("0E0E14"), Color("4C4F5E")]

var _form := 1


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/corvid_murder_of_crows.gdshader")


func _grown(rec: Dictionary) -> void:
	_form = clampi(int(rec.get("skin_form", 1)), 1, 3)


## `count` birds at form 1, more at 2 and 3, never more than forty.
func _many(count: int) -> int:
	return mini(int(count * [1.0, 1.7, 2.6][_form - 1]), 40)


func _smoke(root: Node3D, puffs: Array, life: float, thick := 0.6) -> void:
	PuffFx.burst(root, FOG[0], FOG[1], puffs, life, thick, {"glow": 0.02})


func _feathers(root: Node3D, count: int, at: Vector3, out: float, up := 2.4) -> void:
	Night.drift(root, Shapes.feather(), _many(count), at, out * 0.62, up * 0.4, 0.36, 1.35)


func _burst(root: Node3D, count: int, at: Vector3, far: float, up: float, size: float, secs: float) -> void:
	FlockFx.fly(root, Night.raven(), COAT, Night.away(_many(count), at, far, up, secs), size, {"flap": 0.8, "tail": 0.1, "strength": 0.7})


func _gather(root: Node3D, count: int, from: Vector3, to: Vector3, wide: float, size: float, secs: float) -> void:
	FlockFx.fly(root, Night.raven(), COAT, Night.home(_many(count), from, to, wide, secs), size, {"flap": 0.75, "tail": 0.1, "strength": 0.7})


func _ring(root: Node3D, count: int, r: float, high: float, deep: float, size: float, lap: float, life: float, look := {}) -> void:
	FlockFx.circle(root, Night.raven(), COAT, _many(count), r, high, deep, size, lap, life, {"flap": 0.65, "tail": 0.08, "strength": 0.6}.merged(look, true))


func _hoop(root: Node3D, r: float, y: float, wide: float, life: float, from := 0.2) -> void:
	StrandFx.up(root, StrandFx.hoop(), COLD, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, y, 0)), 0.0, wide]], life, {"swell": Vector2(from, 1.0), "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_grown(rec)
	var chest := Vector3(0, 1.1 * sc, 0)
	match rec.ground:
		"peck_tracks":
			_smoke(root, PuffFx.ring(6, 0.35 * sc, 0.6 * sc, 1.5, 0.5), 0.45, 0.4)
			_feathers(root, 5, chest, 1.8)
			_burst(root, 2, chest, 1.3 * sc, 1.4, 0.45 * sc, 0.5)
		"scatter_down":
			# The cloak comes apart. Some land where she stood and look round.
			_smoke(root, PuffFx.ring(14, 0.45 * sc, 1.15 * sc, 2.8, 1.5), 0.85, 0.72)
			_burst(root, 15, chest, 2.7 * sc, 2.0 * sc, 0.7 * sc, 0.85)
			_feathers(root, 8, chest, 2.6, 3.0)
			_hoop(root, 1.7 * sc, 0.3, 0.2, 0.45)
			var seats := []
			for i in 1 + 2 * _form:
				var a := TAU * i / (1 + 2 * _form) + 0.4
				seats.append([Vector3(sin(a), 0, cos(a)) * (1.0 + 0.4 * RiseFx.odd(i)) * sc, 0.62 * sc, 0.12 + 0.05 * i])
			Shapes.perch(root, seats, 1.3)
		"reform_call":
			_smoke(root, PuffFx.ring(9, 0.4 * sc, 0.9 * sc, 1.8, 1.0), 0.6, 0.6)
			_feathers(root, 5, chest, 1.8)
			_burst(root, 5, chest, 1.8 * sc, 1.6, 0.55 * sc, 0.55)
		"strike_mark":
			_ring(root, 13, 1.25 * sc, 1.7 * sc, 1.6 * sc, 0.68 * sc, 0.6, 0.55, {"wide": Vector2(1.8, 0.6)})
			_smoke(root, PuffFx.ring(8, 0.5 * sc, 0.9 * sc, 1.6, 0.6), 0.65, 0.5)
			_hoop(root, 1.9 * sc, 0.3, 0.2, 0.5, 1.4)
		_:
			_ring(root, 6, 1.1 * sc, 1.25 * sc, 1.1 * sc, 0.6 * sc, 0.65, 1.0, {"wide": Vector2(1.9, 1.0), "delay": 0.15})
			_hoop(root, 1.1 * sc, 1.0 * sc, 0.16, 0.7, 1.5)


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	_grown(rec)
	if rec.ground == "scatter_down":
		_ring(root, 7, 1.15 * sc, 1.2 * sc, 1.5 * sc, 0.6 * sc, 0.85, 1.45, {"wide": Vector2(1.5, 0.55), "delay": 0.1})
	return true


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	_grown(rec)
	_wedge(node, w * 0.85, w * 1.4)


## The three that peck, big and white-edged, and the ones that follow them.
func _wedge(node: Node3D, spread: float, size: float) -> void:
	var at := [Vector3(0, 0, spread * 0.7), Vector3(-spread, 0.12, -spread * 0.2), Vector3(spread, -0.06, -spread * 0.35)]
	var runs := []
	var trails := []
	for p: Vector3 in at:
		runs.append([p, p + Vector3(0, 0, 3), p + Vector3(0, 0, 6), 0.0, 60.0])
		trails.append([p - Vector3(0, 0, size * 0.15), Vector3(0, 0, -size * 2.2), size * 0.26, 0.0])
	FlockFx.fly(node, Night.raven(), COAT, runs, size, {"life": 60.0, "bob": 0.0, "strength": 0.0, "flap": 0.7})
	RayFx.light(node, COLD, trails, 60.0, {"tip": 0.95, "taper": 0.8, "flow": 5.0}).power = 0.6
	if _form > 1:
		var more := []
		for i in 4 * (_form - 1):
			var p := Vector3((RiseFx.odd(i * 3) - 0.5) * 1.7 * spread, 0.5 * (RiseFx.odd(i * 5) - 0.4), -0.7 * spread - 0.34 * i)
			more.append([p, p + Vector3(0, 0, 3), p + Vector3(0, 0, 6), 0.0, 60.0])
		FlockFx.fly(node, Night.raven(), COAT, more, size * 0.62, {"life": 60.0, "bob": 0.06, "strength": 0.0, "flap": 0.8})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_grown(rec)
	super(ev, u, root, rec)


func dash(u, rec: Dictionary) -> bool:
	_grown(rec)
	if rec.ground != "strike_mark":
		return false
	var f := Dive.new()
	f.target = u
	f.offset = Vector3(0, 1.1, 0)
	f.until_not_dashing = true
	f.max_time = 1.5
	f.linger = 0.35
	f.face_motion = true
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return true
	_wedge(f, 0.9, 0.95)
	RayFx.light(f, COLD, [[Vector3(0, -0.2, 0.2), Vector3(0, 0, -3.0), 0.7, 0.0]], 60.0, {"tip": 0.95, "taper": 0.7, "flow": 5.0}).power = 0.45
	AbilityFx.particles(f, {"tex": "smoke", "col": Color(FOG[0], 0.7), "add": false, "amount": 22, "life": 0.55, "speed": 0.4, "spread": 180.0, "size": 0.8, "world": true, "grow": 1.6})
	f.look()
	return true


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	_grown(rec)
	if rec.ground != "strike_mark":
		return false
	var life: float = maxf(thing.duration, 0.5) + 0.25
	_ring(root, 12, 1.3, 1.25, 1.8, 0.68, 0.62, life, {"wide": Vector2(0.5, 1.15), "flap": 0.65})
	_smoke(root, PuffFx.ring(9, 0.95, 0.9, 0.9, 0.5), life, 0.4)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	_grown(rec)
	match rec.ground:
		"peck_tracks":
			_burst(root, 3, Vector3.ZERO, 1.6 * sc, 2.0, 0.6 * sc, 0.55)
			_feathers(root, 3, Vector3.ZERO, 1.8)
			_pecks(root, sc, 3, 0.9)
		"reform_call":
			if AbilityFx._ok(src) and AbilityFx.viewer_sees(src):
				var to: Vector3 = src.global_position + Vector3(0, 1.1, 0) - root.global_position
				var back: Vector3 = (src.global_position - u.global_position) * Vector3(1, 0, 1)
				if back.length() < 0.05:
					back = Vector3.FORWARD
				_gather(root, 15, to + back.normalized() * 4.2, to, 1.6, 0.72, 0.42)
			_pecks(root, sc, 5, 1.3)
			_feathers(root, 5, Vector3.ZERO, 2.2)
			_smoke(root, [[Vector3(0.5, -0.5, 0), Vector3(1.8, 0.8, 0), 1.0 * sc, 0.0], [Vector3(-0.5, -0.5, 0), Vector3(-1.8, 0.9, 0), 1.0 * sc, 0.02]], 0.6, 0.5)
		"strike_mark":
			var turn := RiseFx.odd(int(root.get_instance_id() % 97)) * TAU
			var runs := []
			for i in 1 + _form:
				var way := Basis(Vector3.UP, turn + 1.9 * i) * Vector3(1, 0, 0) * 2.3 * sc
				runs.append([way + Vector3(0, 0.9, 0), Vector3(0, -0.6, 0), -way + Vector3(0, 1.1, 0), 0.03 * i, 0.32])
			FlockFx.fly(root, Night.raven(), COAT, runs, 0.9 * sc, {"flap": 0.35, "tail": 0.16, "strength": 1.0})
			_pecks(root, sc, 4, 1.25)
			_feathers(root, 3, Vector3.ZERO, 2.2)


func _pecks(root: Node3D, sc: float, count: int, size: float) -> void:
	var cuts := []
	for i in count:
		var a := 2.39996 * i + 0.6
		var way := Basis(Vector3.RIGHT, -0.6) * Vector3(cos(a), sin(a), 0)
		var at := Vector3(RiseFx.odd(i * 3) - 0.5, RiseFx.odd(i * 5) - 0.5, 0.35) * 0.7 * sc
		cuts.append([at - way * size * 0.5 * sc, way * size * sc, 0.15 * sc, 0.035 * i])
	RayFx.light(root, COLD, cuts, 0.22, {"tip": 0.9, "taper": 0.9})


func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	_grown(rec)
	if str(ev.get("pe", "")) != "flock_pop":
		return false
	var sc := AbilityFx._scale(target)
	var chest := Vector3(0, 1.1 * sc, 0)
	_smoke(root, PuffFx.ring(8, 0.4 * sc, 0.9 * sc, 2.0, 1.2), 0.6, 0.55)
	_feathers(root, 7, chest, 2.4, 3.0)
	_burst(root, 6, chest, 1.8 * sc, 1.9, 0.65 * sc, 0.6)
	_hoop(root, 1.3 * sc, 0.9 * sc, 0.18, 0.35)
	if AbilityFx.viewer_sees(u):
		_gather(root, 8, chest, u.global_position - target.global_position + Vector3(0, 1.1, 0), 1.3, 0.62, 0.5)
	return true


## The basic attack: one crow goes for the face, then more with each form.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	_grown(rec)
	var runs := []
	for i in _form:
		var p := Vector3([0.0, 0.26, -0.26][i], [0.0, 0.1, 0.05][i], -0.3 * i)
		runs.append([p, p + Vector3(0, 0, 3), p + Vector3(0, 0, 6), 0.0, HandShots.FLIGHT])
	FlockFx.fly(node, Night.raven(), COAT, runs, 0.55, {"life": HandShots.FLIGHT, "bob": 0.0, "strength": 0.0, "flap": 0.8})
	HandShots.streak(node, COLD, 1.1, 0.13, Vector3(0, 0, -0.1)).power = 0.7


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, COLD, 0.28)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(root, COLD, 5, 0.4, 0.09, 0.2, -0.6)
	Night.drift(root, Shapes.feather(), 3, Vector3.ZERO, 0.6, 0.4, 0.3, 0.8)


## All of them leave, and the last few look back first.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_grown(rec)
	# The birds burst upward at the end of the recall: these are the last of them.
	FlockFx.fly(root, Night.raven(), COAT, Night.climb(_many(9), 0.5 * sc, 0.9, 2.2 * sc, 6.0, 1.05), 0.6 * sc, {"flap": 0.8, "tail": 0.1, "strength": 0.6})
	_smoke(root, PuffFx.ring(9, 0.35 * sc, 0.8 * sc, 1.4, 1.2), 0.8, 0.5)
	_feathers(root, 5, Vector3(0, 1.6, 0) * sc, 1.6)
	return true


## The crows go out of her and the cloak is empty. Then they come back down
## and sit round it.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_grown(rec)
	# Her own crows burst out from 0.21 s to 0.99 s: a few more behind them.
	MomentKit.later(root, 0.24, func() -> void:
		_burst(root, 4, Vector3(0, 0.9, 0) * sc, 2.4 * sc, 2.6, 0.6 * sc, 0.8)
		_feathers(root, 5, Vector3(0, 0.9, 0) * sc, 2.0, 2.6))
	# The hood lands.
	MomentKit.later(root, 1.12, func() -> void: _smoke(root, PuffFx.ring(7, 0.3 * sc, 0.6 * sc, 1.2, 0.4), 0.6, 0.35))
	# The one that came to look flies off with the last of the coat.
	MomentKit.later(root, LAST + 0.1, func() -> void:
		FlockFx.fly(root, Night.raven(), COAT, Night.climb(1 + _form, 0.25 * sc, 0.3, 0.6 * sc, 4.5, 1.1), 0.6 * sc, {"flap": 0.8, "tail": 0.1, "strength": 0.6})
		_feathers(root, 4, Vector3(0, 0.4, 0) * sc, 1.2, 1.6)
		_smoke(root, PuffFx.ring(9, 0.35 * sc, 0.75 * sc, 1.2, 0.7), 0.8, 0.5))
	return true
