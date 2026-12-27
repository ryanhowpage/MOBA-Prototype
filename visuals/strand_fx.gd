class_name StrandFx
extends RefCounted
## Soft glowing lines for ability effects (visuals/shaders/fx_strand.gdshader):
## radio arcs, hoops of light, wind spirals, signs drawn in the air, and a cord
## between two units, either plasma or braided rope. Lines keep their width from
## every side and glow like the game's other energy. Colors are always
## [outer glow, body, heart].

const SHADER := preload("res://visuals/shaders/fx_strand.gdshader")

static var _meshes := {}


## A set of lines drawn at once.
class Strands extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## When its last piece is over (RiseFx.over_by). It stops then: nothing draws or runs it.
	var ends := INF
	## How high it stands off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age > ends:
			RiseFx.stop_drawing(self)
			set_process(false)
			return
		mat.set_shader_parameter("age", age)


## Draws `pieces` of `mesh` under `root`, each [Transform3D, delay in seconds,
## width in m], for `life` seconds. `look` sets any of the shader's settings:
## swell, spin, climb, draw_time, wriggle, beads, wisp, braid, strength...
static func up(root: Node3D, mesh: Mesh, colors: Array, pieces: Array, life: float, look := {}) -> Strands:
	colors = SkinKit.toned_all(colors)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = pieces.size()
	var reach := AABB()
	var ends := 0.0
	for i in pieces.size():
		mm.set_instance_transform(i, pieces[i][0])
		var when := Color(pieces[i][1], life, RiseFx.odd(i * 3 + 2), pieces[i][2] * 0.5)
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		reach = reach.merge(pieces[i][0] * mesh.get_aabb())
	var out := Strands.new()
	out.name = "Strands"
	out.multimesh = mm
	out.ends = ends
	out.custom_aabb = reach.grow(maxf(1.0, float(look.get("climb", 0.0)) * life + reach.size.length() * 0.5))
	out.tall = reach.end.y
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	for i in 3:
		out.mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(colors[i]))
	for k: String in look:
		out.mat.set_shader_parameter(k, look[k])
	out.material_override = out.mat
	root.add_child(out)
	return out


## The three colors of a line that glows `c`.
static func tint(c: Color) -> Array:
	return [Color.from_hsv(c.h, clampf(c.s * 1.5, 0.0, 0.95), c.v * 0.7),
		Color.from_hsv(c.h, clampf(c.s * 1.15, 0.0, 0.85), c.v), c.lerp(Color.WHITE, 0.75)]


## Where a sign `size` wide stands at `pos`, leaning back to face the camera.
static func facing(pos: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3.ONE * size), pos)


## A flat ring one unit in radius, lying on the deck.
static func hoop() -> ArrayMesh:
	return _circle("hoop", 0.0, TAU, 40)


## Part of that ring, `wide` radians centered on +Z.
static func arc(wide: float) -> ArrayMesh:
	return _circle("arc%.2f" % wide, PI / 2.0 - wide / 2.0, wide, 18)


## A spiral one unit tall that winds `turns` times around a unit circle and is
## `top` wide at its top.
static func helix(turns: float, top := 1.0) -> ArrayMesh:
	var key := "helix%.2f/%.2f" % [turns, top]
	if not _meshes.has(key):
		var pts := []
		for i in 49:
			var u := i / 48.0
			var a := TAU * turns * u
			pts.append(Vector3(cos(a), 0, sin(a)) * lerpf(1.0, top, u) + Vector3(0, u, 0))
		_meshes[key] = strip(pts)
	return _meshes[key]


## A straight line one unit long, up from the deck.
static func line() -> ArrayMesh:
	if not _meshes.has("line"):
		var pts := []
		for i in 25:
			pts.append(Vector3(0, i / 24.0, 0))
		_meshes["line"] = strip(pts)
	return _meshes["line"]


## A drawn sign one unit wide standing up, facing +Z: `corners` are Vector2s,
## and `closed` joins the last to the first.
static func sign_of(key: String, corners: Array, closed := true) -> ArrayMesh:
	key = "sign:" + key
	if not _meshes.has(key):
		var pts := []
		var n := corners.size()
		for i in (n if closed else n - 1):
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % n]
			# Close to each corner on both sides, so it stays a corner.
			for u in [0.03, 0.35, 0.65, 0.97]:
				var p := a.lerp(b, u)
				pts.append(Vector3(p.x, p.y, 0))
		if closed:
			pts.append(pts[0])
		_meshes[key] = strip(pts)
	return _meshes[key]


