extends "res://visuals/fx_kits/spall.gd"
## Crystal Stag (Spall): the old forest in violet crystal. Every shot is a
## tine of the antlers with leaves in its wake, Kickback leaves glowing hoof
## prints, and Mother Lode raises a pair of antlers out of the ground with
## birches round them.

const Wild := preload("res://visuals/wild_shapes.gd")
const VIOLET := ["5A22B0", "BE8CFF", "FBF4FF"]
const MOSS := [Color("4A4436"), Color("A8A07E")]


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


static func _tine() -> ArrayMesh:
	return Wild.crystal_mesh("6A2AC8", "E4CCFF", 0.55)


## One antler 1 m tall that sweeps out to `side`, cut from crystal.
static func _antler(side: float) -> ArrayMesh:
	return PropFx.made("stag_antler_%d" % side, func(st: SurfaceTool) -> void:
		var low := Color("5A1EB4", 0.25)
		var high := Color("E8D4FF", 0.7)
		var beam := [Vector3(0.04, 0, 0), Vector3(0.16, 0.22, -0.04), Vector3(0.34, 0.44, -0.05), Vector3(0.40, 0.70, 0.0), Vector3(0.33, 0.98, 0.05)]
		for i in beam.size():
			beam[i].x *= side
		Wild.stem(st, beam, 0.085, 0.01, low, high, 6)
		for t: Array in [[1, Vector3(0.10, 0.30, 0.16)], [2, Vector3(0.62, 0.70, -0.02)], [2, Vector3(0.20, 0.66, 0.10)], [3, Vector3(0.62, 0.95, 0.02)]]:
			var tip: Vector3 = t[1]
			tip.x *= side
			var from: Vector3 = beam[t[0]]
			Wild.stem(st, [from, from.lerp(tip, 0.5) + Vector3(0.02 * side, -0.03, 0), tip], 0.052, 0.005, low.lerp(high, 0.35), high, 5))


## A cloven print, 1 m long with its toe toward +Z, lying on the deck.
static func _print() -> ArrayMesh:
	return PropFx.made("stag_print", func(st: SurfaceTool) -> void:
		for s: float in [-1.0, 1.0]:
			PropFx.sheet(st, PackedVector2Array([Vector2(0.06 * s, -0.4), Vector2(0.30 * s, -0.42), Vector2(0.36 * s, -0.05), Vector2(0.22 * s, 0.34), Vector2(0.09 * s, 0.48)]), 0.05, Color("CDA4FF", 0.9)))


static func _prints(root: Node3D, way: Vector3, at: Array, life: float, size := 0.42) -> void:
	var turn := Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, PI * 0.5)
	PropFx.play(root, _print(), at.size(), life, 4.0, func(i: int, t: float) -> Transform3D:
		return Transform3D(turn * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t - 0.05 * i, life - 0.05 * i, 0.08, 0.4)), at[i] + Vector3(0, 0.05, 0)))


static func _sprout(root: Node3D, count: int, r: float, size: float, life: float, lean := 0.45, delay := 0.0) -> void:
	Wild.stand(root, _tine(), Wild.ring(count, r, Vector3(size * 1.3, size, size * 1.3), lean, delay), life, {"rough": 0.2}, 0.0, 0.1)


