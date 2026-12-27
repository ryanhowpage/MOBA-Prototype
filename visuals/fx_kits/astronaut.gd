extends FxKit
## Astronaut's effects: a glove full of plasma, a safety line with a live core,
## a life ring, a thruster bottle let loose, and a runway of light.

const PLASMA := ["1468B8", "7FF2FF", "FFFFFF"]
const GOLD := ["B87808", "FFD84A", "FFFCE8"]
const JET := ["1C7FD0", "9FF6FF", "FFFFFF"]
## Webbing and the life ring's stripes.
const LINE := ["6E3A10", "FF9A3C", "FFF2DC"]
const ORANGE := Color("FF8A2C")
const WHITE := Color("EEF3FA")
const AIR := [Color("9FB4CC"), Color("FFFFFF")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/astronaut.gdshader")
	grounds = ["charge", "leash", "lifering", "thrust", "runway"]
	shapes = ["carabiner", "thruster"]


## Plasma jumping out of `at` in every direction.
static func _arcs(root: Node3D, at: Vector3, size: float, count: int, life: float, colors := PLASMA, delay := 0.0) -> void:
	var bolts := []
	for i in count:
		var way := Basis(Vector3.UP, TAU * (i + 0.5 * RiseFx.odd(i)) / count) * Basis(Vector3.RIGHT, 0.35 + 1.7 * RiseFx.odd(i * 3 + 1))
		bolts.append([Transform3D(way * Basis.from_scale(Vector3.ONE * size * (0.7 + 0.6 * RiseFx.odd(i * 5))), at), delay + 0.015 * i, size * 0.24])
	StrandFx.up(root, StrandFx.line(), colors, bolts, life, {"wriggle": size * 0.22, "wriggle_size": 4.0})


## Cold gas from a nozzle at `at`, toward `way`.
static func _gas(root: Node3D, at: Vector3, way: Vector3, size: float, count := 8, speed := 5.0) -> void:
	var puffs := []
	for i in count:
		var off := Vector3(RiseFx.odd(i * 3) - 0.5, RiseFx.odd(i * 5) - 0.4, RiseFx.odd(i * 7) - 0.5) * 0.5
		puffs.append([at, (way + off) * speed * (0.5 + 0.7 * RiseFx.odd(i * 11)), size * (0.6 + 0.6 * RiseFx.odd(i)), 0.012 * i])
	PuffFx.burst(root, AIR[0], AIR[1], puffs, 0.6, 0.7, {"drag": 4.5, "grow": 2.4, "glow": 0.1})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var glove := Vector3(0.2, 1.15, 0.35) * sc
	match rec.ground:
		"charge":
			# The glove lets go: a ball of plasma and arcs jumping off it.
			_arcs(root, glove, 0.95 * sc, 9, 0.5)
			var shell := []
			for i in 3:
				shell.append([Transform3D(Basis(Vector3(1, 0.4 * i, 0.3).normalized(), 1.05 * i) * Basis.from_scale(Vector3.ONE * 0.5 * sc), glove), 0.03 * i, 0.2 * sc])
			StrandFx.up(root, StrandFx.hoop(), PLASMA, shell, 0.45, {"taper": 0.0, "wriggle": 0.08, "swell": Vector2(0.4, 1.3), "spin": 6.0})
			AbilityFx.flash(root, glove, rec.accent, 0.9 * sc, 0.2)
		"leash":
			_gas(root, glove, Vector3(0, 0.3, 0.2), 0.4 * sc)
			_reel(root, sc, GOLD)
		"lifering":
			_reel(root, sc, PLASMA)
		"thrust":
			_gas(root, glove, Vector3(0, 0.3, 0), 0.4 * sc)
			AbilityFx.flash(root, glove, Color(JET[1]), 1.3 * sc, 0.18)
		"runway":
			_arcs(root, Vector3(0, 0.3, 0), 1.1 * sc, 8, 0.45, GOLD)
			var up := []
			for i in 5:
				up.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.85 * sc), Vector3(0, 0.15, 0)), 0.07 * i, 0.26 * sc])
			StrandFx.up(root, StrandFx.hoop(), GOLD, up, 0.7, {"taper": 0.0, "climb": 3.4, "swell": Vector2(1.2, 0.7)})
			PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(12, 0.5 * sc, 0.7 * sc, 2.6, 0.7), 0.75, 0.55)


