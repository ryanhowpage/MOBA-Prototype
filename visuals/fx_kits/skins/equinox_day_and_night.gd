extends "res://visuals/fx_kits/equinox.gd"
## Day and Night: the sun half paints in gold strokes, the moon half in silver
## stars, and the two only meet when the scales are even.

const Heaven := preload("res://visuals/fx_kits/skins/heaven.gd")
const SUN := ["D9861A", "FFD25A", "FFF8DC"]
const MOON := ["2C3FB0", "9FB8FF", "FFFFFF"]


# ------------------------------------------------------------------ pieces

## Two upright half moons, the sun's and the moon's.
func _pair(root: Node3D, r: float, high: float, life: float, swell: Vector2) -> void:
	for i in 2:
		var turn := Basis(Vector3.UP, PI * i) * Basis(Vector3.BACK, PI / 2.0) * Basis(Vector3.UP, PI / 2.0)
		SlashFx.cut(root, SUN if i == 0 else MOON, 2.7, [[Transform3D(turn * Basis.from_scale(Vector3.ONE * r), Vector3(0, high, 0)), 0.0, 1.0]], life, {"swell": swell, "sweep": 0.3, "body": 0.7})


## The sun (or the moon) standing at `at`.
func _orb(root: Node3D, day: bool, at: Vector3, size: float, life: float, move := Callable()) -> void:
	Heaven.play(root, Heaven.sun() if day else Heaven.crescent(), 1, life, at.length() + size + 1.0, func(_i: int, t: float) -> Transform3D:
		var here: Vector3 = move.call(t) if move.is_valid() else at
		return Transform3D(Heaven.FACING * Basis(Vector3.BACK, t * 1.4 if day else 0.35 + 0.15 * sin(t * 3.0)) * Basis.from_scale(Vector3.ONE * size * (1.15 if day else 1.0) * PropFx.pop(t, life, 0.14, 0.18)), here))


## Rays off a small sun.
func _rays(root: Node3D, at: Vector3, r: float, life: float, count := 8, delay := 0.0) -> void:
	var rays := []
	for i in count:
		var a := TAU * i / count
		var way: Vector3 = Heaven.FACING * Vector3(cos(a), sin(a), 0)
		rays.append([at + way * r * 0.35, way * r * (0.75 if i % 2 == 0 else 0.45), r * 0.22, delay])
	RayFx.light(root, SUN, rays, life, {"tip": 0.8, "taper": 0.7, "boil": 0.1})


func _twinkle(root: Node3D, at: Vector3, count: int, wide: float, size := 0.22, life := 0.7) -> void:
	Heaven.play(root, Heaven.star("DCE6FF", 1.4), count, life, at.length() + wide + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * RiseFx.odd(i * 3 + 1)
		var out := Vector3(cos(a), 0.7 * (RiseFx.odd(i * 5) - 0.3), sin(a)) * wide * (0.3 + 0.7 * RiseFx.odd(i * 7))
		return Transform3D(Heaven.FACING * Basis.from_scale(Vector3.ONE * size * (0.6 + 0.8 * RiseFx.odd(i * 11)) * PropFx.pop(t - 0.04 * (i % 5), life - 0.04 * (i % 5), 0.1, 0.25)), at + out))


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var on := Heaven.level(root)
	match rec.key:
		"equinox:Q":
			_pair(on, 0.8 * sc, 1.05 * sc, 0.3, Vector2(0.7, 1.15))
		"equinox:E":
			_rays(on, Vector3(-0.35, 0.9, 0) * sc, 1.0 * sc, 0.4)
			_twinkle(on, Vector3(0.45, 0.9, 0) * sc, 8, 0.7 * sc, 0.26 * sc, 0.55)
		"equinox:W":
			_pair(on, 1.05 * sc, 1.05 * sc, 0.45, Vector2(1.5, 1.0))
			_orb(on, true, Vector3.ZERO, 0.6 * sc, 0.5, func(t: float) -> Vector3: return Vector3(-lerpf(2.0, 0.95, smoothstep(0.0, 0.2, t)), 1.3, 0) * sc)
			_orb(on, false, Vector3.ZERO, 0.6 * sc, 0.5, func(t: float) -> Vector3: return Vector3(lerpf(2.0, 0.95, smoothstep(0.0, 0.2, t)), 1.3, 0) * sc)
		"equinox:R":
			# The scales bring the sun and moon themselves (dress).
			_pair(on, 0.9 * sc, 1.5 * sc, 0.6, Vector2(0.5, 1.3))
			_rays(on, Vector3(0, 1.2, -0.3) * sc, 2.1 * sc, 0.5, 12, 0.05)
			_twinkle(on, Vector3(0, 1.6, 0) * sc, 12, 1.5 * sc, 0.3 * sc, 1.0)
		_:
			# Equal Measure: the sun goes down as the moon comes up, and back.
			var tip := func(t: float) -> float: return 0.5 * sin(minf(t * 7.0, PI)) * sc
			_orb(on, true, Vector3.ZERO, 0.5 * sc, 0.95, func(t: float) -> Vector3: return Vector3(-0.6, 2.55, 0) * sc + Vector3(0, tip.call(t), 0))
			_orb(on, false, Vector3.ZERO, 0.5 * sc, 0.95, func(t: float) -> Vector3: return Vector3(0.6, 2.55, 0) * sc - Vector3(0, tip.call(t), 0))


