class_name GearFx
extends RefCounted
## Machine parts for ability effects: cogs, rivets, cargo, tow hooks, clamp
## jaws, siren lamps and rams. Each mesh stands on y = 0 and is one unit tall
## unless it says otherwise, so RiseFx.up can raise it and TossFx.fling can
## throw it. Also the wake a dash leaves, and a winch that reels hooks in.

## A life longer than any match, for lines that stay ready the whole time.
const FOREVER := 36000.0

static var _meshes := {}


## A toothed wheel one unit in radius, lying flat, a fifth of that thick.
static func cog() -> ArrayMesh:
	return _made("cog", func() -> Array:
		var rim := _ring(0.52, 0.86, 28, 4)
		var parts := [[rim, Transform3D(Basis.from_scale(Vector3(1, 0.62, 1)), Vector3(0, 0.1, 0))],
			[_cyl(0.2, 0.2, 0.22, 12), Transform3D(Basis.IDENTITY, Vector3(0, 0.11, 0))]]
		for i in 12:
			var turn := Basis(Vector3.UP, TAU * i / 12.0)
			parts.append([_box(0.2, 0.16, 0.2), Transform3D(turn, turn * Vector3(0, 0.1, 0.9))])
		for i in 5:
			var turn := Basis(Vector3.UP, TAU * i / 5.0)
			parts.append([_box(0.12, 0.12, 0.44), Transform3D(turn, turn * Vector3(0, 0.1, 0.36))])
		return parts)


## A toothed ring one unit in radius with nothing in its middle, lying flat,
## to turn around a body.
static func ring_gear() -> ArrayMesh:
	return _made("ring_gear", func() -> Array:
		var parts := [[_ring(0.68, 0.88, 32, 4), Transform3D(Basis.from_scale(Vector3(1, 1.1, 1)), Vector3.ZERO)]]
		for i in 16:
			var turn := Basis(Vector3.UP, TAU * i / 16.0)
			parts.append([_box(0.14, 0.16, 0.18), Transform3D(turn, turn * Vector3(0, 0, 0.92))])
		return parts)


## A round-headed rivet driven point down.
static func rivet() -> ArrayMesh:
	return _made("rivet", func() -> Array:
		return [[_cyl(0.17, 0.12, 0.72, 12), Transform3D(Basis.IDENTITY, Vector3(0, 0.36, 0))],
			[_cyl(0.36, 0.38, 0.08, 16), Transform3D(Basis.IDENTITY, Vector3(0, 0.70, 0))],
			[_ball(0.35, 16, 8), Transform3D(Basis.from_scale(Vector3(1, 0.78, 1)), Vector3(0, 0.73, 0))]])


## A hexagonal nut one unit wide, centered on the origin, for throwing.
static func nut() -> ArrayMesh:
	return _made("nut", func() -> Array:
		return [[_ring(0.22, 0.5, 6, 4), Transform3D(Basis.from_scale(Vector3(1, 1.5, 1)), Vector3.ZERO)]])


## A cargo box one unit wide, centered on the origin. Its steel frame is
## crate_frame(), so the two can have their own colors.
static func crate() -> ArrayMesh:
	return _made("crate", func() -> Array:
		return [[_box(0.88, 0.88, 0.88), Transform3D.IDENTITY]])


static func crate_frame() -> ArrayMesh:
	return _made("crate_frame", func() -> Array:
		var parts := []
		for a in [-0.45, 0.45]:
			for b in [-0.45, 0.45]:
				parts.append([_box(1.0, 0.14, 0.14), Transform3D(Basis.IDENTITY, Vector3(0, a, b))])
				parts.append([_box(0.14, 1.0, 0.14), Transform3D(Basis.IDENTITY, Vector3(a, 0, b))])
				parts.append([_box(0.14, 0.14, 1.0), Transform3D(Basis.IDENTITY, Vector3(a, b, 0))])
		for s in [-1.0, 1.0]:
			parts.append([_box(1.15, 0.12, 0.05), Transform3D(Basis(Vector3.BACK, 0.75), Vector3(0, 0, s * 0.46))])
			parts.append([_box(0.05, 0.12, 1.15), Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(s * 0.46, 0, 0))])
		return parts)


## Throws framed crates: the same throw twice, so box and frame fly as one.
static func crates(root: Node3D, box: Color, frame: Color, count: int, at: Vector3, opts: Dictionary) -> void:
	TossFx.fling(root, crate(), box, box, count, at, opts)
	TossFx.fling(root, crate_frame(), frame, frame, count, at, opts)