static func _glint(root: Node3D, at: Vector3, count: int, speed := 4.0) -> void:
	PilotFx.sparks(root, Color(VIOLET[1]) * 1.3, at, Vector3.ZERO, count, speed, 0.13)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"kickback":
			_sprout(root, 6, 0.6 * sc, 0.55 * sc, 0.5)
			Wild.scatter(root, Wild.leaf_mesh("amber"), 9, Vector3(0, 0.3, 0), 2.4, 3.4, 0.3 * sc, 0.9)
			PuffFx.burst(root, MOSS[0], MOSS[1], PuffFx.ring(9, 0.4 * sc, 0.85 * sc, 2.8, 0.4), 0.8, 0.45)
		"hot_vein":
			_sprout(root, 10, 0.95 * sc, 0.75 * sc, 0.9, 0.5)
			Wild.swirl(root, Wild.leaf_mesh("violet"), 14, 0.6 * sc, 1.2 * sc, 0.2 * sc, 2.0 * sc, 0.28 * sc, 0.9, 6.0)
			StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.2 * sc), Vector3(0, 0.2, 0)), 0.0, 0.26]], 0.6, {"swell": Vector2(0.2, 1.0), "taper": 0.0, "climb": 1.4})
		"mother_lode":
			_sprout(root, 7, 0.75 * sc, 0.9 * sc, 0.65)
			Wild.swirl(root, Wild.leaf_mesh("amber"), 10, 0.6 * sc, 1.0 * sc, 0.4 * sc, 1.8 * sc, 0.26 * sc, 0.7, 6.0)
		_:
			_sprout(root, 4, 0.55 * sc, 0.5 * sc, 0.45)
			Wild.scatter(root, Wild.leaf_mesh("amber"), 5, Vector3(0, 0.8, 0) * sc, 1.6, 2.0, 0.24 * sc, 0.8)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_own()
	if not rec.ground in ["crystal_shot", "kickback"]:
		return
	var sc := AbilityFx._scale(u)
	var aim := AbilityFx.aim_dir(ev, u)
	if rec.ground == "crystal_shot":
		GunShots.at_muzzle(u, root, aim, Vector3(0, 1.0 * sc, 1.1), 0.06, func(f: Node3D) -> void:
			HandShots.hoop(f, VIOLET, 0.42, 0.28)
			HandShots.burst(f, VIOLET, 7, 0.9, 0.16, 0.2)
			_glint(f, Vector3.ZERO, 10))
		return
	# Kickback: both hind hooves land behind him as he springs away.
	aim = -aim
	var side := aim.cross(Vector3.UP)
	var fan := []
	for i in 5:
		var way := aim.rotated(Vector3.UP, (i - 2) * 0.3)
		fan.append([way * 0.4 + Vector3(0, 0.5 * sc, 0), way * (1.9 - 0.25 * absf(i - 2)) + Vector3(0, 0.3, 0), 0.5, 0.015 * absf(i - 2)])
	RayFx.light(root, VIOLET, fan, 0.35, {"tip": 0.8, "taper": 0.7, "flow": 8.0})
	_prints(root, -aim, [aim * 0.3 + side * 0.28, aim * 0.3 - side * 0.28], 0.9, 0.6)
	Wild.scatter(root, _tine(), 8, Vector3(0, 0.5, 0) + aim * 0.8, 3.0, 3.0, 0.4, 0.8)


## A trail of glowing hoof prints, with crystal coming up beside them.
func dash(u, _rec: Dictionary) -> bool:
	_own()
	TrackFx.dash(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.26 if n % 2 == 0 else -0.26)
		_prints(root, way, [side, side * 0.6 - way * 0.35], 0.85)
		Wild.stand(root, _tine(), [[Transform3D(Basis(way, 0.5 if n % 2 == 0 else -0.5) * Basis.from_scale(Vector3.ONE * 0.55), side * 1.7), 0.0]], 0.6, {"rough": 0.2}, 0.0, 0.08)
		Wild.fall(root, Wild.leaf_mesh("amber"), 2, 0.4, 0.9, 0.8, 0.26, 0.4)
		PuffFx.burst(root, MOSS[0], MOSS[1], [[side, side * 2.0 - way, 0.7, 0.0]], 0.6, 0.4))
	return true


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	_own()
	if rec.ground != "kickback":
		return false
	Wild.swirl(root, Wild.leaf_mesh("violet"), 8, 0.6 * sc, 0.8 * sc, 0.3 * sc, 1.4 * sc, 0.24 * sc, 0.6, 7.0)
	return true


## Hot Seam: leaves of light circle him and crystal stands at his hooves.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	_own()
	if rec.ground != "hot_vein":
		return
	Wild.swirl(root, Wild.leaf_mesh("violet"), 9, 0.95 * sc, 0.95 * sc, 0.9 * sc, 0.9 * sc, 0.26 * sc, life, 2.8)
	_sprout(root, 7, 0.85 * sc, 0.42 * sc, life, 0.7, 0.4)
	StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3(0, 0.12, 0)), 0.3, 0.16]], life, {"taper": 0.0, "beads": 5.0, "bead_speed": 1.0})


func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	_own()
	var r: float = area.radius
	var last := maxf(area.delay, 0.1)
	_sprout(tel, 9, r * 0.36, 0.8, last + 0.2, 0.35, last * 0.3)
	_sprout(tel, 13, r * 0.72, 0.55, last + 0.2, 0.5, last * 0.1)
	Wild.fall(tel, Wild.leaf_mesh("amber"), 12, r * 0.8, 3.0, last + 0.2, 0.3, 0.1)
	StrandFx.up(tel, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.9), Vector3(0, 0.15, 0)), 0.0, 0.2]], last + 0.1, {"taper": 0.0, "wisp": 0.5, "swell": Vector2(1.0, 0.4)})


