extends "res://visuals/fx_kits/drydock.gd"
## Leviathan Works (Drydock): the yard's rivets and the sea it launches into.
## Sea water rolls out in rings, the steel whale's tail comes down on what he
## clamps, and in the last form the whale itself swims round his dock.

const Harbor := preload("res://visuals/fx_kits/skins/harbor.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const WATER := [Color("0D4A66"), Color("48B4C8"), Color("F0FDFF")]
const FOAM := ["1E8AA0", "9CE8F0", "FFFFFF"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/drydock_leviathan_works.gdshader")


func _ring_wave(root: Node3D, r: float, tall: float, life := 0.8) -> void:
	TideFx.wave(root, WATER, r * 0.35, r, tall, life, {"swirl": 0.35, "thick": 0.65})


func _rivets(root: Node3D, count: int, at: Vector3, size := 1.0) -> void:
	TossFx.fling(root, MomentKit.mesh("rivet"), Color("8A6A3A"), Color("FFC85A"), count, at, {"out": 2.8 * size, "up": 3.8 * size, "size": 0.20 * size, "heat": 0.9, "life": 0.8})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	match rec.ground:
		"bolt_hole":
			Sea.splash(root, WATER, Vector3(0, 0.15, 0), 0.8 * sc, 10)
			_rivets(root, 2 + 2 * f, Vector3(0, 1.0, 0) * sc)
		"scaffold":
			_weld(root, Vector3(0.5, 0.7, 0.3) * sc)
			_ring_wave(root, 1.5 * sc, 0.45 * sc, 0.6)
			_rivets(root, 3 + 2 * f, Vector3(0, 0.6, 0) * sc)
		"tow_clamp":
			_claws(root, 4, 0.75 * sc, 0.8 * sc, 0.4)
			Sea.splash(root, WATER, Vector3(0, 0.15, 0), 1.2 * sc, 16)
		"dry_dock":
			_ring_wave(root, 2.4 * sc, 0.8 * sc, 0.9)
			for i in 3:
				_weld(root, Vector3(sin(TAU * i / 3.0), 0.7, cos(TAU * i / 3.0)) * 0.95 * sc, 1.1)
			_rivets(root, 6 + 3 * f, Vector3(0, 1.0, 0) * sc, 1.2)
		_:
			Sea.pool(root, WATER, 0.95 * sc, 0.9, {"thick": 0.4})
			_weld(root, Vector3(0.55, 0.6, 0.25) * sc, 0.8, 9)
			Sea.bubbles(root, Color(FOAM[1]), 5 + 2 * f, 0.7 * sc, 1.4 * sc, 0.9)
			if f == 3:
				Harbor.swim(root, 0.95 * sc, 0.62 * sc, 1.1, PI * 0.5, PI * 1.1, 0.9 * sc, 0.4 * sc, 1.0, true)


## Whoever he mends: hull plates, a weld, and clean water round their feet.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	SkinKit.painting = null
	_patch(root, 4, 0.85 * sc, Vector3(0.6, 0.75, 0.6) * sc, 0.8)
	_weld(root, Vector3(0.6, 0.65, 0.3) * sc, 0.8, 9)
	Sea.pool(root, WATER, 0.9 * sc, 1.0, {"thick": 0.4})
	Sea.bubbles(root, Color(FOAM[1]), 5 + 2 * Harbor.form(rec), 0.7 * sc, 1.6 * sc, 0.9)
	return false


## The bolt drags a spiral of sea water, the clamp a bow wave.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	super(node, rec, w)
	var f := Harbor.form(rec)
	if rec.shape == "jaws":
		var wave := Node3D.new()
		wave.position = Vector3(0, -0.55, 0.5) * w
		node.add_child(wave)
		Sea.curl(wave, WATER, 1.9 * w, (0.55 + 0.1 * f) * w)
		return
	var coils := []
	for i in f:
		coils.append([Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, TAU * i / f) * Basis.from_scale(Vector3(w * 0.75, w * 3.0, w * 0.75)), Vector3(0, 0, w * 0.6)), 0.0, 0.22 * w])
	StrandFx.up(node, StrandFx.helix(1.6, 0.4), FOAM, coils, 60.0, {"spin": 12.0, "wisp": 0.4})


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	SkinKit.painting = null
	super(root, rec, sc, u, src)
	if rec.ground == "bolt_hole":
		Sea.splash(root, WATER, Vector3.ZERO, (0.8 + 0.15 * Harbor.form(rec)) * sc, 14)
		_rivets(root, 3 + Harbor.form(rec), Vector3.ZERO, 0.9)