## The reel on his belt spinning out line.
func _reel(root: Node3D, sc: float, colors: Array) -> void:
	StrandFx.up(root, StrandFx.helix(2.5, 0.75), colors, [[Transform3D(Basis.from_scale(Vector3(0.6, 0.7, 0.6) * sc), Vector3(0, 0.5 * sc, 0)), 0.0, 0.18 * sc]], 0.5,
		{"spin": 9.0, "draw_time": 0.25})


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	if rec.shape == "carabiner":
		# A steel snap hook: a long loop with a live gate.
		var steel := DarkRelay.hull_mat(WHITE.darkened(0.2))
		var loop := TorusMesh.new()
		loop.inner_radius = 0.30 * w
		loop.outer_radius = 0.46 * w
		loop.rings = 20
		loop.ring_segments = 8
		var ring := AbilityFx._mesh(node, loop, steel, Vector3(0, 0, 0.25 * w), Vector3.ZERO)
		ring.scale = Vector3(0.85, 1.0, 1.5)
		AbilityFx._mesh(node, AbilityFx._box(Vector3(0.1, 0.12, 0.62) * w), DarkRelay.glow_mat(Color(GOLD[1]), 2.2), Vector3(0.32 * w, 0.03 * w, 0.25 * w), Vector3.ZERO)
		AbilityFx._mesh(node, AbilityFx._cyl(0.15 * w, 0.42 * w), DarkRelay.hull_mat(ORANGE), Vector3(0, 0, -0.5 * w), Vector3(90, 0, 0))
		_arcs(node, Vector3(0, 0, 0.3 * w), 0.55 * w, 5, 60.0, GOLD)
		return
	# Momentum Shot: a thruster bottle flying on its own burn.
	var shell := DarkRelay.hull_mat(WHITE)
	AbilityFx._mesh(node, AbilityFx._cyl(0.3 * w, 0.95 * w), shell, Vector3(0, 0, 0.05 * w), Vector3(90, 0, 0))
	var nose := SphereMesh.new()
	nose.radius = 0.3 * w
	nose.height = 0.6 * w
	AbilityFx._mesh(node, nose, DarkRelay.hull_mat(ORANGE), Vector3(0, 0, 0.52 * w), Vector3.ZERO)
	AbilityFx._mesh(node, AbilityFx._cyl(0.32 * w, 0.1 * w), DarkRelay.hull_mat(ORANGE), Vector3(0, 0, -0.18 * w), Vector3(90, 0, 0))
	AbilityFx._mesh(node, AbilityFx._cyl(0.2 * w, 0.2 * w), DarkRelay.glow_mat(Color(JET[1]), 2.4), Vector3(0, 0, -0.5 * w), Vector3(90, 0, 0))
	for i in 3:
		var fin := Node3D.new()
		node.add_child(fin)
		fin.rotation.z = TAU * i / 3.0
		AbilityFx._mesh(fin, AbilityFx._box(Vector3(0.05, 0.3, 0.32) * w), shell, Vector3(0, 0.4, -0.35) * w, Vector3(-25, 0, 0))
	var burn := []
	for i in 6:
		var a := TAU * i / 6.0
		burn.append([Vector3(cos(a) * 0.09, sin(a) * 0.09, -0.5) * w, 0.75 * w, (2.2 + 0.7 * RiseFx.odd(i)) * w, 0.0, Vector3.FORWARD])
	FlameFx.light(node, JET, burn, 60.0)


## The line between the glove and the hook: orange webbing with a live core.
## The thruster bottle flies free, and its gas kicks back the other way.
func tether(shot, rec: Dictionary) -> bool:
	if rec.ground == "thrust":
		var root := AbilityFx.spawn_root(shot.global_position, 0.9) if Game.viewer_sees_landing(shot.team, shot.global_position) else null
		if root != null:
			_gas(root, Vector3.ZERO, -shot.dir, 0.5, 12, 7.0)
		return true
	if not AbilityFx._ok(shot.caster):
		return true
	var c := StrandFx.cord(shot.caster, shot, 3.0, GOLD, LINE, 0.3)
	if c != null:
		c.to_up = 0.0
		c.pay_out = 0.0
	return true


