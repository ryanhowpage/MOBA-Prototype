extends "res://visuals/fx_kits/maser.gd"
## Music Of The Spheres (Maser). Workshop: one thin line of sound. First
## Chord: stacked silver lines. The Whole Sky: rings with little planets that
## light up on each hit in a row. Every width, range and time is Maser's own.

const GOLD := ["9A6E22", "FFD98A", "FFFBEE"]
const SILVER := ["8A8FA6", "E6E9F4", "FFFFFF"]
const VIOLET := ["5E46A0", "B79CF0", "F6F1FF"]
## The planets: [body, band, how big].
const WORLDS := [["C7CAD6", "F4F6FB", 0.75], ["E9B45A", "FFE9B0", 1.0], ["9478D8", "CDBBF6", 0.85], ["D8925A", "F6CDA0", 0.7], ["E6C06A", "FFF3CF", 1.2]]


static func _form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


static func _glow(f: int) -> Array:
	return [GOLD, SILVER, GOLD][f - 1]


# ------------------------------------------------------------------ pieces

## A small banded planet, one unit across. Awake it shines.
static func planet(k: int, awake := true) -> ArrayMesh:
	return PropFx.made("spheres_planet_%d_%s" % [k, awake], func(st: SurfaceTool) -> void:
		var lit := 0.75 if awake else 0.05
		var rows := []
		for i in 9:
			var e := PI * (i / 8.0 - 0.5)
			var hex: String = WORLDS[k][1 if i in [2, 3, 5] else 0]
			var c := Color(hex) if awake else Color(hex).lerp(Color("3A3450"), 0.55)
			rows.append([maxf(cos(e), 0.001) * 0.5, sin(e) * 0.5, Color(c, lit)])
		PropFx.lathe(st, rows, 12)
		if k == 2:
			PropFx.lathe(st, [[0.62, 0.0, PropFx.paint("FFE7B0", lit)], [0.84, 0.014, PropFx.paint("FFE7B0", lit)], [0.84, -0.014, PropFx.paint("D8B070", lit)], [0.62, 0.0, PropFx.paint("D8B070", lit)]], 18))


## A plucked string from `a` along `way` that swings and settles.
static func _pluck(root: Node3D, a: Vector3, way: Vector3, colors: Array, life: float, width := 0.09, delay := 0.0, swing := 0.10) -> void:
	StrandFx.up(root, StrandFx.line(), colors, [PilotFx.span(a, a + way, delay, width)], life, {"taper": 0.0, "wriggle": swing, "wriggle_size": 1.0, "draw_time": 0.06})


static func _rings(root: Node3D, colors: Array, rows: Array, life: float, swell := Vector2(0.3, 1.0), look := {}) -> void:
	var out := []
	for r: Array in rows:
		out.append([Transform3D(Basis.from_euler(r[3] if r.size() > 3 else Vector3.ZERO) * Basis.from_scale(Vector3(r[0], 1, r[0])), Vector3(0, r[1], 0)), r[2], r[4] if r.size() > 4 else 0.10])
	StrandFx.up(root, StrandFx.hoop(), colors, out, life, {"swell": swell, "taper": 0.0}.merged(look, true))


