extends "res://visuals/fx_kits/hawser.gd"
## World Anchor (Hawser): ship's chain in place of rope, and a splash of blue
## stars where it comes down. Hook, then rising chains, then the star anchor.

const Harbor := preload("res://visuals/fx_kits/skins/harbor.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const STAR := ["2A5E9C", "8CC8FF", "FFFFFF"]
const WATER := [Color("10304E"), Color("5A98C8"), Color("F4FAFF")]
const SPRAY := [Color("4E6274"), Color("DCE8F2")]
## Iron, and the paler chain that rises by itself.
const IRON := ["3C4654", "8C9CB0"]
const PALE_IRON := ["5E7690", "DCEBFA"]
## This script, for the nodes further down to call.
const World := preload("res://visuals/fx_kits/skins/hawser_world_anchor.gd")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/hawser_world_anchor.gdshader")


static func _metal(f: int) -> Array:
	return PALE_IRON if f == 3 else IRON


static func _mist(root: Node3D, count: int, r: float, size: float, out := 1.8, life := 0.7) -> void:
	PuffFx.burst(root, SPRAY[0], SPRAY[1], PuffFx.ring(count, r, size, out, 0.6), life, 0.4)


## Chains that climb out of the deck round her by themselves.
static func _rising(root: Node3D, f: int, r: float, tall: float, life: float) -> void:
	var c := _metal(f)
	for i in 1 + f:
		var a := PI + (i - f * 0.5) * 1.25
		var pts := []
		for k in 9:
			var v := k / 8.0
			var b := a + 0.7 * v
			pts.append(Vector3(sin(b) * r * (1.0 - 0.25 * v), tall * v, cos(b) * r * (1.0 - 0.25 * v)))
		Harbor.chain(root, pts, life, 0.26, 0.22, -0.3, c[0], c[1])


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	var c := _metal(f)
	match rec.ground:
		"belay_line":
			_mist(root, 10, 0.5 * sc, 0.8 * sc, 2.4)
			Harbor.hoop(root, 0.85 * sc, 0.25, 0.34 * sc, 0.8, 1.5, 1.8, 0.0, c[0], c[1])
			Harbor.stars(root, 3 + 4 * f, Vector3(0, 0.4, 0), 2.2, 3.6)
		"whirled_rope":
			_mist(root, 12, 0.7 * sc, 0.9 * sc, 2.2)
			_rising(root, f, 1.05 * sc, 1.9 * sc, 0.75)
			Harbor.stars(root, 4 + 5 * f, Vector3(0, 0.8, 0), 2.6, 4.4)
		"throw_line":
			Harbor.hoop(root, 0.62 * sc, 1.0 * sc, 0.26 * sc, 0.45, 7.0, 0.8, 0.12, c[0], c[1])
			_mist(root, 6, 0.4 * sc, 0.6 * sc)
		_:
			Harbor.hoop(root, 0.6 * sc, 0.95 * sc, 0.24 * sc, 0.4, 6.0, 0.8, 0.1, c[0], c[1])
			if f > 1:
				Harbor.stars(root, 2 * f, Vector3(0, 0.9, 0), 1.8, 2.6, 0.18)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var d := AbilityFx.aim_dir(ev, u)
	var f := Harbor.form(rec)
	match rec.ground:
		"lash":
			var reach := _reach(ev, u, "Q", 4.5)
			var whip := Lash.new()
			whip.caster = u
			whip.dir = d
			whip.reach = reach
			whip.form = f
			AbilityFx.spawn_into_world(whip, u.global_position)
			_crash(root, d, reach, f)
		"belay_line":
			var tie := Post.new()
			tie.caster = u
			tie.form = f
			tie.left = float(ev.get("dur", 3.0))
			AbilityFx.spawn_into_world(tie, Vector3(u.global_position.x, 0, u.global_position.z))
		"whirled_rope":
			var ride := AbilityFx.attach_root(u, HawserFx.HARD_OVER_WINDUP + 1.2)
			if ride != null:
				var wheel := Wheel.new()
				wheel.champ = u
				wheel.dir = d
				wheel.form = f
				wheel.radius = _reach(ev, u, "R", 4.5) - 0.6
				ride.add_child(wheel)


## Along the far edge, where the end of the chain hurts most: stars splash up
## off the deck as it passes.
static func _crash(root: Node3D, d: Vector3, reach: float, f: int) -> void:
	var turn := Harbor.toward(d)
	StrandFx.up(root, StrandFx.arc(PI / 2.0), STAR, [[Transform3D(turn * Basis.from_scale(Vector3.ONE * reach), Vector3(0, 0.5, 0)), 0.04, 0.42], [Transform3D(turn * Basis.from_scale(Vector3.ONE * (reach - 0.45)), Vector3(0, 0.45, 0)), 0.05, 0.2]], 0.45, {"draw_time": 0.15, "wisp": 0.2})
	var puffs := []
	for i in 9:
		var way := d.rotated(Vector3.UP, PI / 4.0 - PI / 2.0 * i / 8.0)
		puffs.append([way * (reach - 0.4) + Vector3(0, 0.12, 0), way * 1.2 + Vector3.UP * 0.8, 0.5 + 0.3 * RiseFx.odd(i * 3), 0.03 + 0.016 * i])
	PuffFx.burst(root, SPRAY[0], SPRAY[1], puffs, 0.7, 0.4)
	for i in 3 + f:
		var way := d.rotated(Vector3.UP, PI / 4.0 - PI / 2.0 * (i + 0.5) / (3 + f))
		Harbor.stars(root, 2 + f, way * (reach - 0.35) + Vector3(0, 0.25, 0), 1.4, 3.0, 0.2, {"delay": 0.05 + 0.10 * i / (3 + f)})


# ---------------------------------------------------------------- the hook

## What she throws: the dock hook, a small anchor, or the star anchor's own
## blue one. Its flukes lead, toward +Z.
static func _hook(f: int) -> ArrayMesh:
	return PropFx.made("world_hook_%d" % f, func(st: SurfaceTool) -> void:
		const Wild := preload("res://visuals/wild_shapes.gd")
		var c: Array = [["4A3C34", "A89A8C"], ["3C4654", "A6B6C8"], ["4E8CD0", "E4F4FF"]][f - 1]
		var a := Color(c[0], 0.0)
		var b := Color(c[1], 0.45 if f == 3 else 0.0)
		Wild.stem(st, [Vector3(0, 0, -0.5), Vector3(0, 0, 0.32)], 0.055, 0.06, a, b, 8)
		if f == 1:
			Wild.stem(st, [Vector3(0, 0, 0.30), Vector3(0.04, 0, 0.46), Vector3(0.20, 0, 0.52), Vector3(0.34, 0, 0.42), Vector3(0.35, 0, 0.24), Vector3(0.28, 0, 0.12)], 0.065, 0.012, a, b, 8)
			PropFx.box(st, Vector3(0, 0, -0.5), Vector3(0.30, 0.07, 0.07), b)
			return
		PropFx.box(st, Vector3(0, 0, -0.32), Vector3(0.52, 0.07, 0.07), b)
		for s: float in [-1.0, 1.0]:
			Wild.stem(st, [Vector3(0, 0, 0.36), Vector3(0.18 * s, 0, 0.36), Vector3(0.36 * s, 0, 0.22), Vector3(0.43 * s, 0, 0.04)], 0.07, 0.04, a, b, 8)
			Wild.crystal(st, Transform3D(Basis(Vector3.UP, 0.25 * s) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.42 * s, 0, 0.12)), 0.30, 0.11, a, b, 4)
		if f == 3:
			Wild.crystal(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.34)), 0.24, 0.12, Color("8CC8FF", 0.8), Color("FFFFFF", 1.0), 4))


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	if rec.shape != "grapnel":
		return
	var f := Harbor.form(rec)
	PropFx.play(node, _hook(f), 1, 60.0, w * 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, t * 9.0) * Basis.from_scale(Vector3.ONE * w * 2.1), Vector3.ZERO), {"rough": 0.35, "metal": 0.4})
	RayFx.light(node, STAR, [[Vector3(0, 0, w * 0.4), Vector3(0, 0, -1.4 - 0.4 * f), 0.22 + 0.06 * f, 0.0]], 60.0, {"flow": 10.0, "tip": 0.9, "taper": 0.7})
	if f > 1:
		WakeFx.after(node, 1.1, func(root: Node3D, _way: Vector3, _n: int) -> void:
			Harbor.stars(root, f, Vector3(0, 0.9, 0), 0.9, 1.4, 0.16))