## A cast-iron ballast weight with a lifting ring.
static func weight() -> ArrayMesh:
	return _made("weight", func() -> Array:
		var square := Basis(Vector3.UP, PI / 4.0)
		return [[_cyl(0.50, 0.66, 0.62, 4), Transform3D(square, Vector3(0, 0.31, 0))],
			[_cyl(0.40, 0.56, 0.12, 4), Transform3D(square, Vector3(0, 0.68, 0))],
			[_ring(0.13, 0.24, 18, 6), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.80, 0))]])


## One jaw of a salvage grab: it stands on its hinge, bows out toward +Z and
## bites back over toward -Z with a magnet pad at its tip.
static func jaw() -> ArrayMesh:
	return _made("jaw", func() -> Array:
		var path := [Vector3(0, 0, 0), Vector3(0, 0.34, 0.20), Vector3(0, 0.70, 0.20), Vector3(0, 0.94, -0.02), Vector3(0, 0.98, -0.34)]
		var parts := [[_cyl(0.17, 0.17, 0.44, 12), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0.06, 0))]]
		for i in 4:
			parts.append(_limb(path[i], path[i + 1], 0.34 - 0.03 * i, 0.17))
		parts.append([_box(0.40, 0.17, 0.26), Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.96, -0.40))])
		return parts)


## A tow hook: its eye at the top, its point curling up at the bottom.
static func hook() -> ArrayMesh:
	return _made("hook", func() -> Array:
		var parts := [[_ring(0.08, 0.17, 16, 7), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.86, 0))],
			[_box(0.19, 0.12, 0.17), Transform3D(Basis.IDENTITY, Vector3(0, 0.68, 0))]]
		var last := Vector3(0, 0.70, 0)
		for i in 9:
			var a := PI - 0.35 + (PI + 0.85) * i / 8.0
			var at := Vector3(0.16 + cos(a) * 0.27, 0.31 + sin(a) * 0.27, 0)
			parts.append(_limb(last, at, 0.14 - 0.007 * i, 0.15 - 0.007 * i))
			last = at
		var barb := _cyl(0.0, 0.11, 0.24, 8)
		parts.append([barb, Transform3D(Basis(Vector3.BACK, 0.35), last + Vector3(-0.05, 0.07, 0))])
		return parts)


## A siren lamp: a bolted foot under a glass dome.
static func lamp() -> ArrayMesh:
	return _made("lamp", func() -> Array:
		return [[_cyl(0.50, 0.58, 0.16, 16), Transform3D(Basis.IDENTITY, Vector3(0, 0.08, 0))],
			[_cyl(0.42, 0.44, 0.18, 16), Transform3D(Basis.IDENTITY, Vector3(0, 0.24, 0))],
			[_cyl(0.36, 0.36, 0.34, 16), Transform3D(Basis.IDENTITY, Vector3(0, 0.49, 0))],
			[_ball(0.36, 16, 8), Transform3D(Basis.from_scale(Vector3(1, 0.95, 1)), Vector3(0, 0.66, 0))]])


## The ram of a pile driver: a broad striking head under a collared rod.
static func ram() -> ArrayMesh:
	return _made("ram", func() -> Array:
		return [[_cyl(0.27, 0.23, 0.10, 20), Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0))],
			[_cyl(0.27, 0.27, 0.16, 20), Transform3D(Basis.IDENTITY, Vector3(0, 0.18, 0))],
			[_cyl(0.15, 0.20, 0.08, 16), Transform3D(Basis.IDENTITY, Vector3(0, 0.30, 0))],
			[_cyl(0.10, 0.10, 0.40, 14), Transform3D(Basis.IDENTITY, Vector3(0, 0.50, 0))],
			[_cyl(0.19, 0.19, 0.30, 16), Transform3D(Basis.IDENTITY, Vector3(0, 0.80, 0))],
			[_cyl(0.23, 0.23, 0.06, 16), Transform3D(Basis.IDENTITY, Vector3(0, 0.67, 0))],
			[_cyl(0.23, 0.23, 0.06, 16), Transform3D(Basis.IDENTITY, Vector3(0, 0.93, 0))]])


## The open end of a spanner, lying flat: its mouth opens toward +Z around the
## origin, about 1.6 wide, with the handle running off to -Z.
static func spanner() -> ArrayMesh:
	return _made("spanner", func() -> Array:
		var parts := []
		var last := Vector3.ZERO
		for i in 9:
			var a := PI * 0.5 - 0.62 - (TAU - 1.24) * i / 8.0
			var at := Vector3(cos(a), 0, sin(a)) * 0.66
			if i > 0:
				var way := at - last
				parts.append([_box(0.30, 0.22, way.length() + 0.12), Transform3D(Basis.looking_at(way, Vector3.UP), (at + last) * 0.5)])
			last = at
		parts.append([_box(0.36, 0.18, 1.5), Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.4))])
		return parts)


