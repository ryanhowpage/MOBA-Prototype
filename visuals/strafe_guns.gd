class_name StrafeGuns
extends RefCounted
## Strafe's two guns, told apart by what comes out of them and not only by
## color (Ryan, December 21). The Right gun burns: a tongue of flame at the
## muzzle, a fat round dragging fire and embers, brass tumbling out, dark smoke
## and a splash of flame where it lands. The Left gun is electric: a forked
## star at the muzzle, a jagged arc instead of a round, no brass and no smoke,
## and a ring of small forks with motes drifting up where it lands.
## Basic attacks, and the muzzle flashes of everything she fires. Presentation
## only: which gun fires and what it does is abilities/strafe_kit.gd.

const FIRE := [Color("B4480A"), Color("FFA21E"), Color("FFF1C0")]
const VOLT := [Color("12708F"), Color("A8ECFF"), Color("FFFFFF")]
## The glow round an arc: deeper than VOLT's, because it adds up to white.
const GLOW := Color(0.1, 0.5, 0.85)
const BRASS := Color("E0A83C")

## A six-shooter's Left gun (powder()): paler and smaller than the Right one's.
const SPARK := [Color("9A7A48"), Color("FFE6B0"), Color("FFFFFF")]

static var _flash_mat: StandardMaterial3D = null


## "R", "L" or "both": the gun of the attack Strafe `u` just fired. The model
## knows it, offline and online.
static func fired(u: Variant) -> String:
	if u == null or not is_instance_valid(u) or u.get("model") == null:
		return "R"
	if u.model.get("_last_both"):
		return "both"
	return "R" if u.model.get("_last_right") else "L"


## True for a Strafe whose skin loads both guns with powder (its SkinKit's
## `powder`). The Left one then fires thin pale tracers in place of arcs.
static func powder(skin: String) -> bool:
	var kit := SkinKit.of(skin)
	return kit != null and kit.get("powder") == true


# --------------------------------------------------------------- the muzzle

## The model's own flash meshes, which it blinks once a round: a tongue of
## flame for the Right gun, a forked star for the Left. The barrel points
## along -Y; `r` is half its width. Soft at every edge: draw it with
## flash_mat().
static func flash_mesh(right: bool, r: float, skin := "") -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if right:
		# One long lick down the barrel's line and four short ones round it.
		_lick(st, Vector3.ZERO, Vector3(0, -r * 9.0, 0), r * 2.0, FIRE)
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			var out := Vector3(cos(a), 0, sin(a)) * r
			_lick(st, out * 0.4, out * (2.0 + 0.5 * (i % 2)) + Vector3(0, -r * (3.6 + 0.9 * (i % 3)), 0), r * 1.1, FIRE)
		return st.commit()
	if powder(skin):
		# A short, dry pop: a small flame and a flat star.
		_lick(st, Vector3.ZERO, Vector3(0, -r * 5.0, 0), r * 1.2, SPARK)
		for i in 6:
			var a := TAU * i / 6.0
			_lick(st, Vector3.ZERO, Vector3(cos(a), -0.4, sin(a)) * r * (3.4 if i % 2 == 0 else 2.2), r * 0.6, SPARK)
		return st.commit()
	for i in 6:
		var a := TAU * i / 6.0
		var out := Vector3(cos(a), -0.35, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var reach := r * (6.0 if i % 2 == 0 else 3.8)
		var from := Vector3.ZERO
		for k in 3:
			var to := out * reach * (k + 1) / 3.0
			if k < 2:
				to += side * r * (0.8 if k == 0 else -0.6)
			_lick(st, from, to, r * 0.5 * (1.0 - 0.25 * k), [VOLT[0] * 1.6, VOLT[1], VOLT[2]], 1.0)
			from = to
	_lick(st, Vector3(0, r * 0.6, 0), Vector3(0, -r * 2.6, 0), r * 0.9, [VOLT[0] * 1.6, VOLT[1], VOLT[2]], 0.3)
	return st.commit()


## Unshaded and see-through where the mesh says so.
static func flash_mat() -> Material:
	if _flash_mat == null:
		_flash_mat = StandardMaterial3D.new()
		_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flash_mat.vertex_color_use_as_albedo = true
		_flash_mat.albedo_color = Color(1.9, 1.9, 1.9)
	return _flash_mat


## A soft lick of light from `a` to `b` on two crossed sheets, `wide` to each
## side: hot along its middle, cooling to the tip (`cols` is deep, mid, hot),
## and clear at its edges. `keep` is how solid the tip stays.
static func _lick(st: SurfaceTool, a: Vector3, b: Vector3, wide: float, cols: Array, keep := 0.0) -> void:
	const STEPS := 6
	var way := (b - a).normalized()
	var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.UP).normalized()
	for across: Vector3 in [side, side.cross(way)]:
		for i in STEPS:
			var rows := []
			for p: float in [float(i) / STEPS, float(i + 1) / STEPS]:
				var col: Color = cols[2].lerp(cols[1], minf(p * 2.2, 1.0)) if p < 0.5 else cols[1].lerp(cols[0], p * 2.0 - 1.0)
				col.a = lerpf(1.0, keep, p * p)
				var w := wide * lerpf(lerpf(0.55, 1.0, minf(p * 4.0, 1.0)) * (1.0 - p * p), 0.5, keep)
				rows.append([a.lerp(b, p), across * w, col])
			for s: float in [-1.0, 1.0]:
				var m0: Vector3 = rows[0][0]
				var m1: Vector3 = rows[1][0]
				var e0: Vector3 = m0 + rows[0][1] * s
				var e1: Vector3 = m1 + rows[1][1] * s
				for v: Array in [[m0, rows[0][2]], [m1, rows[1][2]], [e1, Color(rows[1][2], 0.0)],
						[m0, rows[0][2]], [e1, Color(rows[1][2], 0.0)], [e0, Color(rows[0][2], 0.0)]]:
					st.set_color(v[1])
					st.add_vertex(v[0])


