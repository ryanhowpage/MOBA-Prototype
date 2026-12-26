extends "res://visuals/fx_kits/hush.gd"
## Moth: no broadcast and no static. Soft gray dust, moths that all want the
## same small light, and great wings whose eyes open when it goes out.

const Night := preload("res://visuals/fx_kits/skins/night.gd")
## Body, second paint and light of a moth.
const MOTH := ["5A5062", "D8CAC0", "D8BCFF"]
## Glow, body and heart of the light in the dust.
const PALE := ["5A3AA0", "CDB0FF", "FAF4FF"]
## The same of the small lamp they fly to.
const LAMP := ["D08A30", "FFDC98", "FFF8E4"]
const DUST := [Color("4A4552"), Color("CFC4C4")]
const FINE := "D9C8F2"


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/hush_moth.gdshader")


static func wing_mesh() -> ArrayMesh:
	return Night.moth_wing("gray", ["6A6072", "BDB0AC", "4E4458", "EDE4DC", "2A2236", "A47CF4", "1A1028"])


func _dust(root: Node3D, puffs: Array, life: float, thick := 0.45) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick, {"glow": 0.06})


func _scatter(root: Node3D, count: int, at: Vector3, far: float, up: float, size: float, secs: float) -> void:
	FlockFx.fly(root, Night.moth(), MOTH, Night.away(count, at, far, up, secs), size, {"flap": 1.0, "tail": 0.0, "strength": 0.25})


func _flock(root: Node3D, count: int, r: float, high: float, deep: float, size: float, lap: float, life: float, look := {}) -> void:
	FlockFx.circle(root, Night.moth(), MOTH, count, r, high, deep, size, lap, life, {"flap": 1.0, "tail": 0.0, "strength": 0.25}.merged(look, true))


func _lamp(root: Node3D, at: Vector3, size: float, life: float, delay := 0.0) -> void:
	OrbFx.hang(root, OrbFx.SUN, LAMP, [[at, size, delay, 0.0]], life, {"dawn": 0.12, "dusk": 0.12, "reach": 2.6, "boil": 0.2, "power": 0.9})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var chest := Vector3(0, 1.1 * sc, 0)
	match rec.ground:
		"feedback":
			_dust(root, PuffFx.ring(6, 0.4 * sc, 0.55 * sc, 1.5, 0.5), 0.5, 0.35)
			Night.motes(root, FINE, 12, chest, 0.7 * sc, 0.6, 0.06, 0.8)
		"signal_jump":
			_vanish(root, sc)
		"dropout":
			_vanish(root, sc)
			_scatter(root, 9, chest, 1.7 * sc, 1.2 * sc, 0.5 * sc, 0.7)
			Night.wings(root, wing_mesh(), Vector3(0, 1.25 * sc, -0.35), 1.9 * sc, 0.65, 1.2, 0.15, 0.16)
		_:
			_dust(root, PuffFx.ring(9, 0.5 * sc, 0.75 * sc, 1.6, 0.8), 0.7, 0.4)
			_flock(root, 5, 0.9 * sc, 1.5 * sc, 0.6 * sc, 0.42 * sc, 0.8, 0.8)


## The body goes to dust where it stood, and its moths don't wait.
func _vanish(root: Node3D, sc: float) -> void:
	_dust(root, PuffFx.ring(9, 0.3 * sc, 0.85 * sc, 0.8, 1.7), 0.8, 0.6)
	Night.motes(root, FINE, 22, Vector3(0, 1.1 * sc, 0), 0.75 * sc, 0.7, 0.07, 1.1)
	_scatter(root, 5, Vector3(0, 1.2 * sc, 0), 1.2 * sc, 1.0 * sc, 0.42 * sc, 0.65)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var sc := AbilityFx._scale(u)
	match rec.ground:
		"feedback":
			# One soft clap of the wings throws the dust forward.
			var aim := AbilityFx.aim_dir(ev, u)
			var at := Vector3(0, 1.1 * sc, 0) + aim * 0.5
			var hoops := []
			for i in 2:
				hoops.append([Transform3D(RiftFx.turned(aim) * Basis.from_scale(Vector3.ONE * (0.5 + 0.25 * i) * sc), at + aim * 0.5 * i), 0.05 * i, 0.12])
			StrandFx.up(root, StrandFx.hoop(), PALE, hoops, 0.4, {"swell": Vector2(0.4, 1.2), "taper": 0.0, "wisp": 0.7})
			Night.wings(root, wing_mesh(), at - aim * 0.9, 1.15 * sc, 0.45, 1.3, 0.1, 0.12, atan2(aim.x, aim.z))
		"signal_jump":
			var from := Vector3(u.global_position.x, 0, u.global_position.z)
			var to := AbilityFx.blink_dest(ev, u.global_position)
			if not Game.viewer_sees_landing(u.team, to):
				return
			var out := AbilityFx.spawn_root(to, 1.2)
			if out == null:
				return
			# She is dust, and a small light, and then herself again.
			_dust(out, PuffFx.ring(10, 0.45 * sc, 0.8 * sc, 1.6, 0.9), 0.8, 0.5)
			Night.motes(out, FINE, 18, Vector3(0, 1.1 * sc, 0), 0.9 * sc, 0.5, 0.07, 1.0)
			Night.wings(out, wing_mesh(), Vector3(0, 1.3 * sc, -0.35), 1.45 * sc, 0.6, 1.3, 0.15, 0.18)
			var way := from - to
			if way.length() > 0.5:
				FlockFx.fly(out, Night.moth(), MOTH, Night.home(9, way + Vector3(0, 1.1, 0), Vector3(0, 1.1, 0), 0.9, 0.45), 0.46 * sc, {"flap": 1.0, "tail": 0.0, "strength": 0.3})
				var dust := []
				for i in 5:
					dust.append([Transform3D(RiftFx.turned(way.normalized()) * Basis.from_scale(Vector3(0.5 + 0.2 * i, way.length(), 0.5 + 0.2 * i)), Vector3(0, 1.1 * sc, 0)), 0.02 * i, 0.07])
				StrandFx.up(out, StrandFx.helix(1.2, 0.4), PALE, dust, 0.55, {"beads": 8.0, "bead_speed": -3.0, "wisp": 0.6})