## The strip this shader wants along `pts`.
static func strip(pts: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var ways := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	var loop: bool = pts.size() > 2 and pts[0].is_equal_approx(pts[-1])
	var far := 0.0
	for i in pts.size():
		if i > 0:
			far += pts[i].distance_to(pts[i - 1])
		var before: Vector3 = pts[i - 1] if i > 0 else (pts[-2] if loop else pts[0])
		var after: Vector3 = pts[i + 1] if i < pts.size() - 1 else (pts[1] if loop else pts[-1])
		for side in [0.0, 1.0]:
			verts.append(pts[i])
			ways.append((after - before).normalized())
			uvs.append(Vector2(far / maxf(total, 0.001), side))
			uv2.append(Vector2(far, 0))
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = ways
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


static func _circle(key: String, from: float, wide: float, steps: int) -> ArrayMesh:
	if not _meshes.has(key):
		var pts := []
		for i in steps + 1:
			var a := from + wide * i / steps
			pts.append(Vector3(cos(a), 0, sin(a)))
		if is_equal_approx(wide, TAU):
			pts[steps] = pts[0]
		_meshes[key] = strip(pts)
	return _meshes[key]


## A line between two units, or a unit and a shot, that follows both. It never
## points at someone the viewer can't see, and lets go when either end is gone,
## after `life` seconds, or when `held` says so.
class Cord extends Node3D:
	var from: Node3D
	var to: Node3D
	## How far off the deck it is tied at each end.
	var from_up := 1.1
	var to_up := 1.0
	var life := 0.75
	## Seconds it takes to reach the far end.
	var pay_out := 0.1
	## Optional: false lets go early, once `min_life` seconds have passed.
	var held := Callable()
	var min_life := 0.0
	## How low the middle hangs when slack, and how it moves to that.
	var sag := 0.0
	var lines: Array[Strands] = []
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if not _tied(from) or not _tied(to) or _t > life or _let_go():
			queue_free()
			return
		visible = _seen(from) and _seen(to)
		if not visible:
			return
		var a := from.global_position + Vector3(0, from_up, 0)
		var b := to.global_position + Vector3(0, to_up, 0)
		b = a.lerp(b, clampf(_t / maxf(pay_out, 0.01), 0.0, 1.0))
		var way := b - a
		var far := maxf(way.length(), 0.05)
		# The lines run up their own Y axis.
		var turned := Basis(Quaternion(Vector3.UP, way / far)) if way.length() > 0.05 else Basis.IDENTITY
		global_transform = Transform3D(turned * Basis.from_scale(Vector3(1, far, 1)), a)
		var gone := 1.0 - smoothstep(life - 0.18, life, _t)
		for l in lines:
			l.mat.set_shader_parameter("sag", sag * minf(far / 4.0, 1.0))
			l.mat.set_shader_parameter("strength", gone)

	## False for an end that has left the match or died.
	static func _tied(n) -> bool:
		return AbilityFx._ok(n) and (not n is Unit or n.alive)

	## A `held` whose owner is gone counts as letting go.
	func _let_go() -> bool:
		return _t > min_life and not held.is_null() and (not held.is_valid() or not held.call())

	## A shot hides its head in the fog, not itself, so ask about the ground
	## under it.
	func _seen(n: Node3D) -> bool:
		if n is Unit:
			return AbilityFx.viewer_sees(n)
		return n.is_visible_in_tree() and (not n is Skillshot or Game.viewer_sees_landing(n.team, n.global_position))


## Ties a cord from `from` to `to`. `glow` colors light it like plasma; `rope`
## colors make it a braided line, and both together a rope with a live core.
## Null when either end is already gone.
static func cord(from, to, life: float, glow: Array, rope := [], width := 0.3) -> Cord:
	glow = SkinKit.toned_all(glow)
	rope = SkinKit.toned_all(rope)
	if not Cord._tied(from) or not Cord._tied(to):
		return null
	var c := Cord.new()
	c.from = from
	c.to = to
	c.life = life
	# From its first frame on, not only from its first _process.
	c.visible = c._seen(from) and c._seen(to)
	if not AbilityFx.spawn_into_world(c, from.global_position):
		return null
	var one := Transform3D.IDENTITY
	if not rope.is_empty():
		c.lines.append(up(c, line(), rope, [[one, 0.0, width * 0.36]], 600.0, {"braid": 26.0}))
	if not glow.is_empty():
		c.lines.append(up(c, line(), glow, [[one, 0.0, width]], 600.0,
			{"taper": 0.0, "beads": 3.0, "bead_speed": 2.2, "wriggle": 0.0 if not rope.is_empty() else 0.05}))
		# Rope and light share one place; without this either could draw on top.
		c.lines.back().mat.render_priority = 1
	for l in c.lines:
		l.custom_aabb = AABB(Vector3(-1, -0.5, -1), Vector3(2, 2, 2)).grow(1.0)
	return c
