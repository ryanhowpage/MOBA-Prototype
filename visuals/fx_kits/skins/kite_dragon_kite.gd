extends "res://visuals/fx_kits/kite.gd"
## Dragon Kite's effects: the festival comes with her. Small paper dragons do
## the drones' work, lanterns go up, paper scales drift down and firecrackers
## go off on the deck. The reach, timing and warnings are all Kite's own.

## Lantern light, and the blue of the silk.
const LAMP := ["C27410", "FFC64E", "FFF8E0"]
const SILK := ["1B78B8", "72CCF4", "FFFFFF"]
const SMOKE := [Color("7C7468"), Color("F0E6D4")]
const LOOK := {"glow": 0.8, "rough": 0.6}


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/kite_dragon_kite.gdshader")
	motes = false


static func scale_gold() -> ArrayMesh:
	return DanceFx.petal("scale_gold", "FFC43A", "FFE9A8")


static func scale_blue() -> ArrayMesh:
	return DanceFx.petal("scale_blue", "2E9FE0", "BFE9FF")


## Paper scales in both colors.
static func scales(root: Node3D, count: int, r: float, high: float, size: float, life: float, out: float, up: float, delay := 0.0) -> void:
	DanceFx.drift(root, scale_gold(), count - count / 2, r, high, size, life, out, up, delay)
	DanceFx.drift(root, scale_blue(), count / 2, r * 0.8, high * 1.1, size, life, out * 0.85, up * 1.1, delay)


## A firecracker at `at`: a star of short rays, sparks and a puff of smoke.
static func cracker(root: Node3D, at: Vector3, size: float, delay := 0.0) -> void:
	var rays := []
	for i in 7:
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / 7.0
		rays.append([at, Vector3(cos(a), 0.55 + 0.5 * RiseFx.odd(i * 5), sin(a)) * size * (0.6 + 0.5 * RiseFx.odd(i * 7)), size * 0.17, delay])
	RayFx.light(root, LAMP, rays, 0.24, {"tip": 0.9, "taper": 0.7})


static func smoke(root: Node3D, puffs: Array, life := 0.55, thick := 0.35) -> void:
	PuffFx.burst(root, SMOKE[0], SMOKE[1], puffs, life, thick, {"glow": 0.15})


## A path that goes round `r` out, `high` up, `lap` seconds a turn, bobbing.
static func lap(r: float, high: float, secs: float, from := 0.0, open := 0.3, climb := 0.0) -> Callable:
	return func(t: float) -> Vector3:
		var a := from + TAU * t / secs
		var wide := r * minf(open + t * 2.5, 1.0)
		return Vector3(sin(a) * wide, high + climb * t + 0.12 * sin(t * 9.0), cos(a) * wide)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"volley_run":
			scales(root, 8, 0.3 * sc, 0.9 * sc, 0.2 * sc, 0.8, 0.8 * sc, 0.5 * sc)
		"boost_wash":
			# The dragon winds up round her and shakes the lanterns loose.
			DanceFx.dragon(root, lap(1.0 * sc, 0.35 * sc, 0.62, 0.0, 0.5, 1.6 * sc), 7, 0.5 * sc, 0.95, 9.0 * sc)
			_lanterns(root, 4, 0.8 * sc, 2.4 * sc, 0.36 * sc, 1.1)
			scales(root, 14, 0.4 * sc, 1.0 * sc, 0.2 * sc, 1.0, 1.3 * sc, 0.8 * sc)
			for i in 5:
				var a := TAU * i / 5.0
				cracker(root, Vector3(sin(a) * 0.9, 0.1, cos(a) * 0.7) * sc, 0.6 * sc, 0.05 * i)
			smoke(root, PuffFx.ring(9, 0.5 * sc, 0.7 * sc, 3.0, 0.4))
		"recoil_ring":
			for i in 4:
				var a := TAU * (i + 0.5) / 4.0
				cracker(root, Vector3(sin(a) * 0.55, 0.1, cos(a) * 0.5) * sc, 0.55 * sc, 0.03 * i)
		"strafe_box":
			# The whole parade lifts off her back, up and out of view.
			for i in 2:
				var turn := PI * i
				DanceFx.dragon(root, func(t: float) -> Vector3:
					var a := turn + 5.0 * t
					return Vector3(sin(a) * (0.5 + 1.3 * t), 1.0 + 6.5 * t * t, cos(a) * (0.5 + 1.1 * t)) * sc, 6, 0.52 * sc, 0.9, 6.0 * sc, 0.06 * i)
			_lanterns(root, 5, 0.9 * sc, 3.4 * sc, 0.4 * sc, 1.2)
			scales(root, 16, 0.4 * sc, 1.2 * sc, 0.22 * sc, 1.1, 1.4 * sc, 1.0 * sc)
			smoke(root, PuffFx.ring(7, 0.5 * sc, 0.6 * sc, 2.4, 0.4))
		_:
			# Wingwash: paper wings beat once round her heels.
			DanceFx.whirl(root, DanceFx.silk("kite", "2E9FE0"), Vector3(0.4, 0.3, 0.4) * sc, Vector3(0.85, 0.7, 0.85) * sc, 0.55, {"spin": 11.0, "y": 0.08, "look": LOOK})
			scales(root, 6, 0.3 * sc, 0.5 * sc, 0.17 * sc, 0.7, 0.7 * sc, 0.3 * sc)


