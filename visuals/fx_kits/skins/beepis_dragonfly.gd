extends "res://visuals/fx_kits/beepis.gd"
## Dragonfly (Beepis): emerald light and wings. Shots are needles that beat
## four wings of their own and leave ripples in the air, the charged slug is
## watched by a ring of lenses, and Long Haul locks on with a whole compound
## eye. Everything is thin and quick: no smoke and no fire.

const Wild := preload("res://visuals/wild_shapes.gd")
const EMERALD := ["0B7A5E", "58F2C0", "F2FFFB"]
const SHEEN := ["7A2E9A", "E69AFF", "FBF0FF"]


func _init() -> void:
	super()
	shapes = ["stinger"]


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


## A dragonfly's wing drawn in light, 1 m long along +X from its root.
static func _wing() -> ArrayMesh:
	return StrandFx.sign_of("dragonfly_wing", [Vector2(0, 0), Vector2(0.18, 0.05), Vector2(0.5, 0.10), Vector2(0.82, 0.10), Vector2(0.98, 0.02), Vector2(0.94, -0.08), Vector2(0.7, -0.17), Vector2(0.4, -0.16), Vector2(0.14, -0.06)])


## A lens: six sides, 1 m across, standing up and facing +Z.
static func _lens() -> ArrayMesh:
	var out := []
	for i in 6:
		out.append(Vector2(cos(TAU * i / 6.0), sin(TAU * i / 6.0)) * 0.5)
	return StrandFx.sign_of("dragonfly_lens", out)


## A solid wing pane for shed scales, thin and glassy.
static func _pane() -> ArrayMesh:
	return PropFx.made("dragonfly_pane", func(st: SurfaceTool) -> void:
		PropFx.sheet(st, PackedVector2Array([Vector2(0, 0), Vector2(0.10, 0.25), Vector2(0.15, 0.6), Vector2(0.08, 0.92), Vector2(-0.04, 1.0), Vector2(-0.13, 0.7), Vector2(-0.10, 0.25)]), 0.02, Color("9CFFE0", 0.55), Vector3.ZERO, Color("0E6A54", 0.1)))


## Ripples standing across `way`: thin rings that open one after another.
static func _ripples(root: Node3D, at: Vector3, way: Vector3, count: int, r: float, gap: float, life := 0.4, colors := EMERALD, width := 0.15) -> void:
	var turn := RiftFx.turned(way.normalized())
	var out := []
	for i in count:
		out.append([Transform3D(turn * Basis.from_scale(Vector3.ONE * r * (1.0 - 0.13 * i)), at + way.normalized() * gap * i), 0.035 * i, width])
	StrandFx.up(root, StrandFx.hoop(), colors, out, life, {"swell": Vector2(0.25, 1.0), "taper": 0.0})


## Four wings that beat so fast they blur, spread from `at` across +Z.
class Beating extends Node3D:
	var wings: Array[Node3D] = []
	var size := 1.0
	var rate := 46.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		for i in wings.size():
			var side := 1.0 if i % 2 == 0 else -1.0
			wings[i].rotation.z = side * (0.22 - 0.35 * (i / 2) + 0.42 * sin(_t * rate + i / 2 * 1.4))


static func _wings(root: Node3D, at: Vector3, size: float, life: float, colors := EMERALD) -> Beating:
	var b := Beating.new()
	b.position = at
	root.add_child(b)
	for i in 4:
		var arm := Node3D.new()
		b.add_child(arm)
		b.wings.append(arm)
		var side := 1.0 if i % 2 == 0 else -1.0
		var back := 0.25 + 0.45 * (i / 2)
		# Lying flat, swept back; the second pair is a little shorter.
		var lie := Basis(Vector3.UP, back * side) * Basis(Vector3.RIGHT, -PI * 0.5)
		if side < 0.0:
			lie = Basis(Vector3.UP, PI) * Basis(Vector3.UP, back * -side * -1.0) * Basis(Vector3.RIGHT, -PI * 0.5)
		StrandFx.up(arm, _wing(), colors, [[Transform3D(lie * Basis.from_scale(Vector3.ONE * size * (1.0 - 0.14 * (i / 2))), Vector3(0, 0, -0.10 * size * (i / 2))), 0.0, 0.13 * maxf(size, 0.6)],
			[Transform3D(lie * Basis.from_scale(Vector3(0.9, 0.35, 0.9) * size * (1.0 - 0.14 * (i / 2))), Vector3(0, 0, -0.10 * size * (i / 2))), 0.0, 0.08 * maxf(size, 0.6)]], life, {"taper": 0.0})
	return b