func tether(shot, rec: Dictionary) -> bool:
	# The line is HawserFx's own, laid in this skin's links (SkinKit.strand).
	SkinKit.painting = SkinKit.of(rec.get("skin", ""))
	var tied := super(shot, rec)
	SkinKit.painting = null
	return tied


## The chain bites: links burst round whoever it caught, and stars with them.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if not rec.ground in ["lash", "throw_line"]:
		return
	var f := Harbor.form(rec)
	var c := _metal(f)
	Harbor.hoop(root, 0.55 * sc, -0.1, 0.25 * sc, 0.55, 4.0, 1.9, 0.12, c[0], c[1])
	Harbor.stars(root, 5 + 2 * f, Vector3.ZERO, 2.6, 3.2, 0.2)
	HawserFx.crack(root, Vector3.ZERO, 0.75 * sc)


# ------------------------------------------------------------ effect nodes

## A chain that is told where to run each frame.
class Links extends PropFx.Props:
	var size := 0.26
	var spots: Array = []

	static func made(root: Node3D, f: int, most: int, link_size: float) -> Links:
		var c: Array = World._metal(f)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Harbor.link(c[0], c[1])
		mm.instance_count = most
		mm.visible_instance_count = 0
		var out := Links.new()
		out.multimesh = mm
		out.size = link_size
		var mat := ShaderMaterial.new()
		mat.shader = PropFx.SHADER
		mat.set_shader_parameter("rough", 0.35)
		mat.set_shader_parameter("metal", 0.5)
		out.material_override = mat
		out.top_level = true
		root.add_child(out)
		return out

	func _process(_delta: float) -> void:
		pass

	## Runs it through `pts`, points in the world.
	func lay(pts: PackedVector3Array) -> void:
		global_transform = Transform3D.IDENTITY
		var step := size * 0.62
		var total := 0.0
		for i in range(1, pts.size()):
			total += pts[i].distance_to(pts[i - 1])
		step = maxf(step, total / multimesh.instance_count)
		var n := 0
		var need := 0.0
		var box := AABB(pts[0], Vector3.ZERO)
		for i in range(1, pts.size()):
			var way := pts[i] - pts[i - 1]
			var span := way.length()
			box = box.expand(pts[i])
			if span < 0.001:
				continue
			way /= span
			var side := way.cross(Vector3.UP)
			side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
			var face := Basis(side, side.cross(way) * -1.0, way).orthonormalized()
			while need <= span and n < multimesh.instance_count:
				multimesh.set_instance_transform(n, Transform3D(face * Basis(Vector3.BACK, PI * 0.5 * (n % 2) + 0.35) * Basis.from_scale(Vector3.ONE * size), pts[i - 1] + way * need))
				n += 1
				need += step
			need -= span
		multimesh.visible_instance_count = n
		custom_aabb = box.grow(0.5)