## An orbit round `at`: a thin ring and `count` planets on it, `awake` of them
## lit, one after another.
static func _orbit(root: Node3D, at: Vector3, r: float, size: float, count: int, awake: int, life: float, tip := Vector3(0.3, 0, 0.12), rate := 2.4, delay := 0.0) -> void:
	StrandFx.up(root, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_euler(tip) * Basis.from_scale(Vector3(r, 1, r)), at), delay, 0.07]], life, {"swell": Vector2(0.75, 1.0), "taper": 0.0})
	for k in count:
		var lit := k < awake
		PropFx.play(root, planet(k % WORLDS.size(), lit), 1, life + delay, r + at.length() + 1.0, func(_i: int, t: float) -> Transform3D:
			var late := t - delay - (0.045 * k if lit else 0.0)
			var s := PropFx.pop(late, life - 0.045 * k, 0.12, 0.18) * size * float(WORLDS[k % WORLDS.size()][2]) * (1.0 if lit else 0.75)
			var a := TAU * k / count + rate * late
			return Transform3D(Basis.from_euler(tip) * Basis.from_scale(Vector3.ONE * s), at + Basis.from_euler(tip) * Vector3(sin(a), 0, cos(a)) * r * minf(0.6 + late * 3.0, 1.0)) if s > 0.0 else PropFx.GONE, {"glow": 1.3, "rough": 0.5}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## `count` lines side by side, facing the camera, that sound one after another:
## a chord. Each swings a little less than the one under it.
static func _stack(root: Node3D, at: Vector3, wide: float, count: int, life: float, gap := 0.13, from := 0) -> void:
	for i in count:
		var tone: Array = VIOLET if (i + from) % 4 == 3 else GOLD if (i + from) % 4 == 1 else SILVER
		_pluck(root, at + Vector3(-wide * 0.5, gap * i, -gap * 0.55 * i), Vector3(wide, 0, 0), tone, life, 0.08, 0.04 * i, 0.09)


# --------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := _form(rec)
	var glow := _glow(f)
	match rec.ground:
		"long_pulse":
			_rings(root, glow, [[1.3 * sc, 0.1, 0.0], [0.9 * sc, 0.1, 0.07]], 0.5)
			PaneFx.pool(root, Color(GOLD[1]), 1.6 * sc, 0.45, 0.45)
			if f == 3:
				_orbit(root, Vector3(0, 1.0, 0) * sc, 1.1 * sc, 0.20 * sc, 5, 5, 0.6)
		"held_note":
			match f:
				1:
					# One string, from the floor to over their head, is struck.
					_pluck(root, Vector3(0.55, 0.05, 0) * sc, Vector3(0, 2.1, 0) * sc, GOLD, 0.8, 0.11, 0.0, 0.16)
					_pluck(root, Vector3(-0.55, 0.05, 0) * sc, Vector3(0, 2.1, 0) * sc, GOLD, 0.8, 0.08, 0.08, 0.12)
				2:
					_stack(root, Vector3(0, 0.45, 0.45) * sc, 1.5 * sc, 5, 0.85, 0.24 * sc)
				3:
					_orbit(root, Vector3(0, 0.6, 0) * sc, 0.9 * sc, 0.20 * sc, 3, 3, 0.9, Vector3(0.3, 0, 0.15), 3.0)
					_orbit(root, Vector3(0, 1.3, 0) * sc, 0.75 * sc, 0.17 * sc, 3, 3, 0.9, Vector3(-0.25, 0, -0.2), -3.0, 0.08)
			PaneFx.pool(root, Color(GOLD[1]), 1.3 * sc, 0.8, 0.4)
		"kick_pulse":
			RayFx.light(root, glow, [[Vector3(0, 1.0 * sc, 0.25 * sc), Vector3(0, -0.95 * sc, 0.1 * sc), 0.7 * sc, 0.0]], 0.22, {"tip": 0.02, "boil": 0.5, "flow": 14.0})
			# A clean ripple out to its reach, and one more for each form.
			var rows := []
			for i in 1 + f:
				rows.append([3.0 - 0.6 * i, 0.12 + 0.03 * i, 0.05 * i, Vector3.ZERO, 0.22 - 0.05 * i])
			_rings(root, glow, rows, 0.5, Vector2(0.12, 1.0))
			if f == 2:
				_rings(root, VIOLET, [[2.7, 0.2, 0.04, Vector3.ZERO, 0.08]], 0.5, Vector2(0.12, 1.0))
			if f == 3:
				_orbit(root, Vector3(0, 0.35, 0), 2.6, 0.30, 7, 7, 0.6, Vector3.ZERO, 1.6)
			PaneFx.pool(root, Color(GOLD[1]), 3.0, 0.5, 0.5)
		"standing":
			_rings(root, glow, [[1.6 * sc, 0.1, 0.0], [1.2 * sc, 0.1, 0.06], [0.8 * sc, 0.1, 0.12]], 0.7)
			if f == 2:
				_stack(root, Vector3(0, 0.7, 0.4) * sc, 1.7 * sc, 5, 0.8, 0.18 * sc)
			elif f == 3:
				_orbit(root, Vector3(0, 1.0, 0) * sc, 1.35 * sc, 0.24 * sc, 7, 7, 1.0, Vector3(0.35, 0, 0.1), 2.6)
				_orbit(root, Vector3(0, 1.0, 0) * sc, 0.9 * sc, 0.18 * sc, 3, 3, 1.0, Vector3(-0.3, 0, -0.35), -3.4)
			PaneFx.pool(root, Color(GOLD[1]), 1.8 * sc, 0.7, 0.5)
		_:
			_rings(root, glow, [[0.5 * sc, 1.15 * sc, 0.0]], 0.35)


## Hold The Note, for as long as it lasts: a string beside them, a chord that
## keeps sounding, or two planets on a slow orbit.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "held_note":
		return
	SkinKit.painting = null
	var f := _form(rec)
	if f == 3:
		_orbit(root, Vector3(0, 0.95, 0) * sc, 0.78 * sc, 0.17 * sc, 4, 4, life, Vector3(0.28, 0, 0.2), 2.6)
	var out := []
	for i in int(life / 0.5):
		out.append([Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62) * sc), Vector3(0, 0.15 * sc, 0)), 0.5 * i, 0.08])
	StrandFx.up(root, StrandFx.hoop(), _glow(f), out, 0.95, {"climb": 1.4, "swell": Vector2(1.1, 0.9), "taper": 0.0})
	if f == 2:
		var more := []
		for i in int(life / 0.5):
			more.append([Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62) * sc), Vector3(0, 0.02 * sc, 0)), 0.5 * i, 0.06])
		StrandFx.up(root, StrandFx.hoop(), VIOLET, more, 0.95, {"climb": 1.4, "swell": Vector2(1.1, 0.9), "taper": 0.0})