## A patch of compound eye: one lens and the six round it.
static func _eye_cells(at: Transform3D, size: float, rings := 1, wide := 0.12) -> Array:
	var out := [[at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO), 0.0, wide]]
	for k in range(1, rings + 1):
		for i in 6 * k:
			var a := i / k
			var from := Vector2.from_angle(TAU * (a / 6.0 + 1.0 / 12.0)) * k
			var to := Vector2.from_angle(TAU * ((a + 1) / 6.0 + 1.0 / 12.0)) * k
			var p := from.lerp(to, float(i % k) / k) * 0.9 * size
			out.append([at * Transform3D(Basis.from_scale(Vector3.ONE * size * 0.92), Vector3(p.x, p.y, -0.05 * k * k * size)), 0.03 * k + 0.008 * i, wide * 0.8])
	return out


static func _motes(root: Node3D, at: Vector3, count: int, speed := 3.0, col := Color(0.6, 1.5, 1.2)) -> void:
	AbilityFx.particles(root, {"tex": "dot", "col": col, "pos": at, "sphere": 0.12, "amount": count, "life": 0.5, "speed": speed, "spread": 180.0, "damping": 5.0, "size": 0.08, "once": true})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	match rec.ground:
		"rail_spike":
			StrandFx.up(root, _lens(), EMERALD, _eye_cells(StrandFx.facing(Vector3(0, 2.25, 0) * sc, 1.0), 0.34 * sc, 1, 0.09), 0.4, {"taper": 0.0})
			_motes(root, Vector3(0, 1.0, 0) * sc, 10)
		"thruster_burst":
			for i in 3:
				StrandFx.up(root, StrandFx.hoop(), EMERALD, [[Transform3D(Basis.from_scale(Vector3.ONE * (0.7 + 0.35 * i) * sc), Vector3(0, 0.12 + 0.3 * i, 0)), 0.04 * i, 0.12]], 0.45, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
			Wild.scatter(root, _pane(), 6, Vector3(0, 0.6, 0), 2.2, 2.6, 0.4 * sc, 0.7)
		"charged_slug":
			# A dome of lenses opens round Beepis: all of them are on you.
			var cells := []
			for i in 14:
				var y := 0.35 + 0.42 * (i / 7)
				var a := TAU * (i + 0.5 * (i / 7)) / 7.0
				var way := Vector3(sin(a), 0, cos(a))
				cells.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.5 * (i / 7)) * Basis.from_scale(Vector3.ONE * 0.78 * sc), way * (1.05 - 0.2 * (i / 7)) * sc + Vector3(0, (y + 0.55 * (i / 7)) * sc, 0)), 0.02 * i, 0.14])
			StrandFx.up(root, _lens(), EMERALD, cells, 0.65, {"taper": 0.0, "swell": Vector2(0.4, 1.0)})
			StrandFx.up(root, StrandFx.hoop(), SHEEN, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, 0.12, 0)), 0.0, 0.18]], 0.5, {"swell": Vector2(1.3, 0.6), "taper": 0.0})
			_motes(root, Vector3(0, 1.1, 0) * sc, 18, 4.0)
		"long_haul":
			_wings(root, Vector3(0, 1.35, -0.2) * sc, 1.9 * sc, 0.7)
			_ripples(root, Vector3(0, 0.1, 0), Vector3.UP, 4, 1.7 * sc, 0.35, 0.7, EMERALD, 0.14)
			_motes(root, Vector3(0, 1.1, 0) * sc, 24, 5.0)
		"courier_second":
			_motes(root, Vector3(0, 1.1, 0) * sc, 6)
		_:
			# Three clicks: a lens for each, climbing over the visor.
			var clicks := []
			for i in 3:
				clicks.append([StrandFx.facing(Vector3((i - 1) * 0.36, 2.2 + 0.05 * (i % 2), 0) * sc, 0.32 * sc), 0.09 * i, 0.11])
			StrandFx.up(root, _lens(), EMERALD, clicks, 0.5, {"taper": 0.0, "swell": Vector2(0.4, 1.0)})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_own()
	var way := AbilityFx.aim_dir(ev, u)
	match rec.ground:
		"rail_spike":
			GunShots.at_muzzle(u, root, way, Vector3(0, 1.0, 1.1), 0.05, func(m: Node3D) -> void: _snap(m, 0.8, 4))
		"long_haul":
			GunShots.at_muzzle(u, root, way, Vector3(0, 1.05, 1.2), 0.09, func(m: Node3D) -> void: _snap(m, 1.35, 7))
			_lock(AbilityFx.lock_target(u, Vector3(ev.get("px", root.global_position.x), 0.0, ev.get("pz", root.global_position.z)), float(ev.get("rng", 26.0))))


