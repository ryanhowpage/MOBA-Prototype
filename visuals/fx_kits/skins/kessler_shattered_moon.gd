extends "res://visuals/fx_kits/kessler.gd"
## Shattered Moon (Kessler): her scrap is pale moon rock with cold light in the
## cracks. A piece of the moon falls on the spot, a crescent cuts the air where
## things strike, broken crust closes round an ally like a small moon, and the
## last ability throws the moon itself. Presentation only.

const Snow := preload("res://visuals/fx_kits/skins/stone_snow.gd")
const COLD := ["2A4E9A", "8AB8FF", "F4F8FF"]
const PALE := Color("C6CCDC")
const LIT := Color("F4F7FF")
const SHADE := Color("7E88A4")
const SILVER := [Color("6A7492"), Color("DDE4F4")]


static func _rocks(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, BeltFx.rock(), PALE, Color(COLD[1]), count, at, {"size": 0.28, "out": 3.0, "up": 4.0, "life": 0.8, "heat": 0.35, "metal": 0.0, "rough": 0.85}.merged(opts, true))


func _fling(root: Node3D, count: int, at: Vector3, opts: Dictionary) -> void:
	SkinKit.painting = null
	_rocks(root, count, at, opts)


func _hoop(root: Node3D, up: float, r: float, life: float, width: float, swell := Vector2(0.25, 1.0)) -> void:
	StrandFx.up(root, StrandFx.hoop(), COLD, [[_flat(r, up), 0.0, width]], life, {"swell": swell, "taper": 0.0})


static func _belt(root: Node3D, count: int, r: float, life: float, opts := {}) -> void:
	BeltFx.ring(root, BeltFx.rock(), PALE, Color(COLD[1]), count, r, life, {"glow": 0.5, "metal": 0.0}.merged(opts, true))


## The crescent standing over a spot, rolling as it wanes.
static func _crescent(root: Node3D, at: Vector3, size: float, life: float, spin := 1.4, delay := 0.0) -> void:
	PropFx.play(root, Snow.crescent(), 1, life, at.length() + size * 1.5, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / life, 0.0, 1.0)
		var big := maxf(PropFx.pop(t - delay, life - delay, 0.16, 0.25) * size, 0.001)
		# It thins as it goes, the way a moon does.
		return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, 0.7 + spin * t) * Basis.from_scale(Vector3(big, big, big * (1.2 - 0.8 * k))), at))


## A ring of cold light lying on the deck with silver dust rolling out of it.
static func _dust(root: Node3D, count: int, r: float, size: float, out: float, delay := 0.0) -> void:
	PuffFx.burst(root, SILVER[0], SILVER[1], PuffFx.ring(count, r, size, out, 0.6, delay), 0.8, 0.42, {"glow": 0.15})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"crater":
			_rocks(root, 7, Vector3(0, 0.9 * sc, 0), {"out": 2.0, "up": 5.0})
			_crescent(root, Vector3(0, 2.5, -0.3) * sc, 0.5 * sc, 0.65, 3.0)
		"debris_belt":
			_belt(root, 9, 0.95 * sc, 0.8, {"speed": 8.0, "from": 0.5, "to": 1.6, "size": 0.32, "high_at": 0.5})
			_hoop(root, 0.3 * sc, 1.3 * sc, 0.5, 0.3)
		"clear_orbit":
			_hoop(root, 1.1 * sc, 1.2 * sc, 0.4, 0.3)
			_dust(root, 7, 0.6 * sc, 0.6 * sc, 1.8)
		"chain":
			# Every loose piece comes to her, and for a moment the moon is whole.
			_belt(root, 18, 1.35 * sc, 0.95, {"speed": 9.0, "from": 2.4, "to": 0.4, "size": 0.38, "high_at": 1.5, "rough_y": 0.8, "tilt": 0.3, "glow": 0.8})
			PropFx.play(root, Snow.moon(), 1, 0.9, 6.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.UP, t * 5.0) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, 0.9, 0.3, 0.2) * 1.15 * sc, 0.001)), Vector3(0, 3.0, 0) * sc))
			_hoop(root, 0.2, 2.1 * sc, 0.5, 0.45)
			_hoop(root, 3.0 * sc, 1.4 * sc, 0.6, 0.3)
			_dust(root, 12, 0.8 * sc, 0.9 * sc, 3.6)
		_:
			# Cascade: one more piece finds its way back.
			_belt(root, 3, 0.95 * sc, 0.85, {"speed": 7.0, "from": 2.6, "to": 0.7, "open": 0.35, "size": 0.32, "high_at": 1.15 * sc, "glow": 0.9})
			_crescent(root, Vector3(0, 2.4, -0.2) * sc, 0.42 * sc, 0.8, 2.0)