func _gather() -> Gather:
	return Tuning.new()


## Long Pulse held: the rings close on the fork like a string drawn tight.
class Tuning extends "res://visuals/fx_kits/maser.gd".Gather:
	var _n := 0

	func _close(at: Node3D, turned: Basis, full: float) -> void:
		SkinKit.painting = null
		_n += 1
		var tone: Array = [GOLD, SILVER, VIOLET][_n % 3]
		StrandFx.up(at, StrandFx.hoop(), tone, [[Transform3D(turned * Basis.from_scale(Vector3.ONE * lerpf(0.5, 0.85, full)), Vector3.ZERO), 0.0, 0.08]],
				0.3, {"swell": Vector2(1.0, 0.12), "taper": 0.0, "strength": lerpf(0.7, 1.3, full)})


## Long Pulse let go: the light is as wide as the pulse is, and in it runs one
## line, a chord of five, or rings with a planet on each.
func lit(beam, a: Vector3, b: Vector3, w: float, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var f := _form(rec)
	var wide: float = maxf(beam.width, w)
	var way := b - a
	var far := way.length()
	var root := AbilityFx.spawn_root(a, 1.0)
	if root == null or far < 0.05:
		return root != null
	var dir := way / far
	var thin: float = clampf(w / wide, 0.05, 1.0) if beam.from_gun else 0.25
	RayFx.light(root, _glow(f), [[Vector3.ZERO, way, wide * 1.3, 0.0]], 0.45, {"tip": 0.03, "foot": 0.0, "boil": 0.15, "flow": 14.0, "throat": thin, "open_by": clampf(1.4 / far, 0.02, 0.6)}).power = 0.8
	var side := dir.cross(Vector3.UP).normalized()
	if f == 1:
		_pluck(root, Vector3.ZERO, way, GOLD, 0.55, 0.13, 0.0, 0.22)
	else:
		for i in 5:
			var off := side * (i - 2) * wide * 0.2
			var tone: Array = VIOLET if i in [0, 4] else GOLD if i == 2 else SILVER
			StrandFx.up(root, StrandFx.line(), tone, [PilotFx.span(off * 0.25, way + off, 0.02 * absi(i - 2), 0.10)], 0.5, {"taper": 0.0, "wriggle": 0.10, "wriggle_size": 1.6, "draw_time": 0.08})
	if f == 3:
		var turned := Basis(Quaternion(Vector3.UP, dir)) if dir.dot(Vector3.UP) > -0.99 else Basis.IDENTITY
		var hoops := []
		var n := clampi(int(far / 1.3), 1, 7)
		for i in n:
			hoops.append([Transform3D(turned * Basis.from_scale(Vector3.ONE * wide * 0.72), dir * (0.7 + 1.3 * i)), 0.03 * i, 0.09])
		StrandFx.up(root, StrandFx.hoop(), GOLD, hoops, 0.55, {"swell": Vector2(0.4, 1.0), "taper": 0.0})
		for i in n:
			PropFx.play(root, planet(i % WORLDS.size()), 1, 0.75, far + 2.0, func(_k: int, t: float) -> Transform3D:
				var s := PropFx.pop(t - 0.03 * i, 0.6, 0.08, 0.18) * 0.30 * float(WORLDS[i % WORLDS.size()][2])
				var x := t * 7.0 + i * 1.3
				return Transform3D(Basis.from_scale(Vector3.ONE * s), dir * (0.7 + 1.3 * i) + (side * cos(x) + side.cross(dir) * sin(x)) * wide * 0.72) if s > 0.0 else PropFx.GONE, {"glow": 1.4}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It lights the deck it passes over.
	var strip_ := Node3D.new()
	strip_.position.y = -a.y
	strip_.rotation.y = atan2(dir.x, dir.z)
	root.add_child(strip_)
	var pool := PaneFx.pool(strip_, Color(GOLD[1]), 1.0, 0.5, 0.4)
	pool.scale = Vector3(wide * 0.8, far * 0.62, 1)
	pool.position.z = far * 0.5
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, src) -> void:
	SkinKit.painting = null
	if not rec.ground in ["long_pulse", "kick_pulse"]:
		return
	_ring_out(root, _form(rec), sc, src)


## What a struck body sounds like: a ring, a chord, or a small sky.
func _ring_out(root: Node3D, f: int, sc: float, _src) -> void:
	match f:
		1:
			_rings(root, GOLD, [[0.85 * sc, 0.0, 0.0, Vector3(0.9, 0, 0), 0.12]], 0.4, Vector2(0.2, 1.0))
			_pluck(root, Vector3(-0.7, 0.25, 0.3) * sc, Vector3(1.4, 0, 0) * sc, GOLD, 0.45, 0.10, 0.0, 0.14)
		2:
			_stack(root, Vector3(0, -0.2, 0.4) * sc, 1.5 * sc, 4, 0.5, 0.17 * sc)
			_rings(root, SILVER, [[0.85 * sc, 0.0, 0.0, Vector3(0.9, 0, 0), 0.11]], 0.4, Vector2(0.2, 1.0))
		3:
			_orbit(root, Vector3.ZERO, 0.95 * sc, 0.22 * sc, 5, 5, 0.6, Vector3(0.5, 0, 0.15), 4.0)
			_rings(root, VIOLET, [[0.7 * sc, 0.0, 0.03, Vector3(0.9, 0, 0), 0.10]], 0.4, Vector2(0.2, 1.0))


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := _form(rec)
	if what == "in_phase" or what.begins_with("passive_phase_"):
		var n := clampi(int(ev.get("n", 1)), 1, 5)
		_beam(u, target, n, f)
		_count(root, n, f)
	elif what == "note" and AbilityFx._ok(u) and AbilityFx.viewer_sees(u):
		var life := float(ev.get("dur", 4.0))
		var body := AbilityFx.attach_root(u, life + 1.0)
		if body != null:
			aura(body, rec, life, AbilityFx._scale(u))
	elif what == "r_break":
		# The string snaps: both halves fly apart.
		for s: float in [-1.0, 1.0]:
			_pluck(root, Vector3(0.1 * s, 1.05, 0.2), Vector3(0.9 * s, 0.35, 0), GOLD, 0.35, 0.10, 0.0, 0.3)
		_rings(root, _glow(f), [[0.75, 1.05, 0.0], [0.45, 1.05, 0.05]], 0.32, Vector2(0.2, 1.0))


## The beam of an attack that just landed, thicker for each one in a row: a
## line, as many lines as there were hits, or a line with a planet that ran it.
func _beam(u, target, n: int, f: int) -> void:
	if not AbilityFx._ok(u) or not AbilityFx._ok(target) or not AbilityFx.viewer_sees(u):
		return
	var tip: Variant = GunShots.muzzle(u)
	var a: Vector3 = tip if tip != null else u.global_position + FORK.rotated(Vector3.UP, u.rotation.y)
	var way: Vector3 = target.global_position + Vector3(0, 1.05, 0) - a
	var root := AbilityFx.spawn_root(a, 0.6)
	if root == null or way.length() < 0.3:
		return
	RayFx.light(root, _glow(f), [[Vector3.ZERO, way, 0.12 + 0.05 * n, 0.0]], 0.2 + 0.02 * n, {"tip": 0.02, "foot": 0.0, "boil": 0.1, "flow": 12.0})
	if f == 2:
		var side := way.cross(Vector3.UP).normalized()
		for i in n:
			var off := side * (i - (n - 1) * 0.5) * 0.10 + Vector3(0, (i % 2) * 0.05, 0)
			_pluck(root, off * 0.4, way + off * 0.6, VIOLET if i == 4 else GOLD if i % 2 else SILVER, 0.3 + 0.02 * n, 0.07, 0.0, 0.06)
	else:
		_pluck(root, Vector3.ZERO, way, GOLD, 0.28 + 0.03 * n, 0.08 + 0.01 * n, 0.0, 0.06 + 0.03 * n)


## How many hits in a row, over the one who was hit: lines that stack up, or
## planets that wake one by one.
func _count(root: Node3D, n: int, f: int) -> void:
	match f:
		1:
			var rows := []
			for i in n:
				rows.append([0.34 + 0.1 * i, 1.05, 0.03 * i, Vector3(0.75, 0, 0), 0.08])
			_rings(root, GOLD, rows, 0.3 + 0.03 * n, Vector2(0.4, 1.0))
		2:
			_stack(root, Vector3(0, 0.85, 0.45), 0.8 + 0.08 * n, n, 0.45 + 0.03 * n, 0.12)
		3:
			_orbit(root, Vector3(0, 1.05, 0), 0.85, 0.21, 5, n, 0.7, Vector3(0.45, 0, 0.1), 1.6)
			if n == 5:
				_rings(root, VIOLET, [[1.05, 1.05, 0.05, Vector3(0.45, 0, 0.1), 0.10]], 0.6, Vector2(0.5, 1.15))


func shot_landed(root: Node3D, rec: Dictionary, _u) -> bool:
	SkinKit.painting = null
	_rings(root, _glow(_form(rec)), [[0.42, 0.0, 0.0, Vector3(0.75, 0, 0), 0.09]], 0.28, Vector2(0.2, 1.0))
	return true


# --------------------------------------------------------- Standing Wave

func _lock() -> Lock:
	return Chord.new()


## The wave that stands still, as strings: one, five side by side, or five with
## a planet at every knot.
class Chord extends "res://visuals/fx_kits/maser.gd".Lock:
	var _lines: Array[MeshInstance3D] = []
	var _worlds: Array[MeshInstance3D] = []
	var _shape := 1

	func _ready() -> void:
		_shape = clampi(SkinKit.form_shown("maser", from), 1, 3)
		var was := SkinKit.painting
		SkinKit.painting = null
		super()
		# Maser's own two ribbons and core, in gold.
		_wave.material_override.set_shader_parameter("body", Color(GOLD[1]))
		_wave.material_override.set_shader_parameter("heart", Color(GOLD[2]))
		for i in 3:
			_core.mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(GOLD[i]))
		if _shape >= 2:
			for i in 4:
				var line := Wave.along(self, Vector3.BACK, 0.2, 4.0, 0.0)
				line.material_override.set_shader_parameter("body", Color((VIOLET if i in [0, 3] else SILVER)[1]))
				line.material_override.set_shader_parameter("heart", Color((VIOLET if i in [0, 3] else SILVER)[2]))
				line.material_override.set_shader_parameter("thick", 0.035)
				_lines.append(line)
		if _shape == 3:
			var kit = load("res://visuals/fx_kits/skins/maser_music_of_the_spheres.gd")
			var mat := ShaderMaterial.new()
			mat.shader = PropFx.SHADER
			mat.set_shader_parameter("glow", 1.4)
			for i in 9:
				var w := MeshInstance3D.new()
				w.mesh = kit.planet(i % WORLDS.size())
				w.material_override = mat
				w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				w.visible = false
				add_child(w)
				_worlds.append(w)
		SkinKit.painting = was

	func _follow(delta: float) -> void:
		super(delta)
		if not visible:
			return
		var full := clampf(_t / maxf(life, 0.1), 0.0, 1.0)
		var side := _wave.basis.x.normalized()
		var base: ShaderMaterial = _wave.material_override
		for i in _lines.size():
			var line := _lines[i]
			var off: Vector3 = side * float([-2, -1, 1, 2][i]) * lerpf(0.07, 0.13, full)
			line.basis = _wave.basis
			line.position = _wave.position + off
			var m: ShaderMaterial = line.material_override
			m.set_shader_parameter("turns", base.get_shader_parameter("turns"))
			m.set_shader_parameter("high", float(base.get_shader_parameter("high")) * (0.75 - 0.12 * absi(i * 2 - 3)))
			m.set_shader_parameter("power", float(base.get_shader_parameter("power")) * 0.8)
		for i in _worlds.size():
			var w := _worlds[i]
			w.visible = _knots[i].visible and _gone <= 0.0
			w.position = _knots[i].position
			w.rotation.y += delta * 2.0
			w.scale = Vector3.ONE * 0.24 * float(WORLDS[i % WORLDS.size()][2]) * lerpf(0.8, 1.4, full) * power


