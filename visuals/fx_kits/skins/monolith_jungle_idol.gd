extends "res://visuals/fx_kits/monolith.gd"
## Jungle Idol (Monolith): the jungle does what the black holes did. Vines run
## in over the deck and drag people along, carved stones lock round it as a
## shield, a stone mask flies out on a liana, and for Singularity a great stone
## eye opens overhead and shuts on whoever is under it.

const Wild := preload("res://visuals/wild_shapes.gd")
## Outer glow, body and heart of the light in the carvings.
const JADE := ["0B7A60", "62F2CC", "F2FFFB"]
const CARVED := Color("8A8674")
const GLYPH := Color("62F2CC")
const LIANA := ["3A5A22", "7CA436", "C8E070"]
const DUST_LOW := Color("5A5444")
const DUST_HIGH := Color("C0B898")


## This kit names its own colors, so the skin's tones leave them alone.
static func _own() -> void:
	SkinKit.painting = null


## A carved block 1 m tall with a step at its foot and a lit spiral on its face
## (+Z), for the shield, the shrine and the eye's frame.
static func _tablet() -> ArrayMesh:
	return PropFx.made("idol_tablet", func(st: SurfaceTool) -> void:
		var stone := Color("8A8674", 0)
		var pale := Color("A8A48E", 0)
		var lit := Color("62F2CC", 0.9)
		PropFx.box(st, Vector3(0, 0.08, 0), Vector3(0.78, 0.16, 0.4), stone)
		PropFx.box(st, Vector3(0, 0.5, 0), Vector3(0.62, 0.7, 0.3), pale, 0.92)
		PropFx.box(st, Vector3(0, 0.9, 0), Vector3(0.7, 0.14, 0.36), stone)
		PropFx.box(st, Vector3(0, 0.99, 0), Vector3(0.4, 0.06, 0.24), Color("6E8A3A", 0))
		for b: Array in [[0.0, 0.72, 0.36, 0.05], [0.155, 0.53, 0.05, 0.36], [0.0, 0.36, 0.36, 0.05], [-0.155, 0.47, 0.05, 0.22], [-0.05, 0.57, 0.2, 0.05]]:
			PropFx.box(st, Vector3(b[0], b[1], 0.15), Vector3(b[2], b[3], 0.05), lit))


## The stone eye, 1 m in radius and facing +Z: a carved ring, a jade iris with
## a slit in it.
static func _eye() -> ArrayMesh:
	return PropFx.made("idol_eye", func(st: SurfaceTool) -> void:
		var stone := Color("8A8674", 0)
		for i in 12:
			var a := TAU * i / 12.0
			var b := TAU * (i + 0.86) / 12.0
			var col := stone.lightened(0.12 * (i % 2))
			var q := []
			for z: float in [0.16, -0.16]:
				for c: Array in [[a, 0.72], [a, 1.0], [b, 1.0], [b, 0.72]]:
					q.append(Vector3(cos(c[0]) * c[1], sin(c[0]) * c[1], z))
			PropFx.face(st, [q[3], q[2], q[1], q[0]], col)
			PropFx.face(st, [q[4], q[5], q[6], q[7]], col)
			for k in 4:
				PropFx.face(st, [q[k], q[(k + 1) % 4], q[(k + 1) % 4 + 4], q[k + 4]], col.darkened(0.15))
			var m := (a + b) * 0.5
			PropFx.box(st, Vector3(cos(m), sin(m), 0.0) * 0.87 + Vector3(0, 0, 0.17), Vector3(0.09, 0.09, 0.04), Color("62F2CC", 0.9))
		PropFx.sheet(st, PropFx.round_(0.71, 20), 0.08, Color("12463C", 0.3))
		PropFx.sheet(st, PropFx.round_(0.52, 20), 0.12, Color("2FBF9C", 0.7))
		PropFx.sheet(st, PropFx.round_(0.36, 18), 0.16, Color("A8FFE6", 1.0))
		PropFx.sheet(st, PropFx.round_(0.33, 14, Vector2.ZERO, 1.0), 0.0, Color("A8FFE6", 1.0))
		PropFx.sheet(st, PackedVector2Array([Vector2(0, -0.5), Vector2(0.10, 0), Vector2(0, 0.5), Vector2(-0.10, 0)]), 0.22, Color("0A1A16", 0)))


