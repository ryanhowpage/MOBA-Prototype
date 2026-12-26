extends "res://visuals/fx_kits/equinox.gd"
## Twin Blades' effects: every blow is two brush strokes, one of white light and
## one of black ink, crossed. At level 6 the ink twin answers with strokes of
## its own, at level 12 both paint one great circle. Reach, timing and the
## balance itself are Equinox's own.

## Seconds after death when they catch themselves, kneel, and lie still.
const CAUGHT := 0.53
const KNEEL := 1.05
const AFTER := 1.5
## Tail, body and edge of a stroke.
const PAPER := ["A9A4C4", "FFFAEC", "FFFFFF"]
const INK := ["08060F", "2A2150", "A79BE8"]
const WASH := [Color("0A0814"), Color("3B3458")]
const BLOT := "0B0916"


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## Drops of ink thrown off `at`.
static func _drops(root: Node3D, count: int, at: Vector3, out: float, up: float, size: float, life := 0.7, floor_ := 0.0) -> void:
	PropFx.play(root, _drop(), count, life, out * life + 3.0, func(i: int, t: float) -> Transform3D:
		var it := PropFx.thrown(i, count, t, at - Vector3(0, floor_, 0), out, up, size, life)
		it.origin.y += floor_
		return it, {"glow": 0.4, "rough": 0.25})


## A brush stroke along `way`: a crossed pair is one of these in each paint.
static func _stroke(root: Node3D, light: bool, wide: float, cuts: Array, life: float, look := {}) -> void:
	SlashFx.cut(root, PAPER if light else INK, wide, cuts, life, {"swell": Vector2(0.92, 1.0), "body": 0.8 if light else 1.0, "dark": 0.0 if light else 1.0}.merged(look, true))


## The great circle, painted in one turn: ink over most of it, light in the gap.
static func _enso(root: Node3D, r: float, y: float, life: float, up := false) -> void:
	var stand := Basis(Vector3.RIGHT, PI * 0.5 - 0.35) if up else Basis.IDENTITY
	for i in 2:
		_stroke(root, i == 1, 4.6 if i == 0 else 2.0, [[Transform3D(stand * Basis(Vector3.UP, 0.4 + PI * 0.95 * i) * Basis.from_scale(Vector3.ONE * r * (1.0 - 0.04 * i)), Vector3(0, y, 0)), 0.05 * i, 1.0]], life, {"sweep": 0.45, "body": 0.7})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	match rec.key:
		"equinox:Q":
			_both(root, 0.85 * sc, 1.05 * sc, 0.32, Vector2(0.7, 1.15))
			_drops(root, 5 + 3 * f, Vector3(0, 1.0, 0) * sc, 1.8, 1.8, 0.10 * sc)
		"equinox:E":
			PuffFx.burst(root, WASH[0], WASH[1], PuffFx.ring(6 + 2 * f, 0.35 * sc, 0.7 * sc, 1.4, 0.4), 0.55, 0.5)
			_drops(root, 6 + 3 * f, Vector3(0, 0.3, 0), 2.0, 2.0, 0.10 * sc)
		"equinox:W":
			_both(root, 1.05 * sc, 1.05 * sc, 0.45, Vector2(1.5, 1.0))
			if f == 2:
				_enso(root, 1.25 * sc, 0.12, 0.6)
		"equinox:R":
			_both(root, 0.95 * sc, 1.5 * sc, 0.6, Vector2(0.5, 1.3))
			_enso(root, (1.1 + 0.2 * f) * sc, 0.12, 0.8)
			if f > 0:
				_enso(root, 1.05 * sc, 1.35 * sc, 0.75, true)
			_drops(root, 8 + 5 * f, Vector3(0, 1.0, 0) * sc, 2.4, 3.0, 0.12 * sc, 0.8)
		_:
			# Equal Measure: the two halves bow to each other, a stroke each.
			_both(root, 0.9 * sc, 1.1 * sc, 0.6, Vector2(1.15, 0.8))
			for i in 2:
				var s := -1.0 if i == 0 else 1.0
				_stroke(root, i == 0, 1.9, [[SlashFx.at(1.0 * sc, (0.95 + 0.1 * f) * sc, s * PI * 0.5, 0.5 * s), 0.05 * i, s]], 0.6)
			_drops(root, 3 + 2 * f, Vector3(0, 1.0, 0) * sc, 1.2, 1.4, 0.09 * sc)


## Two upright half moons, one in each paint, on either side of them. They face
## the match camera, which would see them edge on from the side.
func _both(root: Node3D, r: float, high: float, life: float, swell: Vector2) -> void:
	for i in 2:
		var turn := Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.BACK, PI * (i + 0.5)) * Basis(Vector3.RIGHT, PI / 2.0)
		_stroke(root, i == 0, 2.7, [[Transform3D(turn * Basis.from_scale(Vector3.ONE * r), Vector3(0, high, 0)), 0.0, 1.0]], life, {"swell": swell, "sweep": 0.3, "body": 0.6})


