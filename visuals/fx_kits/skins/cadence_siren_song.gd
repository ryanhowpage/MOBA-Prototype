extends "res://visuals/fx_kits/cadence.gd"
## Siren Song (Cadence): her signals are water and song. Carrier is a glowing
## note that swims like a fish, Uptempo a current that carries bubbles round
## the circle, Static a wave that curls down the lane, and Open Channel opens a
## tide pool under every ally it reaches. Presentation only.

const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const TIDE := ["0F7F92", "68E6E4", "FFFFFF"]
const ROSE := ["B8408E", "FFA6DC", "FFF4FB"]
const WATER := [Color("0B6478"), Color("48CFD6"), Color("F4FFFD")]
const FISH := Color("2FB8C4")
const FIN := Color("FFC2E6")


## Harp strings that spring up round her and ring, in turn blue and rose.
func _harp(root: Node3D, r: float, tall: float, life: float) -> void:
	for k in 2:
		var out := []
		for p in RiseFx.ring(8, r, Vector3(1, tall, 1), 0.0, 0.0, 0.4).slice(k * 4, k * 4 + 4):
			out.append([Transform3D(Basis.from_scale(Vector3(1, p[0].basis.y.length(), 1)), p[0].origin), p[1] + 0.05 * k, 0.12])
		StrandFx.up(root, StrandFx.line(), [TIDE, ROSE][k], out, life, {"wriggle": 0.05, "wriggle_size": 3.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"carrier_wave":
			_harp(root, 0.62 * sc, 1.2 * sc, 0.55)
		"level_bars":
			_harp(root, 0.7 * sc, 1.0 * sc, 0.5)
			Sea.bubbles(root, Color(TIDE[1]), 9, 0.7 * sc, 1.7 * sc, 0.7)
		"torn_rows":
			Sea.splash(root, WATER, Vector3(0, 0.2, 0), 0.9 * sc, 14)
		"mast_arcs":
			Sea.pool(root, WATER, 1.7 * sc, 1.5, {"thick": 0.5})
			TideFx.wave(root, WATER, 0.7 * sc, 3.2 * sc, 0.95 * sc, 0.95, {"swirl": 0.8, "thick": 0.75})
			_harp(root, 0.95 * sc, 2.3 * sc, 1.1)
			var hoops := []
			for i in 4:
				hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * (1.4 - 0.2 * i) * sc), Vector3(0, (0.4 + 0.7 * i) * sc, 0)), 0.07 * i, 0.18])
			StrandFx.up(root, StrandFx.hoop(), ROSE, hoops, 0.95, {"swell": Vector2(0.25, 1.0), "taper": 0.0, "beads": 5.0, "bead_speed": 1.0})
			Sea.school(root, FISH, FIN, 6, 1.35 * sc, 0.62 * sc, 1.2, {"high": 0.9, "climb": 0.5})
		_:
			_harp(root, 0.55 * sc, 0.8 * sc, 0.55)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.ground != "carrier_wave":
		return
	var d := AbilityFx.aim_dir(ev, u)
	var out := Node3D.new()
	root.add_child(out)
	out.rotation.y = atan2(d.x, d.z)
	_waves(out, Color(TIDE[1]), Vector3(0, 1.0, 0.25), 1.2, 0.45, 2)


## Uptempo lands: a current runs round the edge with bubbles and fish in it.
func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	# It only speeds her crew up, so the rim isn't the orange of a hit.
	mat.set_shader_parameter("edge_color", rec.accent)
	Sea.pool(root, WATER, r * 0.97, 1.3, {"thick": 0.26, "spread": 0.3})
	TideFx.wave(root, WATER, r * 0.74, r * 0.90, 0.55, 1.15, {"swirl": 2.6, "curl": 0.35, "thick": 0.75, "spray": false})
	var runs := []
	for i in 6:
		runs.append([Transform3D(Basis(Vector3.UP, TAU * i / 6.0) * Basis.from_scale(Vector3(r, 1, r) * (0.70 + 0.08 * (i % 3))), Vector3(0, 0.25 + 0.16 * (i % 3), 0)), 0.03 * i, 0.16])
	StrandFx.up(root, StrandFx.arc(1.1), TIDE, runs, 1.1, {"spin": 3.4})
	Sea.school(root, FISH, FIN, 6, r * 0.80, 0.62, 1.15, {"laps": 0.42, "high": 0.55, "deep": 0.5})
	var p := Sea.bubbles(root, Color(TIDE[1]), 26, r * 0.86, 1.4, 1.1, 0.17)
	p.tangential_accel_min = 4.0
	p.tangential_accel_max = 7.0


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	SkinKit.painting = null
	match rec.ground:
		"carrier_wave":
			Sea.bubbles(root, Color(TIDE[1]), 8, 0.7 * sc, 1.6 * sc, 0.8)
			var hoops := []
			for i in 3:
				hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * (0.85 - 0.12 * i) * sc), Vector3(0, (0.3 + 0.55 * i) * sc, 0)), 0.07 * i, 0.18])
			StrandFx.up(root, StrandFx.hoop(), TIDE, hoops, 0.7, {"swell": Vector2(1.5, 0.9), "taper": 0.0})
		"level_bars":
			_winds(root, Color(TIDE[1]), Color(ROSE[1]), 0.75 * sc, 1.5 * sc, 0.8, 2.2)
			Sea.bubbles(root, Color(TIDE[1]), 6, 0.7 * sc, 1.5 * sc, 0.8)
		"mast_arcs":
			Sea.pool(root, WATER, 1.45 * sc, 1.5, {"thick": 0.62})
			Sea.splash(root, WATER, Vector3(0, 0.15, 0), 1.0 * sc, 14, 0.22)
			_winds(root, Color(TIDE[1]), Color(ROSE[1]), 0.7 * sc, 1.8 * sc, 0.9)
			if AbilityFx._ok(src) and src != u:
				SwarmFx.fly(src.global_position, u, int(u.team), Sea.fish(), FISH, FIN, 5, 0.75, 0.42, 1.0)
	return true


