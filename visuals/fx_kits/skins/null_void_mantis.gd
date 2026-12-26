extends "res://visuals/fx_kits/null.gd"
## Void Mantis: green shell and thin violet blades. The dark opens as one clean
## slit, two scythes do the cutting, and the shell shuts over what is left.

const Night := preload("res://visuals/fx_kits/skins/night.gd")
## Behind the slit, its glow, its lip.
const SLIT := ["07040C", "A04AF0", "F4DCFF"]
const SLIT_QUICK := ["10040F", "C87CFF", "FFF4FF"]
## Glow, body and heart of a blade's path.
const PATH := ["5A1AA8", "B46AFF", "FAF0FF"]
const SHELL := "1C6B58"
const SHELL_LIT := "7FE0BC"
const CLEAN := {"rag": 0.12, "stars": 0.0}


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/null_void_mantis.gdshader")


func hole(quick: bool) -> Array:
	return SLIT_QUICK if quick else SLIT


# ----------------------------------------------------------------- pieces

## A mantis blade 1 m long: up from the wrist and hooked over toward +X, thin
## and lit along its toothed inside edge.
static func scythe() -> ArrayMesh:
	return PropFx.made("mantis_scythe", func(st: SurfaceTool) -> void:
		var back := [Vector2(-0.05, 0.0), Vector2(-0.13, 0.22), Vector2(-0.14, 0.46), Vector2(-0.06, 0.70), Vector2(0.12, 0.89), Vector2(0.36, 0.98), Vector2(0.60, 0.94)]
		var edge := [Vector2(0.05, 0.0), Vector2(0.03, 0.20), Vector2(0.04, 0.42), Vector2(0.12, 0.60), Vector2(0.25, 0.74), Vector2(0.42, 0.85), Vector2(0.60, 0.94)]
		for i in back.size() - 1:
			var m0 := (back[i] as Vector2).lerp(edge[i], 0.55)
			var m1 := (back[i + 1] as Vector2).lerp(edge[i + 1], 0.55)
			for z in [0.045, -0.045]:
				PropFx.face(st, [_v(back[i], z * 0.4), _v(back[i + 1], z * 0.4), _v(m1, z), _v(m0, z)], PropFx.paint(SHELL if i < 4 else "2E9478", 0.05))
				PropFx.face(st, [_v(m0, z), _v(m1, z), _v(edge[i + 1], 0.0), _v(edge[i], 0.0)], PropFx.paint("C896FF", 0.75))
			if i > 0 and i < 5:
				var a: Vector2 = edge[i]
				var b: Vector2 = edge[i + 1]
				var out := (b - a).orthogonal().normalized() * -0.07
				PropFx.face(st, [_v(a, 0.0), _v(a.lerp(b, 0.25) + out, 0.0), _v(a.lerp(b, 0.5), 0.0)], PropFx.paint("F0E0FF", 1.0)))


static func _v(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


## One plate of the shell, 1 m tall, bowed out toward +Z.
static func plate() -> ArrayMesh:
	return PropFx.made("mantis_plate", func(st: SurfaceTool) -> void:
		var rows := [[0.0, 0.10, 0.02], [0.18, 0.25, 0.10], [0.45, 0.31, 0.15], [0.75, 0.24, 0.10], [1.0, 0.03, -0.02]]
		for i in rows.size() - 1:
			var a: Array = rows[i]
			var b: Array = rows[i + 1]
			for s in [1.0, -1.0]:
				PropFx.face(st, [Vector3(0, a[0], a[2]), Vector3(0, b[0], b[2]), Vector3(b[1] * s, b[0], float(b[2]) - 0.10), Vector3(a[1] * s, a[0], float(a[2]) - 0.10)], PropFx.paint([SHELL, "247E68", "3FA98A", SHELL_LIT][i], 0.06 * i))
				PropFx.face(st, [Vector3(a[1] * s, a[0], float(a[2]) - 0.10), Vector3(b[1] * s, b[0], float(b[2]) - 0.10), Vector3(b[1] * s * 1.12, float(b[0]) + 0.01, float(b[2]) - 0.13), Vector3(a[1] * s * 1.12, a[0], float(a[2]) - 0.13)], PropFx.paint("B47CFF", 0.7)))


## Plates that stand open around the body and shut on it, one click at a time.
func _shut(root: Node3D, count: int, r: float, tall: float, y: float, life: float, delay := 0.0) -> void:
	PropFx.play(root, plate(), count, life + delay, r * 2.0 + tall, func(i: int, t: float) -> Transform3D:
		t -= delay + 0.045 * (i % 4)
		if t <= 0.0:
			return PropFx.GONE
		var a := TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		var k := smoothstep(0.02, 0.14, t)
		var sink := clampf((life - 0.2 - t) / 0.16, 0.001, 1.0)
		var low := 1.0 - 0.35 * maxf(way.z, 0.0)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lerpf(0.95, -0.10, k)) * Basis.from_scale(Vector3(1, low, 1) * tall * minf(t / 0.06, 1.0) * sink), way * r * lerpf(1.35, 1.0, k) + Vector3(0, y, 0)), {"metal": 0.35, "rough": 0.32})


