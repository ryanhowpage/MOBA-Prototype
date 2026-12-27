extends "res://visuals/fx_kits/broadside.gd"
## Tennis Pro (Broadside): every shell is a fuzzy yellow ball with a bounce,
## chalk flies where it lands, a net flashes up on Both Sides and Rolling
## Barrage comes down on a painted court.

const Guns := preload("res://visuals/fx_kits/skins/gunnery.gd")
const LIME := ["8F9428", "E9F25A", "FFFFE6"]
const CHALK := ["B4A98C", "FFFBEC", "FFFFFF"]
const DUST := [Color("B9AE94"), Color("FFFCF0")]


func _init() -> void:
	super()
	motes = false
	shader = preload("res://visuals/fx_kits/skins/broadside_tennis_pro.gdshader")


func _dust(root: Node3D, count: int, r: float, size: float, out := 1.4, life := 0.55) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(count, r, size, out, 0.5), life, 0.4)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"shell_rack":
			Guns.hop(root, Guns.tennis_ball(), Guns.ring(1, 0.9, 4.2), 0.26, 0.9, Guns.FELT)
		"gun_deck":
			_dust(root, 7, 0.5 * sc, 0.5 * sc)
		"fresh_rack":
			# Five new balls climb round her into the tubes on her back.
			PropFx.play(root, Guns.tennis_ball(), 5, 0.8, 3.0, func(i: int, t: float) -> Transform3D:
				var own := clampf((t - 0.05 * i) / 0.5, 0.0, 1.0)
				if own <= 0.0 or own >= 1.0:
					return PropFx.GONE
				var a := i * 1.25 + own * 5.5
				var r := lerpf(0.95, 0.25, own * own) * sc
				return Transform3D(Basis(Vector3.RIGHT, t * 12.0) * Basis.from_scale(Vector3.ONE * 0.27 * sc), Vector3(sin(a) * r, lerpf(0.15, 1.5, own) * sc, cos(a) * r)), Guns.FELT)
			StrandFx.up(root, StrandFx.hoop(), LIME, [[Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8) * sc), Vector3(0, 0.12, 0)), 0.0, 0.14], [Transform3D(Basis.from_scale(Vector3(0.55, 1, 0.55) * sc), Vector3(0, 1.35 * sc, 0)), 0.3, 0.12]], 0.4, {"swell": Vector2(1.3, 0.85), "taper": 0.0})
		"skid_marks":
			_dust(root, 6, 0.35 * sc, 0.6 * sc, 1.8)
		"firing_table":
			_dust(root, 9, 0.6 * sc, 0.7 * sc, 2.4, 0.7)
			Guns.hop(root, Guns.tennis_ball(), Guns.ring(8, 1.5 * sc, 4.4), 0.24, 1.0, Guns.FELT)
		_:
			pass


## Both Sides: a net flashes up on either side and the balls go through it.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "skid_marks":
		dash(u, rec)
	if rec.ground != "gun_deck":
		return
	var aim := AbilityFx.aim_dir(ev, u)
	var across := Vector3(aim.z, 0.0, -aim.x)
	var nets := []
	for side in [1.0, -1.0]:
		var way: Vector3 = across * side
		var face := Basis(Vector3.UP, atan2(way.x, way.z))
		nets.append([Transform3D(face, way * 1.3), 0.0])
		var mouth := Node3D.new()
		root.add_child(mouth)
		mouth.position = way * 1.15 + Vector3(0, 0.95, 0)
		mouth.basis = face
		_pop(mouth, 1.3)
	Guns.stand(root, Guns.net(1.9), nets, 0.5, {"glow": 1.5, "rough": 0.8})


## The machine coughs a ball out along +Z: a ring of air and a little chalk.
func _pop(at: Node3D, k: float) -> void:
	HandShots.hoop(at, LIME, 0.42 * k, 0.24, 0.12, 0.13)
	HandShots.hoop(at, CHALK, 0.26 * k, 0.2, 0.4, 0.09, 0.04)
	PuffFx.burst(at, DUST[0], DUST[1], HandShots.puffs(5, 0.3 * k, 0.6, 2.2), 0.45, 0.4)