## Parry: a stroke of light and one of ink keep circling until a hit is caught.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.key != "equinox:W" or not AbilityFx._ok(u):
		return
	var f := _f(rec)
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
	for ring in 1 + f:
		for i in 2:
			var turn := Basis(Vector3.UP, PI * i + 0.6 * ring) * Basis(Vector3.RIGHT, 0.35 * ring) * tall
			_stroke(guard, i == 0, 2.5 - 0.5 * ring, [[Transform3D(turn * Basis.from_scale(Vector3.ONE * (1.02 + 0.07 * ring) * sc), Vector3.ZERO), 0.0, 1.0 if i == 0 else -1.0]],
				last * 2.0, {"swell": Vector2.ONE, "sweep": 0.06, "body": 0.75 - 0.2 * ring})


## Balance Cut: a stroke of light, and one of ink back across it. From level 6
## the twin cuts too, a breath later.
func cone(strike, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	var reach: float = strike.length
	var wide := deg_to_rad(float(strike.angle)) * 1.08
	for k in 1 + mini(f, 1):
		var tip := 0.28 + 0.22 * k
		_stroke(root, true, wide, [[SlashFx.at(0.85 + 0.2 * k, reach * (1.0 - 0.14 * k), 0.0, tip), 0.08 * k, 1.0]], 0.42)
		_stroke(root, false, wide, [[SlashFx.at(0.85 + 0.2 * k, reach * (1.0 - 0.14 * k), 0.0, -tip), 0.10 + 0.08 * k, -1.0]], 0.48)
	if f == 2:
		_stroke(root, false, wide, [[SlashFx.at(0.12, reach * 0.98, 0.0), 0.05, 1.0]], 0.7, {"body": 0.55})
	var puffs := []
	for i in 6:
		var a := wide * (i / 5.0 - 0.5)
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * reach * 0.6 + Vector3(0, 0.4, 0), way * reach * 0.7, 0.6 + 0.3 * RiseFx.odd(i), 0.12])
	PuffFx.burst(root, WASH[0], WASH[1], puffs, 0.55, 0.45)
	_drops(root, 9 + 6 * f, Vector3(0, 0.9, reach * 0.55), reach * 0.55, 2.6, 0.13, 0.65)
	return true


func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.cue != "healed":
		return rec.key == "equinox:W"
	for i in 2 + 2 * mini(_f(rec), 1):
		StrandFx.up(root, StrandFx.helix(0.8, 0.5), PAPER if i % 2 == 0 else ["1A1436", "6A5CB8", "D8D0FF"],
			[[Transform3D(Basis(Vector3.UP, PI * i + 0.5 * (i / 2)) * Basis.from_scale(Vector3(0.6, 1.7, 0.6) * sc), Vector3(0, 0.1, 0)), 0.05 * (i / 2), 0.26]], 0.6, {"spin": 5.0, "wisp": 0.2})
	return true


## Step: a brush drawn along the deck behind them, half light and half ink.
func dash(u, rec: Dictionary) -> bool:
	var f := _f(rec)
	var sc := AbilityFx._scale(u)
	var lead := AbilityFx.Follow.new()
	lead.target = u
	lead.offset = Vector3(0, 0.95, 0)
	lead.until_not_dashing = true
	lead.face_motion = true
	lead.max_time = 1.5
	lead.linger = 0.7
	if not AbilityFx.spawn_into_world(lead, u.global_position + lead.offset):
		return true
	for i in 2:
		var trail := Ribbon.new()
		trail.lead = lead
		trail.side = -1.0 if i == 0 else 1.0
		trail.colors = PAPER if i == 0 else ["140F2C", "4A3E88", "C8BEFF"]
		AbilityFx.spawn_into_world(trail, Vector3.ZERO)
	TrackFx.dash(u, 0.9, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := 1.0 if n % 2 == 0 else -1.0
		_stroke(root, n % 2 == 0, 1.7, [[SlashFx.at(0.25 + 0.7 * (n % 2), 0.9 * sc, atan2(way.x, way.z) + PI * 0.5 * side, 0.6), 0.0, side]], 0.4)
		_drops(root, 3 + 2 * f, Vector3(0, 0.5, 0), 1.2, 1.8, 0.1, 0.6)
		if f > 0:
			PuffFx.burst(root, WASH[0], WASH[1], PuffFx.ring(4, 0.25, 0.7 * sc, 0.6, 0.5), 0.6, 0.45), 0.9)
	return true


## A parried blow: light and ink cross on it and ring.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _f(rec)
	if rec.key != "equinox:W":
		_drops(root, 4 + 3 * f, Vector3.ZERO, 2.4, 2.4, 0.11 * sc, 0.6, 0.95 * sc)
		return
	for i in 2:
		_stroke(root, i == 0, 2.8, [[SlashFx.at(0.1, 1.5 * sc, 0.4, 0.75 if i == 0 else -0.75), 0.04 * i, 1.0 if i == 0 else -1.0]], 0.44, {"swell": Vector2(0.6, 1.1)})
	_drops(root, 10 + 5 * f, Vector3.ZERO, 3.4, 3.4, 0.13 * sc, 0.7, 0.95 * sc)
	if f == 2:
		_enso(root, 1.2 * sc, 0.0, 0.5, true)


