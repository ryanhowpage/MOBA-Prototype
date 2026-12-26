extends "res://visuals/fx_kits/astronaut.gd"
## The Last Knight From Home (Astronaut): a silver grapnel on a chain, a pennant
## that snaps around whoever he reels in, the star shield thrown flat and
## caught again, and a drawbridge of light with banners down both sides.

const LIGHT := ["A8690C", "FFCB52", "FFF9E6"]
const SILVER := ["55657C", "D5E2F2", "FFFFFF"]
const DUST := [Color("6C675E"), Color("D9D2C2")]


## This kit names its own colors, so the skin's tones leave them alone.
func _own() -> void:
	SkinKit.painting = null


## The court's star, drawn in light and turned to the camera.
static func _star(root: Node3D, at: Vector3, size: float, life := 0.45, delay := 0.0, colors := LIGHT) -> void:
	StrandFx.up(root, KeepFx.star_sign(), colors, [[StrandFx.facing(at, size), delay, 0.11 * size], [StrandFx.facing(at, size * 0.55), delay + 0.04, 0.09 * size]], life, {"taper": 0.0, "swell": Vector2(0.35, 1.1)})


static func _ringing(root: Node3D, at: Vector3, count: int, speed := 5.0, way := Vector3.ZERO) -> void:
	PilotFx.sparks(root, Color(LIGHT[1]), at, way, count, speed, 0.13)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_own()
	var glove := Vector3(0.2, 1.15, 0.35) * sc
	match rec.ground:
		"charge":
			_star(root, glove, 1.1 * sc)
			_ringing(root, glove, 10, 4.0)
			AbilityFx.flash(root, glove, Color(LIGHT[1]), 0.8 * sc, 0.18)
		"leash":
			# The chain is swung once overhead before it goes.
			var turns := []
			for i in 14:
				var a := TAU * i / 14.0
				turns.append([Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.UP, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3.ONE * 1.35 * sc), Vector3(cos(a) * 0.62, 1.95, sin(a) * 0.62) * sc), 0.008 * i])
			RiseFx.up(root, KeepFx.link(), KeepFx.STEEL, KeepFx.STEEL, turns, 0.32, 0.1)
			_ringing(root, glove, 8, 3.5)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(6, 0.4 * sc, 0.5 * sc, 1.6, 0.4), 0.5, 0.4)
		"lifering":
			_star(root, Vector3(0, 2.3, 0) * sc, 0.9 * sc, 0.55)
			StrandFx.up(root, StrandFx.hoop(), LIGHT, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 0.2, 0)), 0.0, 0.18 * sc]], 0.45, {"taper": 0.0, "climb": 1.6, "swell": Vector2(0.5, 1.0)})
		"thrust":
			_ringing(root, glove, 9)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(7, 0.45 * sc, 0.6 * sc, 2.0, 0.4), 0.55, 0.45)
		"runway":
			RayFx.light(root, LIGHT, [RayFx.column(Vector3.ZERO, 1.3 * sc, 6.0)], 0.7, {"floor": 1.7 * sc, "flow": 5.0})
			_star(root, Vector3(0, 2.7, 0) * sc, 1.7 * sc, 0.85, 0.05)
			KeepFx.banners(root, [[Vector3(-1.05, 0, -0.35) * sc, 2.7 * sc, 0.03], [Vector3(1.05, 0, -0.35) * sc, 2.7 * sc, 0.08]], 1.1)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(11, 0.6 * sc, 0.8 * sc, 2.6, 0.5), 0.75, 0.5)