## Lanterns that float up from round her, swinging.
static func _lanterns(root: Node3D, count: int, r: float, climb: float, size: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, DanceFx.lantern(), count, life + delay + 0.3, r + climb + 1.0, func(i: int, t: float) -> Transform3D:
		var at := t - delay - 0.06 * i
		var s := PropFx.pop(at, life, 0.14, 0.3)
		if s <= 0.0:
			return PropFx.GONE
		var k := at / life
		var a := TAU * (i + 0.5) / count + 0.7 * k
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.25 * sin(at * 6.0 + i)) * Basis.from_scale(Vector3.ONE * size * s),
			Vector3(sin(a) * r * (0.8 + 0.5 * k), 0.5 + climb * k, cos(a) * r * (0.8 + 0.4 * k) - 0.3 * k)), {"glow": 1.5, "rough": 0.6})


## Drone Volley leaves with a crack and a spray of sparks.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "volley_run":
		return
	var sc := AbilityFx._scale(u)
	var way := AbilityFx.aim_dir(ev, u)
	var from := Vector3(0, 1.15 * sc, 0) + way * 0.4
	RayFx.light(root, LAMP, [[from, way * 1.8 * sc, 0.45 * sc, 0.0]], 0.26, {"tip": 0.8, "taper": 0.6})
	cracker(root, from, 0.7 * sc)


## Boost Pack: a paper dragon chases its tail round her feet while it lasts.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	if rec.ground != "boost_wash":
		return
	DanceFx.dragon(root, lap(1.05 * sc, 0.4 * sc, 0.85), 8, 0.46 * sc, life, 7.4 * sc)
	StrandFx.up(root, StrandFx.hoop(), LAMP, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.7 * sc), Vector3(0, 0.1, 0)), 0.0, 0.16 * sc]], life, {"taper": 0.0, "spin": 8.0, "wisp": 0.4})


## One little dragon with its body streaming behind it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	_flier(node, w * 1.15, 7, HandShots.FLIGHT)
	HandShots.streak(node, LAMP, w * 5.0, w * 0.9)
	for s in [-1.0, 1.0]:
		HandShots.streak(node, SILK, w * 3.2, w * 0.35, Vector3(w * 0.6 * s, 0.1, -w * 0.3))
	WakeFx.after(node, 0.9, func(root: Node3D, _way: Vector3, _n: int) -> void:
		scales(root, 3, 0.1, 0.7, 0.16, 0.6, 0.4, 0.2), 0.8)


## A dragon whose nose stays at the node, flying toward +Z.
static func _flier(node: Node3D, size: float, joints: int, life: float) -> void:
	var sway := func(z: float, t: float) -> Vector3:
		return Vector3(0.22 * size * sin(t * 15.0 + z * 3.4 / size), 0.12 * size * sin(t * 12.0 + z * 2.6 / size), z) * Vector3(clampf(-z / size, 0.0, 1.0), clampf(-z / size, 0.0, 1.0), 1.0)
	PropFx.play(node, DanceFx.dragon_head(), 1, life, 4.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, 0.2 * sin(t * 15.0)) * Basis.from_scale(Vector3.ONE * size), Vector3.ZERO), LOOK)
	for kind in 2:
		PropFx.play(node, DanceFx.dragon_hoop(kind), (joints + 1 - kind) / 2, life, 4.0, func(i: int, t: float) -> Transform3D:
			var n := i * 2 + kind
			var z := -size * (0.5 + 0.4 * n) * clampf(t / 0.2, 0.2, 1.0)
			return Transform3D(Basis.from_scale(Vector3.ONE * size * (1.0 - 0.6 * n / float(joints + 1))), sway.call(z, t)), LOOK)


