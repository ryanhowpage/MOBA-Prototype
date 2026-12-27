extends FxKit
## Gemini's effects: two pilots in one suit. Near is gold and cuts, Far is pale
## starlight and shoots, and whichever pilot is not flying steps out of the
## suit as a body of light to help or to trade seats. Undock is hardware:
## docking clamps, cold gas and a braided tether.
## AbilityFx draws Q and W through this kit; GeminiFx (visuals/gemini_fx.gd)
## calls it for E, R and everything the ability kit reports.

const GOLD := ["B06A08", "FFC93A", "FFF6D8"]
## Under 0.35 saturation, so it never reads as the blue team.
const PALE := ["8893BD", "B6C6F5", "FFFFFF"]
const GAS := [Color("8E97A8"), Color("F2F6FF")]
const STEEL := Color("8D93A0")
const PILOT := preload("res://visuals/fx_kits/gemini_pilot.gdshader")
const PILOT_DEPTH := preload("res://visuals/fx_kits/gemini_pilot_depth.gdshader")
enum Pose { SEATED, SHOOT, CUT }

static var _bodies := {}


func _init() -> void:
	shader = preload("res://visuals/fx_kits/gemini.gdshader")
	grounds = ["cross", "dock"]
	shapes = ["split_bolt"]
	motes = false
	plain = false


## The colors of the pilot who flies in Far, or in Near.
static func colors(far: bool) -> Array:
	return PALE if far else GOLD


static func _is_far(u) -> bool:
	return u.get("gemini") != null and u.gemini.far


# ------------------------------------------------------- the pilot of light