## A quarter of the moon falls on the spot, cold light streaming off it.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var secs := maxf(area.delay, 0.05)
	var from := Vector3(-1.5, 6.6, -2.4)
	var size: float = clampf(area.radius * 0.62, 1.1, 1.7)
	PropFx.play(tel, Snow.moon(), 1, secs + 0.03, 9.0, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / secs, 0.0, 1.0)
		var at := from.lerp(Vector3(0, 0.3, 0), 1.0 - cos(k * PI * 0.5))
		return Transform3D(Basis(Vector3(1, 0.4, 0.2).normalized(), t * 6.0) * Basis.from_scale(Vector3.ONE * size * lerpf(0.55, 1.0, k)), at))
	var tail := Node3D.new()
	tel.add_child(tail)
	tail.position = from
	var back := from.normalized()
	RayFx.light(tail, COLD, [[Vector3.ZERO, back * 3.6, 1.0, 0.0], [back.cross(Vector3.UP) * 0.3, back * 2.6, 0.5, 0.0]], 60.0, {"flow": 9.0, "tip": 0.9, "taper": 0.7, "foot": 0.05})
	var tw := tail.create_tween()
	tw.tween_property(tail, "position", Vector3(0, 0.3, 0), secs).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)


## It breaks open: moon rock everywhere, crust standing round a bright crater,
## and a crescent of light where the edge went by.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	_rocks(root, 24, Vector3(0, 0.5, 0), {"out": r * 3.0, "up": 5.5, "size": 0.42, "life": 0.95, "heat": 0.6})
	RiseFx.up(root, RiseFx.crag(), SHADE, LIT, RiseFx.ring(9, r * 0.56, Vector3(0.6, 0.8, 0.5), 0.75, 0.0, 0.6), 0.95, 0.15)
	RiseFx.up(root, RiseFx.boulder(), SHADE, PALE, RiseFx.ring(11, r * 0.84, Vector3(0.42, 0.34, 0.42), 0.3, 0.04, 0.6), 0.85, 0.1)
	StrokeFx.sweep(root, COLD, 3.6, 0.36, [[StrokeFx.at(Vector3(0, 0.35, 0), r * 0.94), 0.0]], 0.5)
	RayFx.light(root, COLD, [RayFx.column(Vector3.ZERO, r * 0.5, 2.6)], 0.4, {"flow": 5.0, "tip": 0.9, "taper": 0.5, "floor": r * 0.6})
	_dust(root, 13, r * 0.45, r * 0.5, 4.0, 0.03)
	_hoop(root, 0.2, r * 0.95, 0.45, 0.36)


## Scrap Field: moon rocks circle in two rings, the crescent rolls over them,
## and dust hangs where they have been.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var r: float = field.ability.radius
	var secs := maxf(field.ability.delay + field.ability.duration, 0.5)
	_belt(zone, 16, r * 0.8, secs, {"speed": 1.5, "from": 0.3, "open": 0.45, "size": 0.46, "high_at": 0.65, "rough_y": 0.4, "rough_r": r * 0.13})
	_belt(zone, 9, r * 0.48, secs, {"speed": -2.1, "from": 0.3, "open": 0.45, "size": 0.3, "high_at": 0.5, "rough_y": 0.3, "turn": 1.0})
	PropFx.play(zone, Snow.moon(), 3, secs, r + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / 3.0 - t * 1.5
		var big := maxf(PropFx.pop(t, secs, 0.4, 0.3) * (0.66 - 0.12 * i), 0.001)
		return Transform3D(Basis(Vector3.UP, t * 1.6 + i) * Basis.from_scale(Vector3.ONE * big), Vector3(cos(a) * r * 0.66, 0.85 + 0.1 * sin(t * 2.0 + i), sin(a) * r * 0.66)))
	StrandFx.up(zone, StrandFx.hoop(), COLD, [[_flat(r * 0.8, 0.45), 0.0, 0.2], [_flat(r * 0.48, 0.35), 0.0, 0.16]], secs, {"spin": 1.5, "beads": 4.0, "bead_speed": 0.6, "taper": 0.0, "swell": Vector2(0.8, 1.0), "strength": 0.65})