func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "dropout":
		return false
	var sc := AbilityFx._scale(u)
	TrackFx.dash(u, 0.9, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.4 if n % 2 == 0 else -0.4)
		_dust(root, PuffFx.ring(4, 0.25, 0.7 * sc, 0.5, 0.9), 0.7, 0.45)
		Night.motes(root, FINE, 7, Vector3(0, 1.1 * sc, 0), 0.6, -0.3, 0.065, 0.9)
		FlockFx.fly(root, Night.moth(), MOTH, [[side + Vector3(0, 1.2, 0), side * 2.0 + way * 0.8 + Vector3(0, 1.6, 0), side * 2.6 + way * 1.8 + Vector3(0, 2.2, 0), 0.0, 0.6]], 0.45 * sc, {"flap": 1.0, "tail": 0.0, "strength": 0.25}), 1.2)
	return true


## Dead Air charging: a lamp is lit in the middle, and every moth comes to it.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var r: float = area.radius
	var wait: float = maxf(area.delay, 0.15)
	_lamp(tel, Vector3(0, 1.0, 0), clampf(r * 0.12, 0.24, 0.42), wait + 0.05)
	_flock(tel, 9, r * 0.62, 1.1, 0.8, 0.5, 0.9, wait + 0.1)
	FlockFx.fly(tel, Night.moth(), MOTH, Night.home(8, Vector3(0, 1.4, 0), Vector3(0, 1.0, 0), r * 0.95, wait), 0.5, {"flap": 1.0, "tail": 0.0, "strength": 0.2})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	if rec.ground == "dropout":
		_dropout(root, r)
		return
	# The lamp goes out. What was behind it opens its eyes.
	_open(root, r, 0.75)
	_dust(root, PuffFx.ring(14, r * 0.55, r * 0.42, 2.6, 0.5, 0.02), 0.85, 0.5)
	Night.motes(root, FINE, 26, Vector3(0, 0.9, 0), r * 0.8, -0.5, 0.075, 1.2)
	StrandFx.up(root, StrandFx.hoop(), PALE, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.92), Vector3(0, 0.25, 0)), 0.0, 0.17]], 0.5, {"swell": Vector2(0.25, 1.0), "taper": 0.0, "wisp": 0.5})
	_scatter(root, 8, Vector3(0, 1.0, 0), r * 0.8, 1.2, 0.5, 0.7)


func _open(root: Node3D, r: float, life: float) -> void:
	Night.wings(root, wing_mesh(), Vector3(0, minf(r * 0.62, 1.7), -0.3), r * 1.08, life, 1.35, 0.08, 0.14, 0.0, -0.35)


## Dropout: the wings open as wide as the ground they cover, all light runs
## into the middle, and it is out.
func _dropout(root: Node3D, r: float) -> void:
	_open(root, r * 1.1, 0.95)
	_lamp(root, Vector3(0, 1.0, 0.1), 0.38, 0.30)
	FlockFx.fly(root, Night.moth(), MOTH, Night.home(16, Vector3(0, 1.2, 0), Vector3(0, 1.0, 0), r * 0.9, 0.32), 0.55, {"flap": 0.9, "tail": 0.0, "strength": 0.3})
	StrandFx.up(root, StrandFx.hoop(), PALE, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.95), Vector3(0, 0.3, 0)), 0.0, 0.2], [Transform3D(Basis.from_scale(Vector3.ONE * r * 0.75), Vector3(0, 0.8, 0)), 0.05, 0.13]], 0.42, {"swell": Vector2(1.0, 0.06), "taper": 0.0, "wisp": 0.5})
	_dust(root, PuffFx.ring(18, r * 0.35, r * 0.45, 3.6, 0.9, 0.24), 1.1, 0.6)
	Night.motes(root, FINE, 34, Vector3(0, 1.2, 0), r * 0.85, -0.6, 0.08, 1.4)
	MomentKit.later(root, 0.3, func() -> void: _scatter(root, 14, Vector3(0, 1.0, 0), r * 0.85, 2.2, 0.55, 0.8))