## Parry: sun and moon go round and round until a hit is caught.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.key != "equinox:W" or not AbilityFx._ok(u):
		return
	SkinKit.painting = null
	var last := maxf(float(ev.get("dur", 1.5)), 0.4)
	var held := AbilityFx.attach_root(u, last + 0.3)
	if held == null:
		return
	var sc: float = AbilityFx._scale(u)
	var guard := Guard.new()
	guard.unit = u
	guard.position = Vector3(0, 1.05 * sc, 0)
	held.add_child(guard)
	var tall := Basis(Vector3.BACK, PI / 2.0)
	for i in 2:
		SlashFx.cut(guard, SUN if i == 0 else MOON, 2.5, [[Transform3D(Basis(Vector3.UP, PI * i) * tall * Basis.from_scale(Vector3.ONE * 1.02 * sc), Vector3.ZERO), 0.0, 1.0 if i == 0 else -1.0]], last * 2.0, {"swell": Vector2.ONE, "sweep": 0.06, "body": 0.8})
		Heaven.play(guard, Heaven.sun() if i == 0 else Heaven.crescent(), 1, last + 0.3, 2.0 * sc, func(_i: int, t: float) -> Transform3D:
			# Turned back against the guard, so that it always shows its face.
			return Transform3D(Basis(Vector3.UP, -guard.rotation.y) * Heaven.FACING * Basis.from_scale(Vector3.ONE * 0.62 * sc * PropFx.pop(t, last + 0.3, 0.14, 0.15)), Vector3(0, 0.25 * sc, (1.12 if i == 0 else -1.12) * sc)))


## Balance Cut: a stroke of gold with the sun's rays in it, and one of silver
## back across it that leaves its stars hanging.
func cone(strike, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var reach: float = strike.length
	var wide := deg_to_rad(float(strike.angle)) * 1.08
	SlashFx.cut(root, SUN, wide, [[SlashFx.at(0.85, reach, 0.0, 0.28), 0.0, 1.0]], 0.42, {"swell": Vector2(0.85, 1.0), "body": 0.8})
	SlashFx.cut(root, MOON, wide, [[SlashFx.at(0.85, reach, 0.0, -0.28), 0.10, -1.0]], 0.46, {"swell": Vector2(0.85, 1.0), "body": 0.8})
	var rays := []
	for i in 7:
		var a := wide * (i / 6.0 - 0.5) * 0.92
		rays.append([Vector3(sin(a), 0, cos(a)) * reach * 0.25 + Vector3(0, 0.5, 0), Vector3(sin(a), 0, cos(a)) * reach * (0.66 if i % 2 == 0 else 0.5), 0.3, 0.012 * i])
	RayFx.light(root, SUN, rays, 0.36, {"tip": 0.8, "taper": 0.6, "boil": 0.1})
	Heaven.play(root, Heaven.star("DCE6FF", 1.4), 12, 0.95, reach + 2.0, func(i: int, t: float) -> Transform3D:
		var a := wide * (0.5 - (i + 0.5) / 12.0)
		var from := 0.12 + 0.012 * i
		var r := reach * (0.94 - 0.4 * RiseFx.odd(i * 5))
		return Transform3D(Basis(Vector3.UP, -root.global_rotation.y) * Heaven.FACING * Basis.from_scale(Vector3.ONE * (0.24 + 0.22 * RiseFx.odd(i * 3)) * PropFx.pop(t - from, 0.95 - from, 0.08, 0.35)), Vector3(sin(a) * r, 0.7 + 0.5 * RiseFx.odd(i * 9), cos(a) * r)))
	return true


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.cue != "healed":
		return rec.key == "equinox:W"
	SkinKit.painting = null
	for i in 2:
		StrandFx.up(root, StrandFx.helix(0.8, 0.5), SUN if i == 0 else MOON, [[Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.6, 1.7, 0.6) * sc), Vector3(0, 0.1, 0)), 0.0, 0.3]], 0.6, {"spin": 5.0})
	_twinkle(root, Vector3(0, 1.4 * sc, 0), 5, 0.7 * sc, 0.2 * sc, 0.6)
	return true