static func _stones(root: Node3D, count: int, at: Vector3, out: float, up: float, size: float, life := 0.9) -> void:
	var rock := PropFx.made("idol_rock", func(st: SurfaceTool) -> void: Wild.rock(st, Vector3.ZERO, 0.5, 3, Color("77735F", 0)))
	Wild.scatter(root, rock, count, at, out, up, size, life)


static func _hoops(root: Node3D, r: float, y: float, life: float, swell: Vector2, width := 0.34, delay := 0.0) -> void:
	StrandFx.up(root, StrandFx.hoop(), JADE, [[Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3(0, y, 0)), delay, width]], life, {"swell": swell, "taper": 0.0})


## Vines that run over the deck from `r` out toward the middle, or outward.
static func _creep(root: Node3D, count: int, r: float, long: float, life: float, inward := true, delay := 0.0) -> void:
	for k in 2:
		var out := []
		for i in range(k, count, 2):
			var a := TAU * (i + 0.35 * RiseFx.odd(i * 3)) / count
			var way := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -1.45 if inward else 1.45)
			out.append([Transform3D(way * Basis.from_scale(Vector3(1.9, long * (0.8 + 0.3 * RiseFx.odd(i)), 1.9)), Vector3(sin(a), 0, cos(a)) * r + Vector3(0, 0.08, 0)), delay + 0.06 * RiseFx.odd(i * 7)])
		Wild.stand(root, Wild.vine_mesh(k), out, life, {}, 0.05, 0.22)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"grav_well":
			_creep(root, 8, 0.5 * sc, 1.1 * sc, 0.55, false)
			PuffFx.burst(root, DUST_LOW, DUST_HIGH, PuffFx.ring(8, 0.8 * sc, 0.7 * sc, 1.6, 0.5), 0.6, 0.4)
		"mass_shell":
			_hoops(root, 1.5 * sc, 0.4 * sc, 0.4, Vector2(1.3, 0.7))
			Wild.swirl(root, Wild.leaf_mesh(), 12, 1.6 * sc, 0.8 * sc, 0.3 * sc, 1.6 * sc, 0.3 * sc, 0.6, 6.0)
		"gravity_hook":
			_hoops(root, 0.9 * sc, 1.0 * sc, 0.4, Vector2(1.4, 0.3))
			Wild.stand(root, Wild.vine_mesh(0), Wild.ring(5, 0.75 * sc, Vector3(1.6, 1.0, 1.6) * sc, 0.25), 0.5)
		"black_hole":
			_creep(root, 8, 0.7 * sc, 1.4 * sc, 0.9, false)
			Wild.stand(root, _tablet(), Wild.ring(6, 1.15 * sc, Vector3.ONE * 0.8 * sc, 0.12), 0.9, {}, 0.0)
			_hoops(root, 1.2 * sc, 0.5, 0.7, Vector2(0.4, 1.0))
			Wild.swirl(root, Wild.leaf_mesh(), 16, 1.0 * sc, 1.7 * sc, 0.2 * sc, 2.6 * sc, 0.3 * sc, 0.9, 5.0)
		_:
			Wild.stand(root, Wild.vine_mesh(1), Wild.ring(5, 0.85 * sc, Vector3(1.4, 0.7, 1.4) * sc, 0.2), 0.8)
			_stones(root, 6, Vector3(0, 0.3, 0), 1.4, 2.4, 0.22 * sc)


## Mass Shell: carved blocks lock round it for as long as the shield holds.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	_own()
	if rec.ground != "mass_shell":
		return
	var sc := AbilityFx._scale(u)
	var shell := OrbitFx.wear(u, "MassShell", maxf(float(ev.get("dur", 3.0)), 0.3), true)
	shell.on_break = func(at: Node3D) -> void: _own(); _burst_blocks(at, sc, 2.6)
	PropFx.play(shell, _tablet(), 6, 600.0, 3.0 * sc, func(i: int, t: float) -> Transform3D:
		var k := 1.0 - pow(1.0 - clampf(t / 0.3, 0.0, 1.0), 3.0)
		var a := TAU * i / 6.0 + 0.8 * t
		var r := lerpf(2.1, 1.1, k) * sc
		# Those passing in front hang lower, so its face stays in sight.
		var near := maxf(cos(a), 0.0)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3.ONE * (0.92 - 0.34 * near) * sc * maxf(k, 0.02)), Vector3(sin(a) * r, (0.28 + 0.06 * sin(t * 2.0 + i) - 0.18 * near) * sc, cos(a) * r)))
	Wild.swirl(shell, Wild.leaf_mesh(), 9, 1.3 * sc, 1.3 * sc, 0.8 * sc, 0.8 * sc, 0.24 * sc, 600.0, -1.6)