## Clear Orbit: broken crust closes round the ally, pieces of one small moon.
func help(_root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	if rec.ground != "clear_orbit":
		return false
	var kit = src.get("abilities") if AbilityFx._ok(src) else null
	var secs := clampf(kit.E.duration, 0.8, 4.0) if kit is Dictionary and kit.get("E") != null else 2.5
	var on := AbilityFx.attach_root(u, secs + 0.2)
	if on == null:
		return true
	PropFx.play(on, _crust(), 10, secs, 3.0 * sc, func(i: int, t: float) -> Transform3D:
		var row := i % 2
		var a := TAU * i / 10.0 + t * 0.7
		var far := lerpf(2.6, 1.0, smoothstep(0.0, 0.3, t - 0.015 * i)) * sc
		var out := Vector3(sin(a), 0, cos(a))
		var tilt := 0.42 if row == 0 else -0.42
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -tilt) * Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, secs, 0.12, 0.2) * 0.62 * sc, 0.001)), out * far * (0.98 - 0.1 * absf(tilt)) + Vector3(0, (1.42 if row == 0 else 0.62) * sc, 0)))
	_belt(on, 8, 1.25 * sc, secs, {"speed": -2.0, "from": 2.6, "open": 0.5, "size": 0.2 * sc, "high_at": 1.0 * sc, "rough_y": 0.3, "tilt": -0.3})
	StrandFx.up(on, StrandFx.hoop(), COLD, [[Transform3D(Basis(Vector3(1, 0, 0.5).normalized(), 0.3) * Basis.from_scale(Vector3.ONE * 1.12 * sc), Vector3(0, 1.02 * sc, 0)), 0.1, 0.24]], secs, {"beads": 3.0, "bead_speed": 1.0, "taper": 0.0, "strength": 0.7})
	if u != src and AbilityFx._ok(src):
		StrandFx.cord(src, u, 0.6, COLD, [], 0.36)
	return true


## A piece of the moon's crust, cratered outside and lit cold along its broken
## edge, facing +Z.
static func _crust() -> ArrayMesh:
	return PropFx.made("ss_crust", func(st: SurfaceTool) -> void:
		var out := PackedVector2Array([Vector2(-0.5, -0.34), Vector2(-0.12, -0.5), Vector2(0.4, -0.42), Vector2(0.52, 0.02), Vector2(0.3, 0.46), Vector2(-0.14, 0.38), Vector2(-0.46, 0.5), Vector2(-0.4, 0.08)])
		PropFx.sheet(st, out, 0.12, PropFx.paint("DEE3F0", 0.1), Vector3.ZERO, PropFx.paint("86B6FF", 0.9))
		PropFx.sheet(st, PropFx.round_(0.17, 12, Vector2(0.14, 0.02)), 0.17, PropFx.paint("FBFCFF", 0.15))
		PropFx.sheet(st, PropFx.round_(0.125, 12, Vector2(0.14, 0.02)), 0.18, PropFx.paint("97A2C0", 0.05))
		PropFx.sheet(st, PropFx.round_(0.08, 10, Vector2(-0.24, -0.2)), 0.17, PropFx.paint("97A2C0", 0.05)))