## What a gun throws off as it fires, at its muzzle `at`. `way` is where the
## shot goes and `side` is out to that gun's own side.
static func muzzle(right: bool, at: Vector3, way: Vector3, side: Vector3, skin := "") -> void:
	var root := AbilityFx.spawn_root(at, 1.1)
	if root == null:
		return
	if right or powder(skin):
		AbilityFx.flash(root, Vector3.ZERO, FIRE[1] if right else SPARK[1], 0.35 if right else 0.26, 0.1)
		AbilityFx.particles(root, {"tex": "smoke", "col": Color(0.12, 0.09, 0.09, 0.5), "add": false, "once": true, "amount": 3,
			"life": 0.6, "speed": 0.9, "dir": way, "spread": 18.0, "size": 0.14, "grow": 2.4, "gravity": Vector3(0, 0.9, 0)})
		# Brass, back at the breech.
		AbilityFx.particles(root, {"tex": "shard", "col": BRASS, "add": false, "once": true, "amount": 3, "life": 0.55, "speed": 2.6,
			"dir": side + Vector3(0, 0.9, 0), "spread": 16.0, "size": 0.1, "gravity": Vector3(0, -11, 0), "pos": -way * 0.4})
		return
	AbilityFx.flash(root, Vector3.ZERO, VOLT[1], 0.3, 0.07)
	for i in 3:
		var a := TAU * (i + randf()) / 3.0
		var up := Vector3.UP * sin(a) + side * cos(a)
		Arc.strike(root, Vector3.ZERO, up * 0.3 + way * 0.14, 0.03, 0.12)


# ----------------------------------------------------------------- the shot

## Dresses the flying shot of an attack (`shot` is the Projectile, `look` the
## node it draws in, which stays hidden until it is out of the barrel).
static func dress(shot: Node3D, look: Node3D, shooter: Variant) -> void:
	var r := Round.new()
	r.shot = shot
	r.shooter = shooter
	r.team = shooter.team if "team" in shooter else -1
	r.skin = VoyagerSkins.worn(shooter)
	# The shot knows its gun; the model may be on the next one by now.
	if "strafe_gun" in shot:
		r.gun = shot.strafe_gun
	look.add_child(r)