## Recoil Blast: a whole string of firecrackers goes off under her.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	WaveFx.roll(root, LAMP, [[r, 0.7, 0.0], [r * 0.96, 0.4, 0.1]], 0.45, {"depth": 0.1, "swell": Vector2(0.15, 1.0), "veil": 0.4})
	for ring in 2:
		var n := 6 + 5 * ring
		for i in n:
			var a := TAU * (i + 0.5 * ring) / n
			cracker(root, Vector3(sin(a), 0, cos(a)) * r * (0.42 + 0.4 * ring) + Vector3(0, 0.1, 0), r * 0.26, 0.07 * ring + 0.015 * (i % 4))
	smoke(root, PuffFx.ring(14, r * 0.35, 0.9, r * 1.9, 0.6), 0.7, 0.45)
	scales(root, 26, r * 0.35, 0.5, 0.26, 1.0, r * 0.65, 1.4)
	# Two dragons are thrown out by the blast and climb away.
	for i in 2:
		var turn := PI * i + 0.6
		DanceFx.dragon(root, func(t: float) -> Vector3:
			var a := turn + 3.4 * t
			return Vector3(sin(a), 0, cos(a)) * r * minf(0.35 + 1.6 * t, 0.95) + Vector3(0, 0.5 + 3.4 * t * t, 0), 5, 0.5, 0.75, 6.0)


## Swarm Barrage: two long dragons circle over the box, and small ones dive out
## of the parade in turns. Each dive ends in a firecracker.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.4) + from
	const TOP := 3.0
	const RUN := 0.8
	DanceFx.dragon(zone, lap(r * 0.95, TOP, 2.1, 0.0, 0.5), 11, 0.72, last, r * 2.8)
	DanceFx.dragon(zone, lap(r * 0.6, TOP + 0.5, -1.7, PI, 0.5), 8, 0.6, last, r * 2.2, 0.1)
	var runs := []
	var puffs := []
	var n := clampi(int((last - from) / 0.15), 3, 32)
	for i in n:
		var a := i * 2.39996
		var spot := Vector3(cos(a * 1.7), 0, sin(a * 1.7)) * r * 0.8 * sqrt(RiseFx.odd(i * 3 + 1))
		var in_ := Vector3(cos(a), 0, sin(a)) * r * 0.9 + Vector3(0, TOP, 0)
		var out := Vector3(cos(a + 2.6), 0, sin(a + 2.6)) * r * 0.9 + Vector3(0, TOP, 0)
		var at := from * 0.4 + maxf(last - from - 0.35, 0.0) * i / n
		runs.append([in_, spot + Vector3(0, 0.65, 0), out, at])
		var lands := at + RUN * 0.42
		cracker(zone, spot + Vector3(0, 0.1, 0), 0.85, lands)
		puffs.append([spot + Vector3(0, 0.15, 0), Vector3(0, 0.8, 0), 0.8, lands])
	smoke(zone, puffs, 0.55, 0.35)
	# All the divers in three draws: heads and two colors of hoop.
	var place := func(i: int, t: float) -> Transform3D:
		var run: Array = runs[i]
		var k: float = (t - run[3]) / RUN
		if k <= 0.0 or k >= 1.0:
			return PropFx.GONE
		var low: Vector3 = run[1] * 2.0 - (run[0] + run[2]) * 0.5
		var p: Vector3 = (run[0] as Vector3).lerp(low, k).lerp(low.lerp(run[2], k), k)
		var way: Vector3 = ((low - run[0]) * (1.0 - k) + (run[2] - low) * k).normalized()
		if absf(way.y) > 0.98:
			way = (way + Vector3(0.3, 0, 0)).normalized()
		return Transform3D(Basis.looking_at(-way).scaled(Vector3.ONE * 0.42 * clampf(minf(k, 1.0 - k) * 9.0, 0.02, 1.0)), p)
	PropFx.play(zone, DanceFx.dragon_head(), n, last + 0.3, r + 5.0, place, LOOK)
	for kind in 2:
		PropFx.play(zone, DanceFx.dragon_hoop(kind), n * 2, last + 0.3, r + 5.0, func(i: int, t: float) -> Transform3D:
			var j := (i % 2) * 2 + kind
			var x: Transform3D = place.call(i / 2, t - 0.028 * (j + 1.2))
			return Transform3D(x.basis * (1.0 - 0.13 * j), x.origin), LOOK)
	DanceFx.drift(zone, scale_gold(), 16, r * 0.3, 2.2, 0.24, minf(last, 2.4), r * 0.6, 0.3, from * 0.5)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground != "volley_run":
		return
	# The little dragon goes off like a firecracker.
	cracker(root, Vector3.ZERO, 1.25 * sc)
	cracker(root, Vector3(0.35, 0.3, 0.1) * sc, 0.7 * sc, 0.08)
	cracker(root, Vector3(-0.35, 0.1, 0.2) * sc, 0.7 * sc, 0.14)
	var low := Node3D.new()
	low.position.y = -1.0 * sc
	root.add_child(low)
	scales(low, 16, 0.2 * sc, 1.0 * sc, 0.24 * sc, 0.9, 1.1 * sc, 0.7 * sc)
	AbilityFx.flash(root, Vector3.ZERO, Color(LAMP[1]), 1.3 * sc, 0.16)
	smoke(root, [[Vector3(0, -0.5, 0), Vector3(1.2, 0.8, 0), 0.7 * sc, 0.0], [Vector3(0, -0.5, 0), Vector3(-1.2, 0.7, 0), 0.7 * sc, 0.02]], 0.5, 0.3)