## A suited pilot about 1.6 m tall, facing +Z, in one of the poses.
static func body(pose: Pose) -> ArrayMesh:
	if _bodies.has(pose):
		return _bodies[pose]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(m: PrimitiveMesh, at: Transform3D, paint: Color) -> void:
		var arr := m.get_mesh_arrays()
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ways: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var turn := at.basis.inverse().transposed()
		for i: int in arr[Mesh.ARRAY_INDEX]:
			st.set_color(paint)
			st.set_normal((turn * ways[i]).normalized())
			st.add_vertex(at * verts[i])
	var ball := func(at: Vector3, size: Vector3, paint := Color.BLACK) -> void:
		var m := SphereMesh.new()
		m.radius = 1.0
		m.height = 2.0
		m.radial_segments = 16
		m.rings = 9
		add.call(m, Transform3D(Basis.from_scale(size), at), paint)
	# A limb from `a` to `b`, `r` thick at `a` and `r2` at `b`, with round ends.
	var limb := func(a: Vector3, b: Vector3, r: float, r2: float) -> void:
		var m := CylinderMesh.new()
		m.bottom_radius = r
		m.top_radius = r2
		m.height = a.distance_to(b)
		m.radial_segments = 10
		m.rings = 1
		m.cap_top = false
		m.cap_bottom = false
		add.call(m, Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5), Color.BLACK)
		ball.call(a, Vector3.ONE * r)
		ball.call(b, Vector3.ONE * r2)
	var lean := 0.2 if pose == Pose.CUT else 0.04
	var neck := Vector3(0, 1.14, lean * 0.8)
	# Helmet and visor, a broad chest, the life-support pack and a belt.
	ball.call(neck + Vector3(0, 0.22, 0.02), Vector3(0.17, 0.175, 0.17))
	ball.call(neck + Vector3(0, 0.225, 0.075), Vector3(0.135, 0.1, 0.125), Color.RED)
	ball.call(Vector3(0, 0.98, lean * 0.6), Vector3(0.23, 0.2, 0.17))
	ball.call(Vector3(0, 0.76, lean * 0.2), Vector3(0.16, 0.17, 0.14))
	ball.call(Vector3(0, 1.0, lean * 0.6 - 0.2), Vector3(0.18, 0.22, 0.1))
	var shoulder := Vector3(0.27, 1.08, lean * 0.7)
	var other := shoulder * Vector3(-1, 1, 1)
	var hip := Vector3(0.11, 0.7, 0)
	var off := hip * Vector3(-1, 1, 1)
	match pose:
		Pose.SEATED:
			# Flying: arms out ahead, legs streaming behind.
			for s in [-1.0, 1.0]:
				var side := Vector3(s, 1, 1)
				limb.call(shoulder * side, Vector3(0.38, 0.9, 0.2) * side, 0.078, 0.058)
				limb.call(Vector3(0.38, 0.9, 0.2) * side, Vector3(0.3, 0.92, 0.46) * side, 0.058, 0.066)
				limb.call(hip * side, Vector3(0.15, 0.48, -0.12 - 0.1 * s) * side, 0.094, 0.070)
				limb.call(Vector3(0.15, 0.48, -0.12 - 0.1 * s) * side, Vector3(0.15, 0.24, -0.42 - 0.12 * s) * side, 0.070, 0.078)
		Pose.SHOOT:
			limb.call(shoulder, Vector3(0.27, 1.05, 0.42), 0.078, 0.062)
			limb.call(Vector3(0.27, 1.06, 0.42), Vector3(0.27, 1.06, 0.9), 0.078, 0.094)
			limb.call(other, Vector3(-0.16, 0.92, 0.32), 0.078, 0.058)
			limb.call(Vector3(-0.16, 0.92, 0.32), Vector3(0.16, 0.98, 0.5), 0.058, 0.062)
			limb.call(hip, Vector3(0.2, 0.42, 0.2), 0.094, 0.070)
			limb.call(Vector3(0.2, 0.42, 0.2), Vector3(0.2, 0.1, 0.16), 0.070, 0.086)
			limb.call(off, Vector3(-0.2, 0.4, -0.14), 0.094, 0.070)
			limb.call(Vector3(-0.2, 0.4, -0.14), Vector3(-0.22, 0.1, -0.4), 0.070, 0.086)
		Pose.CUT:
			limb.call(other, Vector3(-0.26, 1.02, 0.5), 0.078, 0.058)
			limb.call(Vector3(-0.26, 1.02, 0.5), Vector3(-0.2, 1.05, 0.72), 0.058, 0.066)
			limb.call(Vector3(-0.2, 1.05, 0.72), Vector3(-0.08, 1.14, 1.55), 0.043, 0.008)
			limb.call(shoulder, Vector3(0.44, 0.9, -0.2), 0.078, 0.062)
			limb.call(hip, Vector3(0.16, 0.5, 0.34), 0.094, 0.070)
			limb.call(Vector3(0.16, 0.5, 0.34), Vector3(0.16, 0.14, 0.3), 0.070, 0.086)
			limb.call(off, Vector3(-0.14, 0.46, -0.32), 0.094, 0.070)
			limb.call(Vector3(-0.14, 0.46, -0.32), Vector3(-0.14, 0.24, -0.66), 0.070, 0.078)
	_bodies[pose] = st.commit()
	return _bodies[pose]


## A pilot of light under `root` for `life` seconds. `place` gives its
## Transform3D for every moment, 0 to 1.
static func pilot(root: Node3D, cols: Array, pose: Pose, life: float, place: Callable) -> void:
	var m := ShaderMaterial.new()
	m.shader = PILOT
	for i in 3:
		m.set_shader_parameter(["deep", "mid", "hot"][i], Color(cols[i]))
	var first := ShaderMaterial.new()
	first.shader = PILOT_DEPTH
	first.next_pass = m
	m.render_priority = 1
	var mi := AbilityFx._mesh(root, body(pose), first, Vector3.ZERO, Vector3.ZERO)
	var halo := AbilityFx.sprite(Color(cols[1]), 1.5, "dot", Vector3(0, 0.95, 0))
	mi.add_child(halo)
	var glow: StandardMaterial3D = halo.material_override
	var play := func(k: float) -> void:
		mi.transform = place.call(k)
		m.set_shader_parameter("age", k * life)
		var lit := smoothstep(0.0, 0.14, k) * (1.0 - smoothstep(0.7, 1.0, k))
		m.set_shader_parameter("strength", lit)
		glow.albedo_color.a = 0.22 * lit
	play.call(0.0)
	var tw := mi.create_tween()
	tw.tween_method(play, 0.0, 1.0, life)
	tw.tween_callback(mi.queue_free)


# ------------------------------------------------------------------ casts