## Basic attack: one white blade stroke and one of ink, crossed.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := _f(rec)
	var reach := clampf(gap - 0.1, 1.0, 1.9)
	_stroke(pivot, true, 1.7, [[SlashFx.at(0.0, reach, 0.0, 0.45), 0.0, 1.0]], 0.26)
	_stroke(pivot, false, 1.7, [[SlashFx.at(0.0, reach, 0.0, -0.45), 0.05, -1.0]], 0.30)
	if f == 2:
		_stroke(pivot, false, 1.4, [[SlashFx.at(0.05, reach * 0.85, 0.0, 0.0), 0.09, 1.0]], 0.28, {"body": 0.6})
	_drops(pivot, 2 + 2 * f, Vector3(0, 0, reach), 1.4, 1.4, 0.09, 0.5)
	return true


## Even Scales, painted: one pan of light, one of ink, and drops falling off it.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.key != "equinox:R" or thing.get("caster") == null or thing.get("target") == null:
		return false
	var scales := Painted.new()
	scales.thing = thing
	scales.form = _f(rec)
	scales.stroke = _stroke
	scales.drops = _drops
	root.add_child(scales)
	return true


## One half of them is still falling through the other: a stroke each way and
## nobody between.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	_both(root, 0.9 * sc, 2.0 * sc, 0.6, Vector2(1.1, 0.25))
	PuffFx.burst(root, WASH[0], WASH[1], PuffFx.ring(7, 0.2 * sc, 0.7 * sc, 0.8, 1.2), 0.9, 0.45)
	_drops(root, 6 + 4 * f, Vector3(0, 1.9, 0) * sc, 1.3, 2.2, 0.11 * sc, 0.9)
	if f > 0:
		_enso(root, 0.95 * sc, 0.1, 0.9)
	return true


## Ink falls as they catch themselves and again as they kneel. It runs out over
## the deck where they both went, and light closes the ring.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	MomentKit.later(root, CAUGHT, func() -> void: _drops(root, 4 + 2 * f, Vector3(0, 0.9, 0) * sc, 1.2, 1.6, 0.11 * sc, 0.7))
	MomentKit.later(root, KNEEL, func() -> void: _drops(root, 6 + 4 * f, Vector3(0, 0.5, 0) * sc, 1.6, 1.8, 0.12 * sc, 0.7))
	MomentKit.later(root, AFTER, func() -> void:
		_enso(root, (0.9 + 0.12 * f) * sc, 0.08, 1.2)
		PuffFx.burst(root, WASH[0], WASH[1], PuffFx.ring(8 + 2 * f, 0.4 * sc, 0.7 * sc, 0.5, 0.6), 1.1, 0.45)
		RayFx.light(root, PAPER, [RayFx.column(Vector3(0, 0, -0.1), 0.35 * sc, 4.0, 0.1)], 0.9, {"boil": 0.2, "tip": 0.95, "power": 0.6}))
	return true


static func _drop() -> ArrayMesh:
	return PropFx.made("twin_ink_drop", func(st: SurfaceTool) -> void:
		var ink := PropFx.paint(BLOT, 0.0)
		PropFx.lathe(st, [[0.0, -0.5, ink], [0.32, -0.34, ink], [0.42, -0.08, PropFx.paint("2A2150", 0.3)], [0.26, 0.22, ink], [0.08, 0.6, ink], [0.0, 0.95, ink]], 8))


## The balance in light on one side and ink on the other.
class Painted extends "res://visuals/fx_kits/equinox.gd".Scales:
	var form := 0
	## The kit's own _stroke() and _drops().
	var stroke: Callable
	var drops: Callable
	var _drip := 0.0

	func _ready() -> void:
		super()
		for i in 2:
			for s in [_arms[i]] + _pans[i].get_children():
				var c: Array = PAPER if i == 0 else ["120D26", "5A4CA0", "CFC6FF"]
				for k in 3:
					s.mat.set_shader_parameter(["deep", "mid", "hot"][k], Color(c[k]))
		if form > 0:
			for i in 2:
				stroke.call(_pans[i], i == 0, 4.8, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.15), Vector3.ZERO), 0.0, 1.0]], 600.0, {"swell": Vector2.ONE, "sweep": 0.0015, "body": 0.35 + 0.15 * form})

	func _process(delta: float) -> void:
		super(delta)
		_drip -= delta
		if visible and _drip <= 0.0:
			_drip = 0.55 - 0.12 * form
			var at := AbilityFx.spawn_root(global_transform * (_pans[1].position + Vector3(0, 0.1, 0)), 1.0)
			if at != null:
				drops.call(at, 2 + form, Vector3.ZERO, 0.8, 1.0, 0.11, 0.6)