## The arm's whole swing behind the shield, the way he faces.
func acted(_ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_own()
	if rec.ground == "thrust":
		var sc := AbilityFx._scale(u)
		StrandFx.up(PilotFx.aimed(root, u.global_basis.z), StrandFx.arc(3.6), SILVER, [[Transform3D(Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3.ONE * 1.15 * sc), Vector3(0, 1.1, 0.1) * sc), 0.0, 0.34 * sc]], 0.3, {"draw_time": 0.12})


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	_own()
	if rec.shape == "carabiner":
		GearFx.prop(node, KeepFx.grapnel(), KeepFx.STEEL, Transform3D(Basis.from_scale(Vector3.ONE * w * 1.25), Vector3(0, 0, 0.1 * w)))
		StrandFx.up(node, StrandFx.hoop(), LIGHT, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * w * 0.42), Vector3(0, 0, 0.12 * w)), 0.0, 0.10]], 60.0, {"taper": 0.0})
		return
	# Momentum Shot: the star shield, spinning flat.
	var hub := AbilityFx.Spin.new()
	hub.rate = 15.0
	node.add_child(hub)
	var s := KeepFx.shield(hub, w * 1.35)
	s.rotation.x = -PI / 2.0
	s.position.y = 0.02
	StrandFx.up(node, StrandFx.hoop(), LIGHT, [[Transform3D(Basis.from_scale(Vector3.ONE * w * 0.82), Vector3.ZERO), 0.0, 0.14]], 60.0, {"taper": 0.0, "beads": 3.0, "bead_speed": 4.0})
	RayFx.light(node, SILVER, [[Vector3(w * 0.55, 0, -0.1), Vector3(0, 0, -2.6 * w), 0.24 * w, 0.0], [Vector3(-w * 0.55, 0, -0.1), Vector3(0, 0, -2.6 * w), 0.24 * w, 0.0]], 60.0, {"flow": 12.0, "tip": 0.7, "taper": 0.7})


func tether(shot, rec: Dictionary) -> bool:
	_own()
	if rec.ground == "thrust":
		if AbilityFx._ok(shot.caster):
			var home := KeepFx.Homeward.new()
			home.shot = shot
			home.owner_unit = shot.caster
			home.size = clampf(shot.width * 1.35, 0.6, 1.3)
			AbilityFx.spawn_into_world(home, shot.global_position)
		return true
	if not AbilityFx._ok(shot.caster):
		return true
	var c := KeepFx.chain(shot.caster, shot, 3.0, KeepFx.STEEL)
	if c != null:
		c.to_up = 0.0
		c.pay_out = 0.0
	return true


func caught(rec: Dictionary, u, src) -> void:
	_own()
	var foe: bool = u.team != src.team
	var c := KeepFx.chain(src, u, 4.0 if foe else 0.6, KeepFx.STEEL)
	if c == null:
		return
	c.pay_out = 0.0 if foe else 0.08
	if foe:
		c.sag = 0.3
		c.min_life = 0.5
		c.held = _on_leash.bind(weakref(u))
		var root := AbilityFx.spawn_root(u.global_position, 0.9)
		if root != null:
			_star(root, Vector3(0, 1.1, 0), 1.0)
			_ringing(root, Vector3(0, 1.0, 0), 12)
			AbilityFx.flash(root, Vector3(0, 1.0, 0), rec.color, 0.9, 0.2)


## Lifeline: a long pennant snaps around the ally as the chain takes the strain.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	_own()
	if rec.ground != "lifering":
		return false
	var who := root.get_parent()
	if who.has_meta("life_ring"):
		return true
	var wrap := Node3D.new()
	root.add_child(wrap)
	# One pennant for the shield and the buff that arrive together.
	who.set_meta("life_ring", true)
	wrap.tree_exiting.connect(who.remove_meta.bind("life_ring"))
	KeepFx.woven(GearFx.prop(wrap, _pennant(0.0, 1.0), KeepFx.WINE, Transform3D.IDENTITY, 0.25, KeepFx.WINE), true)
	KeepFx.woven(GearFx.prop(wrap, _pennant(-0.14, 0.02), KeepFx.GOLD, Transform3D.IDENTITY, 0.4, KeepFx.GOLD), true)
	KeepFx.woven(GearFx.prop(wrap, _pennant(0.98, 1.14), KeepFx.GOLD, Transform3D.IDENTITY, 0.4, KeepFx.GOLD), true)
	wrap.scale = Vector3(2.2, 0.5, 2.2) * sc
	wrap.position.y = 0.3 * sc
	wrap.rotation.y = -4.5
	var tw := wrap.create_tween()
	tw.tween_property(wrap, "scale", Vector3.ONE * sc, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(wrap, "rotation:y", 0.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(wrap, "rotation:y", 0.5, 0.6)
	tw.tween_property(wrap, "scale", Vector3(0.02, 1.2, 0.02) * sc, 0.16).set_ease(Tween.EASE_IN)
	tw.tween_callback(wrap.queue_free)
	var hoops := []
	for i in 3:
		hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.25 * sc, 0)), 0.18 + 0.1 * i, 0.18 * sc])
	StrandFx.up(root, StrandFx.hoop(), LIGHT, hoops, 0.7, {"taper": 0.0, "climb": 1.8})
	_star(root, Vector3(0, 2.35, 0) * sc, 0.8 * sc, 0.7, 0.2)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(8, 0.55 * sc, 0.5 * sc, 1.5, 0.4, 0.1), 0.6, 0.4)
	return true


