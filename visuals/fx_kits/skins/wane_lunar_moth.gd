extends "res://visuals/fx_kits/wane.gd"
## Lunar Moth: pale green wings, slow glowing dust and the moon itself. Her
## doors are a pair of wings that close, and what falls is a small moon.

const Night := preload("res://visuals/fx_kits/skins/night.gd")
## Glow, body and heart of the light she gives off, and of moonlight.
const MINT := ["1E7A68", "9FF0D8", "F4FFF8"]
const MOON := ["8E9A6E", "F4ECBC", "FFFFFA"]
## Behind a tear, its glow, its lip.
const POOL := ["06201E", "6AD8BC", "F0FFF6"]
## Body, second paint and light of a luna moth.
const LUNA := ["2A6A62", "C8F8E4", "F4ECA8"]
const HAZE := [Color("1C4A48"), Color("A6E6D4")]
const FINE := "B4F8E0"


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/wane_lunar_moth.gdshader")


static func wing_mesh() -> ArrayMesh:
	return Night.moth_wing("luna", ["58B8A0", "A4EED4", "F4ECA8", "2E7A74", "F4ECA8", "F4FFF6", "2A5A70"], true)


func _haze(root: Node3D, puffs: Array, life: float, thick := 0.35) -> void:
	PuffFx.burst(root, HAZE[0], HAZE[1], puffs, life, thick, {"glow": 0.12})


func _moon(root: Node3D, at: Vector3, size: float, life: float, tilt := 0.0, look := {}, full := false) -> Node3D:
	return OrbFx.hang(root, OrbFx.SUN if full else OrbFx.MOON, MOON, [[at, size, 0.0, tilt]], life, {"dawn": 0.2, "dusk": 0.25, "reach": 2.0, "boil": 0.0, "power": 1.0}.merged(look, true))


func _lunas(root: Node3D, count: int, r: float, high: float, deep: float, size: float, lap: float, life: float, look := {}) -> void:
	FlockFx.circle(root, Night.moth(true), LUNA, count, r, high, deep, size, lap, life, {"flap": 0.9, "tail": 0.0, "strength": 0.3}.merged(look, true))


## Glowing dust in place of the stars she used to throw.
func _stars(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, _deck := 0.05) -> void:
	Night.motes(root, FINE, count * 2, at, out * 0.28, up * 0.16, size * 0.42, 1.3)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"shade_pool":
			_haze(root, PuffFx.ring(7, 0.4 * sc, 0.8 * sc, 1.6, 0.3), 0.8)
			_lunas(root, 3, 0.85 * sc, 1.3 * sc, 0.6 * sc, 0.45 * sc, 0.8, 0.7)
			_stars(root, 8, Vector3(0, 1.0, 0) * sc, 0.17 * sc, 2.6, 2.6)
		"starfall":
			_door(root, sc)
		"eleventh_hour":
			_nightfall(root, sc)
		_:
			Night.wings(root, wing_mesh(), Vector3(0, 1.25 * sc, -0.35), 1.15 * sc, 0.45, 1.3, 0.2, 0.13)
			_stars(root, 7, Vector3(0, 1.0, 0) * sc, 0.17 * sc, 2.4, 2.4)


## Two luna wings, taller than she is, that close on her and are gone.
func _door(root: Node3D, sc: float) -> void:
	Night.wings(root, wing_mesh(), Vector3(0, 1.45 * sc, -0.2), 1.75 * sc, 0.7, 1.35, 0.1, 0.16)
	StrandFx.up(root, StrandFx.helix(1.5, 0.55), MINT, [[Transform3D(Basis.from_scale(Vector3(0.85, 2.3, 0.85) * sc), Vector3.ZERO), 0.0, 0.10]], 0.65, {"spin": 4.0, "draw_time": 0.3, "beads": 5.0, "bead_speed": 2.0})
	_haze(root, PuffFx.ring(7, 0.4 * sc, 0.7 * sc, 1.4, 0.5), 0.7)
	_stars(root, 12, Vector3(0, 1.1, 0) * sc, 0.17 * sc, 2.8, 2.2)