## A pair of blades at `at`, held open like arms, that snap shut toward each
## other `strike` seconds in.
func _blades(root: Node3D, at: Vector3, size: float, apart: float, life: float, strike := 0.12, yaw := 0.0) -> void:
	PropFx.play(root, scythe(), 2, life, size + apart + 1.0, func(i: int, t: float) -> Transform3D:
		var s := 1.0 if i == 0 else -1.0
		var k := smoothstep(strike, strike + 0.07, t)
		var grow := maxf(PropFx.pop(t, life, 0.07, 0.12), 0.001)
		return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lerpf(0.55, -0.45, k) * s) * Basis.from_scale(Vector3(-s, 1, 1) * size * grow), at + Basis(Vector3.UP, yaw) * Vector3(apart * s * lerpf(1.0, 0.75, k), 0, 0)), {"metal": 0.3, "rough": 0.28})


## One clean slit in the air with a blade on either side of it.
func _slit(root: Node3D, sc: float, life := 0.6) -> void:
	RiftFx.open(root, SLIT, [[Vector3(0, -0.05, -0.12), 0.62 * sc, Vector3(0, 2.9, 0) * sc, 0.0]], life, CLEAN)
	RayFx.light(root, PATH, [[Vector3(0, 0.0, -0.2), Vector3(0, 3.5, 0) * sc, 0.12 * sc, 0.0]], life * 0.7, {"tip": 0.9, "taper": 0.6}).power = 0.7
	_blades(root, Vector3(0, 0.75 * sc, -0.18), 1.35 * sc, 0.55 * sc, life, life * 0.45)


func _flecks(root: Node3D, count: int, at: Vector3, sc: float, deck := 0.05) -> void:
	TossFx.fling(root, TossFx.shard(), Color(SHELL), Color(SHELL_LIT), count, at, {"size": 0.26 * sc, "out": 3.0, "up": 3.0, "life": 0.75, "heat": 0.5, "metal": 0.3, "deck": deck})


# ----------------------------------------------------------------- abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"blink_door":
			_slit(root, sc)
		"void_edge":
			# Both blades unfold and cross, one over the other.
			StrokeFx.sweep(root, PATH, 3.0, 0.24, [[StrokeFx.at(Vector3(0, 0.85, 0) * sc, 1.35 * sc, 0.5, 0.35), 0.0], [StrokeFx.at(Vector3(0, 1.2, 0) * sc, 1.25 * sc, -0.5, -0.35, true), 0.08]], 0.4, {"cover": 0.6})
			_blades(root, Vector3(0, 1.0, -0.3) * sc, 1.45 * sc, 0.75 * sc, 0.55, 0.14)
		"void_cut":
			_blades(root, Vector3(0, 0.9, -0.3) * sc, 1.35 * sc, 0.7 * sc, 0.4, 0.08)
		"event_void":
			RiftFx.open(root, SLIT, RiftFx.ring(6, 0.95 * sc, 0.16 * sc, 1.7 * sc, 0.35), 0.55, CLEAN)
			_shut(root, 6, 0.8 * sc, 1.1 * sc, 0.1, 0.55)
		_:
			# Reset: the whole shell opens and shuts again, good as new.
			_shut(root, 6, 0.85 * sc, 1.0 * sc, 0.1 * sc, 0.85)
			_shut(root, 4, 0.7 * sc, 0.7 * sc, 1.15 * sc, 0.7, 0.12)
			var hoops := []
			for i in 3:
				hoops.append([Transform3D(Basis.from_scale(Vector3(1.25, 1, 1.25) * sc), Vector3(0, 0.3 + 0.65 * i, 0) * sc), 0.07 * i, 0.10 * sc])
			StrandFx.up(root, StrandFx.arc(4.4), PATH, hoops, 0.5, {"swell": Vector2(1.25, 0.45), "spin": -7.0})