## The antlers come up through the deck, a birch at each shoulder.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	_own()
	var r: float = area.radius
	for s: float in [-1.0, 1.0]:
		Wild.stand(root, _antler(s), [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.95), Vector3(r * 0.06 * s, 0, -r * 0.12)), 0.0]], 1.25, {"rough": 0.18}, 0.0, 0.12)
		var birch := PropFx.made("wild_birch_%d" % s, preload("res://visuals/skin_props/spall_crystal_stag.gd")._birch.bind(int(s) + 2))
		Wild.stand(root, birch, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.36), Vector3(r * 0.62 * s, 0, -r * 0.42)), 0.08]], 1.2, {}, 0.02)
	_sprout(root, 7, r * 0.34, r * 0.42, 1.1, 0.5)
	_sprout(root, 14, r * 0.78, r * 0.34, 1.05, 0.6, 0.05)
	Wild.scatter(root, _tine(), 12, Vector3(0, 0.6, 0), 4.6, 5.8, 0.5, 0.9)
	Wild.scatter(root, Wild.leaf_mesh("amber"), 16, Vector3(0, 0.8, 0), 4.0, 6.0, 0.36, 1.4)
	Wild.scatter(root, Wild.leaf_mesh("violet"), 12, Vector3(0, 0.8, 0), 3.0, 7.0, 0.36, 1.4)
	StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.95), Vector3(0, 0.25, 0)), 0.0, 0.45]], 0.5, {"swell": Vector2(0.1, 1.0), "taper": 0.0})
	RayFx.light(root, VIOLET, [RayFx.column(Vector3(0, 0, -0.2), r * 0.6, r * 1.7)], 0.5, {"flow": -6.0, "tip": 0.9, "floor": r * 0.7, "power": 0.6})
	PuffFx.burst(root, MOSS[0], MOSS[1], PuffFx.ring(12, r * 0.55, r * 0.5, 2.6, 0.8, 0.05), 0.9, 0.4)


## A tine cut to a point, leaves tumbling in its wake.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	_own()
	var fly := RiftFx.turned(Vector3.BACK)
	PropFx.play(node, _tine(), 3, 60.0, 4.0, func(i: int, t: float) -> Transform3D:
		var size: Vector3 = [Vector3(1.9, 2.7, 1.9), Vector3(1.1, 1.6, 1.1), Vector3(1.1, 1.6, 1.1)][i] * w
		var lean: float = [0.0, 0.42, -0.42][i]
		return Transform3D(Basis(Vector3.BACK, t * 9.0) * Basis(Vector3.UP, lean) * fly * Basis.from_scale(size), Vector3(0, 0, -w * [1.4, 1.2, 1.2][i])), {"rough": 0.18, "glow": 2.0})
	RayFx.light(node, VIOLET, [[Vector3(0, 0, w * 0.4), Vector3.FORWARD * 3.0, w * 0.6, 0.0]], 60.0, {"flow": 10.0, "tip": 0.8, "taper": 0.8, "foot": 0.08})
	TrackFx.shot(node, 1.1, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.2 if n % 2 == 0 else -0.2)
		Wild.stand(root, _tine(), [[Transform3D(Basis(Vector3.UP.cross(way).normalized(), 0.5) * Basis.from_scale(Vector3.ONE * (0.4 + 0.25 * RiseFx.odd(n))), side), 0.0]], 0.5, {"rough": 0.2}, 0.0, 0.08)
		Wild.fall(root, Wild.leaf_mesh("amber" if n % 2 == 0 else "violet"), 2, 0.3, 1.1, 0.8, 0.26, 0.4), 0.9)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_own()
	if rec.ground == "crystal_shot":
		var spikes := []
		for i in 6:
			var a := TAU * i / 6.0 + 0.5
			var way := Vector3(cos(a), sin(a) * 0.85 + 0.2, 0.15).normalized()
			spikes.append([Transform3D(RiftFx.turned(way) * Basis.from_scale(Vector3(0.9, 0.75 + 0.3 * RiseFx.odd(i), 0.9) * sc), way * 0.15 * sc), 0.0])
		Wild.stand(root, _tine(), spikes, 0.5, {"rough": 0.18}, 0.0, 0.07)
		Wild.scatter(root, Wild.leaf_mesh("amber"), 8, Vector3.ZERO, 2.6, 2.6, 0.28 * sc, 0.7)
		_glint(root, Vector3.ZERO, 14, 6.0)