## What needs no direction. The loading screen draws these too.
func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.key:
		"gemini:Q":
			PuffFx.burst(root, GAS[0], GAS[1], PuffFx.ring(7, 0.4 * sc, 0.5 * sc, 1.8, 0.4), 0.5, 0.3)
		"gemini:W":
			PuffFx.burst(root, GAS[0], GAS[1], PuffFx.ring(7, 0.8 * sc, 0.4 * sc, 1.2, 0.2, 0.12), 0.45, 0.28)
		"gemini:E":
			crossover(root, true, sc)
		"gemini:R":
			undock(root, 0.0, sc)
		"passive:gemini":
			shoot(root, Vector3(0, 0, 1), Vector3(0, 1.0, 3.0), sc)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var way := AbilityFx.aim_dir(ev, u)
	var sc := AbilityFx._scale(u)
	match rec.key:
		"gemini:Q":
			if _is_far(u):
				GunShots.at_muzzle(u, root, way, Vector3(0, 1.1, 0.9) * sc, 0.05, func(f: Node3D) -> void: muzzle(f, 1.0))
			else:
				_lunge(u, sc)
		"gemini:W":
			if _is_far(u):
				_hop(u, root, way, float(ev.get("rng", 3.0)), sc)
			else:
				_guard(u, float(ev.get("dur", 2.5)), sc)


## Light and sparks where a barrel ends: +Z is the way it points.
static func muzzle(f: Node3D, big: float) -> void:
	RayFx.light(f, PALE, [[Vector3.ZERO, Vector3(0, 0, 1.1) * big, 0.34 * big, 0.0], [Vector3.ZERO, Vector3(0.42, 0.1, 0.34) * big, 0.15 * big, 0.0],
		[Vector3.ZERO, Vector3(-0.42, 0.1, 0.34) * big, 0.15 * big, 0.0]], 0.16, {"tip": 0.2, "taper": 0.9, "throat": 0.35})
	RayFx.hoop(f, Vector3(0, 0, 0.12), f.global_basis.z, Color(PALE[1]), 0.5 * big, 0.28, 0.07)
	PilotFx.sparks(f, Color(PALE[2]), Vector3.ZERO, Vector3(0, 0.15, 1), 7, 5.0, 0.1 * big)
	PuffFx.burst(f, GAS[0], GAS[1], [[Vector3.ZERO, Vector3(0.7, 0.4, 0.6), 0.34 * big, 0.0], [Vector3.ZERO, Vector3(-0.7, 0.4, 0.6), 0.34 * big, 0.02]], 0.45, 0.3)


## Splitter, Near: the split lance leads the way as a spear of light, with a
## pale thread from the other half beside it.
func _lunge(u, sc: float) -> void:
	var f := PilotFx.dash(u, 1.0 * sc)
	if f == null:
		return
	RayFx.light(f, GOLD, [[Vector3(-0.1, 0, -1.5) * sc, Vector3(0, 0, 3.5) * sc, 0.42 * sc, 0.0], [Vector3(-0.1, 0, 0.3) * sc, Vector3(0, 0, 1.9) * sc, 0.2 * sc, 0.0]],
		2.0, {"flow": -16.0, "foot": 0.5, "tip": 0.05, "taper": 0.8})
	# Air breaking off the point.
	var cone := []
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		cone.append(PilotFx.span(Vector3(-0.1, 0, 1.9) * sc, Vector3(cos(a) * 0.62 - 0.1, sin(a) * 0.5, 0.5) * sc, 0.0, 0.13))
	StrandFx.up(f, StrandFx.line(), GOLD, cone, 2.0, {"beads": 2.0, "bead_speed": 5.0, "taper": 1.0})
	StrandFx.up(f, StrandFx.line(), PALE, [PilotFx.span(Vector3(0.35, -0.1, 0.9) * sc, Vector3(0.35, -0.1, -1.5) * sc, 0.0, 0.16)], 2.0, {"beads": 3.0, "bead_speed": 4.0})
	PilotFx.path(f, 0.55, func(root: Node3D, _way: Vector3, n: int) -> void:
		var s := 1.0 if n % 2 == 0 else -1.0
		RayFx.light(root, GOLD, [[Vector3(-0.1, 1.0, -0.6) * sc, Vector3(0, 0, 1.2) * sc, 0.26 * sc, 0.0]], 0.34, {"foot": 0.3, "tip": 0.3})
		PuffFx.burst(root, GAS[0], GAS[1], [[Vector3(0.22 * s, 0.1, 0), Vector3(1.1 * s, 0.5, 0.4), 0.5 * sc, 0.0]], 0.5, 0.3)
		PilotFx.sparks(root, Color(GOLD[1]), Vector3(0, 0.9, 0) * sc, Vector3(0.6 * s, 0.6, 1), 4, 3.5, 0.11), 0.8)


