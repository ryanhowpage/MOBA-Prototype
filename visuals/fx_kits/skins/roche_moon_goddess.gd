extends "res://visuals/fx_kits/roche.gd"
## Moon Goddess: silver silk and two circling moons. A crescent does the
## cutting, the full moon does the pulling, and the tides come when called.

const Heaven := preload("res://visuals/fx_kits/skins/heaven.gd")
const SILVER := ["5A6FC0", "C9D6FF", "FFFFFF"]
const SILK := ["7F78D0", "EAE4FF", "FFFFFF"]
const WATER := ["3E55B8", "B4C8FF", "FFFFFF"]


# ------------------------------------------------------------------ pieces

## Little moons where the broken one's rock would be.
func _rocks(root: Node3D, count: int, r: float, life: float, opts: Dictionary) -> BeltFx.Ring:
	return BeltFx.ring(root, Heaven.moon(), Color("E6EBFF"), Color(SILVER[1]), maxi(2, count / 3), r, life, {"metal": 0.0, "rough": 0.8, "glow": 0.5}.merged(opts, true).merged({"size": float(opts.get("size", 0.2)) * 1.25}, true))


## Her two moons, going round whoever stands at `root`.
func _moons(root: Node3D, r: float, high: float, size: float, life: float, rate := 4.0) -> void:
	Heaven.circle(root, Heaven.moon(), 2, r, high, size, life, rate, {"rough": 0.8})
	StrandFx.up(root, StrandFx.arc(2.0), SILVER, [[Transform3D(Basis(Vector3.UP, -2.0) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, high, 0)), 0.0, size * 0.7], [Transform3D(Basis(Vector3.UP, PI - 2.0) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, high, 0)), 0.0, size * 0.7]], life, {"spin": rate})


## Lengths of silk that wind up round somebody.
func _silk(root: Node3D, r: float, tall: float, life: float, count := 2, wide := 0.62, look := {}) -> void:
	var rows := []
	for i in count:
		rows.append([_tall(r, tall, TAU * i / count), 0.05 * i, wide * (1.0 - 0.15 * (i % 2))])
	StrandFx.up(root, StrandFx.helix(0.9, 0.8), SILK, rows, life, {"spin": 2.6, "draw_time": 0.3, "wriggle": 0.05}.merged(look, true))


## A crescent at `at`: `turned` and `size`, moved by `more`(t) when given.
func _crescent(root: Node3D, at: Vector3, size: float, life: float, spin := 0.0, tilt := 0.0) -> void:
	Heaven.play(root, Heaven.crescent(), 1, life, at.length() + size, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Heaven.FACING * Basis(Vector3.BACK, tilt + spin * t) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t, life, 0.12, 0.2)), at))


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var on := Heaven.level(root)
	match rec.key:
		"roche:Q":
			_crescent(on, Vector3(0, 2.5, -0.2) * sc, 1.5 * sc, 0.5, -9.0, 2.0)
			SlashFx.cut(root, SILVER, 2.4, [[SlashFx.at(1.0 * sc, 1.5 * sc, 0.0, 0.2), 0.05, 1.0]], 0.4, {"swell": Vector2(0.7, 1.1), "body": 0.8})
		"roche:W":
			_crescent(on, Vector3(0, 1.1, -0.75) * sc, 2.6 * sc, 0.8, 0.6, PI / 2.0 - 0.3)
			_silk(on, 0.85 * sc, 1.9 * sc, 0.8)
		"roche:E":
			_silk(on, 1.5 * sc, 1.2 * sc, 0.6, 3, 0.5, {"swell": Vector2(1.2, 0.4), "spin": 7.0})
			_moons(on, 0.9 * sc, 1.5 * sc, 0.34 * sc, 0.6, 8.0)
		"roche:R":
			_moonrise(on, sc, 2.0, 1.1)
			_moons(on, 1.4 * sc, 1.2 * sc, 0.5 * sc, 1.1, 5.0)
			_silk(on, 1.0 * sc, 2.6 * sc, 0.9, 3)
		_:
			_moons(on, 0.85 * sc, 1.7 * sc, 0.28 * sc, 0.6, 6.0)


