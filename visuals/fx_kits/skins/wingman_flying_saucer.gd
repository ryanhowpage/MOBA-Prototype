extends "res://visuals/fx_kits/wingman.gd"
## Flying Saucer (Wingman): ring-shaped rays, a cone of tractor light for Form
## Up and small saucers for Scramble. Every width, range and time is Wingman's
## own. (The rest comes out in the skin's violet and pale yellow by its tones.)

const Wing := preload("res://visuals/fx_kits/skins/wing.gd")
const RAY := ["6A3FC0", "B28CFF", "F6F0FF"]
const LAMP := ["B8953A", "FFF0A0", "FFFFF2"]
const HAZE := [Color("4A4160"), Color("CFC2EE")]


## Rings across `way`: [how far along it (m), radius, delay].
static func _rings(root: Node3D, at: Vector3, way: Vector3, rows: Array, life: float, colors := RAY, swell := Vector2(0.45, 1.0), width := 0.12) -> void:
	var dir := way.normalized() if way.length() > 0.01 else Vector3.UP
	var turned := Basis(Quaternion(Vector3.UP, dir)) if dir.dot(Vector3.UP) > -0.99 else Basis.IDENTITY
	var out := []
	for r: Array in rows:
		out.append([Transform3D(turned * Basis.from_scale(Vector3.ONE * r[1]), at + dir * r[0]), r[2], width])
	StrandFx.up(root, StrandFx.hoop(), colors, out, life, {"swell": swell, "taper": 0.0})


## The ray guns don't bang: three rings slide off the barrel.
func _flash(root: Node3D, at: Vector3, way: Vector3, big: float) -> void:
	_rings(root, at, way, [[0.05, 0.16 * big, 0.0], [0.28 * big, 0.23 * big, 0.03], [0.55 * big, 0.31 * big, 0.06]], 0.24)
	AbilityFx.flash(root, at, Color(LAMP[1]), 0.5 * big, 0.14)


## A cone of light that comes down from `high` and lights a circle `r` wide,
## with rings that slide down it.
func _tractor(root: Node3D, high: float, r: float, life: float, power := 0.8) -> void:
	var beam := RayFx.light(root, LAMP, [[Vector3(0, 0.05, 0), Vector3(0, high, 0), r * 2.3, 0.0]], life, {"taper": 0.88, "foot": 0.01, "tip": 0.12, "flow": -2.5, "boil": 0.12, "floor": r * 1.1})
	beam.power = power
	for i in 4:
		var y := high * (0.86 - 0.24 * i)
		StrandFx.up(root, StrandFx.hoop(), RAY, [[Transform3D(Basis.from_scale(Vector3.ONE * r * lerpf(1.0, 0.16, y / high)), Vector3(0, y, 0)), 0.07 * i, 0.10]], life * 0.8, {"swell": Vector2(0.85, 1.1), "climb": -0.5, "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"marker":
			_rings(root, Vector3(0, 0.12, 0), Vector3.UP, [[0.0, 0.95 * sc, 0.0], [0.05, 0.6 * sc, 0.06]], 0.4)
		"foil":
			super(root, rec, sc)
			_rings(root, Vector3(0, 0.7, 0) * sc, Vector3.UP, [[0.0, 0.9 * sc, 0.0], [0.5 * sc, 1.15 * sc, 0.05], [1.0 * sc, 0.9 * sc, 0.1]], 0.5)
		"formation":
			_tractor(root, 2.6 * sc, 1.15 * sc, 0.6)
			PuffFx.burst(root, HAZE[0], HAZE[1], PuffFx.ring(8, 0.5 * sc, 0.6 * sc, 2.4, 0.3), 0.6, 0.3)
		"scramble":
			# Rings go up into the sky, wider and wider, to call them down.
			var rows := []
			for i in 7:
				rows.append([0.2 + 0.85 * i, (0.45 + 0.16 * i) * sc, 0.055 * i])
			_rings(root, Vector3.ZERO, Vector3.UP, rows, 0.55, RAY, Vector2(0.5, 1.15), 0.17)
			RayFx.light(root, LAMP, [RayFx.column(Vector3.ZERO, 0.4 * sc, 9.0)], 0.6, {"flow": 14.0, "floor": 1.0 * sc}).power = 0.7
			PuffFx.burst(root, HAZE[0], HAZE[1], PuffFx.ring(10, 0.6 * sc, 0.8 * sc, 3.0, 0.5), 0.8, 0.4)
		_:
			super(root, rec, sc)


## Marker Burst: both ray guns pulse for as long as the line lasts.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "marker":
		return
	var sc := AbilityFx._scale(u)
	var f := PilotFx.aimed(root, AbilityFx.aim_dir(ev, u))
	PilotFx.beat(f, 0.09, 0.3, 0.5, func(at: Node3D, n: int) -> void:
		_flash(at, Vector3((1.0 if n % 2 == 0 else -1.0) * 0.62, 0.82, 0.95) * sc, Vector3(0, 0, 1), 1.0))


## The shot is five rings one behind the other round a thin ray.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	RayFx.light(node, LAMP, [[Vector3(0, 0, 0.3), Vector3(0, 0, -2.8), w * 0.42, 0.0]], 60.0, {"flow": 18.0, "foot": 0.4, "tip": 0.0, "taper": 0.6})
	var out := []
	for i in 5:
		out.append([Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * w * (0.62 - 0.08 * i)), Vector3(0, 0, 0.25 - 0.55 * i)), 0.02 * i, 0.13])
	StrandFx.up(node, StrandFx.hoop(), RAY, out, 60.0, {"taper": 0.0, "beads": 6.0, "bead_speed": 1.5})


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	if rec.ground != "marker":
		return
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = (u.global_position - src.global_position) * Vector3(1, 0, 1)
	_rings(root, Vector3.ZERO, way, [[-0.2, 0.55 * sc, 0.0], [0.3, 0.8 * sc, 0.05], [0.8, 1.0 * sc, 0.1]], 0.36, RAY, Vector2(0.15, 1.0))
	PilotFx.sparks(root, Color(LAMP[1]), Vector3.ZERO, way.normalized() + Vector3.UP * 0.4, 12, 5.5, 0.14 * sc)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	super(root, rec, sc, u, src)
	_tractor(root, 2.7 * sc, 0.9 * sc, 0.65, 0.6)
	return true


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	if what == "e_land":
		_tractor(root, 2.6, 1.0, 0.55)


func shot_landed(root: Node3D, _rec: Dictionary, _u) -> bool:
	_rings(root, Vector3.ZERO, Vector3(0, 0.75, 0.65), [[0.0, 0.32, 0.0], [0.0, 0.52, 0.05]], 0.26, RAY, Vector2(0.2, 1.0), 0.09)
	AbilityFx.flash(root, Vector3.ZERO, Color(LAMP[1]), 0.7, 0.15)
	return true


# ------------------------------------------------------------ the saucers

func _escort() -> Escort:
	var e := Wing.Flier.new()
	e.hull = Wing.saucer()
	e.size = 0.9
	e.whirl = 2.4
	e.rough = 0.25
	e.metal = 0.5
	e.ring = RAY
	return e


## A short cone of light hangs under each.
func trim(e) -> void:
	RayFx.light(e.body(), LAMP, [[Vector3(0, -0.62, 0), Vector3(0, 0.5, 0), 0.55, 0.0]], 600.0, {"taper": 0.7, "foot": 0.35, "tip": 0.05, "flow": -1.5, "boil": 0.1}).power = 0.5