## A swallow-tailed strip wound one and a half times around a Voyager, from
## `low` to `high` across its width.
static func _pennant(low: float, high: float) -> ArrayMesh:
	return RiseFx._made("knight_pennant%.2f" % low, func(st: SurfaceTool) -> void:
		var n := 34
		var at := func(i: int, v: float, thick: float) -> Vector3:
			var t := float(i) / n
			var a := TAU * 1.55 * t
			var r := 0.62 + 0.10 * t + 0.03 * sin(t * 23.0) + thick
			var tall := lerpf(0.40, 0.24, t)
			return Vector3(sin(a) * r, 0.35 + 0.95 * t + (v - 0.5) * tall, cos(a) * r)
		for i in n:
			# The tail is cut to two points.
			var cut := maxf(float(i + 1) / n - 0.90, 0.0) * 5.0
			for part: Array in ([[low, high]] if cut <= 0.0 else [[low, lerpf(low, high, 0.5 - minf(cut, 0.46))], [lerpf(low, high, 0.5 + minf(cut, 0.46)), high]]):
				var q := [at.call(i, part[0], 0.012), at.call(i + 1, part[0], 0.012), at.call(i + 1, part[1], 0.012), at.call(i, part[1], 0.012)]
				var p := [at.call(i, part[0], -0.012), at.call(i, part[1], -0.012), at.call(i + 1, part[1], -0.012), at.call(i + 1, part[0], -0.012)]
				RiseFx._face(st, q)
				RiseFx._face(st, p))


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	_own()
	match rec.ground:
		"thrust":
			# The shield rings off them and knocks them back.
			var way := Vector3.RIGHT
			if AbilityFx._ok(src):
				way = ((u.global_position - src.global_position) * Vector3(1, 0, 1)).normalized()
			_star(root, Vector3.ZERO, 1.7 * sc, 0.4)
			_ringing(root, Vector3.ZERO, 18, 7.0, way + Vector3(0, 0.4, 0))
			var ring := PilotFx.aimed(root, way)
			StrandFx.up(ring, StrandFx.hoop(), SILVER, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3.ZERO), 0.0, 0.26], [Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.8 * sc), Vector3(0, 0, 0.5)), 0.05, 0.16]], 0.35, {"taper": 0.0, "swell": Vector2(0.2, 1.1)})
			PuffFx.burst(root, DUST[0], DUST[1], [[Vector3(0, -0.8, 0) * sc, way * 4.0, 0.9, 0.0], [Vector3(0.3, -0.8, 0) * sc, way * 3.0, 0.8, 0.03], [Vector3(-0.3, -0.8, 0) * sc, way * 3.2, 0.8, 0.05]], 0.6, 0.45)
			AbilityFx.flash(root, Vector3.ZERO, Color(LIGHT[1]), 1.4 * sc, 0.2)
		"charge":
			_star(root, Vector3.ZERO, 0.9 * sc, 0.35)
			_ringing(root, Vector3.ZERO, 9)