## Puts `mesh` under `root` at once, lit like a model.
static func prop(root: Node3D, mesh: Mesh, color: Color, at: Transform3D, glow := 0.0, heat := Color.WHITE) -> MeshInstance3D:
	var mat := DarkRelay.hull_mat(SkinKit.toned(color))
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = SkinKit.toned(heat)
		mat.emission_energy_multiplier = glow
	var mi := AbilityFx._mesh(root, mesh, mat, Vector3.ZERO, Vector3.ZERO)
	mi.transform = at
	return mi


## A gear that grows in at `at`, turns `rate` radians a second for `life`
## seconds, then stops dead and drops away. Its parent carries it.
static func turn(root: Node3D, mesh: Mesh, color: Color, at: Vector3, size: float, rate: float, life: float, glow := 0.0, heat := Color.WHITE) -> void:
	var hub := AbilityFx.Spin.new()
	hub.rate = rate
	hub.position = at
	hub.scale = Vector3.ONE * 0.05
	root.add_child(hub)
	prop(hub, mesh, color, Transform3D.IDENTITY, glow, heat)
	var tw := hub.create_tween()
	tw.tween_property(hub, "scale", Vector3.ONE * size, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(life - 0.46, 0.05))
	tw.tween_property(hub, "rate", 0.0, 0.08)
	tw.tween_interval(0.08)
	tw.tween_property(hub, "scale", Vector3.ONE * 0.05, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(hub.queue_free)


## Drives a rivet into `u` from `from`'s side, `size` long, and leaves it
## glowing there for `life` seconds. Rides on `u`, so it hides with them.
static func drive(u, from, size: float, steel: Color, hot: Color, life := 0.45) -> void:
	var on := AbilityFx.attach_root(u, life + 0.2)
	if on == null:
		return
	on.global_basis = Basis.IDENTITY
	var way := Vector3(0, 0, 1)
	# Never points at someone the viewer can't see.
	if AbilityFx._ok(from) and from != u and AbilityFx.viewer_sees(from):
		way = from.global_position - u.global_position
		way.y = 0.0
		way = way.normalized() if way.length() > 0.05 else Vector3(0, 0, 1)
	way = (way + Vector3(0, 0.35, 0)).normalized()
	var deep := Vector3(0, 1.0, 0) + way * 0.25
	var pin := prop(on, rivet(), steel, Transform3D(Basis(Quaternion(Vector3.UP, way)) * Basis.from_scale(Vector3.ONE * size), deep + way * 1.3), 0.55, hot)
	var tw := pin.create_tween()
	tw.tween_property(pin, "position", deep, 0.07).set_ease(Tween.EASE_IN)
	tw.tween_interval(life - 0.07)
	tw.tween_property(pin, "scale", Vector3.ONE * 0.01, 0.12)


## Ends what rides on a unit (`on`, from AbilityFx.attach_root) the moment that
## unit goes down, instead of leaving it on the body until its time is up.
static func tie(on: Node3D) -> void:
	on.add_child(Tie.new())


class Tie extends Node:
	func _process(_delta: float) -> void:
		var on := get_parent()
		var u := on.get_parent()
		if u is Unit and not u.alive:
			on.queue_free()


## What a dash of `u` leaves: every `step` meters it calls
## drop.call(root, way, n) with a root in the world at that spot, wherever the
## viewer can see it. An enemy's path through the fog stays hidden.
static func wake(u, step: float, drop: Callable) -> void:
	var w := Wake.new()
	w.target = u
	w.step = step
	w.drop = drop
	AbilityFx.spawn_into_world(w, Vector3(u.global_position.x, 0.0, u.global_position.z))


class Wake extends Node3D:
	var _skin := SkinKit.painting
	var target: Node3D
	var step := 0.8
	var drop: Callable
	var _last := Vector3.INF
	var _n := 0
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(target) or _t > 1.5 or (_dash_watch.over(target, _t)):
			queue_free()
			return
		var here := Vector3(target.global_position.x, 0.0, target.global_position.z)
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		if way.length() < step:
			return
		_last = here
		_n += 1
		if not AbilityFx.viewer_sees(target) or not Game.viewer_sees_landing(int(target.get("team")), here):
			return
		var root := AbilityFx.spawn_root(here - way * 0.5, 1.2)
		if root != null:
			SkinKit.draw_with(_skin, drop, [root, way.normalized(), _n])


## Hooks on cables lying `r` out all around, that a winch in the middle reels
## in over `secs`. `up` is how high the winch sits. With `paid_out` it pays out
## instead: that returns how many meters out the hooks lie now, and the reel
## stays until its parent goes.
static func reel(root: Node3D, count: int, r: float, steel: Color, rope: Array, secs := 0.45, up := 1.0, paid_out := Callable()) -> Reel:
	var n := Reel.new()
	n.count = count
	n.r = r
	n.secs = secs
	n.up = up
	n.steel = steel
	n.rope = rope
	n.paid_out = paid_out
	root.add_child(n)
	return n


class Reel extends Node3D:
	var count := 8
	var r := 5.0
	var secs := 0.45
	var up := 1.0
	var steel := Color.WHITE
	var rope: Array = []
	## Optional: how many meters out the hooks lie while the winch pays out.
	var paid_out := Callable()
	## How many meters out the hooks lie now.
	var reach := 0.0
	var _hooks: MultiMeshInstance3D
	var _lines: StrandFx.Strands
	var _t := 0.0

	func _ready() -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = GearFx.hook()
		mm.instance_count = count
		_hooks = MultiMeshInstance3D.new()
		_hooks.multimesh = mm
		_hooks.material_override = DarkRelay.hull_mat(steel)
		# Room for a reach that grows during the match.
		_hooks.custom_aabb = AABB(Vector3(-r, -1, -r) * 2.0, Vector3(r * 4.0, 6, r * 4.0))
		add_child(_hooks)
		var pieces := []
		for i in count:
			pieces.append([Transform3D.IDENTITY, 0.0, 0.13])
		_lines = StrandFx.up(self, StrandFx.line(), rope, pieces, FOREVER, {"braid": 30.0})
		_lines.custom_aabb = _hooks.custom_aabb
		_place(0.0 if paid_out.is_valid() else 1.0)

	func _process(delta: float) -> void:
		if paid_out.is_valid():
			if is_visible_in_tree():
				_t += delta * 0.5
				_place(paid_out.call() / r)
			return
		_t += delta
		if _t > secs + 0.12:
			queue_free()
			return
		_place(1.0 - ease(clampf(_t / secs, 0.0, 1.0), 1.8))

	func _place(far: float) -> void:
		reach = far * r
		for i in count:
			var a := TAU * (i + 0.5 * RiseFx.odd(i + 3)) / count
			var way := Vector3(sin(a), 0, cos(a))
			var at := way * lerpf(0.7, r * (0.88 + 0.1 * RiseFx.odd(i * 3)), far)
			# Each hook drags along the deck, point down, and lifts as it comes home.
			at.y = lerpf(up * 0.7, 0.28, clampf(far * 2.2, 0.0, 1.0)) + 0.10 * absf(sin(_t * 26.0 + i))
			var top := Vector3(0, up, 0)
			var line := top - at
			var turned := Basis(Quaternion(Vector3.UP, line.normalized()))
			_hooks.multimesh.set_instance_transform(i, Transform3D(turned * Basis.from_scale(Vector3.ONE * 0.95), at - line.normalized() * 0.25))
			var tied := at + line.normalized() * 0.6
			_lines.multimesh.set_instance_transform(i, Transform3D(turned * Basis.from_scale(Vector3(1, maxf(tied.distance_to(top), 0.02), 1)), tied))


# ------------------------------------------------------------ building meshes

static func _made(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for p: Array in build.call():
			st.append_from(p[0], 0, p[1])
		_meshes[key] = st.commit()
	return _meshes[key]


static func _box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


static func _cyl(top: float, bottom: float, tall: float, sides: int) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = tall
	m.radial_segments = sides
	m.rings = 1
	return m


static func _ball(r: float, sides: int, rows: int) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = sides
	m.rings = rows
	return m


static func _ring(inner: float, outer: float, around: int, across: int) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = around
	m.ring_segments = across
	return m


## A bar from `a` to `b`, `wide` across X and `deep` the other way.
static func _limb(a: Vector3, b: Vector3, wide: float, deep: float) -> Array:
	var way := b - a
	var y := way.normalized()
	var x := Vector3.RIGHT if absf(y.x) < 0.7 else Vector3.BACK
	x = (x - y * x.dot(y)).normalized()
	return [_box(wide, way.length() + deep * 0.5, deep), Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)]