## Harmony: two notes, wound together, then a ring of foam.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	SkinKit.painting = null
	var sc := AbilityFx._scale(target)
	_winds(root, Color(TIDE[1]), Color(ROSE[1]), 0.85 * sc, 1.9 * sc, 1.0, 1.25)
	for k in 2:
		StrandFx.up(root, _tone(), [TIDE, ROSE][k], [[StrandFx.facing(Vector3(0.45 * (k * 2 - 1), 2.25, 0) * sc, 0.62 * sc), 0.12 * k, 0.15 * sc]], 0.95, {"taper": 0.0, "climb": 0.35, "swell": Vector2(0.5, 1.0)})
	StrandFx.up(root, StrandFx.hoop(), TIDE, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.15, 0)), 0.0, 0.2]], 0.7, {"swell": Vector2(0.5, 1.0), "taper": 0.0})
	Sea.bubbles(root, Color(ROSE[1]), 9, 0.7 * sc, 1.7 * sc, 0.8)
	return true


## An eighth note, about 1 m tall, drawn in one line.
static func _tone() -> ArrayMesh:
	return StrandFx.sign_of("siren_tone", [Vector2(0.34, 0.12), Vector2(0.20, 0.30), Vector2(0.10, 0.5), Vector2(0.10, 0.0), Vector2(0.10, -0.34), Vector2(0.0, -0.24), Vector2(-0.18, -0.24), Vector2(-0.26, -0.36),
		Vector2(-0.18, -0.48), Vector2(0.0, -0.48), Vector2(0.10, -0.36)], false)


## Water on whoever the wave ran over, and a bright splash for the note.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground == "torn_rows":
		Sea.splash(root, WATER, Vector3(0, -0.4 * sc, 0), 1.35 * sc, 20)
		TideFx.wave(root, WATER, 1.3 * sc, 0.6 * sc, 1.0 * sc, 0.6, {"swirl": 2.0, "thick": 0.7}).position.y = -0.9 * sc
		Sea.bubbles(root, Color(ROSE[1]), 10, 0.6 * sc, 1.2 * sc, 0.9)
		return
	Sea.splash(root, WATER, Vector3.ZERO, 0.8 * sc, 12)
	var hoops := []
	for i in 2:
		hoops.append([Transform3D(Basis(Vector3.RIGHT, 0.9 - 1.8 * i) * Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3.ZERO), 0.05 * i, 0.18])
	StrandFx.up(root, StrandFx.hoop(), TIDE, hoops, 0.45, {"swell": Vector2(0.3, 1.1), "taper": 0.0})