static func _burst_blocks(root: Node3D, sc: float, speed: float) -> void:
	Wild.scatter(root, _tablet(), 6, Vector3(0, 0.9 * sc, 0), speed, 3.0, 0.5 * sc, 0.8)
	_stones(root, 10, Vector3(0, 0.9 * sc, 0), speed, 3.4, 0.34 * sc, 0.8)
	Wild.scatter(root, Wild.leaf_mesh(), 9, Vector3(0, 1.0 * sc, 0), speed, 3.6, 0.32 * sc, 0.9)


static func shell_burst(u, root: Node3D, sc: float, r: float) -> void:
	_own()
	OrbitFx.take_off(u, "MassShell")
	_burst_blocks(root, sc, r * 1.9)
	_hoops(root, r * 0.95, 0.3, 0.42, Vector2(0.25, 1.0), 0.42)
	_hoops(root, r * 0.7, 1.1, 0.42, Vector2(0.25, 1.0), 0.28)
	PuffFx.burst(root, DUST_LOW, DUST_HIGH, PuffFx.ring(11, 0.8, r * 0.42, r * 2.0, 0.4), 0.7, 0.4)


func warn(area, tel: Node3D, rec: Dictionary) -> void:
	_own()
	var r: float = area.radius
	var wait: float = maxf(area.delay, 0.1)
	if rec.ground == "grav_well":
		_creep(tel, 12, r * 0.92, r * 0.55, wait + 0.1)
		return
	# Singularity: the eye opens overhead while the jungle comes in from the rim.
	var big := clampf(r * 0.34, 0.9, 1.5)
	PropFx.play(tel, _eye(), 1, wait + 0.05, 6.0, func(_i: int, t: float) -> Transform3D:
		var open := smoothstep(0.0, wait * 0.5, t)
		return Transform3D(Basis(Vector3.RIGHT, -0.75) * Basis(Vector3.BACK, 0.25 * sin(t * 2.0)) * Basis.from_scale(Vector3(1.0, 0.12 + 0.88 * open, 1.0) * big * (0.4 + 0.6 * smoothstep(0.0, 0.2, t))), Vector3(0, 2.9 + 0.08 * sin(t * 5.0), -0.5)))
	_creep(tel, 16, r * 0.95, r * 0.62, wait + 0.15)
	Wild.swirl(tel, Wild.leaf_mesh(), 22, r * 0.9, 0.3, 0.2, 2.5, 0.34, wait, 3.6)
	_hoops(tel, r * 0.9, 0.2, wait, Vector2(1.0, 0.35), 0.24)
	RayFx.light(tel, JADE, [RayFx.column(Vector3(0, 0, -0.1), r * 0.5, 2.6)], wait, {"flow": 3.0, "tip": 0.2, "floor": r * 0.4, "power": 0.35})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	_own()
	var r: float = area.radius
	match rec.ground:
		"grav_well":
			# Vines snap tight and carved blocks lean in from the rim.
			Wild.stand(root, _tablet(), Wild.ring(9, r * 0.84, Vector3(0.8, 0.75, 0.8), -0.45), 0.65, {}, 0.0, 0.1)
			_creep(root, 12, r * 0.86, r * 0.6, 0.6)
			_stones(root, 9, Vector3(0, 0.3, 0), r * 0.6, 3.6, 0.3)
			_hoops(root, r * 0.94, 0.35, 0.4, Vector2(1.0, 0.25), 0.42)
			PuffFx.burst(root, DUST_LOW, DUST_HIGH, PuffFx.ring(12, r * 0.8, r * 0.38, -r * 1.3, 0.5), 0.7, 0.42)
		"black_hole":
			# It drops, looks once and shuts; a ring of shrine blocks slams in.
			var big := clampf(r * 0.34, 0.9, 1.5)
			PropFx.play(root, _eye(), 1, 0.4, 6.0, func(_i: int, t: float) -> Transform3D:
				var k := clampf(t / 0.3, 0.0, 1.0)
				return Transform3D(Basis(Vector3.RIGHT, -0.75 - 0.6 * k) * Basis.from_scale(Vector3(1.0 + 0.25 * k, 1.0 - 0.93 * k * k, 1.0) * big), Vector3(0, lerpf(2.9, 0.7, k * k), -0.5 + 0.4 * k)))
			Wild.stand(root, _tablet(), Wild.ring(7, r * 0.42, Vector3(1.25, 1.55, 1.2), -0.32, 0.04), 1.2, {}, 0.0, 0.1)
			Wild.stand(root, _tablet(), Wild.ring(12, r * 0.74, Vector3(1.05, 1.0, 1.0), -0.5), 1.0, {}, 0.0, 0.1)
			_creep(root, 14, r * 0.92, r * 0.6, 0.9)
			Wild.scatter(root, Wild.leaf_mesh(), 22, Vector3(0, 0.8, 0), r * 1.1, 6.0, 0.4, 1.3, 0.28)
			_stones(root, 14, Vector3(0, 0.5, 0), r, 6.0, 0.42, 1.0)
			_hoops(root, r * 0.95, 0.3, 0.42, Vector2(1.0, 0.08), 0.5)
			_hoops(root, r * 0.95, 0.25, 0.5, Vector2(0.1, 1.0), 0.5, 0.3)
			RayFx.light(root, JADE, [RayFx.column(Vector3(0, 0, -0.2), r * 0.55, r * 1.3, 0.28)], 0.45, {"flow": 6.0, "tip": 0.9, "floor": r * 0.7})
			PuffFx.burst(root, DUST_LOW, DUST_HIGH, PuffFx.ring(14, r * 0.35, r * 0.42, r * 1.3, 0.9, 0.3), 0.8, 0.45)


