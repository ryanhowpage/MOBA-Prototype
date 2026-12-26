extends "res://visuals/fx_kits/tachyon.gd"
## Before The Bell: she has already won. Finish tape and checkers mark
## everything she does, and a ghost of her gets there first. A paper flag for
## the first race, two seconds of tape for the second, and trails of light for
## the last. Presentation only.

const Loud := preload("res://visuals/fx_kits/skins/loud.gd")
## The ghost, by form.
const GHOST := [["C0781A", "FFD27A", "FFF9E8"], ["4AA8C8", "BFEFFF", "FFFFFF"], ["8FA6B8", "F2F8FF", "FFFFFF"]]
const TAPE := [["FFF6E0", "2A1E14", "FFB52E"], ["FFFFFF", "28405A", "8FE4FF"], ["FFFFFF", "0E1016", "FFE27A"]]
## The three trails of the last form: cyan, yellow, pink.
const TRAILS := [["1E90A8", "7AF0FF", "FFFFFF"], ["C09018", "FFE27A", "FFFFFF"], ["B0308A", "FF8AD8", "FFFFFF"]]

## The form being drawn, from 0.
var _f := 0


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/tachyon_before_the_bell.gdshader")
	motes = false
	# Her rounds are drawn here too, whichever plain shape they had.
	shapes = ["knife", "bolt", "claw"]


static var _shape := PackedVector2Array()
static var _filled: ArrayMesh


## The outline of a runner one unit tall, leaning into her stride toward +X.
static func _runner() -> PackedVector2Array:
	if _shape.is_empty():
		# Each limb is [from, how thick, to, how thick].
		var limbs := [
			[Vector2(0.0, 0.50), 0.085, Vector2(0.10, 0.78), 0.10], [Vector2(0.10, 0.78), 0.05, Vector2(0.17, 0.90), 0.05], [Vector2(0.18, 0.92), 0.085, Vector2(0.20, 0.935), 0.085],
			[Vector2(-0.01, 0.50), 0.08, Vector2(-0.17, 0.32), 0.055], [Vector2(-0.17, 0.32), 0.055, Vector2(-0.40, 0.25), 0.032], [Vector2(-0.40, 0.25), 0.032, Vector2(-0.46, 0.17), 0.026],
			[Vector2(0.02, 0.50), 0.08, Vector2(0.23, 0.44), 0.055], [Vector2(0.23, 0.44), 0.055, Vector2(0.20, 0.17), 0.034], [Vector2(0.20, 0.17), 0.032, Vector2(0.31, 0.13), 0.026],
			[Vector2(0.12, 0.78), 0.05, Vector2(0.25, 0.63), 0.038], [Vector2(0.25, 0.63), 0.038, Vector2(0.40, 0.76), 0.032],
			[Vector2(0.08, 0.78), 0.05, Vector2(-0.10, 0.70), 0.038], [Vector2(-0.10, 0.70), 0.038, Vector2(-0.17, 0.54), 0.032],
		]
		for l: Array in limbs:
			var dots := PackedVector2Array()
			for e in 2:
				for i in 12:
					dots.append(l[e * 2] + Vector2.from_angle(TAU * i / 12.0) * l[e * 2 + 1])
			var limb := Geometry2D.convex_hull(dots)
			limb.remove_at(limb.size() - 1)
			_shape = limb if _shape.is_empty() else Geometry2D.merge_polygons(_shape, limb)[0]
	return _shape


## Her ghost at `at`, running along `way`, `sc` times her size.
func _ghost(root: Node3D, f: int, at: Vector3, way: Vector3, sc: float, life: float, wait := 0.0) -> void:
	# She is a flat drawing: never turned so far that she is only a line.
	var turn := clampf(atan2(-way.z, absf(way.x)), -0.9, 0.9)
	var face := Basis(Vector3.UP, turn if way.x >= 0.0 else PI - turn)
	var place := Transform3D(face * Basis.from_scale(Vector3.ONE * 1.95 * sc), at)
	StrandFx.up(root, StrandFx.sign_of("bell_runner", Array(_runner())), GHOST[f], [[place, wait, 0.07 * sc]], life, {"taper": 0.0})
	if _filled == null:
		_filled = PropFx.made("bell_runner", func(st: SurfaceTool) -> void: PropFx.sheet(st, _runner(), 0.001, Color.WHITE))
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_BACK
	glass.albedo_color = Color(GHOST[f][1], 0.0)
	var body := AbilityFx._mesh(root, _filled, glass, Vector3.ZERO, Vector3.ZERO)
	body.transform = place
	var tw := body.create_tween()
	tw.tween_interval(wait + 0.01)
	tw.tween_property(glass, "albedo_color:a", 0.42, 0.08)
	tw.tween_property(glass, "albedo_color:a", 0.0, maxf(life - 0.08, 0.05)).set_ease(Tween.EASE_IN)