## Kessler Syndrome's shot is the moon, coming apart as it goes round.
func dress(thing, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	if not thing is SignalHop:
		return false
	var w := Wreck.new()
	w.hop = thing
	w.hulk = Node3D.new()
	w.add_child(w.hulk)
	PropFx.play(w.hulk, Snow.moon(), 1, 60.0, 2.0, func(_i: int, t: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3.ONE * maxf(PropFx.pop(t, 60.0, 0.12) * 1.0, 0.001)), Vector3.ZERO))
	w.tail = Node3D.new()
	w.add_child(w.tail)
	RayFx.light(w.tail, COLD, [[Vector3.ZERO, Vector3(0, 0, 3.0), 1.0, 0.0], [Vector3(0.2, 0.1, 0), Vector3(0, 0, 2.0), 0.5, 0.0]], 60.0, {"flow": 9.0, "tip": 0.9, "taper": 0.7, "foot": 0.05})
	var belt := Node3D.new()
	belt.position.y = -0.2
	w.add_child(belt)
	_belt(belt, 9, 0.85, 60.0, {"speed": 7.0, "from": 0.4, "open": 0.12, "size": 0.26, "high_at": 0.2, "rough_y": 0.5, "tilt": 0.4, "glow": 0.7})
	root.add_child(w)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	match rec.ground:
		"chain":
			_rocks(root, 16, Vector3.ZERO, {"out": 4.2, "up": 5.5, "size": 0.34, "life": 0.9, "heat": 0.6, "deck": -0.95 * sc})
			StrokeFx.sweep(root, COLD, 3.4, 0.42, [[StrokeFx.across(Vector3(0, 0, 0.2), 1.3 * sc, 0.6), 0.0], [StrokeFx.across(Vector3(0, 0, 0.2), 1.1 * sc, -0.8, true), 0.05]], 0.4)
			_dust(root, 8, 0.35, 0.8, 3.0)
		"crater":
			_rocks(root, 6, Vector3.ZERO, {"out": 2.5, "up": 3.5, "size": 0.22, "life": 0.6, "deck": -0.95 * sc})
			StrokeFx.sweep(root, COLD, 2.8, 0.34, [[StrokeFx.across(Vector3(0, 0, 0.2), 0.95 * sc, 0.5), 0.0]], 0.32)


## Basic attack: a small crescent, spinning.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	PropFx.play(node, Snow.crescent(), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.35) * Basis(Vector3.BACK, t * 17.0) * Basis.from_scale(Vector3(0.36, 0.36, 0.5)), Vector3(0, 0, -0.1)))
	PropFx.play(node, Snow.moon(), 2, HandShots.FLIGHT, 1.0, func(i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, t * 9.0) * Basis.from_scale(Vector3.ONE * (0.15 - 0.04 * i)), Vector3(0.14 - 0.28 * i, 0.05, -0.42 - 0.16 * i)))
	HandShots.streak(node, COLD, 1.0, 0.24)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, COLD, 0.24, 0.24, 0.0)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	_rocks(root, 7, Vector3.ZERO, {"size": 0.16, "out": 3.0, "up": 2.6, "life": 0.55})
	StrokeFx.sweep(root, COLD, 2.6, 0.34, [[StrokeFx.across(Vector3(0, 0, -0.1), 0.6, 0.7), 0.0]], 0.26)


## The moon has set: dust and small stones settle, and one thin crescent fades
## over the place.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_dust(root, 14, 0.7 * sc, 0.9 * sc, 1.8)
	_hoop(root, 0.12, 1.8 * sc, 0.9, 0.24)
	_belt(root, 10, 1.1 * sc, 1.4, {"speed": 1.4, "from": 0.8, "to": 1.4, "size": 0.2, "high_at": 0.6, "rough_y": 0.5})
	# One whole moon hangs where she was, and sets.
	PropFx.play(root, Snow.moon(), 1, 1.5, 4.0 * sc, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / 1.5, 0.0, 1.0)
		var big := (1.25 + 0.35 * sin(minf(t / 0.3, 1.0) * PI * 0.5)) * sc
		return Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.UP, 0.5 * t) * Basis.from_scale(Vector3.ONE * big), Vector3(0, (1.15 - 2.6 * k * k * k) * sc, 0)))
	return true


## The stones she leaves drift off with her: silver dust, and the light in the
## cracks going out.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_rocks(root, 8, Vector3(0, 1.4 * sc, -0.2), {"out": 2.2, "up": 2.4, "size": 0.2, "life": 0.9})
	_dust(root, 9, 0.6 * sc, 0.8 * sc, 1.6, 0.6)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		_dust(root, 14, 0.6 * sc, 1.0 * sc, 1.8)
		_belt(root, 12, 1.0 * sc, 1.35, {"speed": 0.7, "from": 0.6, "to": 2.0, "size": 0.24, "high_at": 0.7, "rough_y": 0.6})
		_hoop(root, 0.12, 1.7 * sc, 0.8, 0.22))
	return true