## The shot, built when it leaves the muzzle, and drawn only where the viewer
## can see it: one fired out of the fog appears as it comes into sight.
class Round extends Node3D:
	## How far the Left gun's arc reaches back from its head (meters), and how
	## often it jumps (seconds).
	const REACH := 3.2
	const JUMP := 0.03
	var shot: Node3D
	var shooter: Variant
	## "R", "L" or "both"; "" until the model tells.
	var gun := ""
	var team := -1
	var skin := ""
	var _built := false
	var _arc: Arc = null
	var _from := Vector3.ZERO
	var _next := 0.0
	var _kinks := 0

	func _process(delta: float) -> void:
		visible = AbilityFx.viewer_sees(shooter) or Game.viewer_sees_landing(team, global_position)
		if not is_visible_in_tree() or not is_instance_valid(shot):
			return
		if not _built:
			_built = true
			if gun == "":
				gun = StrafeGuns.fired(shooter)
			if gun != "L":
				_burn()
			if gun != "R" and StrafeGuns.powder(skin):
				_trace()
			elif gun != "R":
				var at: Variant = GunShots.muzzle(shooter, 1)
				_from = at if at != null else global_position
				_arc = Arc.new()
				_arc.width = 0.07
				add_child(_arc)
		if _arc == null:
			return
		_next -= delta
		if _next <= 0.0:
			_next = JUMP
			_kinks = randi()
		# Drawn again every frame with the same kinks, so it stays on the
		# muzzle while the head flies off.
		var back := _from - global_position
		_arc.set_points(Arc.jagged(Vector3.ZERO, global_basis.inverse() * back.limit_length(REACH), 0.16, _kinks))

	## A fat slug with fire streaming off its back (the look flies along -Z).
	func _burn() -> void:
		var slug := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.055
		ball.height = 0.11
		ball.radial_segments = 10
		ball.rings = 5
		slug.mesh = ball
		slug.scale = Vector3(1, 1, 3.4)
		slug.material_override = DarkRelay.glow_mat(StrafeGuns.FIRE[2], 4.0)
		slug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(slug)
		var trail := FlameFx.light(self, StrafeGuns.FIRE, [[Vector3(0, 0, -0.1), 0.34, 1.0, 0.0, Vector3.BACK],
			[Vector3(0, 0.03, 0), 0.26, 1.5, 0.0, Vector3.BACK], [Vector3(0, -0.03, 0.1), 0.22, 1.2, 0.0, Vector3.BACK]], 0.9)
		# Straight back along the flight, not tipped up like a flame on the deck.
		trail.mat.set_shader_parameter("lean", 0.0)
		AbilityFx.particles(self, {"tex": "dot", "col": StrafeGuns.FIRE[1] * 1.4, "amount": 16, "life": 0.45, "speed": 0.9,
			"spread": 180.0, "size": 0.06, "gravity": Vector3(0, -2.5, 0), "world": true})

	## A six-shooter's Left gun: a thin pale tracer, no flame.
	func _trace() -> void:
		var side := Vector3(0.09, 0, 0.35) if gun == "both" else Vector3.ZERO
		RayFx.light(self, StrafeGuns.SPARK, [[side + Vector3(0, 0, -0.15), Vector3(0, 0, 1.5), 0.17, 0.0]], 0.9, {"flow": 14.0, "tip": 0.3, "taper": 0.8})
		AbilityFx.particles(self, {"tex": "dot", "col": Color(StrafeGuns.SPARK[1], 0.6), "amount": 8, "life": 0.35, "speed": 0.3, "pos": side,
			"spread": 180.0, "size": 0.05, "world": true})


## Where the shot drawn in `look` lands. `at` is where on whoever it hit,
## `way` how it flew.
static func hit(look: Node3D, at: Vector3, way: Vector3) -> void:
	var drawn := look.get_child(0) as Round
	var gun := drawn.gun if drawn.gun != "" else fired(drawn.shooter)
	var root := AbilityFx.spawn_root(at, 1.0)
	if root == null:
		return
	way = (way * Vector3(1, 0, 1)).normalized()
	if gun != "L":
		var tongues := []
		for i in 5:
			var a := TAU * i / 5.0
			var out := (Vector3(cos(a), 0.5 + 0.5 * sin(a * 2.0), sin(a)) - way * 0.8).normalized()
			tongues.append([out * 0.12, 0.36, 0.75 + 0.12 * (i % 2), 0.0, out])
		FlameFx.light(root, FIRE, tongues, 0.28)
		AbilityFx.flash(root, Vector3.ZERO, FIRE[1], 0.8, 0.14)
		AbilityFx.particles(root, {"tex": "dot", "col": FIRE[1] * 1.4, "once": true, "amount": 8, "life": 0.6, "speed": 2.6,
			"dir": Vector3.UP - way, "spread": 55.0, "size": 0.07, "gravity": Vector3(0, -8, 0)})
	if gun != "R" and powder(drawn.skin):
		AbilityFx.flash(root, Vector3.ZERO, SPARK[1], 0.45, 0.08)
		PilotFx.sparks(root, SPARK[1], Vector3.ZERO, Vector3.UP * 0.6 - way, 12, 5.0, 0.11)
		PuffFx.burst(root, Color("6E6A64"), Color("E8E2D6"), [[Vector3.ZERO, -way * 0.8 + Vector3(0, 0.6, 0), 0.4, 0.0]], 0.4, 0.35)
	elif gun != "R":
		AbilityFx.flash(root, Vector3.ZERO, VOLT[1], 0.45, 0.08)
		var side := way.cross(Vector3.UP)
		for i in 6:
			var a := TAU * (i + 0.6 * randf()) / 6.0
			var out := side * cos(a) + Vector3.UP * sin(a) - way * 0.35
			Arc.strike(root, out * 0.12, out * randf_range(0.6, 0.85), 0.045, 0.2)
		AbilityFx.particles(root, {"tex": "dot", "col": VOLT[1] * 1.3, "once": true, "amount": 7, "life": 0.85, "speed": 0.7,
			"dir": Vector3.UP, "spread": 70.0, "size": 0.06, "gravity": Vector3(0, 1.4, 0), "sphere": 0.35})