## What stays of Grav Well: roots that keep dragging, leaves circling in.
static func well(root: Node3D, r: float, secs: float) -> void:
	_own()
	_creep(root, 10, r * 0.94, r * 0.7, secs)
	Wild.swirl(root, Wild.leaf_mesh(), 14, r * 0.85, r * 0.3, 0.25, 0.35, 0.32, secs, 2.4)
	StrandFx.up(root, _spiral(), JADE, _arms(3, r * 0.92, 0.1, 0.26), secs * 1.25, {"spin": 2.2, "wisp": 0.5, "taper": 0.9})


## Gravity Hook: a carved mask with a lit eye, flying on its liana.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	_own()
	PropFx.play(node, _eye(), 1, 60.0, w * 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, t * 5.0) * Basis.from_scale(Vector3.ONE * w * 0.62 * minf(1.0, t / 0.06 + 0.2)), Vector3.ZERO))
	Wild.swirl(node, Wild.leaf_mesh(), 6, w * 0.8, w * 0.8, 0.0, 0.0, w * 0.45, 60.0, 9.0)
	node.add_child(AbilityFx.sprite(Color(GLYPH, 0.5), w * 2.0, "dot", Vector3.ZERO))
	TrackFx.shot(node, 0.9, func(root: Node3D, _way: Vector3, n: int) -> void:
		Wild.fall(root, Wild.leaf_mesh(), 2, 0.3, 1.0, 0.7, 0.26 + 0.06 * (n % 2), 0.4), 0.9)


func tether(shot, _rec: Dictionary) -> bool:
	_own()
	if not AbilityFx._ok(shot.caster):
		return false
	var line := StrandFx.cord(shot.caster, shot, 3.0, [], LIANA, 0.5)
	if line == null:
		return false
	line.to_up = 0.0
	line.pay_out = 0.01
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_own()
	if rec.ground != "gravity_hook":
		return
	var feet := Node3D.new()
	feet.position.y = -0.95 * sc
	root.add_child(feet)
	Wild.stand(feet, Wild.vine_mesh(0), Wild.ring(6, 0.62 * sc, Vector3(1.8, 1.35, 1.8) * sc, -0.2), 0.75)
	_stones(feet, 9, Vector3(0, 0.9, 0) * sc, 2.6, 3.2, 0.24)
	_hoops(root, 1.4 * sc, -0.2, 0.32, Vector2(1.0, 0.15))


## Grav Well's pull: a liana from each enemy to it.
func caught(rec: Dictionary, u, src) -> void:
	_own()
	if rec.ground == "grav_well":
		StrandFx.cord(u, src, 0.35, [], LIANA, 0.42)


