extends "res://visuals/fx_kits/accretor.gd"
## Sunken Temple (Accretor): the water carries a drowned temple's stones to him.
## Cut blocks and column drums swirl in, wall him up, roll with him, and for
## Core Collapse the whole colonnade falls in on the crowd. Presentation only.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const Deep := preload("res://visuals/fx_kits/skins/deep.gd")
const WATER := [Color("0B4650"), Color("3AC4C0"), Color("EAFFFA")]
const TEAL := ["0E7C80", "5AE8DC", "F2FFFC"]
const SILT := [Color("4E6A66"), Color("CFE2D6")]
const BUBBLE := Color("A8FFF2")
const MARBLE := Color("E8E2CE")
const SHADE := Color("A9AC9C")
const MOSS := Color("4FA08C")


# ---------------------------------------------------------------- stones

## A cut block about 1 m across, a lit key pattern on both faces.
static func _block() -> ArrayMesh:
	return PropFx.made("temple:block", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, -0.19, 0), Vector3(1.0, 0.2, 0.68), MARBLE * Color(1, 1, 1, 0))
		PropFx.box(st, Vector3(0, 0.02, 0), Vector3(0.9, 0.24, 0.6), SHADE * Color(1, 1, 1, 0))
		PropFx.box(st, Vector3(0, 0.22, 0), Vector3(1.0, 0.18, 0.68), MARBLE * Color(1, 1, 1, 0))
		PropFx.box(st, Vector3(0.08, 0.325, 0.02), Vector3(0.76, 0.05, 0.5), MOSS * Color(1, 1, 1, 0))
		for s: float in [-1.0, 1.0]:
			for i in 4:
				PropFx.box(st, Vector3(-0.33 + 0.22 * i, 0.02, 0.3 * s), Vector3(0.12, 0.12, 0.04), PropFx.paint("6AFFE0", 0.8)))


## A fluted piece of a column, about 1 m across, lying on its axis Y.
static func _drum() -> ArrayMesh:
	return PropFx.made("temple:drum", func(st: SurfaceTool) -> void:
		_flutes(st, 0.42, -0.34, 0.34)
		PropFx.lathe(st, [[0.0, 0.34, SHADE * Color(1, 1, 1, 0)], [0.42, 0.34, MARBLE * Color(1, 1, 1, 0)]], 12)
		PropFx.lathe(st, [[0.42, -0.34, MARBLE * Color(1, 1, 1, 0)], [0.0, -0.34, SHADE * Color(1, 1, 1, 0)]], 12))


static func _flutes(st: SurfaceTool, r: float, from: float, to: float, top := 1.0) -> void:
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 0.72) / 12.0
		var c := TAU * (i + 1) / 12.0
		var at := func(x: float, y: float, k: float) -> Vector3: return Vector3(sin(x) * r * k, y, cos(x) * r * k)
		PropFx.face(st, [at.call(a, from, 1.0), at.call(b, from, 1.0), at.call(b, to, top), at.call(a, to, top)], MARBLE * Color(1, 1, 1, 0))
		PropFx.face(st, [at.call(b, from, 1.0), at.call(c, from, 0.86), at.call(c, to, top * 0.86), at.call(b, to, top)], SHADE * Color(1, 1, 1, 0))


## A whole column one unit tall standing on y = 0.
static func _column() -> ArrayMesh:
	return PropFx.made("temple:column", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.03, 0), Vector3(0.34, 0.06, 0.34), MARBLE * Color(1, 1, 1, 0))
		_flutes(st, 0.125, 0.06, 0.86, 0.84)
		PropFx.lathe(st, [[0.105, 0.80, PropFx.paint("6AFFE0", 0.9)], [0.115, 0.83, MOSS * Color(1, 1, 1, 0)], [0.17, 0.90, MARBLE * Color(1, 1, 1, 0)]], 12)
		PropFx.box(st, Vector3(0, 0.95, 0), Vector3(0.38, 0.1, 0.38), MARBLE * Color(1, 1, 1, 0)))


static func _silt(root: Node3D, puffs: Array, life := 0.7, thick := 0.4) -> void:
	PuffFx.burst(root, SILT[0], SILT[1], puffs, life, thick)