## A stopwatch in light, in a rim of checkers.
func _dial(root: Node3D, place: Transform3D, r: float, life: float, swell: Vector2, rate: float, delay := 0.0) -> void:
	var f := _f
	var at := place * Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3.ZERO)
	StrandFx.up(root, StrandFx.hoop(), GHOST[f], [[at, delay, 0.16]], life, {"swell": swell, "taper": 0.0})
	StrandFx.up(root, _hours(), GHOST[f], [[at, delay, 0.12]], life, {"swell": swell, "taper": 0.0, "spin": rate})
	if r > 0.7:
		Loud.ribbon(root, Loud.hoop(0.15), Loud.CHECKS, TAPE[f], place * Transform3D(Basis.from_scale(Vector3(r * 1.12, maxf(r, 0.9), r * 1.12)), Vector3.ZERO), life, {"swell": swell, "turn": -rate * 0.3, "draw": life * 0.3, "leave": life * 0.35, "flutter": 0.0}, delay)


func _round(root: Node3D, place: Transform3D, size: float) -> void:
	var slug := AbilityFx._mesh(root, _slug(), DarkRelay.glow_mat(Color(GHOST[_f][1]), 1.5), Vector3.ZERO, Vector3.ZERO)
	slug.transform = place * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)
	# A scrap of the tape it went through.
	Loud.ribbon(root, Loud.tail(0.24, 0.12), Loud.CHECKS, TAPE[_f], place * Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * size * 1.9), Vector3(0, 0, -0.4 * size)), Loud.HELD, {"draw": 0.25, "flutter": 0.06})


func _confetti(root: Node3D, count: int, at: Vector3, out: float, up: float, life := 0.9) -> void:
	Loud.throw(root, Loud.paper(TAPE[_f][0], 0.35), count / 2, at, out, up, 0.17, life)
	Loud.throw(root, Loud.paper(TAPE[_f][2], 0.35), count - count / 2, at, out * 0.8, up * 1.15, 0.15, life)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_f = Loud.form(rec)
	match rec.key:
		"tachyon:Q":
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 1.1 * sc, 0)), 1.0 * sc, 0.7, Vector2(1.5, 1.0), -5.0)
		"tachyon:W":
			# The starting gun goes up; it comes down later.
			RayFx.light(root, GHOST[_f], [RayFx.column(Vector3(0, 1.0 * sc, 0), 0.32 * sc, 8.0)], 0.3, {"flow": 10.0, "foot": 0.05})
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 2.3 * sc, 0)), 0.6 * sc, 0.5, Vector2(0.4, 1.2), 6.0)
			PuffFx.burst(root, DUST[0], Color("F2F0EA"), PuffFx.ring(6, 0.3 * sc, 0.6 * sc, 1.4, 1.6), 0.6, 0.5)
		"tachyon:R":
			# aura() draws the lap she runs.
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 2.5 * sc, 0)), 0.85 * sc, 0.9, Vector2(1.6, 1.0), 6.0)
			_confetti(root, 14 + 8 * _f, Vector3(0, 1.6 * sc, 0), 2.6, 4.0)
			for i in 1 + _f:
				_ghost(root, _f, [Vector3(1.7, 0, 0), Vector3(-1.7, 0, 0), Vector3(0, 0, -1.6)][i] * sc, Vector3.RIGHT if i % 2 == 0 else Vector3.LEFT, sc, 0.7, 0.08 * i)
		"tachyon:E":
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 0.9 * sc, 0)), 0.95 * sc, 0.5, Vector2(1.1, 0.4), -9.0)
			_confetti(root, 6 + 3 * _f, Vector3(0, 1.0 * sc, 0), 1.6, 2.2, 0.7)
		_:
			_dial(root, Transform3D(Basis.IDENTITY, Vector3(0, 1.0 * sc, 0)), 0.65 * sc, 0.35, Vector2(0.5, 1.1), 9.0)