## Whipcrack: a real chain that runs out, sweeps the arc with its hook
## trailing her hand, and is snatched back.
class Lash extends Node3D:
	const LIFE := 0.42
	var caster: Node3D
	var dir := Vector3.FORWARD
	var reach := 4.5
	var form := 1
	var _t := 0.0
	var _chain: Links
	var _end: Node3D

	func _ready() -> void:
		_chain = Links.made(self, form, 40, 0.30)
		_end = Node3D.new()
		_end.top_level = true
		add_child(_end)
		PropFx.play(_end, World._hook(form), 1, 60.0, 2.0, func(_i: int, _s: float) -> Transform3D:
			return Transform3D(Basis.from_scale(Vector3.ONE * (0.75 + 0.12 * form)), Vector3.ZERO), {"rough": 0.35, "metal": 0.4})

	func _process(delta: float) -> void:
		_t += delta
		if _t > LIFE or not AbilityFx._ok(caster):
			queue_free()
			return
		visible = AbilityFx.viewer_sees(caster)
		if not visible:
			return
		var hand := caster.global_position + Vector3(0, 1.1, 0)
		var out := smoothstep(0.0, 0.07, _t) * (1.0 - smoothstep(0.24, LIFE, _t))
		var pts := PackedVector3Array()
		for i in 15:
			var u := i / 14.0
			var sweep := smoothstep(0.0, 1.0, clampf((_t - 0.02 - 0.05 * u) / 0.15, 0.0, 1.0))
			var way := dir.rotated(Vector3.UP, lerpf(PI / 4.0, -PI / 4.0, sweep))
			pts.append(hand + way * (reach - 0.35) * maxf(out, 0.02) * u + Vector3(0, 0.20 * sin(u * 8.0 - _t * 24.0) * u * (1.0 - sweep * 0.7) - 0.55 * u, 0))
		_chain.lay(pts)
		var last := pts[14] - pts[12]
		_end.global_transform = Transform3D(Basis.looking_at(-last.normalized(), Vector3.UP) if last.length() > 0.01 else Basis.IDENTITY, pts[14])