## Slingshot Corridor: a drawbridge of light drops open plank by plank, with
## the court's banners on both sides and arrows running down it.
func dress(lane, root: Node3D, _rec: Dictionary) -> bool:
	_own()
	if not lane is CorridorEffect:
		return false
	var far: float = lane.length()
	var wide: float = lane.width * 0.5
	var life: float = maxf(lane.duration, 0.5)
	var n := clampi(int(far / 0.95), 6, 40)
	var long := far / n
	var planks := []
	for i in n:
		planks.append([Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(wide * 1.86, long * 0.88, 1)), Vector3(0, 0.07, long * (i + 0.94))), 0.022 * i])
	PaneFx.up(root, PaneFx._made("knight_plank", [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(-0.5, 1)], 0.05), [Color("7A4A10"), Color("E8A83C"), Color("FFF0C0")], planks, life, {"unfold": 1.0, "glass": 0.17, "edge": 0.75, "snap": 0.16})
	# Its two side rails, and the arrows.
	var rails := []
	for s in [-1.0, 1.0]:
		rails.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, far, 1)), Vector3(s * wide, 0.16, 0)), 0.0, 0.26])
	StrandFx.up(root, StrandFx.line(), LIGHT, rails, life, {"beads": far / 3.0, "bead_speed": 2.4, "bead_power": 0.8, "taper": 0.0, "draw_time": 0.35, "strength": 0.8})
	var arrow := StrandFx.sign_of("knight_arrow", [Vector2(-0.5, -0.2), Vector2(0, 0.25), Vector2(0.5, -0.2)], false)
	var arrows := []
	var steps := clampi(int(far / 2.6), 3, 12)
	for i in steps:
		for k in ceili(life / 1.1):
			arrows.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * wide * 0.9), Vector3(0, 0.14, far * (i + 0.5) / steps)), 0.3 + 1.1 * k + 0.06 * i, 0.16])
	StrandFx.up(root, arrow, LIGHT, arrows, 0.42, {"taper": 0.0})
	var flags := []
	var pairs := clampi(int(far / 3.4), 2, 8)
	for i in pairs:
		for s in [-1.0, 1.0]:
			flags.append([Vector3(s * (wide + 0.12), 0, far * (i + 0.35) / pairs), 1.95, 0.10 + 0.05 * i])
	KeepFx.banners(root, flags, life)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(10, wide, 0.7, 1.6, 0.5), 0.7, 0.5)
	return true


## Basic attack: the sword's edge, thrown as a crescent of light.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	_own()
	var edge := []
	for i in 2:
		edge.append([Transform3D(Basis(Vector3.BACK, 0.5 - 1.0 * i) * Basis.from_scale(Vector3(0.42, 1, 0.34)), Vector3(0, 0, -0.18)), 0.0, 0.17 - 0.05 * i])
	StrandFx.up(node, StrandFx.arc(2.6), SILVER, edge, HandShots.FLIGHT)
	StrandFx.up(node, StrandFx.arc(2.0), LIGHT, [[Transform3D(Basis(Vector3.BACK, 0.5) * Basis.from_scale(Vector3(0.34, 1, 0.28)), Vector3(0, 0, -0.18)), 0.0, 0.10]], HandShots.FLIGHT)
	HandShots.streak(node, LIGHT, 0.9, 0.16, Vector3(0, 0, 0.05))


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	_own()
	StrandFx.up(f, StrandFx.arc(3.0), SILVER, [[Transform3D(Basis(Vector3.BACK, 0.5) * Basis.from_scale(Vector3.ONE * 0.6), Vector3(0, 0, -0.3)), 0.0, 0.16]], 0.2, {"draw_time": 0.08})


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	_own()
	_star(root, Vector3.ZERO, 0.62, 0.3)
	StrandFx.up(root, StrandFx.line(), SILVER, [PilotFx.span(Vector3(-0.42, 0.34, 0.1), Vector3(0.42, -0.30, 0.1), 0.0, 0.16)], 0.22, {"draw_time": 0.05})
	_ringing(root, Vector3.ZERO, 8, 4.5)