## The rounds she is holding run laps round her.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	_f = Loud.form(rec)
	var looping: bool = rec.key == "tachyon:R"
	var count := 6 if looping else 3
	var spin := AbilityFx.Spin.new()
	spin.rate = -3.6
	spin.position = Vector3(0, 1.15 * sc, 0)
	root.add_child(spin)
	var far := 0.95 * sc
	for i in count:
		var a := TAU * i / count
		_round(spin, Transform3D(Basis(Vector3.UP, -a + PI), Vector3(cos(a), 0.12 * sin(a * 2.0), sin(a)) * far), 0.42 * sc)
	if looping:
		Loud.floor_at(root, Loud.LAP, 1.5 * sc, life, {"main": TAPE[_f][0], "second": TAPE[_f][1], "open": 0.6, "turn": -1.6})
		_lap(root, 1.45 * sc, 1.15 * sc, life)


## The figure of eight she runs: one lane, and the three trails at the end.
func _lap(root: Node3D, r: float, high: float, life: float) -> void:
	var spin := AbilityFx.Spin.new()
	spin.rate = -2.2
	spin.position = Vector3(0, high, 0)
	root.add_child(spin)
	for i in (3 if _f == 2 else 1):
		var k := 1.0 - 0.13 * i
		StrandFx.up(spin, _loop(), TRAILS[i] if _f == 2 else GHOST[_f], [[Transform3D(Basis.from_scale(Vector3(r, r * 0.95, r) * k), Vector3.ZERO), 0.0, 0.26 if _f < 2 else 0.17]], life,
				{"taper": 0.0, "beads": 5.0, "bead_speed": -1.2, "bead_power": 1.3})


func warn(strike, tel: Node3D, rec: Dictionary) -> void:
	_f = Loud.form(rec)
	var wait := maxf(strike.delay, 0.05)
	if strike.mode == "unit":
		# It shows only while the viewer sees them (BeamFx.DelayDraw).
		strike.set_meta("fx_seen", AbilityFx.viewer_sees(strike.caster))
		StrandFx.up(tel, StrandFx.hoop(), GHOST[_f], [[Transform3D(Basis.from_scale(Vector3.ONE * 1.15), Vector3(0, 1.0, 0)), 0.0, 0.15]], wait * 1.8, {"swell": Vector2(1.0, 0.25), "taper": 0.0})
		return
	var r: float = strike.radius
	var from := _sky(strike)
	var shell := Node3D.new()
	shell.position = from * 0.92
	tel.add_child(shell)
	_round(shell, Transform3D(Basis(Quaternion(Vector3.BACK, -from.normalized())), Vector3.ZERO), 1.15)
	shell.create_tween().tween_property(shell, "position", from * 0.62, wait).set_ease(Tween.EASE_OUT)
	var along := Basis(Quaternion(Vector3.UP, from.normalized()))
	for i in 3:
		_dial(tel, Transform3D(along, from * (0.14 + 0.2 * i)), r * (0.42 + 0.12 * i), wait * 1.7, Vector2(1.25, 0.5), 3.0 if i % 2 == 0 else -3.0, 0.02 * i)
	# The finish line is drawn round the spot while the clock runs.
	Loud.floor_at(tel, Loud.LAP, r * 0.8, wait * 1.15, {"main": TAPE[_f][0], "second": TAPE[_f][1], "open": wait, "shut": 0.12})
	if _f > 0:
		# Her ghost is standing there already.
		_ghost(tel, _f, Vector3(-0.1, 0, 0), Vector3(1, 0, 0), 0.8, wait * 1.05, 0.1)