## Belay: her anchor stands in the deck where she let go of it, chain round
## its foot and up to her for as long as it holds.
class Post extends Node3D:
	var caster: Node3D
	var left := 3.0
	var form := 1
	var _t := 0.0
	var _anchor: Node3D
	var _chain: Links
	var _ring: StrandFx.Strands

	func _ready() -> void:
		_anchor = Node3D.new()
		add_child(_anchor)
		var size: float = [1.0, 1.25, 1.5][form - 1]
		PropFx.play(_anchor, World._hook(form), 1, 600.0, 3.0, func(_i: int, _s: float) -> Transform3D:
			return Transform3D(Basis(Vector3.BACK, 0.18) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * size), Vector3(0, 0.30 * size, 0)), {"rough": 0.35, "metal": 0.4})
		_chain = Links.made(self, form, 44, 0.24)
		_ring = StrandFx.up(self, StrandFx.hoop(), STAR, [[Transform3D(Basis.from_scale(Vector3.ONE * (0.42 + 0.06 * form)), Vector3(0, 0.08, 0)), 0.0, 0.2]], 600.0, {"taper": 0.0})
		if form == 3:
			Harbor.stars(self, 10, Vector3(0, 0.4, 0), 2.0, 3.4)

	func _process(delta: float) -> void:
		if not Game.paused:
			left -= delta
		_t += delta
		if left <= 0.0 or not AbilityFx._ok(caster) or caster.get("alive") != true:
			queue_free()
			return
		visible = AbilityFx.viewer_sees(caster)
		if not visible:
			return
		var down := 1.0 - pow(1.0 - clampf(_t / 0.12, 0.0, 1.0), 2.0)
		var gone := clampf(left / 0.25, 0.0, 1.0)
		_anchor.position.y = lerpf(1.2, 0.0, down) - 0.9 * (1.0 - gone)
		_ring.mat.set_shader_parameter("strength", down * gone)
		var here := global_position
		var pts := PackedVector3Array()
		for i in 13:
			var a := TAU * 1.0 * i / 12.0
			pts.append(here + Vector3(sin(a) * 0.30, 0.10, cos(a) * 0.30))
		var from := here + Vector3(0, 0.12, 0.30)
		var way := caster.global_position + Vector3(0, 0.95, 0) - from
		var slack := 0.35 * (1.0 - clampf(way.length() / 3.0, 0.0, 1.0))
		for i in range(1, 11):
			var u := i / 10.0
			pts.append(from + way * u * down - Vector3(0, slack * 4.0 * u * (1.0 - u) * 0.5, 0))
		_chain.lay(pts)


## Hard Over: chains that wind out round her through the windup and are let go
## along the throw. A cancelled windup takes them away unthrown.
class Wheel extends Node3D:
	var champ: Node3D
	var dir := Vector3.FORWARD
	var radius := 3.9
	var form := 1
	var _t := 0.0
	var _arms: Array[Links] = []
	var _wind: StrandFx.Strands
	var _flung := false
	var _saw_windup := false

	func _ready() -> void:
		for k in 1 + form:
			_arms.append(Links.made(self, form, 22, 0.32))
		var out := []
		for k in 1 + form:
			out.append([Transform3D(Basis(Vector3.UP, TAU * k / (1 + form) - 0.15) * Basis.from_scale(Vector3.ONE * radius * 0.97), Vector3(0, 0.85, 0)), 0.0, 0.40])
		_wind = StrandFx.up(self, StrandFx.arc(1.1), STAR, out, 600.0, {"wisp": 0.3})
		_wind.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 4, 10))

	func _process(delta: float) -> void:
		_t += delta
		if _t >= 0.95 or not AbilityFx._ok(champ) or HawserFx.windup_cancelled(champ, _t, self):
			queue_free()
			return
		if not _flung and _t >= HawserFx.HARD_OVER_WINDUP:
			if HawserFx.stopped(champ):
				queue_free()
				return
			_flung = true
			_let_go()
		visible = AbilityFx.viewer_sees(champ)
		if not visible:
			return
		var out := maxf(smoothstep(0.0, 0.32, _t) * (1.0 - smoothstep(0.62, 0.95, _t)), 0.02)
		var spin := 5.0 * _t + 14.0 * _t * _t
		var at := champ.global_position + Vector3(0, 0.9, 0)
		for k in _arms.size():
			var pts := PackedVector3Array()
			for i in 11:
				var u := i / 10.0
				var a := spin + TAU * k / _arms.size() - u * u * 0.8
				pts.append(at + Vector3(sin(a), 0, cos(a)) * radius * out * u + Vector3(0, 0.10 * sin(_t * 16.0 + k * 2.0) * u, 0))
			_arms[k].lay(pts)
		_wind.global_rotation = Vector3(0, spin - 0.8, 0)
		_wind.scale = Vector3.ONE * out
		_wind.mat.set_shader_parameter("strength", out * clampf(_t / 0.3, 0.0, 1.0))

	func _let_go() -> void:
		if not AbilityFx.viewer_sees(champ):
			return
		var root := AbilityFx.spawn_root(Vector3(champ.global_position.x, 0, champ.global_position.z), 1.2)
		if root == null:
			return
		var c: Array = World._metal(form)
		var far := HawserFx.HARD_OVER_FLING
		for i in 1 + form:
			var d := dir.rotated(Vector3.UP, 0.26 * (i - form * 0.5))
			Harbor.chain(root, [Vector3(0, 0.8, 0), d * far * 0.5 + Vector3(0, 1.1, 0), d * far + Vector3(0, 0.3, 0)], 0.6, 0.34, 0.12, 0.0, c[0], c[1])
		World._mist(root, 12, 1.0, 1.0, 3.4, 0.8)
		Harbor.stars(root, 8 + 5 * form, dir * far * 0.6 + Vector3(0, 0.6, 0), 3.2, 4.4, 0.26)
		RayFx.light(root, STAR, [[Vector3(0, 0.7, 0), dir * far, 0.7, 0.0]], 0.35, {"tip": 0.5, "taper": 0.3, "flow": 12.0})