func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	PropFx.play(node, Guns.tennis_ball(), 3, HandShots.FLIGHT, 3.0, func(i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, t * 16.0 + i) * Basis.from_scale(Vector3.ONE * 0.40), Vector3((i - 1) * w * 0.34, 0, -0.12 * absf(i - 1))), Guns.FELT)
	for i in 3:
		HandShots.streak(node, LIME, 1.9, 0.34, Vector3((i - 1) * w * 0.34, 0, -0.1 - 0.12 * absf(i - 1)), 9.0)
	PathFx.behind(node, 1.4, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := Vector3(way.z, 0, -way.x).normalized()
		PuffFx.burst(root, DUST[0], DUST[1], [[side * ((n % 3) - 1) * w * 0.33 + Vector3(0, 0.1, 0), Vector3(0, 0.7, 0), 0.6, 0.0]], 0.55, 0.4), 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var k := 0.75 if rec.ground == "firing_table" else 1.0
	HandShots.burst(root, CHALK, 6, 0.75 * k * sc, 0.11, 0.24, 0.6)
	Guns.fling(root, Guns.tennis_ball(), 2, Vector3(0, 0.1, 0), 2.4, 4.0, 0.28 * k, 0.75, Guns.FELT)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(5, 0.25 * sc, 0.45 * k * sc, 1.4, 0.6), 0.45, 0.4)


## Hard To Port: a slide on clay, chalk off both shoes.
func dash(u, _rec: Dictionary) -> bool:
	PathFx.dash(u, 0.4, func(root: Node3D, way: Vector3, n: int) -> void:
		var back := -way.normalized()
		var side := Vector3(way.z, 0, -way.x).normalized() * (0.16 if n % 2 == 0 else -0.16)
		PuffFx.burst(root, DUST[0], DUST[1], [[side + Vector3(0, 0.12, 0), back * 0.9 + Vector3(0, 0.5, 0), 0.8, 0.0], [side * 0.4, back * 0.4 + Vector3(0, 0.2, 0), 0.5, 0.03]], 0.6, 0.45)
		StrandFx.up(root, StrandFx.line(), CHALK, [[Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(1, 0.5, 1)), side * 1.3 + Vector3(0, 0.05, 0) - way.normalized() * 0.25), 0.0, 0.09]], 0.7, {"taper": 0.0}), 0.8)
	return true


# ---------------------------------------------------------- the basic attack

func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	PropFx.play(node, Guns.tennis_ball(), 1, HandShots.FLIGHT, 2.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, t * 18.0) * Basis.from_scale(Vector3.ONE * 0.32), Vector3.ZERO), Guns.FELT)
	HandShots.streak(node, LIME, 0.95, 0.24, Vector3(0, 0, -0.08), 8.0)


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	_pop(f, 0.75)


## It bounces off them.
func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(root, CHALK, 5, 0.45, 0.09, 0.18, -1.0)
	PropFx.play(root, Guns.tennis_ball(), 1, 0.6, 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -t * 14.0) * Basis.from_scale(Vector3.ONE * 0.27 * clampf((0.6 - t) / 0.15, 0.01, 1.0)), Vector3(0.5 * t, 3.6 * t - 7.0 * t * t, -2.2 * t)), Guns.FELT)


# --------------------------------------------------- moments from her kit file