## Fracture goes off on every shot, so it stays small: a tine lodges in the
## plating and one leaf comes down.
func struck(_ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	_own()
	var sc := AbilityFx._scale(target)
	var to: Vector3 = u.global_position - target.global_position
	to.y = 0.0
	to = to.normalized() if to.length() > 0.05 else Vector3.LEFT
	var at := Vector3(0, 1.0 * sc, 0) + to * 0.3 * sc
	Wild.stand(root, _tine(), [[Transform3D(RiftFx.turned((to + Vector3(0, 0.35, 0)).normalized()) * Basis.from_scale(Vector3(0.8, 0.62, 0.8) * sc), at), 0.0],
		[Transform3D(RiftFx.turned((to + Vector3(0, 0.9, 0.5)).normalized()) * Basis.from_scale(Vector3(0.6, 0.42, 0.6) * sc), at), 0.02]], 0.45, {"rough": 0.2}, 0.0, 0.07)
	Wild.fall(root, Wild.leaf_mesh("amber"), 2, 0.4, 1.2 * sc, 0.8, 0.22 * sc, 0.5)
	_glint(root, at, 5, 3.0)
	return true


# --------------------------------------------------------- leaving and dying

## He has walked off between the birches (the model's own recall): the last
## violet leaves lift after him and amber ones settle.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	Wild.swirl(root, Wild.leaf_mesh("violet"), 18, 1.0 * sc, 0.3 * sc, 0.8 * sc, 3.2 * sc, 0.28 * sc, 1.1, 5.0)
	Wild.fall(root, Wild.leaf_mesh("amber"), 14, 1.0 * sc, 2.4 * sc, 1.5, 0.28 * sc, 0.4)
	RayFx.light(root, VIOLET, [RayFx.column(Vector3.ZERO, 0.9 * sc, 6.0)], 0.6, {"floor": 1.2 * sc, "flow": 6.0, "tip": 0.8, "power": 0.7})
	return true


## Splinters as the antlers crack off at 0.9 s. When the body goes they break up
## where they dropped, and the flowers (the model's own) stay a little longer.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	var body := Wild.body(root)
	MomentKit.later(root, 0.9, func() -> void:
		_own()
		var brow := Wild.lies(root, body, func(m) -> Node3D: return m.head, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0.7) * sc)).origin
		Wild.scatter(root, _tine(), 8, brow, 1.4, 1.6, 0.2 * sc, 0.6))
	var horns := []
	MomentKit.later(root, Wild.SETTLED, func() -> void:
		for side in 2:
			horns.append(Wild.lies(root, body, func(m) -> Node3D: return m._antler_l if side == 0 else m._antler_r, Transform3D(Basis.IDENTITY, Vector3(0.2 - 0.4 * side, 0.1, 0.6) * sc)).origin))
	MomentKit.later(root, Wild.GONE, func() -> void:
		_own()
		var from := Wild.lies(root, body, func(m) -> Node3D: return m.props["flowers"], Transform3D(Basis.from_scale(Vector3.ONE * 1.36 * sc), Vector3(0, 0, 0.5) * sc))
		var bed := PropFx.made("wild_flowers", preload("res://visuals/skin_props/spall_crystal_stag.gd")._flowers)
		PropFx.play(root, bed, 1, 1.15, 2.5, func(_i: int, t: float) -> Transform3D:
			return from.scaled_local(Vector3.ONE * clampf((1.15 - t) / 0.3, 0.001, 1.0)))
		for horn: Vector3 in horns:
			Wild.scatter(root, _tine(), 5, horn, 0.8, 1.6, 0.24 * sc, 0.9)
		Wild.fall(root, Wild.leaf_mesh("violet"), 12, 0.7 * sc, 1.7 * sc, 1.1, 0.26 * sc, 0.4)
		StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.2 * sc), Vector3(0, 0.1, 0)), 0.0, 0.18]], 0.9, {"swell": Vector2(0.2, 1.0), "taper": 0.0}))
	return true


## Tines fly out of the far side, with leaves off them.
func splinter(root: Node3D, way: Vector3, r: float, half: float) -> void:
	_own()
	Wild.stand(root, _tine(), _spray(way, r, half), 0.42, {"rough": 0.2}, 0.0, 0.1)
	Wild.scatter(root, Wild.leaf_mesh("violet"), 8, Vector3(0, 0.9, 0) + way * r * 0.5, 1.8, 1.4, 0.26, 0.8)
	_glint(root, Vector3(0, 0.9, 0), 8, 5.0)