## The note that swims: a round head, a stem swept back like a fin and a tail
## that beats.
class Swimmer extends Node3D:
	var tail: Node3D
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		rotation.y = 0.30 * sin(_t * 15.0)
		position.x = 0.10 * sin(_t * 15.0 - 0.9)
		tail.rotation.y = 0.75 * sin(_t * 15.0 - 1.5)


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	if rec.shape == "static_wall":
		# As wide as what it hits, like the wall it takes the place of.
		var wave := Sea.curl(node, WATER, w, 1.75)
		wave.position = Vector3(0, -0.95, -0.15)
		var back := Sea.curl(node, WATER, w * 0.86, 1.1)
		back.position = Vector3(0, -0.95, -1.0)
		StrandFx.up(node, StrandFx.arc(1.4), TIDE, [[Transform3D(Basis.from_scale(Vector3(w * 0.78, 1, w * 0.78)), Vector3(0, -0.85, -w * 0.62)), 0.0, 0.18]], 60.0, {"wriggle": 0.06, "wriggle_size": 5.0})
		# Foam and bubbles are left on the deck behind it.
		WakeFx.after(node, 0.55, func(root: Node3D, _way: Vector3, n: int) -> void:
			PuffFx.burst(root, WATER[1], WATER[2], PuffFx.ring(5, w * 0.30, 0.34, 0.25, 0.10), 0.7, 0.42, {"dense": 0.25, "grow": 1.5})
			if n % 2 == 0:
				Sea.bubbles(root, Color(TIDE[1]), 4, w * 0.4, 0.8, 0.6), 0.9)
		return
	var body := Swimmer.new()
	node.add_child(body)
	var skin := DarkRelay.glow_mat(Color(TIDE[1]), 0.7)
	var fin := DarkRelay.glow_mat(Color(ROSE[1]), 0.6)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 14
	ball.rings = 8
	var size := w * 1.3
	var egg := AbilityFx._mesh(body, ball, skin, Vector3(0, 0, 0.12 * size), Vector3(-18, 0, 0))
	egg.scale = Vector3(0.62, 0.72, 0.92) * size
	# The stem and its flag.
	AbilityFx._mesh(body, AbilityFx._box(Vector3(0.10, 0.95, 0.12) * size), fin, Vector3(0, 0.55, -0.22) * size, Vector3(-24, 0, 0))
	AbilityFx._mesh(body, AbilityFx._box(Vector3(0.09, 0.16, 0.62) * size), fin, Vector3(0, 0.86, -0.66) * size, Vector3(28, 0, 0))
	body.tail = Node3D.new()
	body.tail.position = Vector3(0, 0, -0.30) * size
	body.add_child(body.tail)
	for s in [-1.0, 1.0]:
		var lobe := PrismMesh.new()
		lobe.size = Vector3(0.40, 0.72, 0.07) * size
		AbilityFx._mesh(body.tail, lobe, fin, Vector3(0, 0.20 * s, -0.36) * size, Vector3(90 + 32 * s, 0, 0)).rotation_degrees = Vector3(90 - 28 * s, 0, 0)
	node.add_child(AbilityFx.sprite(Color(0.15, 0.5, 0.5, 0.35), w * 1.8, "dot", Vector3.ZERO))
	WakeFx.after(node, 0.7, func(root: Node3D, _way: Vector3, _n: int) -> void:
		var p := Sea.bubbles(root, Color(TIDE[1]), 3, 0.2, 0.7, 0.6, 0.13)
		p.position.y += 0.7, 0.8)


## Basic attack: a plucked string and the drops it throws off.
func bolt(node: Node3D, rec: Dictionary, u) -> void:
	SkinKit.painting = null
	var r := rec.duplicate()
	r["color"] = Color(TIDE[1])
	super(node, r, u)
	HandShots.streak(node, ROSE, 0.8, 0.22, Vector3(0, 0, 0.15))


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	HandShots.hoop(f, TIDE, 0.3, 0.26)
	HandShots.hoop(f, ROSE, 0.44, 0.3, 0.12, 0.1, 0.04)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	SkinKit.painting = null
	_waves(root, Color(TIDE[1]), Vector3.ZERO, 0.5, 0.35, 3, 1.6)
	Sea.splash(root, WATER, Vector3.ZERO, 0.5, 8)


# --------------------------------------------------------- leaving and dying

## A wave rises behind her, curls and takes her with it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	# It runs across the view, where its curl shows.
	var turn := Node3D.new()
	root.add_child(turn)
	turn.rotation.y = 1.25
	var run := Node3D.new()
	turn.add_child(run)
	run.position = Vector3(0, 0, -1.4 * sc)
	var wave := Sea.curl(run, WATER, 3.0 * sc, 2.7 * sc)
	wave.life = 0.64
	var tw := run.create_tween()
	tw.tween_property(run, "position:z", 1.0 * sc, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(run, "scale", Vector3(1.15, 0.05, 1.5), 0.26).set_delay(0.36)
	Sea.pool(root, WATER, 1.9 * sc, 1.35, {"thick": 0.5, "spread": 0.5})
	MomentKit.later(root, 0.5, func() -> void:
		Sea.splash(root, WATER, Vector3(0.8, 0.3, 0.3) * sc, 1.6 * sc, 26)
		Sea.bubbles(root, Color(TIDE[1]), 14, 1.2 * sc, 1.6 * sc, 0.9))
	return true


## Sea foam, and one last harp string.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.bubbles(root, Color(TIDE[1]), 12, 0.8 * sc, 1.8 * sc, 1.2)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		Sea.pool(root, WATER, 1.5 * sc, 1.35, {"thick": 0.4, "spread": 0.3})
		PuffFx.burst(root, WATER[1].lerp(WATER[2], 0.6), WATER[2], PuffFx.disc(16, 1.0 * sc, 0.5 * sc, 0.5, 0.35) + PuffFx.ring(9, 0.8 * sc, 0.45 * sc, 1.2, 0.3, 0.08), 1.2, 0.75, {"dense": 0.3})
		Sea.bubbles(root, Color(TIDE[1]), 18, 1.1 * sc, 1.3 * sc, 1.2)
		StrandFx.up(root, StrandFx.line(), ROSE, [[Transform3D(Basis.from_scale(Vector3(1, 2.6 * sc, 1)), Vector3.ZERO), 0.05, 0.16]], 1.3, {"wriggle": 0.11, "wriggle_size": 2.0})
		StrandFx.up(root, StrandFx.hoop(), ROSE, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3(0, 0.12, 0)), 0.12, 0.12]], 0.9, {"swell": Vector2(0.1, 1.0), "taper": 0.0}))
	return true