## Basic attack: the hook swung on a yard of chain.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	var c := _metal(f)
	var reach := clampf(gap - 0.1, 1.0, 5.0)
	Harbor.chain(pivot, [Vector3(0, -0.1, 0.3), Vector3(0.12, 0.10, reach * 0.55), Vector3(0, 0, reach - 0.3)], 0.30, 0.24, 0.05, 0.0, c[0], c[1])
	PropFx.play(pivot, _hook(f), 1, 0.30, reach + 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, 0.4) * Basis.from_scale(Vector3.ONE * 0.62 * clampf((0.30 - t) / 0.08, 0.01, 1.0)), Vector3(0, 0, reach * minf(0.35 + t / 0.08, 1.0) - 0.25)), {"rough": 0.35, "metal": 0.4})
	RayFx.light(pivot, STAR, [[Vector3(0, 0, 0.4), Vector3(0, 0, reach - 0.4), 0.16 + 0.04 * f, 0.02]], 0.2, {"tip": 0.15, "taper": -0.3})
	Harbor.stars(pivot, 1 + 2 * f, Vector3(0, 0, reach), 1.8, 2.0, 0.16)
	return true


# ------------------------------------------------------- leaving and dying

## The anchor has taken her down: the last of its chain runs after them.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var c := _metal(Harbor.form(rec))
	Sea.pool(root, WATER, 1.3 * sc, 1.6, {"thick": 0.75, "spread": 0.25})
	PropFx.play(root, Harbor.link(c[0], c[1]), 16, 1.1, 5.0, func(i: int, t: float) -> Transform3D:
		var y := 0.17 * i * sc - 3.4 * t * t * sc
		if y < -0.25:
			return PropFx.GONE
		return Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3.ONE * 0.28 * sc), Vector3(0.03 * sin(i * 1.3 + t * 14.0), y, 0)), {"rough": 0.35, "metal": 0.5})
	MomentKit.later(root, 0.85, func() -> void:
		Sea.splash(root, WATER, Vector3(0, 0.1, 0), 0.9 * sc, 14)
		Harbor.stars(root, 4 + 4 * Harbor.form(rec), Vector3(0, 0.2, 0), 1.6, 3.4, 0.2))
	return true


## The chain goes slack and lies down round the anchor that is still standing.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Harbor.form(rec)
	var c := _metal(f)
	Harbor.stars(root, 3 + 3 * f, Vector3(0, 1.2, 0) * sc, 1.4, 1.8, 0.18)
	MomentKit.later(root, VoyagerMoments.BODY_GONE - 0.3, func() -> void:
		var pts := []
		for i in 25:
			var u := i / 24.0
			var a := u * TAU * 1.35
			var r := (1.15 - 0.55 * u) * sc
			pts.append(Vector3(sin(a) * r, 0.09, cos(a) * r * 0.8 + 0.2))
		Harbor.chain(root, pts, 1.8, 0.28 * sc, 0.45, 0.9, c[0], c[1])
		_mist(root, 9, 0.7 * sc, 0.8 * sc, 1.2, 0.9)
		# The anchor stays standing where she let go of it.
		PropFx.play(root, _hook(f), 1, 1.8, 3.0, func(_i: int, t: float) -> Transform3D:
			var up := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(1.55, 1.8, t))
			return Transform3D(Basis(Vector3.BACK, 0.14) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, (0.42 - 1.4 * (1.0 - up)) * sc, 0.55 * sc)), {"rough": 0.35, "metal": 0.4}))
	return true