func dash(u, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var sc := AbilityFx._scale(u)
	var lead := WakeFx.lead(u, 0.55 * sc)
	if lead != null:
		head(lead, rec, sc)
	WakeFx.behind(u, 0.9, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.45 if n % 2 == 0 else -0.45)
		Sea.splash(root, WATER, side + Vector3(0, 0.1, 0), 0.7, 7)
		Sea.pool(root, WATER, 0.75, 0.9, {"thick": 0.4, "spread": 0.2}))
	return true


## The clamp shuts, and the whale's tail comes down on it in a ring of sea.
func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	var f := Harbor.form(rec)
	super(area, root, rec, mat)
	Sea.pool(root, WATER, r * 0.95, 1.0, {"thick": 0.4, "spread": 0.2})
	if f > 1:
		Harbor.slap(root, Vector3(0, 0, -r * 0.75), Vector3.BACK, clampf(r * 0.62, 0.8, 1.35), 0.24, f == 3)
	MomentKit.later(root, 0.22 if f > 1 else 0.02, func() -> void:
		TideFx.wave(root, WATER, r * 0.25, r * 0.92, 0.5 + 0.12 * f, 0.6, {"swirl": 0.2, "thick": 0.7})
		Sea.splash(root, WATER, Vector3(0, 0.2, 0), 1.0 + 0.2 * f, 18))


## The steel the crew welds, and the water that comes with it.
func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	SkinKit.painting = null
	var plain := super(thing, root, rec)
	if thing is Construct and thing.kind in ["wall", "ring"]:
		var sea := Flood.new()
		sea.job = thing
		sea.form = Harbor.form(rec)
		thing.add_child(sea)
	return plain


## The sea along one Construct: a wall gets a line of spray as it goes up, a
## dock fills with water, and the whale swims round it.
class Flood extends Node3D:
	const H := preload("res://visuals/fx_kits/skins/harbor.gd")
	const S := preload("res://visuals/fx_kits/skins/sea.gd")
	var job
	var form := 1
	var _up := false

	func _process(_delta: float) -> void:
		if _up or job._time < job.delay:
			return
		_up = true
		var late: bool = job._time > job.delay + 0.3 or (job.visual_only and job.delay <= 0.0)
		var left: float = maxf(job.time_left(), 0.3)
		if job.kind == "ring":
			_fill(left, late)
		elif not late and Game.viewer_sees_landing(job.team, global_position):
			_spray()

	func _spray() -> void:
		var root := AbilityFx.spawn_root(global_position, 1.6)
		if root == null:
			return
		var a: Vector3 = (job.a - job.global_position) * Vector3(1, 0, 1)
		var b: Vector3 = (job.b - job.global_position) * Vector3(1, 0, 1)
		var n := clampi(int(a.distance_to(b) / 1.1), 3, 8)
		for i in n + 1:
			S.splash(root, WATER, a.lerp(b, float(i) / n), 0.85, 8, 0.03 * i)
		if form < 2:
			return
		# The whale comes over the wall from one end to the other.
		var way := (b - a).normalized()
		var side := Vector3.UP.cross(way)
		var far := a.distance_to(b)
		var size := 1.2 + 0.2 * form
		PropFx.play(root, H.whale(form == 3), 1, 1.0, far + 2.0, func(_i: int, t: float) -> Transform3D:
			var k := t / 1.0
			var tilt := Vector3(way.x, 0, way.z) * far + Vector3(0, 1.7 * PI * cos(PI * k), 0)
			var fore := tilt.normalized()
			return Transform3D(Basis(side, fore.cross(side), fore) * Basis.from_scale(Vector3.ONE * size * clampf(minf(k, 1.0 - k) / 0.12, 0.01, 1.0)), a.lerp(b, k) + Vector3(0, 0.3 + 1.7 * sin(PI * k), 0)), {"rough": 0.3, "metal": 0.2})

	func _fill(left: float, late: bool) -> void:
		var r: float = job.radius
		S.pool(self, WATER, r * 0.96, left + 0.4, {"thick": 0.30, "spread": 0.6})
		if not late:
			TideFx.wave(self, WATER, r * 0.2, r * 0.95, 0.9, 0.7, {"swirl": 0.3, "thick": 0.7})
		if form == 1:
			return
		# Round and round, just inside the wall.
		var laps := left / 2.6
		for i in form - 1:
			H.swim(self, r * 0.80, 1.15 + 0.25 * (form - 2), left, PI + PI * i, -TAU * laps, 0.12, 0.75, laps * 2.0, form == 3)