func land(strike, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	_f = Loud.form(rec)
	if strike.mode == "unit":
		if AbilityFx.viewer_sees(strike.target):
			_echo(root, strike)
		return
	var r: float = strike.radius
	var from := _sky(strike)
	RayFx.light(root, GHOST[_f], [[from, -from, r * 0.7, 0.0], [from, -from, r * 0.28, 0.05]], 0.5, {"flow": 12.0, "foot": 0.02, "tip": 0.98, "taper": 0.0, "floor": r * 0.8})
	Loud.streamers(root, Loud.CHECKS, [TAPE[_f]], 6 + 2 * _f, Vector3(0, 0.35, 0), r * 1.05, 0.75, 0.24)
	_confetti(root, 16 + 8 * _f, Vector3(0, 0.3, 0), 3.2, 5.0)
	PuffFx.burst(root, DUST[0], Color("E8E2D4"), PuffFx.ring(12, r * 0.45, r * 0.6, r * 1.7, 0.9), 0.8, 0.45)
	RiseFx.up(root, RiseFx.slab(), DECK, Color(GHOST[_f][1]), RiseFx.ring(7, r * 0.62, Vector3(0.6, 0.5, 0.55), 0.75), 0.75, 0.6, 0.75)
	if _f == 2:
		for i in 3:
			StrandFx.up(root, StrandFx.hoop(), TRAILS[i], [[Transform3D(Basis.from_scale(Vector3.ONE * r * (0.95 - 0.17 * i)), Vector3(0, 0.15 + 0.15 * i, 0)), 0.05 * i, 0.22]], 0.5, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


func _echo(root: Node3D, strike) -> void:
	var way := Vector3.ZERO
	if AbilityFx.viewer_sees(strike.caster):
		way = root.global_position - strike.caster.global_position
	elif strike.get_meta("fx_seen", false):
		way = root.global_position - strike.origin
	way.y = 0.0
	way = way.normalized() if way.length() > 0.1 else Vector3.RIGHT
	var chest := Vector3(0, 1.1, 0)
	RayFx.light(root, GHOST[_f], [[chest - way * 2.4, way * 3.4, 0.4, 0.0]], 0.3, {"flow": 12.0, "foot": 0.6, "tip": 0.15, "taper": 0.6})
	_snap(root, chest, way, 1.2, 0.5)


## The tape across `way` at `at` breaks in the middle, and both halves fly on.
func _snap(root: Node3D, at: Vector3, way: Vector3, wide: float, life: float) -> void:
	var side := way.cross(Vector3.UP).normalized()
	for s in [-1.0, 1.0]:
		var half := Node3D.new()
		half.position = at + way * 0.05
		root.add_child(half)
		var out: Vector3 = (side * s + way * 0.7).normalized()
		Loud.ribbon(half, Loud.tail(0.22, 0.2), Loud.CHECKS, TAPE[_f], Transform3D(Basis.looking_at(-out, Vector3.UP) * Basis.from_scale(Vector3.ONE * wide), Vector3.ZERO), life, {"draw": 0.07, "leave": life * 0.45, "flutter": 0.09})
		var tw := half.create_tween()
		tw.tween_property(half, "position", at + way * 0.7 + side * s * 0.3 + Vector3.DOWN * 0.5, life).set_ease(Tween.EASE_OUT)
	StrandFx.up(root, StrandFx.hoop(), GHOST[_f], [[Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3.ONE * 0.7), at), 0.0, 0.16]], 0.3, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
	_confetti(root, 6 + 3 * _f, at, 2.0, 2.0, 0.6)


## Pre-Fire: they were already hit. The tape breaks on them.
func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	if ev.get("pe", "prefire") != "prefire" or not AbilityFx._ok(u):
		return false
	_f = Loud.form(rec)
	var sc: float = AbilityFx._scale(target)
	var way: Vector3 = target.global_position - u.global_position if AbilityFx.viewer_sees(u) else Vector3.ZERO
	way.y = 0.0
	way = way.normalized() if way.length() > 0.1 else Vector3.RIGHT
	var chest := Vector3(0, 1.1 * sc, 0)
	_snap(root, chest - way * 0.2, way, 1.35 * sc, 0.6)
	_dial(root, Transform3D(Basis(Quaternion(Vector3.UP, way)), chest - way * 0.3), 0.62 * sc, 0.45, Vector2(0.35, 1.0), 7.0)
	return true


## Step Back: her ghost is there before she is, and she runs the lane to it.
func dash(u, rec: Dictionary) -> bool:
	var f := Loud.form(rec)
	PathFx.dash(u, 0.55, func(root: Node3D, way: Vector3, n: int) -> void:
		_f = f
		var on := way.normalized()
		var side := on.cross(Vector3.UP)
		if n <= 1:
			_ghost(root, f, on * 2.2, on, 1.0, 0.55)
		elif f > 0 and n % 2 == 0:
			_ghost(root, f, Vector3.ZERO, on, 0.95, 0.4)
		var lanes := []
		for i in 3:
			lanes.append([Transform3D(Basis(Quaternion(Vector3.UP, on)) * Basis.from_scale(Vector3(1, 0.75, 1)), side * 0.3 * (i - 1) - on * 0.35 + Vector3(0, 0.45 + 0.35 * i, 0)), 0.0, 0.18])
		for i in 3:
			StrandFx.up(root, StrandFx.line(), TRAILS[i] if f == 2 else GHOST[f], [lanes[i]], 0.45 + 0.08 * f)
		# Checkers on the deck, two squares a stride.
		var stand := Basis(on, Vector3.UP, on.cross(Vector3.UP))
		Loud.ribbon(root, Loud.tape(0.5), Loud.CHECKS, TAPE[f], Transform3D(stand * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(0.62, 1, 1)), Vector3(0, 0.07, 0)), 0.6, {"draw": 0.04, "flutter": 0.0, "leave": 0.3}))
	return true