## Reeled in. An enemy stays on the line until the leash lets go.
func caught(rec: Dictionary, u, src) -> void:
	var foe: bool = u.team != src.team
	var c := StrandFx.cord(src, u, 4.0 if foe else 0.6, GOLD if foe else PLASMA, LINE, 0.3)
	if c == null:
		return
	c.pay_out = 0.0 if foe else 0.08
	if foe:
		c.sag = 0.25
		c.min_life = 0.5
		c.held = _on_leash.bind(weakref(u))
		var root := AbilityFx.spawn_root(u.global_position, 0.9)
		if root != null:
			_arcs(root, Vector3(0, 1.0, 0), 0.8, 7, 0.4, GOLD)
			AbilityFx.flash(root, Vector3(0, 1.0, 0), rec.color, 1.0, 0.2)


static func _on_leash(who: WeakRef) -> bool:
	var u = who.get_ref()
	return u != null and u.leash_time > 0.0


## Lifeline: a life ring drops over the ally and the line takes the strain.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground != "lifering":
		return false
	if root.get_parent().has_meta("life_ring"):
		return true
	var ring := Node3D.new()
	root.add_child(ring)
	# One ring for the shield and the buff that arrive together.
	var who := root.get_parent()
	who.set_meta("life_ring", true)
	ring.tree_exiting.connect(who.remove_meta.bind("life_ring"))
	for stripe in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _float()
		mm.instance_count = 4
		for i in 4:
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, TAU * (i * 2 + stripe) / 8.0), Vector3.ZERO))
		var part := MultiMeshInstance3D.new()
		part.multimesh = mm
		part.material_override = DarkRelay.hull_mat(ORANGE if stripe == 0 else WHITE)
		ring.add_child(part)
	ring.position.y = 2.7 * sc
	ring.scale = Vector3.ONE * 0.5 * sc
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3.ONE * sc, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ring, "position:y", 0.72 * sc, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "position:y", 0.88 * sc, 0.1)
	tw.tween_property(ring, "position:y", 0.8 * sc, 0.12)
	tw.tween_interval(0.55)
	tw.tween_property(ring, "scale", Vector3.ONE * 0.01, 0.18).set_ease(Tween.EASE_IN)
	var hoops := []
	for i in 3:
		hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.25 * sc, 0)), 0.2 + 0.1 * i, 0.22 * sc])
	StrandFx.up(root, StrandFx.hoop(), PLASMA, hoops, 0.75, {"taper": 0.0, "climb": 1.8, "beads": 3.0})
	PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(9, 0.6 * sc, 0.55 * sc, 1.6, 0.5, 0.2), 0.7, 0.5)
	return true


## One stripe of the life ring: an eighth of a fat torus, a meter wide.
static func _float() -> ArrayMesh:
	return RiseFx._made("life_ring", func(st: SurfaceTool) -> void:
		var at := func(i: int, k: int) -> Vector3:
			var a := TAU / 8.0 * i / 4.0
			var b := TAU * k / 9.0
			return Vector3(cos(a), 0, sin(a)) * (0.78 + 0.19 * cos(b)) + Vector3(0, 0.17 * sin(b), 0)
		for i in 4:
			for k in 9:
				RiseFx._face(st, [at.call(i, k), at.call(i + 1, k), at.call(i + 1, k + 1), at.call(i, k + 1)])
		st.generate_normals())


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	match rec.ground:
		"thrust":
			# The bottle bursts: a wall of gas shoves them back.
			var way := Vector3.RIGHT
			if AbilityFx._ok(src):
				way = ((u.global_position - src.global_position) * Vector3(1, 0, 1)).normalized()
			_gas(root, -way * 0.3, way * 0.8, 0.7 * sc, 12, 7.0)
			_arcs(root, Vector3.ZERO, 1.0 * sc, 8, 0.4)
			TossFx.fling(root, TossFx.shard(), WHITE.darkened(0.15), Color(JET[1]), 10, Vector3.ZERO, {"aim": way, "out": 4.0, "up": 3.0, "size": 0.26, "heat": 0.3, "deck": -1.0 * sc})
			AbilityFx.flash(root, Vector3.ZERO, Color(JET[1]), 1.6 * sc, 0.2)
		"charge":
			_arcs(root, Vector3.ZERO, 0.9 * sc, 9, 0.45)