## Basic attack: the bolt gun's ram, in a burst of rivets and spray.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	var reach := clampf(gap - 0.2, 0.9, 1.9)
	RayFx.light(pivot, WELD, [[Vector3(0, 0, 0.3), Vector3(0, 0, reach - 0.3), 0.22, 0.0]], 0.2, {"tip": 0.1, "taper": -0.4})
	StrandFx.up(pivot, StrandFx.hoop(), FOAM, [[Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * (0.40 + 0.08 * f)), Vector3(0, 0, reach)), 0.03, 0.16]], 0.3, {"swell": Vector2(0.3, 1.1), "taper": 0.0})
	Sea.splash(pivot, WATER, Vector3(0, 0, reach), 0.40 + 0.08 * f, 6 + 2 * f)
	AbilityFx.particles(pivot, {"tex": "spark", "col": Color(1.8, 1.35, 0.55), "size": 0.07, "amount": 6 + 4 * f, "life": 0.45, "dir": Vector3.UP, "spread": 70.0, "speed": 3.4, "gravity": Vector3(0, -11, 0), "pos": Vector3(0, 0, reach), "once": true})
	return true


# ------------------------------------------------------- leaving and dying

## The whale has gone down with him and the last of the water hangs in one
## drop: it falls, and the deck closes over it.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.splash(root, WATER, Vector3(0, 0.8, 0) * sc, 0.45 * sc, 8)
	MomentKit.later(root, 0.18, func() -> void:
		_ring_wave(root, (0.9 + 0.15 * Harbor.form(rec)) * sc, 0.3 * sc, 0.7)
		Sea.splash(root, WATER, Vector3(0, 0.1, 0), 0.8 * sc, 14)
		Sea.pool(root, WATER, 0.9 * sc, 1.2, {"thick": 0.45, "spread": 0.2}))
	return true


## The dock drains: one knee goes down in the water, then the other, and the
## hull settles on its blocks. Times are the beats of the model's own death.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.pool(root, WATER, 1.6 * sc, 1.5, {"thick": 0.5, "spread": 0.8})
	Sea.splash(root, WATER, Vector3(0, 0.15, 0) * sc, 0.6 * sc, 9, 0.44)
	Sea.splash(root, WATER, Vector3(0, 0.15, 0) * sc, 0.75 * sc, 12, 0.84)
	MomentKit.later(root, 1.22, func() -> void:
		_dust(root, PuffFx.ring(10, 0.8 * sc, 0.7 * sc, 1.6, 0.4), 0.8, 0.3)
		_weld(root, Vector3(0, 0.3, 0) * sc, 0.7, 10))
	MomentKit.later(root, 1.58, func() -> void:
		_rivets(root, 10, Vector3(0, 0.4, 0) * sc, 0.8)
		Sea.splash(root, WATER, Vector3(0, 0.3, 0) * sc, 0.6 * sc, 10)
		_dust(root, PuffFx.ring(10, 0.5 * sc, 0.8 * sc, 1.4, 0.4), 0.9, 0.35))
	return true