## Event Horizon: roots and leaves stir round it while an enemy is held
## inside, more the heavier it gets.
func idle(root: Node3D, _rec: Dictionary, _champ) -> void:
	var stir := Stir.new()
	stir.name = "Drift"
	root.add_child(stir)


class Stir extends Node3D:
	var _horizon
	var _leaves: PropFx.Props
	var _level := 0

	func _process(_delta: float) -> void:
		if not is_instance_valid(_horizon):
			_horizon = get_parent().get_node_or_null("EventHorizon")
			return
		var now: int = _horizon.level if _horizon.visible else 0
		if now == _level:
			return
		_level = now
		if _leaves != null:
			var last := _leaves
			_leaves = null
			var tw := last.create_tween()
			tw.tween_property(last, "position:y", -0.8, 0.3)
			tw.tween_callback(last.queue_free)
		if now > 0:
			var r: float = _horizon.radius
			_leaves = Wild.swirl(self, Wild.leaf_mesh(), 5 + 4 * now, r * 0.84, r * 0.84, 0.3 + 0.12 * now, 0.3 + 0.12 * now, 0.3, 6000.0, -0.9 - 0.3 * now)


# --------------------------------------------------------- leaving and dying

## The vines have hauled the idol up and away (the model's own recall): leaves,
## crumbs and dust come down from where it hung.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	Wild.fall(root, Wild.leaf_mesh(), 22, 1.0 * sc, 2.8 * sc, 1.4, 0.3 * sc, 0.5)
	_stones(root, 7, Vector3(0, 1.6, 0) * sc, 1.2, 1.0, 0.26 * sc, 1.0)
	RayFx.light(root, JADE, [RayFx.column(Vector3.ZERO, 1.1 * sc, 6.0)], 0.6, {"floor": 1.4 * sc, "flow": 6.0, "tip": 0.8})
	PuffFx.burst(root, DUST_LOW, DUST_HIGH, PuffFx.ring(12, 0.9 * sc, 0.9 * sc, 1.8, 0.5), 0.9, 0.5)
	return true


## Crumbs fly as it cracks, and dust when the halves come to rest at 0.8 s.
## When they go to rubble, the tree that grew in the gap (the model's own)
## drops to the deck, stays standing and sheds its first leaves.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	var body := Wild.body(root)
	_stones(root, 8, Vector3(0, 1.4, 0) * sc, 1.6, 1.8, 0.2 * sc, 0.9)
	PuffFx.burst(root, DUST_LOW, DUST_HIGH, PuffFx.ring(10, 0.8 * sc, 0.6 * sc, 1.5, 0.35, 0.78), 0.8, 0.45)
	MomentKit.later(root, Wild.SETTLED, func() -> void:
		_own()
		PuffFx.burst(root, DUST_LOW, DUST_HIGH, PuffFx.ring(12, 0.7 * sc, 1.2 * sc, 1.2, 1.1), 0.9, 0.6))
	MomentKit.later(root, Wild.GONE, func() -> void:
		_own()
		var from := Wild.lies(root, body, func(m) -> Node3D: return m.props["tree"], Transform3D(Basis.from_scale(Vector3.ONE * 1.19 * sc), Vector3(0, 1.65, 0) * sc))
		var tree := PropFx.made("wild_tree", preload("res://visuals/skin_props/monolith_jungle_idol.gd")._tree)
		PropFx.play(root, tree, 1, 1.15, 3.0, func(_i: int, t: float) -> Transform3D:
			var x := from
			var down := clampf(t / 0.22, 0.0, 1.0)
			x.origin.y = from.origin.y * (1.0 - down * down)
			x.basis = Basis(Vector3.BACK, 0.10 * sin((t - 0.22) * 14.0) * exp(-(t - 0.22) * 5.0) if t > 0.22 else 0.0) * x.basis
			return x.scaled_local(Vector3.ONE * clampf((1.15 - t) / 0.25, 0.001, 1.0)))
		for side: float in [-1.0, 0.0, 1.0]:
			_stones(root, 6, Vector3(0.55 * side, 0.9 - 0.3 * absf(side), 0) * sc, 1.3, 0.8, 0.5 * sc, 1.1)
		Wild.fall(root, Wild.leaf_mesh(), 9, 0.5 * sc, 1.0 * sc, 1.0, 0.2 * sc, 0.4, 0.15)
		_hoops(root, 1.2 * sc, 0.1, 0.8, Vector2(0.2, 1.0), 0.18, 0.3))
	return true