## Rendezvous, Far: both thruster bells fire at the deck in front and throw the
## suit back.
func _hop(u, root: Node3D, way: Vector3, far: float, sc: float) -> void:
	var f := PilotFx.aimed(root, way)
	for s in [-1.0, 1.0]:
		var tongues := []
		for i in 3:
			var out: Vector3 = Vector3(s * (0.1 + 0.16 * i), 0.06 + 0.08 * i, 1.0).normalized()
			tongues.append([Vector3(0.16 * s, 0.3, 0.1) * sc, 0.62 * sc, (1.7 - 0.3 * i) * sc, 0.02 * i, out])
		FlameFx.light(f, PALE if s > 0.0 else GOLD, tongues, 0.34)
	PuffFx.burst(f, GAS[0], GAS[1], [[Vector3(0.2, 0.15, 0.5), Vector3(1.6, 0.6, 3.6), 0.8 * sc, 0.0], [Vector3(-0.2, 0.15, 0.5), Vector3(-1.6, 0.6, 3.6), 0.8 * sc, 0.0],
		[Vector3(0, 0.15, 0.6), Vector3(0, 0.5, 4.4), 0.9 * sc, 0.03], [Vector3(0.4, 0.15, 0.1), Vector3(2.6, 0.5, 0.8), 0.65 * sc, 0.03], [Vector3(-0.4, 0.15, 0.1), Vector3(-2.6, 0.5, 0.8), 0.65 * sc, 0.03]], 0.75, 0.5)
	PilotFx.sparks(f, Color(PALE[2]), Vector3(0, 0.3, 0.3) * sc, Vector3(0, 0.4, 1), 12, 6.0, 0.13)
	var ride := PilotFx.dash(u, 0.75 * sc)
	if ride != null:
		# He flies backward, so the exhaust streams the way he looks.
		for s in [-1.0, 1.0]:
			RayFx.light(ride, PALE if s < 0.0 else GOLD, [[Vector3(0.16 * s, 0, -0.1) * sc, Vector3(0.1 * s, -0.25, -1.7) * sc, 0.3 * sc, 0.0]], 2.0, {"flow": 14.0, "taper": 0.8, "tip": 0.6})
		PilotFx.path(ride, 0.6, func(at: Node3D, _way: Vector3, _n: int) -> void:
			PuffFx.burst(at, GAS[0], GAS[1], [[Vector3(0, 0.35, 0), Vector3(0, 0.4, -0.8), 0.6 * sc, 0.0]], 0.55, 0.35), 0.8)
	var rider: WeakRef = weakref(u)
	var tw := root.create_tween()
	tw.tween_interval(far / 18.0 + 0.03)
	tw.tween_callback(func() -> void:
		var who = rider.get_ref()
		if AbilityFx._ok(who) and AbilityFx.viewer_sees(who):
			var down := AbilityFx.spawn_root(who.global_position, 0.9)
			if down != null:
				PuffFx.burst(down, GAS[0], GAS[1], PuffFx.ring(8, 0.4 * sc, 0.55 * sc, 2.2, 0.3), 0.55, 0.35))


## Rendezvous, Near: gold hull panels fly in and lock around both pilots. They
## stand for as long as the shield does and break off when it is gone.
func _guard(u, secs: float, sc: float) -> void:
	var on := PilotFx.held(u, secs + 0.4)
	if on == null:
		return
	var g := Guard.new()
	g.unit = u
	g.left = secs
	g.sc = sc
	on.add_child(g)
	StrandFx.up(on, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 0.12, 0)), 0.1, 0.16],
		[Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95) * sc), Vector3(0, 1.0, 0) * sc), 0.14, 0.12]], 0.45, {"swell": Vector2(1.5, 1.0), "taper": 0.0})
	PilotFx.sparks(on, Color(GOLD[1]), Vector3(0, 0.6, 0) * sc, Vector3.ZERO, 12, 3.5, 0.12)