## The full moon comes up behind her.
func _moonrise(on: Node3D, sc: float, size: float, life: float) -> void:
	var at := Vector3(0, 2.7, -1.0) * sc
	Heaven.play(on, Heaven.moon(), 1, life, 6.0 * sc, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, t * 0.5) * Basis.from_scale(Vector3.ONE * size * sc * PropFx.pop(t, life, 0.25, 0.25)), at - Vector3(0, 1.4 * sc * pow(1.0 - minf(t * 3.0, 1.0), 2.0), 0)), {"rough": 0.8})
	StrandFx.up(on, StrandFx.hoop(), SILVER, [[StrandFx.facing(at, size * sc * 0.62) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), 0.1, 0.2]], life - 0.1, {"taper": 0.0, "swell": Vector2(0.7, 1.0)})


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	if rec.key == "roche:R":
		TideFx.wave(root, WATER, 0.4 * sc, 1.3 * sc, 0.8 * sc, 0.6)
		_moons(root, 0.95 * sc, 1.3 * sc, 0.3 * sc, 0.8, 6.0)
		return true
	if rec.key != "roche:W":
		return false
	TideFx.wave(root, WATER, 2.4 * sc, 0.95 * sc, 1.0 * sc, 0.75, {"curl": 0.9, "swirl": 1.5, "thick": 0.6})
	var kit = src.get("abilities") if AbilityFx._ok(src) else null
	var secs := clampf(kit.W.duration, 0.8, 4.0) if kit is Dictionary and kit.get("W") != null else 2.5
	var over := AbilityFx.attach_root(u, secs + 0.2)
	if over != null:
		_silk(over, 0.95 * sc, 1.9 * sc, secs, 2, 0.6, {"spin": 2.0, "strength": 0.9})
		_moons(over, 1.1 * sc, 1.0 * sc, 0.34 * sc, secs, 2.4)
		_crescent(Heaven.level(over), Vector3(0, 2.5, -0.3) * sc, 0.8 * sc, minf(secs, 1.4), 0.4, PI / 2.0 - 0.3)
	if u != src and AbilityFx._ok(src):
		StrandFx.cord(src, u, 0.6, SILK, [], 0.5)
	return true


## A crescent moon, turning flat over the deck, with silk drawn out behind it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	Heaven.play(node, Heaven.crescent("F0F4FF", 1.1), 1, 60.0, 4.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.3) * Heaven.FLAT * Basis(Vector3.BACK, -t * 14.0) * Basis.from_scale(Vector3.ONE * w * 2.7), Vector3(0, 0.1, 0)))
	node.add_child(AbilityFx.sprite(Color(SILVER[1], 0.5), w * 3.2, "dot", Vector3.ZERO))
	var back := Basis(Vector3.RIGHT, -PI / 2.0)
	StrandFx.up(node, StrandFx.helix(1.4, 1.4), SILK, [[Transform3D(back * Basis.from_scale(Vector3(w * 0.7, w * 4.4, w * 0.7)), Vector3.ZERO), 0.0, w * 0.7], [Transform3D(back * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(w * 0.7, w * 4.4, w * 0.7)), Vector3.ZERO), 0.0, w * 0.55]], 60.0, {"spin": 9.0})
	TrackFx.shot(node, 1.0, func(root: Node3D, way: Vector3, n: int) -> void:
		var turn := Basis(Vector3.UP, atan2(way.x, way.z))
		var arcs := []
		for s in [-1.0, 1.0]:
			arcs.append([Transform3D(turn * Basis(Vector3.UP, -PI / 2.0 * s - 0.6) * Basis.from_scale(Vector3(0.75, 1, 0.75)), Vector3(0, 0.1, 0)), 0.0, 0.3])
		StrandFx.up(root, StrandFx.arc(1.2), WATER, arcs, 0.6, {"swell": Vector2(0.5, 1.15), "wisp": 0.3})
		if n % 2 == 0:
			AbilityFx.particles(root, {"tex": "star", "col": Color(1.5, 1.6, 2.1), "pos": Vector3(0, 0.4, 0), "once": true, "amount": 5, "life": 0.6, "spread": 180.0, "gravity": Vector3(0, -1, 0), "size": 0.14, "sphere": 0.35, "speed": 0.5}))


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key != "roche:Q":
		return
	SkinKit.painting = null
	Heaven.throw(root, Heaven.crescent(), 9, Vector3.ZERO, 3.0, 3.6, 0.36, 0.8, -0.95 * sc)
	SlashFx.cut(root, SILVER, 3.0, [[SlashFx.at(0.1, 1.5 * sc, 0.4, 0.6), 0.0, 1.0]], 0.4, {"swell": Vector2(0.5, 1.1)})
	StrandFx.up(root, StrandFx.hoop(), SILVER, [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3.ZERO), 0.0, 0.3]], 0.4, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	if rec.key == "passive:roche/shatter":
		return super(ev, u, target, root, rec)
	SkinKit.painting = null
	StrandFx.cord(u, target, 0.55, SILK, [], 0.36)
	_silk(root, 0.75 * sc, 1.8 * sc, 0.65, 2, 0.5, {"spin": 4.0})
	_moons(root, 0.8 * sc, 1.9 * sc, 0.24 * sc, 0.6, 7.0)
	return true