## The shot leaving: a line of light with ripples strung along it.
func _snap(m: Node3D, k: float, count: int) -> void:
	_own()
	RayFx.light(m, EMERALD, [[Vector3(0, 0, 0.05), Vector3(0, 0, 2.6 * k), 0.24 * k, 0.0]], 0.24, {"flow": 16.0, "tip": 0.6, "taper": 0.6})
	_ripples(m, Vector3(0, 0, 0.25), Vector3.BACK, count, 0.5 * k, 0.42 * k, 0.38)
	_motes(m, Vector3.ZERO, 8, 4.0)


## The second round of Courier's Rhythm flashes through here too.
func _muzzle(f: Node3D, k: float) -> void:
	_own()
	_ripples(f, Vector3(0, 0, 0.1), Vector3.BACK, 2, 0.45 * k + 0.1, 0.2, 0.25, SHEEN)


## Long Haul's lock: a compound eye closes on whoever it will follow.
func _lock(t) -> void:
	if t == null or not AbilityFx.viewer_sees(t):
		return
	var root := AbilityFx.attach_root(t, 0.9)
	if root == null:
		return
	var held := Node3D.new()
	held.position.y = 1.1
	root.add_child(held)
	held.global_basis = Basis.IDENTITY
	StrandFx.up(held, _lens(), EMERALD, _eye_cells(Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3.ZERO), 0.52, 2, 0.13), 0.75, {"swell": Vector2(1.6, 1.0), "taper": 0.0})
	StrandFx.up(held, _lens(), SHEEN, [[Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3.ONE * 2.9), Vector3.ZERO), 0.05, 0.12]], 0.75, {"swell": Vector2(1.7, 1.0), "taper": 0.0})


## The slug is ready: lenses ride round the gun and the wings hum.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	_own()
	PilotFx.mortal(root, root.get_parent())
	var cells := []
	for i in 6:
		var a := TAU * i / 6.0
		cells.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * 0.42 * sc), Vector3(sin(a), 0, cos(a)) * 0.95 * sc + Vector3(0, 0.75 * sc, 0)), 0.03 * i, 0.12])
	StrandFx.up(root, _lens(), EMERALD, cells, life, {"taper": 0.0, "spin": 1.8})
	PilotFx.beat(root, 0.5, life, 0.6, func(at: Node3D, w: int) -> void:
		StrandFx.up(at, StrandFx.hoop(), EMERALD if w % 2 == 0 else SHEEN, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 0.3 * sc, 0)), 0.0, 0.1]], 0.5, {"taper": 0.0, "swell": Vector2(0.5, 1.0), "climb": 1.2}), 0.3)


## A dart sideways on four blurred wings, ripples hanging where it was.
func dash(u, rec: Dictionary) -> bool:
	_own()
	if rec.ground != "thruster_burst":
		return false
	var f := PilotFx.dash(u, 0.95)
	if f == null:
		return true
	_wings(f, Vector3(0, 0.45, -0.15), 1.5, 60.0)
	RayFx.light(f, EMERALD, [[Vector3(0.2, 0.2, -0.2), Vector3(0, 0, -1.7), 0.16, 0.0], [Vector3(-0.2, 0.2, -0.2), Vector3(0, 0, -1.7), 0.16, 0.0]], 60.0, {"flow": 14.0, "tip": 0.8, "taper": 0.8})
	PilotFx.path(f, 0.6, func(root: Node3D, way: Vector3, n: int) -> void:
		_ripples(root, Vector3(0, 0.95, 0), way, 1, 0.75, 0.1, 0.55, EMERALD if n % 2 == 0 else SHEEN)
		if n % 2 == 0:
			Wild.fall(root, _pane(), 1, 0.3, 1.1, 0.7, 0.3, 0.3), 1.0)
	return true