class Guard extends Node3D:
	var unit
	var left := 2.5
	var sc := 1.0
	var _t := 0.0
	var _set: PaneFx.Panes
	var _lights: Node3D

	func _ready() -> void:
		_set = PaneFx.up(self, PaneFx.panel(), ["FFC55A", GOLD[1], GOLD[2]], PaneFx.ring(6, 0.92 * sc, Vector2(0.74, 1.15) * sc, -0.12, 0.0, 0.02, 0.5), left + 0.6,
			{"gather": 1.1, "glass": 0.1, "edge": 0.9, "snap": 0.16, "spin": 0.7, "leave": 0.05})
		# The two pilots' lights keep station on each other, just outside.
		_lights = Node3D.new()
		add_child(_lights)
		for far in [false, true]:
			var s := -1.0 if far else 1.0
			var cols: Array = PALE if far else GOLD
			_lights.add_child(AbilityFx.sprite(Color(cols[1]), 0.5 * sc, "dot", Vector3(1.12 * s, 0.75, 0) * sc))
			StrandFx.up(_lights, StrandFx.arc(1.5), cols, [[Transform3D(Basis(Vector3.UP, s * PI / 2.0 + 0.75) * Basis.from_scale(Vector3(1.12, 1, 1.12) * sc), Vector3(0, 0.75, 0) * sc), 0.0, 0.13]],
				left + 0.6, {"taper": 1.0})

	func _process(delta: float) -> void:
		_t += delta
		_lights.rotation.y -= delta * 4.0
		# Online the shield itself can arrive a moment after the cast.
		var gone: bool = _t > 0.35 and float(unit.get("shield")) <= 0.0
		if _t < left and not gone:
			return
		if gone and _t < left:
			var bits := AbilityFx.attach_root(unit, 0.7)
			if bits != null:
				PaneFx.up(bits, PaneFx.shard(), GOLD, PaneFx.splinters(12, Vector3(0, 0.7, 0) * sc, 0.42 * sc), 0.5, {"unfold": 1.0, "fly": 3.4, "glass": 0.4})
				PilotFx.sparks(bits, Color(GOLD[1]), Vector3(0, 0.8, 0) * sc, Vector3.ZERO, 12, 4.5, 0.13)
		queue_free()


## Crossover: the pilots step out as bodies of light, pass each other around
## the suit and take the other's seat. `far` is the new form.
static func crossover(root: Node3D, far: bool, sc: float) -> void:
	for blue in [false, true]:
		var from := 0.0 if blue else PI
		var ring := func(k: float) -> Vector3:
			var e := smoothstep(0.0, 1.0, k)
			var a := from + PI * e
			var r := 0.25 + 0.95 * sin(PI * e)
			return Vector3(cos(a) * r, 0.12 + 0.3 * sin(PI * e), sin(a) * r) * sc
		pilot(root, colors(blue), Pose.SEATED, 0.55, func(k: float) -> Transform3D:
			var way: Vector3 = ring.call(minf(k + 0.03, 1.0)) - ring.call(maxf(k - 0.03, 0.0))
			return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis.from_scale(Vector3.ONE * sc * (0.95 - 0.25 * k)), ring.call(k)))
		var path := []
		for i in 33:
			path.append(ring.call(i / 32.0) + Vector3(0, 0.8, 0) * sc)
		RibbonFx.strands(root, colors(blue), [path], 0.42 * sc, 0.5, 0.05, 0.22)
	# The one who now flies locks in.
	var cols := colors(far)
	var up := Transform3D(Basis.from_scale(Vector3(0.85, 1, 0.85) * sc), Vector3(0, 0.15, 0))
	StrandFx.up(root, StrandFx.hoop(), cols, [[up, 0.42, 0.2], [up.translated(Vector3(0, 0.75 * sc, 0)), 0.47, 0.16]], 0.38, {"swell": Vector2(1.5, 0.7), "taper": 0.0, "climb": 0.8})
	root.create_tween().tween_callback(func() -> void:
		PilotFx.sparks(root, Color(cols[1]), Vector3(0, 1.1, 0) * sc, Vector3.ZERO, 14, 4.0, 0.14)
		AbilityFx.flash(root, Vector3(0, 1.1, 0) * sc, Color(cols[1]), 1.1 * sc, 0.2)).set_delay(0.45)