## A full moon comes up behind her, and wings wide enough to cover it.
func _nightfall(root: Node3D, sc: float) -> void:
	var moon := _moon(root, Vector3.ZERO, 1.25 * sc, 1.6, 0.0, {"dusk": 0.4, "power": 0.5, "reach": 1.5}, true)
	moon.position = Vector3(0, 1.4 * sc, -1.3)
	moon.create_tween().tween_property(moon, "position:y", 2.5 * sc, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	Night.wings(root, wing_mesh(), Vector3(0, 1.7 * sc, -0.6), 2.3 * sc, 1.25, 1.35, 0.12, 0.28)
	_haze(root, PuffFx.ring(18, 0.9 * sc, 1.7 * sc, 7.0, 0.35, 0.05), 1.3, 0.3)
	var hoops := []
	for i in 2:
		hoops.append([Transform3D(Basis.from_scale(Vector3(4.2, 1, 4.2) * sc), Vector3(0, 0.35, 0)), 0.15 * i, 0.2])
	StrandFx.up(root, StrandFx.hoop(), MINT, hoops, 0.9, {"swell": Vector2(0.2, 1.0), "taper": 0.0, "wisp": 0.6})
	_lunas(root, 9, 2.1 * sc, 1.7 * sc, 1.4 * sc, 0.6 * sc, 1.4, 1.4)
	Night.motes(root, FINE, 40, Vector3(0, 1.6, 0) * sc, 2.4 * sc, 0.9, 0.085, 1.6)


## Where she stood, a small moon lets go of the sky: it falls for the delay.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var wait := maxf(area.delay, 0.1)
	var r: float = area.radius
	var fall := Node3D.new()
	tel.add_child(fall)
	fall.position = Vector3(2.2, 9.5, -4.2)
	var way := fall.position.normalized()
	var big: float = clampf(r * 0.34, 0.5, 0.95)
	_moon(fall, Vector3.ZERO, big, 60.0, 0.0, {"power": 0.6}, true)
	RayFx.light(fall, MINT, [[-way * 0.1, way * 4.4, big * 1.3, 0.0]], 60.0, {"flow": -7.0, "tip": 0.85, "taper": 0.8, "foot": 0.03}).power = 0.8
	fall.create_tween().tween_property(fall, "position", Vector3(0, 0.4, 0), wait).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_lunas(tel, 6, r * 0.72, 0.5, 0.3, 0.45, 1.6, wait + 0.1)


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	RayFx.light(root, MINT, [RayFx.column(Vector3(0, 0, -0.1), r * 0.7, r * 2.8)], 0.5, {"flow": 6.0, "tip": 0.85, "taper": 0.4, "floor": r * 0.7}).power = 0.8
	# The moon breaks like porcelain, and moths come out of it.
	PropFx.play(root, _shard(), 11, 0.95, r + 2.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, 11, t, Vector3(0, 0.5, 0), 3.4, 4.4, 0.42, 0.95), {"rough": 0.5})
	FlockFx.fly(root, Night.moth(true), LUNA, Night.away(9, Vector3(0, 0.6, 0), r * 0.85, 1.9, 0.8), 0.6, {"flap": 0.9, "tail": 0.0, "strength": 0.3})
	StrandFx.up(root, StrandFx.hoop(), MINT, [[Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.9), Vector3(0, 0.3, 0)), 0.0, 0.22], [Transform3D(Basis.from_scale(Vector3(r, 1, r) * 0.65), Vector3(0, 0.8, 0)), 0.06, 0.14]], 0.5, {"swell": Vector2(0.25, 1.0), "taper": 0.0})
	_haze(root, PuffFx.ring(11, r * 0.5, r * 0.5, 2.6, 0.6, 0.03), 0.9, 0.4)
	Night.motes(root, FINE, 30, Vector3(0, 0.7, 0), r * 0.85, 0.9, 0.085, 1.4)


static func _shard() -> ArrayMesh:
	return PropFx.made("luna_moon_shard", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(-0.5, -0.2), Vector2(-0.1, -0.42), Vector2(0.45, -0.25), Vector2(0.38, 0.22), Vector2(-0.05, 0.45), Vector2(-0.38, 0.2)]), 0.22, PropFx.paint("F2EED2", 0.25), Vector3.ZERO, PropFx.paint("A9B8A0", 0.1)))


## Shade Pool: the moon lies in the water for as long as it lasts, and moths
## drink along the rim.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	_lunas(zone, 7, r * 0.78, 0.7, 0.5, 0.52, 3.4, last, {"delay": from})
	MomentKit.later(zone, from, func() -> void:
		Night.motes(zone, FINE, clampi(int(last * 14.0), 14, 60), Vector3(0, 0.15, 0), r * 0.85, 1.1, 0.075, last)
		RayFx.light(zone, MINT, [RayFx.column(Vector3(0, 0, -0.1), r * 0.42, r * 1.1)], last, {"flow": 1.0, "tip": 0.95, "taper": 0.1, "floor": r * 0.4, "boil": 0.2}).power = 0.28)
	var fog := []
	for i in maxi(int(last / 1.1), 1):
		for p: Array in PuffFx.disc(5, r * 0.80, r * 0.42, 0.4, from + i * 1.1):
			fog.append(p)
	PuffFx.burst(zone, HAZE[0], HAZE[1], fog, minf(last, 1.7), 0.22, {"rise": 0.12, "grow": 1.5})