func moment(what: String, ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> void:
	var r := float(ev.get("r", 1.25))
	match what:
		"shell":
			Guns.hop(root, Guns.tennis_ball(), Guns.ring(4, r, 3.0), 0.2, 0.65, Guns.FELT)
			Guns.reach(root, LIME, r, 0.12, 0.3)
			_dust(root, 5, r * 0.45, r * 0.42)
		"last_shell":
			Guns.hop(root, Guns.tennis_ball(), Guns.ring(9, r, 4.6), 0.28, 1.0, Guns.FELT)
			Guns.reach(root, LIME, r, 0.2, 0.45)
			Guns.reach(root, CHALK, r * 0.62, 0.12, 0.35)
			var rays := []
			for i in 10:
				var a := TAU * i / 10.0
				var way := Vector3(sin(a), 0.12, cos(a))
				rays.append([way * r * 0.2, way * r * 0.62, 0.16, 0.0])
			RayFx.light(root, CHALK, rays, 0.28, {"tip": 0.85, "taper": 0.8, "boil": 0.2})
			_dust(root, 9, r * 0.5, r * 0.5, 2.0, 0.8)
		"reload":
			Guns.hop(root, Guns.tennis_ball(), Guns.ring(2, 0.9, 3.4), 0.22, 0.8, Guns.FELT)
		"loaded":
			if target != null:
				StrandFx.up(root, StrandFx.hoop(), LIME, [[Transform3D(Basis.from_scale(Vector3(0.6, 1, 0.6)), Vector3(0, 1.0, 0)), 0.0, 0.1]], 0.3, {"swell": Vector2(1.5, 0.9), "taper": 0.0})
		"row":
			_volley(root, ev)


## One row of Rolling Barrage: five smashes side by side, up again and out.
func _volley(root: Node3D, ev: Dictionary) -> void:
	var half := float(ev.get("r", 2.5))
	root.basis = Basis(Vector3.UP, atan2(float(ev.get("px", 0.0)), float(ev.get("pz", 1.0))))
	var balls := []
	var puffs := []
	var rays := []
	for i in 5:
		var odd := RiseFx.odd(i + int(ev.get("n", 0)) * 5)
		var at := Vector3((i - 2) * half * 0.42, 0, (odd - 0.5) * 1.0)
		var late := 0.02 * absf(i - 2)
		balls.append([at, Vector3((odd - 0.5) * 0.8, 0, 1.0 + 0.6 * odd), 5.2 + 1.4 * odd, late])
		rays.append([at + Vector3(0, 0.05, 0), Vector3(-0.1, 2.4, -0.7), 0.34, late])
		for k in 3:
			var a := TAU * (k + odd) / 3.0
			puffs.append([at + Vector3(sin(a), 0, cos(a)) * 0.2, Vector3(sin(a) * 1.8, 0.7, cos(a) * 1.8), 0.75, late])
	Guns.hop(root, Guns.tennis_ball(), balls, 0.46, 1.15, Guns.FELT)
	# How they came down, and the marks they leave.
	RayFx.light(root, LIME, rays, 0.16, {"foot": 0.02, "tip": 0.8, "taper": 0.7})
	PuffFx.burst(root, DUST[0], DUST[1], puffs, 0.8, 0.45)
	var marks := []
	for b: Array in balls:
		marks.append([Transform3D(Basis.from_scale(Vector3(0.36, 1, 0.5)), b[0] + Vector3(0, 0.07, 0)), b[3], 0.10])
	StrandFx.up(root, StrandFx.hoop(), CHALK, marks, 0.8, {"swell": Vector2(0.6, 1.0), "taper": 0.0})


## Rolling Barrage's lane with a court painted on it.
func show_barrage(zone) -> void:
	super(zone)
	var lane: MeshInstance3D = zone.get_node_or_null("Lane")
	if lane == null or lane.has_node("Court"):
		return
	(lane.material_override as ShaderMaterial).set_shader_parameter("color", Color(LIME[1]))
	var size: Vector2 = (lane.mesh as PlaneMesh).size
	var court := MeshInstance3D.new()
	court.name = "Court"
	court.mesh = PropFx.made("tennis_court_%.1f_%.1f" % [size.x, size.y], func(st: SurfaceTool) -> void:
		var white := PropFx.paint("FFFFFF", 0.55)
		var x := size.x * 0.5 - 0.5
		var z := size.y * 0.5 - 0.5
		for s in [-1.0, 1.0]:
			PropFx.box(st, Vector3(x * s, 0, 0), Vector3(0.09, 0.012, z * 2.0), white)
			PropFx.box(st, Vector3(x * 0.72 * s, 0, 0), Vector3(0.06, 0.012, z * 2.0), white)
			PropFx.box(st, Vector3(0, 0, z * s), Vector3(x * 2.0 + 0.09, 0.012, 0.11), white)
			PropFx.box(st, Vector3(0, 0, z * 0.52 * s), Vector3(x * 1.44, 0.012, 0.07), white)
		PropFx.box(st, Vector3.ZERO, Vector3(0.06, 0.012, z * 1.04), white)
		PropFx.box(st, Vector3.ZERO, Vector3(x * 2.0, 0.012, 0.05), white))
	court.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = PropFx.SHADER
	court.material_override = mat
	court.position.y = 0.02
	lane.add_child(court)