## Undock: the clamps let go, cold gas blows out of the seam, and a ring rolls
## out as far as the Far half will shoot (`reach`, m).
static func undock(root: Node3D, reach: float, sc: float) -> void:
	clamps(root, false, sc)
	_seam_gas(root, sc, 1.0)
	RayFx.light(root, PALE, [[Vector3(0, 0.1, 0), Vector3(0, 2.1, 0) * sc, 0.34 * sc, 0.0]], 0.28, {"flow": 10.0})
	PilotFx.sparks(root, Color(GOLD[1]), Vector3(0, 0.9, 0) * sc, Vector3.ZERO, 14, 4.5, 0.13)
	if reach > 0.0:
		var deck := AbilityFx.ground_decal(root, Vector3.ZERO, FxCatalog.recipe("gemini:R"), reach, Color(PALE[1]), "dock")
		deck.set_shader_parameter("spin", 0.0)
		deck.set_shader_parameter("intensity", 0.55)
		deck.set_shader_parameter("edge_width", 0.018)
		root.create_tween().tween_method(func(v: float) -> void: deck.set_shader_parameter("fade", v), 0.8, 0.0, 0.9).set_ease(Tween.EASE_IN)


static func _seam_gas(root: Node3D, sc: float, reach: float) -> void:
	var vents := []
	for i in 6:
		var a := TAU * i / 6.0 + 0.25
		var way := Vector3(sin(a), 0.12, cos(a))
		vents.append([Vector3(sin(a) * 0.3, 0.75 + 0.3 * (i % 2), cos(a) * 0.3) * sc, way * (1.5 - 0.6 * maxf(cos(a), 0.0)) * reach * sc, 0.5 * sc, 0.03 * i])
	VentFx.open(root, GAS[0], GAS[1], vents, 0.42, 0.6, 6)
	PuffFx.burst(root, GAS[0], GAS[1], PuffFx.ring(9, 0.5 * sc, 0.6 * sc, 2.6 * reach, 0.35, 0.05), 0.7, 0.4)