## A luna moth of light, her long tails streaming behind.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	FlockFx.fly(node, Night.moth(true), LUNA, [[Vector3.ZERO, Vector3(0, 0, 3), Vector3(0, 0, 6), 0.0, 60.0]], clampf(w * 3.0, 1.1, 1.9), {"life": 60.0, "bob": 0.06, "strength": 0.0, "flap": 0.8})
	RayFx.light(node, MINT, [[Vector3(0.12, 0, -0.1), Vector3(0.05, 0, -3.4), w * 0.6, 0.0], [Vector3(-0.12, 0, -0.1), Vector3(-0.05, 0, -3.4), w * 0.6, 0.0], [Vector3(0, 0, 0.2), Vector3(0, 0, -1.6), w * 1.4, 0.0]], 60.0, {"flow": 5.0, "tip": 0.9, "taper": 0.8, "foot": 0.05}).power = 0.75
	TrackFx.shot(node, 1.0, func(root: Node3D, _way: Vector3, _n: int) -> void:
		Night.motes(root, FINE, 6, Vector3.ZERO, 0.4, -0.35, 0.075, 1.0), 1.1)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "shade_pool":
		return
	# A crescent cut, and dust that hangs where it went through.
	StrokeFx.sweep(root, MINT, 2.5, 0.34, [[StrokeFx.across(Vector3(0, 0, 0.15), 1.1 * sc, 0.7), 0.0]], 0.38, {"cover": 0.7})
	_haze(root, PuffFx.ring(6, 0.25 * sc, 0.5 * sc, 1.5, 0.4), 0.5)
	_stars(root, 9, Vector3.ZERO, 0.19 * sc, 3.2, 1.6)
	FlockFx.fly(root, Night.moth(true), LUNA, Night.away(3, Vector3.ZERO, 1.2 * sc, 1.1 * sc, 0.6), 0.5 * sc, {"flap": 0.9, "tail": 0.0, "strength": 0.3})


## Dark Adaptation: two great eyes open on her wings over whoever didn't see
## her, under a thin moon.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	var at := Vector3(0, 2.2 * sc, -0.6)
	Night.wings(root, wing_mesh(), at, 1.55 * sc, 1.05, 1.35, 0.1, 0.16)
	_moon(root, at + Vector3(0, 1.15, -0.2) * sc, 0.34 * sc, 1.05, 0.6)
	RayFx.light(root, MINT, [[Vector3(0, 0.1, -0.2), at - Vector3(0, 0.3, -0.2), 1.0 * sc, 0.12]], 0.75, {"flow": 2.0, "taper": 0.75, "tip": 0.2, "foot": 0.25, "boil": 0.3}).power = 0.4
	_stars(root, 8, Vector3(0, 1.4, 0) * sc, 0.17 * sc, 2.8, -2.0)
	return true


## Basic attack: a crescent of moonlight, shedding dust.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	StrokeFx.sweep(node, MOON, 2.4, 0.34, [[StrokeFx.at(Vector3(0, 0, -0.18), 0.34, 0.0, 0.25), 0.0]], HandShots.FLIGHT, {"cover": 0.8, "hold": 1.0})
	OrbFx.hang(node, OrbFx.MOON, MOON, [[Vector3.ZERO, 0.17, 0.0, 0.0]], HandShots.FLIGHT, {"dawn": 0.02, "reach": 2.2, "boil": 0.0, "power": 1.0})
	RayFx.light(node, MINT, [[Vector3(0, 0, 0.05), Vector3(0, 0, -1.3), 0.32, 0.0]], HandShots.FLIGHT, {"flow": 6.0, "tip": 0.85, "taper": 0.8, "foot": 0.05})
	AbilityFx.particles(node, {"tex": "dot", "col": Color(0.9, 1.5, 1.3), "sphere": 0.12, "amount": 8, "life": 0.55, "speed": 0.25, "spread": 180.0, "size": 0.08, "world": true})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, MINT, 0.30, 0.26)
	PuffFx.burst(f, HAZE[0], HAZE[1], HandShots.puffs(4, 0.22, 0.7, 1.2), 0.35, 0.35)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	_stars(root, 6, Vector3.ZERO, 0.17, 1.9, -1.2)
	HandShots.burst(root, MINT, 6, 0.5, 0.11, 0.26, -0.6)


## Her moon has carried her up and set there. It comes apart where it hung, and
## its light falls back to the pad as dust.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	var moon := Vector3(0, 2.2, 0) * sc
	Night.motes(root, MOON[1], 22, moon, 0.9 * sc, -0.6, 0.085, 1.1)
	Night.motes(root, FINE, 30, moon, 1.0 * sc, -1.9, 0.08, 2.0)
	FlockFx.fly(root, Night.moth(true), LUNA, Night.climb(4, 0.7 * sc, 1.7 * sc, 2.7 * sc, 7.0 * sc, 1.2), 0.5 * sc, {"flap": 0.9, "tail": 0.0, "strength": 0.3})
	return true


## Her model fades into its own dust, then her wings settle on the deck at
## 1.58 s. The rest of the light lets go of them there.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	MomentKit.later(root, 0.62, func() -> void: _haze(root, PuffFx.ring(6, 0.3 * sc, 0.5 * sc, 0.8, 0.25), 0.7, 0.25))
	MomentKit.later(root, Night.REST, func() -> void:
		_haze(root, PuffFx.ring(9, 0.6 * sc, 0.7 * sc, 0.9, 0.3), 1.1, 0.35)
		Night.motes(root, FINE, 26, Vector3(0, 0.3, 0), 1.0 * sc, 1.7, 0.085, 1.3)
		FlockFx.fly(root, Night.moth(true), LUNA, Night.climb(3, 0.5 * sc, 0.2, 0.5, 5.5 * sc, 1.05), 0.5 * sc, {"flap": 0.9, "tail": 0.0, "strength": 0.3}))
	return true