## A thin jagged line of lightning: a white core in a soft colored glow.
class Arc extends MeshInstance3D:
	static var _mat: StandardMaterial3D = null
	var width := 0.05
	## Seconds a struck arc lasts; 0 for one that somebody else keeps.
	var life := 0.0
	var _age := 0.0
	var _next := 0.0
	var _a := Vector3.ZERO
	var _b := Vector3.ZERO

	func _init() -> void:
		mesh = ImmediateMesh.new()
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _mat == null:
			_mat = StandardMaterial3D.new()
			_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			_mat.vertex_color_use_as_albedo = true
			_mat.albedo_color = Color(1.6, 1.6, 1.6)
		material_override = _mat

	## One arc under `root` from `a` to `b` that jumps about and goes out.
	static func strike(root: Node3D, a: Vector3, b: Vector3, wide: float, secs: float) -> void:
		var arc := Arc.new()
		arc.width = wide
		arc.life = secs
		arc._a = a
		arc._b = b
		root.add_child(arc)

	## The line from `a` to `b`, broken into kinks up to `off` to the side.
	## The same `kinks` number breaks it the same way.
	static func jagged(a: Vector3, b: Vector3, off: float, kinks: int) -> PackedVector3Array:
		var rng := RandomNumberGenerator.new()
		rng.seed = kinks
		var out := PackedVector3Array([a])
		var n := clampi(roundi(a.distance_to(b) / 0.28), 3, 12)
		var way := (b - a).normalized()
		var side := way.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
		var up := side.cross(way)
		var least := minf(off, a.distance_to(b) * 0.2)
		for i in range(1, n):
			var kink := side * rng.randf_range(-1, 1) + up * rng.randf_range(-1, 1)
			out.append(a.lerp(b, (i + rng.randf_range(-0.25, 0.25)) / n) + kink * least)
		out.append(b)
		return out

	func _process(delta: float) -> void:
		if life <= 0.0:
			return
		_age += delta
		if _age >= life:
			queue_free()
			return
		transparency = _age / life
		_next -= delta
		if _next <= 0.0:
			_next = 0.04
			set_points(jagged(_a, _b, 0.12, randi()))

	## Two crossed ribbons, so it is as wide from any side. They fade to
	## nothing at their edges and thin out toward the far end.
	func set_points(points: PackedVector3Array) -> void:
		var m := mesh as ImmediateMesh
		m.clear_surfaces()
		if points.size() < 2 or points[0].distance_to(points[-1]) < 0.02:
			return
		var way := (points[-1] - points[0]).normalized()
		var side := way.cross(Vector3.UP)
		side = side.normalized() if side.length() > 0.05 else Vector3.RIGHT
		m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for across: Vector3 in [side, side.cross(way)]:
			_ribbon(m, points, across * width * 1.5, StrafeGuns.GLOW)
			_ribbon(m, points, across * width * 0.28, StrafeGuns.VOLT[2])
		m.surface_end()

	func _ribbon(m: ImmediateMesh, points: PackedVector3Array, across: Vector3, col: Color) -> void:
		var clear := Color(col, 0.0)
		for i in points.size() - 1:
			var a := points[i]
			var b := points[i + 1]
			var wa := across * (1.0 - 0.6 * i / points.size())
			var wb := across * (1.0 - 0.6 * (i + 1) / points.size())
			for s: float in [-1.0, 1.0]:
				for v: Array in [[a, col], [b, col], [b + wb * s, clear], [a, col], [b + wb * s, clear], [a + wa * s, clear]]:
					m.surface_set_color(v[1])
					m.surface_add_vertex(v[0])