func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "blink_door":
		return
	var to := AbilityFx.blink_dest(ev, u.global_position)
	if not Game.viewer_sees_landing(u.team, to):
		return
	var out := AbilityFx.spawn_root(to, 1.0)
	if out == null:
		return
	var sc := AbilityFx._scale(u)
	_slit(out, sc, 0.7)
	_flecks(out, 7, Vector3(0, 0.8 * sc, 0), sc)
	StrandFx.up(out, StrandFx.hoop(), PATH, [[Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3(0, 0.25, 0)), 0.0, 0.13]], 0.4, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


## Blink's shield: plates of shell close around it.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground != "blink_door":
		return false
	_shut(root, 5, 0.95 * sc, 0.95 * sc, 0.1 * sc, 1.35)
	return true


## Void Edge ready: two thin blades of light turn around it, waiting.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	StrandFx.up(root, StrandFx.arc(1.5), PATH, [[Transform3D(Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 1.0 * sc, 0)), 0.3, 0.16 * sc], [Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 0.75 * sc, 0)), 0.3, 0.16 * sc]], life, {"spin": 7.0})


func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "event_void":
		return false
	var sc := AbilityFx._scale(u)
	TrackFx.dash(u, 0.85, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.28 if n % 2 == 0 else -0.28)
		RiftFx.open(root, SLIT, [[side, 0.24 * sc, Vector3(0, 2.2, 0) * sc - way * 0.9, 0.0]], 0.45, CLEAN)
		StrokeFx.sweep(root, PATH, 1.7, 0.22, [[StrokeFx.at(Vector3(0, 1.0 * sc, 0), 0.85 * sc, atan2(way.x, way.z), 0.7 if n % 2 == 0 else -0.7, n % 2 == 1), 0.0]], 0.3, {"cover": 0.6}))
	return true


## Event Void's landing: a ring of blades shuts over the hole like a trap.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	var count := 10
	PropFx.play(root, scythe(), count, 0.75, r * 2.0 + 1.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(cos(a), 0, -sin(a))
		var k := smoothstep(0.10, 0.22, t - 0.012 * (i % 3))
		var tall := clampf(r * 0.62, 1.1, 2.2) * (1.0 - 0.3 * maxf(way.z, 0.0)) * maxf(PropFx.pop(t, 0.75, 0.08, 0.2), 0.001)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, lerpf(-0.45, 0.75, k)) * Basis.from_scale(Vector3(-tall, tall, tall)), way * r * 0.86 - Vector3(0, 0.1, 0)), {"metal": 0.3, "rough": 0.28})
	RiftFx.open(root, SLIT, RiftFx.ring(8, r * 0.95, 0.18, 1.5, -0.45), 0.6, CLEAN)
	_flecks(root, 12, Vector3(0, 0.4, 0), 1.2)