## Slingshot Corridor: arches of light over the lane that fire one after
## another toward the far end, and a gate at the mouth.
func dress(lane, root: Node3D, _rec: Dictionary) -> bool:
	if not lane is CorridorEffect:
		return false
	var far: float = lane.length()
	var wide: float = lane.width * 0.5
	var life: float = maxf(lane.duration, 0.5)
	var n := clampi(int(far / 3.2), 3, 14)
	var upright := Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(wide, 1, wide * 1.15))
	var still := []
	var pulses := []
	var beat := 1.1
	for i in n:
		var at := Vector3(0, 0.55, far * (i + 0.5) / n)
		still.append([Transform3D(upright, at), 0.04 * i, 0.2])
		for k in ceili(life / beat):
			pulses.append([Transform3D(upright, at), beat * k + 0.055 * i, 0.5])
	StrandFx.up(root, StrandFx.hoop(), GOLD, still, life, {"taper": 0.0, "strength": 0.7})
	StrandFx.up(root, StrandFx.hoop(), PLASMA, pulses, 0.42, {"taper": 0.0})
	# Two rails with light racing down them.
	var rails := []
	for s in [-1.0, 1.0]:
		rails.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, far, 1)), Vector3(s * wide, 0.3, 0)), 0.0, 0.3])
	StrandFx.up(root, StrandFx.line(), GOLD, rails, life, {"beads": far / 4.0, "bead_speed": 2.6, "bead_power": 1.0, "taper": 0.0, "draw_time": 0.35, "strength": 0.8})
	# The gate: two rings turning against the way in.
	var gate := Transform3D(upright.scaled(Vector3.ONE * 1.12), Vector3(0, 0.75, 0.35))
	StrandFx.up(root, StrandFx.hoop(), PLASMA, [[gate, 0.0, 0.5], [gate.translated(Vector3(0, 0, 0.5)), 0.06, 0.34]], life, {"taper": 0.0, "beads": 4.0, "bead_speed": 1.4, "wriggle": 0.03})
	PuffFx.burst(root, AIR[0], AIR[1], PuffFx.ring(10, wide, 0.7, 1.6, 0.7), 0.8, 0.55)
	return true


## Basic attack: the charge in his glove, thrown as a crackling burn.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.flame(node, JET, [[Vector3(0, 0, 0.1), 0.34, 1.1, Vector3.FORWARD], [Vector3(0.05, 0.03, 0.05), 0.2, 0.75, Vector3.FORWARD], [Vector3(-0.05, 0.03, 0.05), 0.2, 0.85, Vector3.FORWARD]], HandShots.FLIGHT)
	_arcs(HandShots.spinner(node, 9.0), Vector3(0, 0, 0.08), 0.24, 5, HandShots.FLIGHT)
	# The ring of the glove's cuff flies with it.
	StrandFx.up(node, StrandFx.hoop(), GOLD, [[Transform3D(HandShots.FORE * Basis.from_scale(Vector3.ONE * 0.17), Vector3(0, 0, -0.05)), 0.0, 0.08]], HandShots.FLIGHT, {"taper": 0.0})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, GOLD, 0.3)
	_arcs(f, Vector3.ZERO, 0.3, 4, 0.2)
	_gas(f, Vector3(0, 0, -0.05), Vector3.FORWARD, 0.16, 4, 2.0)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	_arcs(root, Vector3.ZERO, 0.5, 7, 0.3)
	HandShots.burst(root, JET, 6, 0.6, 0.16, 0.26, -0.6)
	HandShots.hoop(root, GOLD, 0.42, 0.25, 0.0)