## Step: a ribbon of daylight and one of night, with small suns and stars left
## along either side.
func dash(u, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var f := AbilityFx.Follow.new()
	f.target = u
	f.offset = Vector3(0, 0.95, 0)
	f.until_not_dashing = true
	f.face_motion = true
	f.max_time = 1.5
	f.linger = 0.7
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return true
	var seen := Seen.new()
	seen.unit = u
	f.add_child(seen)
	for i in 2:
		var trail := Ribbon.new()
		trail.lead = f
		trail.side = -1.0 if i == 0 else 1.0
		trail.colors = SUN if i == 0 else MOON
		AbilityFx.spawn_into_world(trail, Vector3.ZERO)
	TrackFx.dash(u, 0.6, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * 0.55
		for s in 2:
			Heaven.play(root, Heaven.sun() if s == 0 else Heaven.star("DCE6FF", 1.4), 1, 0.75, 3.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Heaven.FACING * Basis(Vector3.BACK, t * 2.0 + n) * Basis.from_scale(Vector3.ONE * (0.34 if s == 0 else 0.4) * PropFx.pop(t, 0.75, 0.1, 0.35)), (-side if s == 0 else side) + Vector3(0, 0.5 + 0.5 * RiseFx.odd(n + s * 7) + t * 0.4, 0))))
	return true


## A parried blow: day and night cross on it and ring.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key != "equinox:W":
		return
	SkinKit.painting = null
	SlashFx.cut(root, SUN, 2.8, [[SlashFx.at(0.1, 1.5 * sc, 0.4, 0.75), 0.0, 1.0]], 0.4, {"swell": Vector2(0.6, 1.1), "body": 0.8})
	SlashFx.cut(root, MOON, 2.8, [[SlashFx.at(0.1, 1.5 * sc, 0.4, -0.75), 0.04, -1.0]], 0.44, {"swell": Vector2(0.6, 1.1), "body": 0.8})
	_rays(root, Vector3.ZERO, 1.6 * sc, 0.35, 10)
	Heaven.throw(root, Heaven.star("DCE6FF", 1.4), 9, Vector3.ZERO, 3.0, 3.0, 0.28, 0.7, -0.95 * sc)


## Even Scales: the sun sits in one pan and the moon in the other.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.key != "equinox:R" or thing.get("caster") == null or thing.get("target") == null:
		return false
	SkinKit.painting = null
	var scales := Weighed.new()
	scales.thing = thing
	scales.shapes = [Heaven.sun(), Heaven.crescent()]
	root.add_child(scales)
	return true