## Roche Limit: the full moon hangs over the field, two more go round it, and
## the tide keeps running in under them.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var r: float = field.ability.radius
	var secs := maxf(field.ability.delay + field.ability.duration, 0.5)
	var on := Heaven.level(zone)
	TideFx.wave(zone, WATER, r * 0.95, 1.2, 1.5, 0.85, {"curl": 1.0, "swirl": 0.8})
	for i in int(secs / 1.6):
		MomentKit.later(zone, 1.3 + 1.6 * i, func() -> void:
			var was := SkinKit.painting
			SkinKit.painting = null
			TideFx.wave(zone, WATER, r * 0.9, 1.4, 0.55, 1.2, {"curl": 0.7, "swirl": 0.5, "thick": 0.5, "spray": false})
			SkinKit.painting = was)
	var at := Vector3(0, 3.1, -r * 0.55)
	Heaven.play(on, Heaven.moon(), 1, secs, r + 6.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, t * 0.25) * Basis.from_scale(Vector3.ONE * 1.9 * PropFx.pop(t, secs, 0.5, 0.4)), at - Vector3(0, 2.2 * pow(1.0 - minf(t * 2.0, 1.0), 2.0), 0)), {"rough": 0.8})
	StrandFx.up(on, StrandFx.hoop(), SILVER, [[StrandFx.facing(at, 1.2) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), 0.3, 0.18]], secs - 0.3, {"taper": 0.0, "beads": 2.0, "bead_speed": 0.4})
	RayFx.light(on, SILVER, [[at, Vector3(0, -3.0, r * 0.55), 1.8, 0.35]], secs, {"tip": 0.1, "taper": -1.1, "boil": 0.2, "power": 0.35, "flow": 1.0, "foot": 0.2})
	_moons(zone, r * 0.84, 0.8, 0.75, secs, 0.8)
	Heaven.circle(zone, Heaven.crescent(), 6, r * 0.7, 0.45, 0.4, secs, -0.5)
	StrandFx.up(zone, StrandFx.hoop(), SILK, [[_flat(r * 0.86, 0.35), 0.3, 0.4], [_flat(r * 0.8, 0.6), 0.4, 0.26]], secs - 0.3, {"taper": 0.0, "wriggle": 0.1, "wriggle_size": 1.2, "strength": 0.7})


## Basic attack: a thrown crescent.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	Heaven.play(node, Heaven.crescent("F0F4FF", 1.1), 1, HandShots.FLIGHT, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.4) * Heaven.FLAT * Basis(Vector3.BACK, -t * 18.0) * Basis.from_scale(Vector3.ONE * 0.52), Vector3(0, 0, 0.05)))
	HandShots.streak(node, SILVER, 1.1, 0.3)
	StrandFx.up(node, StrandFx.helix(1.3, 1.2), SILK, [[Transform3D(HandShots.BACK * Basis.from_scale(Vector3(0.16, 1.1, 0.16)), Vector3.ZERO), 0.0, 0.18]], HandShots.FLIGHT, {"spin": 10.0})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, SILVER, 0.34, 0.28)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	Heaven.throw(root, Heaven.crescent(), 5, Vector3.ZERO, 2.0, 2.4, 0.2, 0.5)
	HandShots.hoop(root, SILVER, 0.5, 0.3, 0.0, 0.16)
	HandShots.burst(root, SILVER, 6, 0.5, 0.12, 0.26, -0.6)


# ----------------------------------------------------- recall and death

## Both moons pass in front of her, and the moon sets.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var on := Heaven.level(root)
	Heaven.play(on, Heaven.moon(), 1, 1.3, 5.0 * sc, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis.from_scale(Vector3.ONE * 1.8 * sc * PropFx.pop(t, 1.3, 0.12, 0.3)), Vector3(0, 1.5 - 2.4 * smoothstep(0.25, 1.2, t), -0.4) * sc), {"rough": 0.8})
	_moons(on, 1.25 * sc, 1.1 * sc, 0.45 * sc, 1.0, 6.0)
	TideFx.wave(on, WATER, 0.5 * sc, 2.0 * sc, 0.5 * sc, 1.2, {"thick": 0.5})
	return true


## She fades to a thin crescent, then to nothing.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var on := Heaven.level(root)
	_silk(on, 0.9 * sc, 0.9 * sc, 1.2, 3, 0.3)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		Heaven.play(on, Heaven.crescent("F0F4FF", 1.2), 1, 1.5, 4.0 * sc, func(_i: int, t: float) -> Transform3D:
			var thin := 1.0 - smoothstep(0.3, 1.45, t)
			return Transform3D(Heaven.FACING * Basis(Vector3.BACK, 0.35) * Basis.from_scale(Vector3(maxf(thin, 0.02), 1.0, 1.0) * 1.5 * sc * PropFx.pop(t, 1.5, 0.15, 0.15)), Vector3(0, 1.1 + 0.35 * t, 0) * sc))
		AbilityFx.particles(on, {"tex": "star", "col": Color(1.4, 1.5, 2.0), "pos": Vector3(0, 1.0 * sc, 0), "once": true, "amount": 16, "life": 1.3, "spread": 180.0, "gravity": Vector3(0, 0.5, 0), "size": 0.15, "sphere": 0.7 * sc, "speed": 0.4}))
	return true