## Her round in flight: a bead of light with a scrap of tape behind it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	_f = Loud.form(rec)
	_round(node, Transform3D.IDENTITY, w * 1.8)
	node.add_child(AbilityFx.sprite(Color(GHOST[_f][1], 0.5), w * 1.1, "dot", Vector3.ZERO))
	if _f == 2:
		for i in 3:
			HandShots.streak(node, TRAILS[i], 1.0, w * 0.5, Vector3(0.07 * (i - 1), 0.03 * (i % 2), -0.1))
	else:
		HandShots.streak(node, GHOST[_f], 0.8 + 0.2 * _f, w * 0.8)


## She is a stretched streak going up; the tape she broke drifts down after.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_f = Loud.form(rec)
	for i in 3:
		RayFx.light(root, TRAILS[i] if _f == 2 else GHOST[_f], [RayFx.column(Vector3(0.22 * (i - 1), 0, 0) * sc, 0.34 * sc, 11.0, 0.04 * i)], 0.45, {"flow": 14.0, "foot": 0.05}).power = 0.7
	Loud.floor_at(root, Loud.LAP, 1.1 * sc, 1.2, {"main": TAPE[_f][0], "second": TAPE[_f][1], "open": 0.15, "shut": 0.5, "turn": 2.0})
	Loud.ribbon(root, Loud.coil(1.3, 0.2, 0.6), Loud.CHECKS, TAPE[_f], Transform3D(Basis.from_scale(Vector3(0.6, 1.3, 0.6) * sc), Vector3(0, 0.9 * sc, 0)), 1.1, {"draw": 0.1, "leave": 0.6, "turn": 2.4, "climb": -0.7})
	_confetti(root, 12, Vector3(0, 2.0 * sc, 0), 1.2, 1.6, 1.2)
	return true


## She crossed the line. The clock over her ticks slower
## and slower, and stops.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_f = Loud.form(rec)
	var gone: float = Loud.AT_REST
	var face := Node3D.new()
	face.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.7), Vector3(0, 2.2 * sc, -0.2))
	root.add_child(face)
	var size := Transform3D(Basis.from_scale(Vector3.ONE * 0.62 * sc), Vector3.ZERO)
	StrandFx.up(face, StrandFx.hoop(), GHOST[_f], [[size, 0.05, 0.14]], gone + 0.7, {"taper": 0.0})
	var hands := Node3D.new()
	face.add_child(hands)
	StrandFx.up(hands, _hours(), GHOST[_f], [[size, 0.05, 0.11]], gone + 0.7, {"taper": 0.0})
	# TICKS in her sound kit: the last one falls with her fist.
	var ticks := [0.1, 0.26, 0.46, 0.74, 1.08, 1.49]
	var tw := hands.create_tween()
	for i in ticks.size():
		tw.tween_interval(ticks[i] - (ticks[i - 1] + 0.05 if i > 0 else 0.0))
		tw.tween_property(hands, "rotation:y", -0.5 * (i + 1), 0.05)
	Loud.floor_at(root, Loud.LAP, 1.3 * sc, gone + 0.8, {"main": TAPE[_f][0], "second": TAPE[_f][1], "open": 0.3, "shut": 0.6})
	MomentKit.later(root, gone, func() -> void:
		_f = Loud.form(rec)
		_ghost(root, _f, Vector3.ZERO, Vector3.RIGHT, sc, 0.7)
		_confetti(root, 14, Vector3(0, 0.6, 0), 1.6, 3.0, 1.1))
	return true
