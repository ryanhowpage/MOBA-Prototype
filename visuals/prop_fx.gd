class_name PropFx
extends RefCounted
## Painted solid props for ability effects, in more than one color: food, cards,
## masks, castle walls (visuals/shaders/fx_prop.gdshader). Any number of one
## mesh is one draw, and a function says where each one is at every moment. Its
## colors are its own: a skin's tones don't change them.
## (For plain pieces that stand up use RiseFx, for plain ones thrown TossFx.)

const SHADER := preload("res://visuals/shaders/fx_prop.gdshader")
const GONE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

static var _meshes := {}
## One material for each look, shared by every set of props with it.
static var _mats := {}


## A set of props drawn at once.
class Props extends MultiMeshInstance3D:
	var age := 0.0
	var life := 1.0
	var move := Callable()
	## Roughly how high it reaches off the deck.
	var tall := 0.0
	## Not moved since it was hidden.
	var _stale := false

	func _process(delta: float) -> void:
		age += delta
		if age > life:
			RiseFx.stop_drawing(self)
			set_process(false)
			return
		_stale = not is_visible_in_tree()
		if not _stale:
			place()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED and _stale and is_visible_in_tree():
			_stale = false
			place()

	func place() -> void:
		for i in multimesh.instance_count:
			multimesh.set_instance_transform(i, move.call(i, age))


## Shows `count` of `mesh` under `root` for `life` seconds. `move` is called as
## move(i, t) and gives prop i's Transform3D at t seconds (GONE hides it).
## `reach` is how far from `root` they ever get. `look` sets the shader's glow,
## rough and metal.
static func play(root: Node3D, mesh: Mesh, count: int, life: float, reach: float, move: Callable, look := {}) -> Props:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.mesh = mesh
	mm.instance_count = count
	var out := Props.new()
	out.name = "Props"
	out.multimesh = mm
	out.life = life
	out.move = move
	out.tall = reach
	out.custom_aabb = AABB(-Vector3.ONE * reach, Vector3.ONE * reach * 2.0)
	out.material_override = _mat(look)
	out.place()
	root.add_child(out)
	return out


static func _mat(look: Dictionary) -> ShaderMaterial:
	if not _mats.has(look):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		for k: String in look:
			mat.set_shader_parameter(k, look[k])
		_mats[look.duplicate()] = mat
	return _mats[look]


## Grows in over `rise` seconds with a little overshoot and shrinks away over
## the last `sink` of `life`.
static func pop(t: float, life: float, rise := 0.12, sink := 0.15) -> float:
	if t <= 0.0 or t >= life:
		return 0.0
	var a := clampf(t / rise, 0.0, 1.0)
	return (1.0 + 1.9 * (1.0 - a) * a) * a * clampf((life - t) / sink, 0.0, 1.0)


## Prop i of a throw from `at`: out to the sides and up, tumbling, down to the
## deck and gone at `life`.
static func thrown(i: int, count: int, t: float, at: Vector3, out_v: float, up_v: float, size: float, life: float) -> Transform3D:
	var a := TAU * (i + 0.7 * RiseFx.odd(i * 3 + count)) / count
	var v := Vector3(cos(a), 0, sin(a)) * out_v * (0.55 + 0.6 * RiseFx.odd(i * 5 + 2))
	var p := at + v * t + Vector3.UP * (up_v * (0.7 + 0.5 * RiseFx.odd(i * 7 + 1)) * t - 7.0 * t * t)
	p.y = maxf(p.y, 0.06)
	var spin := Basis(Vector3(RiseFx.odd(i) - 0.5, 0.6, RiseFx.odd(i * 9) - 0.5).normalized(), a * 3.0 + t * (7.0 + 8.0 * RiseFx.odd(i * 11)))
	return Transform3D(spin * Basis.from_scale(Vector3.ONE * size * (0.75 + 0.5 * RiseFx.odd(i * 13)) * clampf((life - t) / 0.2, 0.0, 1.0)), p)