## Four docking clamps up out of the deck around the suit. They swing open and
## drop away, or with `shut` slam home and hold for a moment.
static func clamps(root: Node3D, shut: bool, sc: float) -> void:
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		var seat := Node3D.new()
		root.add_child(seat)
		seat.position = Vector3(sin(a), 0, cos(a)) * 0.82 * sc
		seat.rotation.y = a
		# Lower on the camera's side, so they don't hide who is inside.
		var tall := (1.0 if cos(a) < 0.0 else 0.62) * sc
		var hinge := Node3D.new()
		seat.add_child(hinge)
		GearFx.prop(hinge, GearFx.jaw(), STEEL, Transform3D(Basis.from_scale(Vector3(0.62, 1.05, 0.62) * tall), Vector3.ZERO), 0.15, Color(GOLD[1] if i % 2 == 0 else PALE[1]))
		var tw := hinge.create_tween()
		if shut:
			hinge.rotation.x = 1.25
			hinge.scale = Vector3.ONE * 0.6
			tw.tween_property(hinge, "scale", Vector3.ONE, 0.06)
			tw.parallel().tween_property(hinge, "rotation:x", -0.08, 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(hinge, "rotation:x", 0.0, 0.08)
			tw.tween_interval(0.28)
		else:
			hinge.rotation.x = -0.06
			tw.tween_interval(0.08)
			tw.tween_property(hinge, "rotation:x", 1.15, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			tw.tween_interval(0.2)
		tw.tween_property(hinge, "scale", Vector3.ONE * 0.01, 0.16).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(hinge, "position:y", -0.3, 0.16)
		tw.tween_callback(seat.queue_free)


## The halves lock back into one: clamps, gas and a hard ring of light.
static func redock(root: Node3D, sc: float) -> void:
	clamps(root, true, sc)
	var tw := root.create_tween()
	tw.tween_interval(0.1)
	tw.tween_callback(func() -> void:
		_seam_gas(root, sc, 0.75)
		AbilityFx.flash(root, Vector3(0, 1.0, 0) * sc, Color(PALE[2]), 1.5 * sc, 0.18)
		for far in [false, true]:
			var cols := colors(far)
			var at := Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3(0, 0.6 + (0.5 if far else 0.0), 0) * sc)
			StrandFx.up(root, StrandFx.hoop(), cols, [[at, 0.0, 0.24]], 0.36, {"swell": Vector2(0.35, 1.15), "taper": 0.0})
			PilotFx.sparks(root, Color(cols[1]), Vector3(0, 0.9, 0) * sc, Vector3.ZERO, 12, 6.0, 0.15))


# --------------------------------------------------------------- the shot

## Splitter's bolt: a pale slug wound in two threads, one from each pilot.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	RayFx.light(node, PALE, [[Vector3(0, 0, 0.45), Vector3(0, 0, -2.4), w * 0.8, 0.0], [Vector3(0, 0, 0.6), Vector3(0, 0, -1.1), w * 0.42, 0.0]], 60.0, {"flow": 18.0, "foot": 0.35, "tip": 0.0, "taper": 0.75})
	var along := Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(w * 0.42, 1.7, w * 0.42))
	for far in [false, true]:
		StrandFx.up(node, StrandFx.helix(2.2, 0.35), colors(far), [[Transform3D(Basis(Vector3.BACK, PI if far else 0.0) * along, Vector3(0, 0, 0.35)), 0.0, 0.13]], 60.0, {"beads": 4.0, "bead_speed": 3.0})


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	if rec.key != "gemini:Q":
		return
	var way := Vector3(0, 0, 1)
	var far := false
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
		far = _is_far(src)
	var f := PilotFx.aimed(root, way)
	if far:
		pop(f, sc)
	else:
		_cut(root, sc, 0.0)
		RayFx.light(f, GOLD, [[Vector3(0, 0, -0.9) * sc, Vector3(0, 0, 2.4) * sc, 0.3 * sc, 0.0]], 0.22, {"flow": -18.0, "taper": 0.8})


## A bolt bursting on a chest, flying toward +Z.
static func pop(f: Node3D, sc: float) -> void:
	AbilityFx.flash(f, Vector3.ZERO, Color(PALE[1]), 1.1 * sc, 0.16)
	RayFx.hoop(f, Vector3(0, 0, -0.35) * sc, f.global_basis.z, Color(PALE[1]), 0.85 * sc, 0.32, 0.1)
	PilotFx.sparks(f, Color(PALE[2]), Vector3(0, 0, -0.3), Vector3(0, 0.6, -1), 9, 5.0, 0.13 * sc)
	PilotFx.sparks(f, Color(PALE[1]), Vector3.ZERO, Vector3(0, 0.4, 1), 9, 6.0, 0.13 * sc)
	PuffFx.burst(f, GAS[0], GAS[1], [[Vector3(0.1, 0, 0), Vector3(1.2, 0.8, 0.6), 0.5 * sc, 0.0], [Vector3(-0.1, 0, 0), Vector3(-1.2, 0.8, 0.6), 0.5 * sc, 0.02]], 0.5, 0.3)


## A gold cut across a chest at `root`.
static func _cut(root: Node3D, sc: float, delay: float) -> void:
	StrokeFx.sweep(root, GOLD, 2.3, 0.26, [[StrokeFx.across(Vector3(0, 0.45, 0.5) * sc, 1.25 * sc, 0.75), delay]], 0.36)
	PilotFx.sparks(root, Color(GOLD[1]), Vector3.ZERO, Vector3(0.7, 0.7, 0.2), 12, 5.5, 0.14 * sc)


# --------------------------------------------------- the other pilot helps