## A small cloud of moths that flies as one, trailing the dust off its wings.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var runs := []
	for p: Vector3 in [Vector3(0, 0, 0.55), Vector3(-0.42, 0.18, 0.05), Vector3(0.42, 0.1, -0.05), Vector3(-0.12, -0.24, -0.35), Vector3(0.2, 0.32, -0.6)]:
		var at := p * maxf(w * 1.5, 0.75)
		runs.append([at, at + Vector3(0, 0, 3), at + Vector3(0, 0, 6), 0.0, 60.0])
	FlockFx.fly(node, Night.moth(), MOTH, runs, clampf(w * 1.5, 0.6, 0.95), {"life": 60.0, "bob": 0.12, "strength": 0.0, "flap": 1.0})
	RayFx.light(node, PALE, [[Vector3(0, 0, 0.4), Vector3(0, 0, -3.2), w * 1.0, 0.0]], 60.0, {"flow": 4.0, "tip": 0.9, "taper": 0.7, "foot": 0.1}).power = 0.6
	TrackFx.shot(node, 0.9, func(root: Node3D, _way: Vector3, _n: int) -> void:
		_dust(root, PuffFx.ring(2, 0.12, 0.5, 0.3, 0.2), 0.6, 0.35)
		Night.motes(root, FINE, 5, Vector3.ZERO, 0.4, -0.35, 0.065, 0.9), 0.9)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key == "hush:W" or rec.key == "hush:W_mark":
		return
	var strike: bool = rec.key == "hush:E_hit"
	_dust(root, PuffFx.ring(7, 0.25 * sc, 0.6 * sc, 1.7, 0.5), 0.55, 0.5)
	Night.motes(root, FINE, 14, Vector3.ZERO, 0.8 * sc, -0.4, 0.07, 0.9)
	_scatter(root, 6 if strike else 4, Vector3.ZERO, 1.2 * sc, 0.9 * sc, 0.45 * sc, 0.55)
	var cuts := [[StrokeFx.across(Vector3(0, 0, 0.15), 0.95 * sc, 0.7), 0.0]]
	if strike:
		cuts.append([StrokeFx.across(Vector3(0, 0, 0.2), 0.95 * sc, 2.4), 0.05])
	StrokeFx.sweep(root, PALE, 2.0, 0.26, cuts, 0.32, {"cover": 0.6})


## Dead Signal: moths settle around whoever has gone quiet, around a light
## that flickers once and is out.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	_lamp(root, Vector3(0, 2.35 * sc, -0.3), 0.17 * sc, 0.45)
	_flock(root, 7, 0.95 * sc, 1.35 * sc, 0.9 * sc, 0.44 * sc, 0.75, 0.9)
	_dust(root, PuffFx.ring(9, 0.6 * sc, 0.65 * sc, -0.4, 0.4), 0.9, 0.45)
	Night.motes(root, FINE, 16, Vector3(0, 1.3 * sc, 0), 0.8 * sc, -0.8, 0.07, 1.2)
	return true


## She is already dust around her lamp, and the lamp has just gone out over the
## pad. The dust sinks from there, and two moths look for the light.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	var lamp := Vector3(0, 2.05, 0) * sc
	Night.motes(root, FINE, 26, lamp, 0.7 * sc, -1.5, 0.095, 1.9)
	Night.motes(root, LAMP[1], 6, lamp, 0.2 * sc, 0.5, 0.06, 0.6)
	FlockFx.fly(root, Night.moth(), MOTH, [[lamp + Vector3(0.45, 0.1, 0.1) * sc, Vector3(-0.7, 3.0, 0.4) * sc, Vector3(-0.3, 6.5, -0.6) * sc, 0.0, 1.3], [lamp + Vector3(-0.4, -0.2, 0) * sc, Vector3(0.8, 2.6, 0.3) * sc, Vector3(0.6, 6.0, -0.4) * sc, 0.1, 1.4]], 0.48 * sc, {"flap": 1.0, "tail": 0.0, "strength": 0.3})
	return true


## Two soft drops, at 0.46 and 0.99 s, with a puff of dust under each. Then she
## is folded flat.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	Night.motes(root, FINE, 20, Vector3(0, 1.4 * sc, 0), 0.8 * sc, -0.7, 0.065, 1.7)
	MomentKit.later(root, 0.46, func() -> void: _dust(root, PuffFx.ring(6, 0.3 * sc, 0.45 * sc, 0.8, 0.3), 0.6, 0.3))
	MomentKit.later(root, 0.99, func() -> void: _dust(root, PuffFx.ring(8, 0.35 * sc, 0.55 * sc, 1.1, 0.3), 0.7, 0.4))
	MomentKit.later(root, Night.REST, func() -> void:
		_dust(root, PuffFx.ring(9, 0.5 * sc, 0.65 * sc, 1.0, 0.25), 1.0, 0.45)
		FlockFx.fly(root, Night.moth(), MOTH, Night.climb(5, 0.5 * sc, 0.15, 0.5, 5.0 * sc, 1.05), 0.45 * sc, {"flap": 1.0, "tail": 0.0, "strength": 0.25}))
	return true