static func _rings(root: Node3D, r: float, life: float, from: float, to: float, width: float, heights: Array, delay := 0.0) -> void:
	var out := []
	for i in heights.size():
		out.append([Transform3D(Basis.from_scale(Vector3.ONE * r * (1.0 - 0.08 * i)), Vector3(0, heights[i], 0)), delay + 0.03 * i, width])
	StrandFx.up(root, StrandFx.hoop(), TEAL, out, life, {"swell": Vector2(from, to), "taper": 0.0})


# --------------------------------------------------------------- effects

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"gather":
			Deep.gather(root, _block(), 9, 3.0 * sc, 0.5 * sc, 0.65, 1.1 * sc)
			Deep.gather(root, _drum(), 7, 2.3 * sc, 0.4 * sc, 0.6, 1.1 * sc, 0.08)
			StrandFx.up(root, AbilityFx.MONOLITH._spiral(), TEAL, AbilityFx.MONOLITH._arms(5, 3.6 * sc, 0.5 * sc, 0.42), 0.7, {"spin": 4.0, "wisp": 0.6, "swell": Vector2(1.0, 0.45), "taper": 0.9})
			Sea.bubbles(root, BUBBLE, 14, 2.2 * sc, 1.6 * sc, 0.8)
		"bedrock":
			_rings(root, 2.2 * sc, 0.35, 1.0, 0.35, 0.36, [0.3 * sc, 1.2 * sc])
			Deep.stand(root, _column(), Deep.ring(7, 1.15 * sc, Vector3(1.1, 1.75, 1.1) * sc, 0.0, 0.0, 0.0, 0.7), 0.6)
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.0 * sc, 14)
		"roll":
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.2 * sc, 18)
			Deep.toss(root, _block(), 5, Vector3(0, 0.3, 0), 2.0, 3.0, 0.34 * sc, 0.6)
		"collapse":
			# The temple's well opens over his head; land() brings the stones in.
			HoleFx.open(root, Vector3(0, 2.75 * sc, -0.2), 0.34 * sc, TEAL, 0.6, {"open": 0.08, "shut": 0.25, "spin": 5.0, "tilt": 0.4})
			Deep.stand(root, _column(), Deep.ring(8, 1.1 * sc, Vector3(1.0, 1.5, 1.0) * sc, 0.25, 0.0, 0.2, 0.7), 0.5)
			Sea.bubbles(root, BUBBLE, 14, 1.0 * sc, 2.4 * sc, 0.8)
		"plating":
			Deep.gather(root, _block(), 6, 1.7 * sc, 0.45 * sc, 0.45, 0.9 * sc)
			_rings(root, 1.5 * sc, 0.35, 1.0, 0.5, 0.24, [0.7 * sc])
			Sea.bubbles(root, BUBBLE, 6, 0.8 * sc, 1.2 * sc, 0.6)
		"knocked_loose":
			Deep.toss(root, _block(), 6, Vector3(0, 1.0 * sc, 0), 3.0, 2.2, 0.36 * sc, 0.65)
			Sea.bubbles(root, BUBBLE, 5, 0.5 * sc, 1.0 * sc, 0.5)
		_:
			Deep.circle(root, _block(), 6, 1.05 * sc, 0.8 * sc, Vector3.ONE * 0.32 * sc, 0.8, {"laps": 0.35, "spread": 0.3})