## Void Cut: two scythes sweep the whole of the strike from both sides and
## leave one straight cut down its middle.
func cone(cone, root: Node3D, _rec: Dictionary) -> bool:
	var long: float = cone.length
	var wide := deg_to_rad(float(cone.angle))
	PropFx.play(root, scythe(), 2, 0.42, long + 1.0, func(i: int, t: float) -> Transform3D:
		var s := 1.0 if i == 0 else -1.0
		var k := smoothstep(0.0, 0.16, t)
		var turn := lerpf(wide * 0.5, wide * -0.06, k) * s
		# Lying flat, the blade reaches from the body to the strike's far edge.
		return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(-s, 1, 1) * long * 0.98 * maxf(1.0 - smoothstep(0.26, 0.42, t), 0.001)), Vector3(0, 0.75 + 0.12 * i, 0)), {"metal": 0.3, "rough": 0.28})
	StrokeFx.sweep(root, PATH, wide, 0.26, [[StrokeFx.at(Vector3(0, 0.5, 0), long * 0.98, 0.0, 0.0), 0.0], [StrokeFx.at(Vector3(0, 0.8, 0), long * 0.80, 0.0, 0.0, true), 0.05]], 0.4, {"cover": 0.7})
	var seam := []
	for i in 4:
		seam.append([Vector3(0, 0.02, long * (0.22 + 0.19 * i)), 0.20, Vector3(0, 0.9 + 0.22 * i, 0.12), 0.10 + 0.03 * i])
	RiftFx.open(root, SLIT, seam, 0.55, CLEAN)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"void_edge":
			StrokeFx.sweep(root, PATH, 2.4, 0.28, [[StrokeFx.across(Vector3(0, 0, 0.1), 1.45 * sc, 2.35), 0.0], [StrokeFx.across(Vector3(0, 0, 0.14), 1.45 * sc, 0.8), 0.06]], 0.4, {"cover": 0.7})
			var way := Vector3(1.9, 1.7, 0) * sc
			RiftFx.open(root, SLIT, [[-way * 0.5 + Vector3(0, 0, 0.2), 0.26 * sc, way, 0.05]], 0.55, CLEAN)
			_flecks(root, 8, Vector3.ZERO, sc, -0.95 * sc)
		"void_cut":
			RiftFx.open(root, SLIT, [[Vector3(0, -0.95, 0.15) * sc, 0.18 * sc, Vector3(0, 2.0, 0) * sc, 0.0]], 0.42, CLEAN)
		"blink_door", "event_void":
			StrokeFx.sweep(root, PATH, 2.2, 0.24, [[StrokeFx.across(Vector3(0, 0, 0.12), 1.15 * sc, 0.8), 0.0]], 0.34, {"cover": 0.7})
			_flecks(root, 6, Vector3.ZERO, sc, -0.95 * sc)


## The slit it stepped through has just closed, high on one side. A last thread
## of its light runs up from that spot and a few flakes of shell drop out.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	var slit := Vector3(0.64, 1.87, 0) * sc
	RayFx.light(root, PATH, [[slit, slit + Vector3(0, 6.5 * sc, 0), 0.14 * sc, 0.0]], 0.45, {"flow": 12.0, "tip": 0.9, "taper": 0.5})
	Night.motes(root, PATH[1], 12, slit, 0.35 * sc, -1.1, 0.06, 1.1)
	_flecks(root, 5, slit, 0.6 * sc)
	return true


## The shell splits at 0.6 s and there is nothing inside. Flakes jump where the
## halves land, at 1.26 and 1.35 s.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	MomentKit.later(root, 0.6, func() -> void:
		_flecks(root, 10, Vector3(0, 1.4 * sc, 0), sc)
		RiftFx.open(root, SLIT, [[Vector3(0, 0.3, -0.15) * sc, 0.30 * sc, Vector3(0, 1.8, 0) * sc, 0.0]], 0.6, CLEAN))
	MomentKit.later(root, 1.26, func() -> void: _flecks(root, 4, Vector3(-0.6 * sc, 0.2, 0), 0.6 * sc))
	MomentKit.later(root, 1.35, func() -> void: _flecks(root, 4, Vector3(0.6 * sc, 0.2, 0), 0.6 * sc))
	MomentKit.later(root, Night.REST, func() -> void:
		_flecks(root, 9, Vector3(0, 0.25, 0), 0.9 * sc)
		Night.motes(root, PATH[1], 24, Vector3(0, 0.3, 0), 1.0 * sc, 1.5, 0.095, 1.2))
	return true