# ------------------------------------------------- recall and death

## They have become one string of light. It is plucked, and is gone.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _form(rec)
	_pluck(root, Vector3(0, 0.05, 0), Vector3(0, 2.2 * sc, 0), GOLD, 0.8, 0.13, 0.0, 0.30)
	_rings(root, _glow(f), [[1.0 * sc, 1.1 * sc, 0.05, Vector3(PI / 2.0, 0, 0), 0.10], [1.5 * sc, 1.1 * sc, 0.13, Vector3(PI / 2.0, 0, 0), 0.07]], 0.7, Vector2(0.1, 1.0))
	if f == 3:
		_orbit(root, Vector3(0, 1.1, 0) * sc, 0.8 * sc, 0.18 * sc, 5, 5, 0.8, Vector3(0.3, 0, 0.1), 5.0)
	return true


## The tone fades. When they are gone, one last ring goes out over the floor.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _form(rec)
	MomentKit.later(root, 1.55, func() -> void:
		_rings(root, _glow(f), [[1.7 * sc, 0.1, 0.0], [1.1 * sc, 0.1, 0.16], [0.6 * sc, 0.1, 0.32]], 1.1, Vector2(0.1, 1.0))
		_pluck(root, Vector3(0, 0.1, 0), Vector3(0, 1.5 * sc, 0), GOLD, 1.0, 0.09, 0.0, 0.10)
		if f >= 2:
			_orbit(root, Vector3(0, 0.7, 0) * sc, 0.7 * sc, 0.17 * sc, 3 if f == 2 else 7, 3 if f == 2 else 7, 1.2, Vector3(0.3, 0, 0.1), 1.2))
	return true