## Gather: the stones start in from as far out as it reaches. Dense: temple
## walls close round him, for as long as he is hardened.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground == "gather":
		var reach := maxf(float(ev.get("rng", 8.0)), 2.0)
		Deep.gather(root, _block(), 12, reach * 0.95, 0.72, 0.55, 0.9, 0.0, 0.5)
		Deep.gather(root, _drum(), 10, reach * 0.8, 0.55, 0.55, 0.9, 0.04, 0.6)
		_rings(root, reach, 0.5, 1.0, 0.1, 0.3, [0.25])
		TideFx.wave(root, WATER, reach * 0.85, 0.6, 0.45, 0.6, {"swirl": 0.8, "thick": 0.5})
		return
	if rec.ground != "bedrock":
		return
	var sc := AbilityFx._scale(u)
	var coat := OrbitFx.wear(u, "Dense", maxf(float(ev.get("dur", 3.0)), 0.3))
	coat.on_break = func(at: Node3D) -> void:
		Deep.toss(at, _block(), 10, Vector3(0, 0.8 * sc, 0), 2.6, 2.4, 0.42 * sc, 0.7)
		Sea.bubbles(at, BUBBLE, 10, 0.8 * sc, 1.4 * sc, 0.7)
	var look := {"laps": 0.05, "from": 3.2, "bob": 0.012}
	Deep.circle(coat, _block(), 8, 1.02 * sc, 0.32 * sc, Vector3(0.78, 0.9, 0.5) * sc, 600.0, look)
	Deep.circle(coat, _block(), 8, 0.99 * sc, 0.80 * sc, Vector3(0.76, 0.8, 0.5) * sc, 600.0, look.merged({"laps": -0.05, "delay": 0.07, "turn": 0.4}, true))
	Deep.circle(coat, _drum(), 5, 1.12 * sc, 1.25 * sc, Vector3.ONE * 0.3 * sc, 600.0, look.merged({"laps": 0.16, "delay": 0.14, "bob": 0.05}, true))


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	if rec.ground != "collapse":
		return
	SkinKit.painting = null
	# Core Collapse: a colonnade stands up on the rim, falls in on him, and the
	# blocks pile up where it crushed them.
	var r: float = area.radius
	var count := 11
	var tall := r * 0.62
	PropFx.play(root, _column(), count, 0.95, r * 1.5, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / count
		var up := clampf(t / 0.09, 0.0, 1.0)
		var fall := clampf((t - 0.08 - 0.05 * RiseFx.odd(i * 3)) / 0.26, 0.0, 1.0)
		var gone := clampf((0.95 - t) / 0.25, 0.0, 1.0)
		var turn := Basis(Vector3.UP, a + PI) * Basis(Vector3.RIGHT, fall * fall * 1.42)
		return Transform3D(turn * Basis.from_scale(Vector3(1.7, tall, 1.7)), Vector3(sin(a) * r * 0.93, -tall * (1.0 - up) - 0.7 * (1.0 - gone), cos(a) * r * 0.93)))
	Deep.gather(root, _block(), 16, r * 0.95, 0.85, 0.42, 0.7, 0.0, 0.9)
	Deep.gather(root, _drum(), 9, r * 0.8, 0.75, 0.4, 0.6, 0.03, 1.2)
	_rings(root, r * 0.95, 0.4, 1.0, 0.12, 0.55, [0.3, 1.0, 1.7])
	TideFx.wave(root, WATER, r * 0.92, 1.0, 1.0, 0.45, {"swirl": 0.5, "thick": 0.7})
	var heap := []
	for i in 13:
		var a := i * 2.39996
		var far := 1.15 + 1.55 * RiseFx.odd(i * 3 + 1)
		heap.append([Transform3D(Basis(Vector3.UP, a * 1.7) * Basis(Vector3.RIGHT, 0.5 * (RiseFx.odd(i * 5) - 0.5)) * Basis.from_scale(Vector3.ONE * (0.85 + 0.3 * RiseFx.odd(i * 7))), Vector3(sin(a) * far, 0.3 + 0.14 * RiseFx.odd(i), cos(a) * far)), 0.24 + 0.05 * RiseFx.odd(i * 9)])
	Deep.stand(root, _block(), heap, 0.8, 0.12, 0.25)
	# The gong: a ring rolls back out.
	_rings(root, r * 0.9, 0.45, 0.15, 1.0, 0.45, [0.25], 0.3)
	_silt(root, PuffFx.ring(12, 1.2, r * 0.32, r * 1.1, 0.7, 0.28), 0.8, 0.4)
	Sea.bubbles(root, BUBBLE, 24, r * 0.7, 2.2, 1.0, 0.2)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "gather" or rec.ground == "roll":
		SkinKit.painting = null
		Deep.toss(root, _block(), 7 if rec.ground == "roll" else 4, Vector3.ZERO, 3.0, 3.4, 0.32, 0.65)
		Sea.splash(root, WATER, Vector3.ZERO, 0.7 * sc, 9)


func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "roll":
		return false
	var wheel := TempleWheel.new()
	wheel.kit = self
	wheel.target = u
	AbilityFx.spawn_into_world(wheel, Vector3(u.global_position.x, 0, u.global_position.z))
	return true