## Basic attack: a rocket off the lantern pole, with a paper tail.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	_flier(node, 0.26, 3, HandShots.FLIGHT)
	HandShots.streak(node, LAMP, 1.2, 0.2, Vector3.ZERO, 9.0)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, LAMP, 0.26, 0.2)
	HandShots.burst(f, LAMP, 5, 0.4, 0.1, 0.16)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	cracker(root, Vector3.ZERO, 0.55)
	DanceFx.drift(root, scale_blue(), 4, 0.1, 0.2, 0.14, 0.45, 0.5, 0.3)


## She is over the roofs, holding on to the tail. The dragon's body streams up
## after her, with lanterns let go behind it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	DanceFx.dragon(root, func(t: float) -> Vector3:
		return Vector3(0.5 * sin(t * 5.0) + 1.6 * t, 2.4 + 4.2 * t + 3.0 * t * t, -1.4 * t) * sc, 9, 0.8 * sc, 1.35, 6.5 * sc)
	_lanterns(root, 6, 0.8 * sc, 3.2 * sc, 0.42 * sc, 1.3, 0.05)
	scales(root, 22, 0.3 * sc, 1.9 * sc, 0.24 * sc, 1.4, 1.2 * sc, 0.6 * sc)
	return true


## The kite lies over her in folds. When she is gone the paper goes flat, its
## hoops tip over one after another and the scales blow away.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	scales(root, 8, 0.4 * sc, 1.8 * sc, 0.2 * sc, 1.2, 0.8 * sc, 0.1 * sc, 0.2)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		for kind in 2:
			PropFx.play(root, DanceFx.dragon_hoop(kind), 4, 1.35, 3.0 * sc, func(i: int, t: float) -> Transform3D:
				var n := i * 2 + kind
				var at := t - 0.05 * n
				var fall := clampf(at / 0.35, 0.0, 1.0)
				var s := clampf((1.35 - t) / 0.35, 0.02, 1.0) * (0.75 - 0.04 * n) * sc
				var a := 0.75 * n
				return Transform3D(Basis(Vector3.UP, a + PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0 * fall * fall) * Basis.from_scale(Vector3.ONE * s),
					Vector3(sin(a) * 0.62, 0.30 * (1.0 - fall * fall) + 0.05, cos(a) * 0.5) * sc), LOOK)
		scales(root, 26, 0.5 * sc, 0.4 * sc, 0.24 * sc, 1.4, 1.6 * sc, 0.9 * sc)
		_lanterns(root, 1, 0.1 * sc, 1.8 * sc, 0.4 * sc, 1.35))
	return true