## The needle in flight: a slim green body between beating wings.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	_own()
	var big := 1.5 if rec.ground == "long_haul" else 1.0
	var body := PropFx.made("dragonfly_needle", func(st: SurfaceTool) -> void:
		Wild.crystal(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.3)), 1.0, 0.11, Color("2AC896", 0.7), Color("EFFFF9", 1.0), 6)
		for i in 4:
			PropFx.box(st, Vector3(0, 0, -0.42 - 0.17 * i), Vector3(0.10 - 0.015 * i, 0.10 - 0.015 * i, 0.12), Color("0E8A68" if i % 2 == 0 else "58F2C0", 0.5)))
	PropFx.play(node, body, 1, 60.0, 4.0, func(_i: int, _t: float) -> Transform3D: return Transform3D(Basis.from_scale(Vector3(maxf(w, 0.5), maxf(w, 0.5), 1.3 * big)), Vector3.ZERO))
	_wings(node, Vector3(0, 0.06, 0.05), clampf(w * 1.1, 0.6, 1.4) * big, 60.0)
	RayFx.light(node, EMERALD, [[Vector3(0, 0, -0.4), Vector3(0, 0, -2.6 * big), 0.22 * big, 0.0]], 60.0, {"flow": 14.0, "tip": 0.85, "taper": 0.8})
	TrackFx.shot(node, 1.3 / big, func(root: Node3D, way: Vector3, n: int) -> void:
		_ripples(root, Vector3(0, 0.95, 0), way, 1, 0.55 * big, 0.1, 0.45, EMERALD if n % 3 != 2 else SHEEN), 0.7)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	_own()
	var big: bool = rec.ground == "long_haul"
	var k := (1.6 if big else 1.0) * sc
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = (u.global_position - src.global_position) * Vector3(1, 0, 1)
		if way.length() < 0.05:
			way = Vector3(0, 0, 1)
	_ripples(root, Vector3.ZERO, way, 4 if big else 3, 1.15 * k, 0.3, 0.45, EMERALD, 0.14)
	StrandFx.up(root, _lens(), SHEEN, _eye_cells(StrandFx.facing(Vector3(0, 0.1, 0.2), 1.0), 0.42 * k, 1, 0.13), 0.35, {"taper": 0.0, "swell": Vector2(0.5, 1.25)})
	Wild.scatter(root, _pane(), 12 if big else 6, Vector3(0, 0.2, 0), 3.2, 3.0, 0.45 * k, 0.7)
	RayFx.light(PilotFx.aimed(root, way), EMERALD, [[Vector3.ZERO, Vector3(0, 0, 1.7 * k), 0.3 * k, 0.0]], 0.25, {"tip": 0.8, "taper": 0.7})
	_motes(root, Vector3.ZERO, 22 if big else 12, 6.0)


func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	_own()
	if ev.get("pe", "") == "double_shot_fire":
		_ripples(root, Vector3(0, 1.0, 0), Vector3(0, 0.3, 1), 2, 0.5, 0.12, 0.3, SHEEN)
	return super(ev, u, target, root, rec)


# --------------------------------------------------------- leaving and dying

## He is gone and his ripple hangs in the air (the model's own recall): it
## opens from the size and height it had, ring after ring.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	for i in 4:
		StrandFx.up(root, StrandFx.hoop(), EMERALD, [[Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * (0.75 + 0.35 * i) * sc), Vector3(0, 2.35, 0) * sc), 0.10 * i, 0.10 - 0.015 * i]], 0.9, {"swell": Vector2(0.6, 1.15), "taper": 0.0})
	StrandFx.up(root, StrandFx.hoop(), EMERALD, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, 0.1, 0)), 0.1, 0.12]], 0.9, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	_motes(root, Vector3(0, 2.35, 0) * sc, 14, 3.0)
	return true


## He settles with his wings folding one by one (the model's own death). The
## light goes out of his eyes, and the four wings let go when the body does.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_own()
	MomentKit.later(root, Wild.SETTLED, func() -> void:
		_own()
		StrandFx.up(root, _lens(), EMERALD, _eye_cells(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.12, 0)), 0.5 * sc, 1, 0.07), 1.1, {"taper": 0.0, "swell": Vector2(0.7, 1.1)}))
	MomentKit.later(root, Wild.GONE, func() -> void:
		_own()
		Wild.fall(root, _pane(), 4, 0.5 * sc, 0.7 * sc, 1.1, 0.7 * sc, 0.5)
		_motes(root, Vector3(0, 0.3, 0), 14, 2.0))
	return true