## Roll: his temple stands up into a wheel of blocks round him and throws the
## water out behind.
class TempleWheel extends Node3D:
	const STEP := 0.8
	var kit
	var target
	var _last := Vector3.INF
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0
	var _ring := Node3D.new()
	var _n := 0

	func _ready() -> void:
		var sc := AbilityFx._scale(target)
		add_child(_ring)
		var look := {"laps": 2.4, "enter": 0.08, "from": 1.6, "bob": 0.0}
		Deep.circle(_ring, kit._block(), 9, 1.12 * sc, 0.26 * sc, Vector3(0.7, 0.75, 0.55) * sc, 60.0, look)
		Deep.circle(_ring, kit._block(), 9, 1.12 * sc, -0.26 * sc, Vector3(0.7, 0.75, 0.55) * sc, 60.0, look.merged({"turn": 0.35}))
		Deep.circle(_ring, kit._drum(), 6, 1.3 * sc, 0.0, Vector3(0.4, 0.5, 0.4) * sc, 60.0, look)

	func _process(delta: float) -> void:
		_t += delta
		if not is_instance_valid(target) or not target.is_inside_tree() or _t > 1.5 or (_dash_watch.over(target, _t)):
			queue_free()
			return
		visible = AbilityFx.viewer_sees(target)
		var here := Vector3(target.global_position.x, 0, target.global_position.z)
		global_position = here + Vector3(0, 1.0 * AbilityFx._scale(target), 0)
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		if way.length() > 0.05:
			# The wheel's axle lies across the way he goes.
			_ring.basis = Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.BACK, -PI / 2.0)
		if way.length() < STEP:
			return
		var at := (_last + here) * 0.5
		_last = here
		_n += 1
		if not visible or not Game.viewer_sees_landing(int(target.get("team")), at):
			return
		var root := AbilityFx.spawn_root(at, 1.1)
		if root == null:
			return
		Sea.splash(root, WATER, Vector3(0, 0.15, 0), 0.75, 9)
		if _n % 2 == 0:
			Deep.toss(root, kit._block(), 2, Vector3(0, 0.3, 0), 1.6, 2.2, 0.3, 0.6)


# ------------------------------------------------------ leaving and dying

## The closed temple is lifted out of the sea (the model's own recall): the
## water it stood in runs together under it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, WATER, 1.8 * sc, 1.5, {"thick": 0.7, "spread": 0.3})
	Sea.splash(root, WATER, Vector3(0, 0.3, 0), 1.2 * sc, 20)
	Deep.toss(root, _block(), 6, Vector3(0, 1.4 * sc, 0), 1.0, 1.0, 0.22 * sc, 0.8)
	StrandFx.up(root, StrandFx.hoop(), TEAL, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, 0.2, 0)), 0.0, 0.3], [Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 0.6, 0)), 0.1, 0.24]],
		0.9, {"taper": 0.0, "climb": 3.0, "swell": Vector2(1.0, 0.5)})
	MomentKit.later(root, 0.3, func() -> void:
		Sea.bubbles(root, BUBBLE, 14, 0.9 * sc, 2.0 * sc, 0.9))
	return true


## He sits down into a heap of blocks. The heap and the crab are the model's.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	# The dome reaches the floor at 0.55, he sits down at 0.87.
	_silt(root, PuffFx.ring(6, 0.6 * sc, 0.7 * sc, 1.2, 0.4, 0.52), 0.7, 0.35)
	_silt(root, PuffFx.ring(10, 0.7 * sc, 0.9 * sc, 1.6, 0.5, 0.86), 0.9, 0.45)
	Sea.pool(root, WATER, 1.7 * sc, VoyagerMoments.BODY_GONE + 1.2, {"thick": 0.4, "spread": 1.2})
	Sea.bubbles(root, BUBBLE, 12, 0.9 * sc, 1.8 * sc, 1.2)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		_silt(root, PuffFx.ring(10, 0.6 * sc, 0.9 * sc, 1.2, 0.6), 0.9, 0.5)
		Sea.bubbles(root, BUBBLE, 14, 0.9 * sc, 1.6 * sc, 1.0))
	return true