## The balance, drawn in gold on one side and silver on the other.
class Weighed extends "res://visuals/fx_kits/equinox.gd".Scales:
	var shapes: Array = []
	var _orbs: Array[Node3D] = []

	func _ready() -> void:
		super()
		for i in 2:
			for s in [_arms[i]] + _pans[i].get_children():
				var c: Array = SUN if i == 0 else MOON
				for k in 3:
					s.mat.set_shader_parameter(["deep", "mid", "hot"][k], Color(c[k]))
			var orb := Node3D.new()
			add_child(orb)
			_orbs.append(orb)
			Heaven.play(orb, shapes[i], 1, 600.0, 2.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0.77, -0.64), Vector3(0, 0.64, 0.77)) * Basis(Vector3.BACK, t * 0.8 if i == 0 else 0.35 + 0.15 * sin(t * 2.0)) * Basis.from_scale(Vector3.ONE * 0.95 * minf(t * 4.0, 1.0)), Vector3.ZERO))

	func _process(delta: float) -> void:
		super(delta)
		for i in _orbs.size():
			var pan: Transform3D = _pans[i].transform
			_orbs[i].position = pan.origin + pan.basis.y + Vector3(0, 0.25, 0)


## Basic attack: a stroke of the sun's and one of the moon's, crossed.
func swung(pivot: Node3D, _rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var reach := clampf(gap - 0.1, 1.0, 1.9)
	SlashFx.cut(pivot, SUN, 1.7, [[SlashFx.at(0.0, reach, 0.0, 0.4), 0.0, 1.0]], 0.26, {"swell": Vector2(0.85, 1.0), "body": 0.7})
	SlashFx.cut(pivot, MOON, 1.7, [[SlashFx.at(0.0, reach, 0.0, -0.4), 0.05, -1.0]], 0.28, {"swell": Vector2(0.85, 1.0), "body": 0.7})
	_rays(pivot, Vector3(-0.15, 0, reach), 0.6, 0.26, 6)
	_twinkle(pivot, Vector3(0.2, 0, reach), 4, 0.45, 0.2, 0.4)
	return true


# ----------------------------------------------------- recall and death

## The sun and moon that met over their head part again: one sets, the other
## rises, and both are gone.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var on := Heaven.level(root)
	for s in [-1.0, 1.0]:
		var day: bool = s < 0.0
		var life := 1.25
		Heaven.play(on, Heaven.sun() if day else Heaven.crescent(), 1, life, 6.0 * sc, func(_i: int, t: float) -> Transform3D:
			var way := smoothstep(0.05, 1.1, t)
			var at := Vector3(s * (0.22 + 0.6 * sin(way * PI * 0.5)), 3.2 - 3.3 * way * way if day else 3.2 + 0.5 * way, -0.05)
			return Transform3D(Heaven.FACING * Basis(Vector3.BACK, -t * 0.9 if day else 0.35) * Basis.from_scale(Vector3.ONE * 0.62 * sc * minf(1.0, (life - t) / 0.35)), at * sc))
	_rays(on, Vector3(0, 3.2, 0) * sc, 1.1 * sc, 0.35, 8)
	_twinkle(on, Vector3(0.55, 3.0, 0) * sc, 9, 0.9 * sc, 0.22 * sc, 1.3)
	StrandFx.up(on, StrandFx.hoop(), SUN, [[Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, 0.12, 0)), 0.75, 0.2]], 0.5, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	return true


## The two halves have fallen. The daylight goes out of one side low and warm,
## and the other side's stars go up.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var on := Heaven.level(root)
	# The body lies in view until 1.75 s: what follows it starts just before.
	MomentKit.later(root, 1.55, func() -> void:
		SlashFx.cut(on, SUN, 2.6, [[Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.25 * sc), Vector3(0, 0.15, 0)), 0.0, 1.0]], 0.7, {"swell": Vector2(0.4, 1.0), "sweep": 0.25, "body": 0.6})
		SlashFx.cut(on, MOON, 2.6, [[Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.25 * sc), Vector3(0, 0.15, 0)), 0.12, 1.0]], 0.8, {"swell": Vector2(0.4, 1.0), "sweep": 0.25, "body": 0.6})
		Heaven.play(on, Heaven.star("DCE6FF", 1.4), 9, 1.3, 4.0 * sc, func(i: int, t: float) -> Transform3D:
			var up := t - 0.05 * i
			var a := TAU * RiseFx.odd(i * 3 + 1)
			return Transform3D(Heaven.FACING * Basis.from_scale(Vector3.ONE * sc * (0.18 + 0.16 * RiseFx.odd(i * 7)) * PropFx.pop(up, 0.85, 0.12, 0.4)), Vector3(cos(a) * 0.7, 0.2 + 1.5 * maxf(up, 0.0), sin(a) * 0.5) * sc)))
	return true