# ---------------------------------------------------------------- building

## The mesh called `key`, built once by build(st).
static func made(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.call(st)
		_meshes[key] = st.commit()
	return _meshes[key]


## A color with how much it glows.
static func paint(hex: String, lit := 0.0) -> Color:
	return Color(Color(hex), lit)


## One flat face from its corners in order.
static func face(st: SurfaceTool, v: Array, col: Color) -> void:
	var n := Vector3.ZERO
	for i in v.size():
		n += (v[i] as Vector3).cross(v[(i + 1) % v.size()])
	n = -n.normalized() if n.length() > 1e-9 else Vector3.UP
	for i in range(1, v.size() - 1):
		for p: Vector3 in [v[0], v[i], v[i + 1]]:
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(p)


## A shape turned around Y: `rows` are [radius, height, color of the ring from
## here to the next]. From `from` to `to` radians when it isn't a full turn.
static func lathe(st: SurfaceTool, rows: Array, sides := 20, from := 0.0, to := TAU, at := Vector3.ZERO) -> void:
	for k in rows.size() - 1:
		var a: Array = rows[k]
		var b: Array = rows[k + 1]
		var slope := Vector2(b[1] - a[1], a[0] - b[0]).normalized()
		for i in sides:
			var ring := []
			for e in 2:
				var x := lerpf(from, to, float(i + e) / sides)
				ring.append(Vector3(cos(x), 0, sin(x)))
			for c: Array in [[0, a], [0, b], [1, b], [0, a], [1, b], [1, a]]:
				var way: Vector3 = ring[c[0]]
				st.set_color(a[2])
				st.set_normal(Vector3(way.x * slope.x, slope.y, way.z * slope.x))
				st.add_vertex(at + way * float(c[1][0]) + Vector3.UP * float(c[1][1]))


## A box around `at`, `size` across, narrowing to `top` of that at its top.
static func box(st: SurfaceTool, at: Vector3, size: Vector3, col: Color, top := 1.0) -> void:
	var h := size * 0.5
	var p := []
	for y in 2:
		var s := top if y == 1 else 1.0
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(at + Vector3(c.x * h.x * s, (y * 2 - 1) * h.y, c.y * h.z * s))
	face(st, [p[4], p[5], p[6], p[7]], col)
	face(st, [p[3], p[2], p[1], p[0]], col)
	for i in 4:
		var j := (i + 1) % 4
		face(st, [p[i], p[j], p[j + 4], p[i + 4]], col)


## A flat shape cut from a sheet `thick` deep: `outline` is its corners in X and
## Y, moved to `at` (in Z too).
static func sheet(st: SurfaceTool, outline: PackedVector2Array, thick: float, col: Color, at := Vector3.ZERO, edge := Color(0, 0, 0, -1)) -> void:
	var rim := outline.duplicate()
	if Geometry2D.is_polygon_clockwise(rim):
		rim.reverse()
	var tris := Geometry2D.triangulate_polygon(rim)
	for side in [1.0, -1.0]:
		for i in range(0, tris.size(), 3):
			for k in ([0, 1, 2] if side > 0.0 else [0, 2, 1]):
				var v := rim[tris[i + k]]
				st.set_color(col)
				st.set_normal(Vector3(0, 0, side))
				st.add_vertex(at + Vector3(v.x, v.y, side * thick * 0.5))
	var on := edge if edge.a >= 0.0 else col
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		for c: Array in [[a, 1.0], [a, -1.0], [b, -1.0], [a, 1.0], [b, -1.0], [b, 1.0]]:
			st.set_color(on)
			st.set_normal(n)
			st.add_vertex(at + Vector3(c[0].x, c[0].y, float(c[1]) * thick * 0.5))


## Corners of a disc `r` across from its middle, for sheet().
static func round_(r: float, sides := 14, at := Vector2.ZERO, squash := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides:
		var a := TAU * i / sides
		out.append(at + Vector2(cos(a), sin(a) * squash) * r)
	return out