## Co-Pilot in Near: the Far pilot leans out beside the suit and fires. `root`
## is at Gemini's feet, `way` points at the target and `to` is its chest,
## from `root`.
static func shoot(root: Node3D, way: Vector3, to: Vector3, sc: float) -> void:
	var f := PilotFx.aimed(root, way)
	pilot(f, PALE, Pose.SHOOT, 0.5, func(k: float) -> Transform3D:
		var kick := smoothstep(0.12, 0.2, k) * (1.0 - smoothstep(0.2, 0.55, k))
		return Transform3D(Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0.62 * smoothstep(0.0, 0.14, k), 0.12, 0.05 - 0.2 * kick) * sc))
	var from: Vector3 = f.basis * (Vector3(0.62 + 0.26, 0.12 + 1.0, 1.0) * sc)
	RayFx.light(root, PALE, [[from, to - from, 0.24 * sc, 0.06], [from, (to - from).normalized() * 0.7, 0.36 * sc, 0.05]], 0.2, {"flow": 26.0, "taper": 0.3, "tip": 0.05, "throat": 0.5})


## Co-Pilot in Far: the Near pilot dives through the target and cuts. `root` is
## at the target's feet.
static func cut(root: Node3D, way: Vector3, sc: float) -> void:
	var f := PilotFx.aimed(root, way)
	pilot(f, GOLD, Pose.CUT, 0.46, func(k: float) -> Transform3D:
		var e := 1.0 - pow(1.0 - k, 3.0)
		return Transform3D(Basis(Vector3.UP, -0.5 * e) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0.55, 0.1, lerpf(-1.7, 0.75, e)) * sc))
	var chest := Node3D.new()
	chest.position = Vector3(0, 1.0 * sc, 0)
	root.add_child(chest)
	_cut(chest, sc, 0.08)
	RibbonFx.strands(f, GOLD, [[Vector3(0.55, 0.95, -1.7) * sc, Vector3(0.6, 0.95, -0.9) * sc, Vector3(0.58, 0.95, 0.0) * sc, Vector3(0.55, 0.95, 0.7) * sc]], 0.3 * sc, 0.12, 0.04, 0.2)


## The attack after Crossover, landing at `root` (the target's feet). Gold
## sweeps round as far as it cleaves (`reach`, m); pale clamps the legs.
static func handoff(root: Node3D, far: bool, reach: float, sc: float) -> void:
	if far:
		var chest := Node3D.new()
		chest.position = Vector3(0, 1.0 * sc, 0)
		root.add_child(chest)
		pop(chest, sc)
		var hoops := []
		for i in 3:
			hoops.append([Transform3D(Basis.from_scale(Vector3(0.7, 1, 0.7) * sc), Vector3(0, 0.15 + 0.22 * i, 0) * sc), 0.05 * i, 0.15])
		StrandFx.up(root, StrandFx.hoop(), PALE, hoops, 0.5, {"swell": Vector2(2.0, 0.9), "taper": 0.0, "beads": 8.0})
		return
	var deck := AbilityFx.ground_decal(root, Vector3.ZERO, FxCatalog.recipe("gemini:E"), reach, Color(GOLD[1]), "cross")
	deck.set_shader_parameter("intensity", 0.6)
	deck.set_shader_parameter("edge_width", 0.03)
	root.create_tween().tween_method(func(v: float) -> void: deck.set_shader_parameter("fade", v), 0.8, 0.0, 0.45)
	SlashFx.cut(root, GOLD, 3.0, [[SlashFx.at(0.75 * sc, reach, 0.0, 0.1), 0.0, 1.0], [SlashFx.at(0.75 * sc, reach, PI, 0.1), 0.05, 1.0]], 0.36, {"body": 0.4})
	PuffFx.burst(root, GAS[0], GAS[1], PuffFx.ring(8, reach * 0.45, 0.5, 1.6, 0.4), 0.5, 0.25)
	PilotFx.sparks(root, Color(GOLD[1]), Vector3(0, 0.9, 0) * sc, Vector3.ZERO, 16, 6.0, 0.15)


## Near's empowered attack heals: gold light climbs the suit.
static func mend(root: Node3D, sc: float) -> void:
	StrandFx.up(root, StrandFx.helix(1.5, 0.7), GOLD, [[Transform3D(Basis.from_scale(Vector3(0.6, 1.5, 0.6) * sc), Vector3(0, 0.1, 0)), 0.0, 0.16],
		[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.6, 1.5, 0.6) * sc), Vector3(0, 0.1, 0)), 0.05, 0.16]], 0.6, {"draw_time": 0.22, "climb": 0.6, "spin": 4.0})
