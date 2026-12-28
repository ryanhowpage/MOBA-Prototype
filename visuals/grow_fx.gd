class_name GrowFx
extends RefCounted
## Plants and shells for ability effects (visuals/shaders/fx_grow.gdshader):
## petals that fold open, leaves, thorny vines, bark, mushrooms, reeds, palms
## and shell halves. Meshes stand on y = 0, are one unit tall and face +Z,
## the way they fold open. Each piece is [Transform3D, delay in seconds, how
## far open it ends up in radians].

const SHADER := preload("res://visuals/shaders/fx_grow.gdshader")
const SOFT := preload("res://visuals/shaders/fx_grow_soft.gdshader")


## Grows `pieces` of `mesh` under `root`, each for `life` seconds, colored
## `low` to `high`. `look` sets any of the shader's glow, veins, bands,
## sprout, shut, open_at, open_time, sway, rough, heart, sheen. With "soft" it
## has soft glowing edges and no outline (petals, leaves), and takes solid
## and waver too.
static func up(root: Node3D, mesh: Mesh, low: Color, high: Color, pieces: Array, life: float, look := {}) -> RiseFx.Pieces:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = pieces.size()
	var reach := AABB()
	var ends := 0.0
	for i in pieces.size():
		var at: Transform3D = pieces[i][0]
		mm.set_instance_transform(i, at)
		var when := Color(pieces[i][1], RiseFx.piece_life(life, i), RiseFx.odd(i * 3 + 1), pieces[i][2])
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		# Folding swings it anywhere within its own length.
		reach = reach.merge(AABB(at.origin, Vector3.ZERO).grow(at.basis.y.length()))
	var out := RiseFx.Pieces.new()
	out.name = "Grow"
	out.multimesh = mm
	out.ends = ends
	out.custom_aabb = reach.grow(0.3)
	out.tall = reach.end.y
	out.mat = ShaderMaterial.new()
	out.mat.shader = SOFT if look.get("soft", false) else SHADER
	out.mat.set_shader_parameter("low", SkinKit.toned(low))
	out.mat.set_shader_parameter("high", SkinKit.toned(high))
	for k: String in look:
		if k != "soft":
			out.mat.set_shader_parameter(k, look[k])
	out.material_override = out.mat
	root.add_child(out)
	return out


## Light lying on the deck `r` wide around whatever grew there.
static func shine(root: Node3D, col: Color, r: float, life: float, strong := 0.5) -> void:
	var lit := AbilityFx.sprite(Color(col, 0.0), r * 2.3, "smoke", Vector3(0, 0.06, 0))
	lit.rotation.x = -PI / 2.0
	lit.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	root.add_child(lit)
	var tw := lit.create_tween()
	tw.tween_property(lit.material_override, "albedo_color:a", strong * 0.45, 0.2)
	tw.tween_interval(maxf(life - 0.7, 0.05))
	tw.tween_property(lit.material_override, "albedo_color:a", 0.0, 0.5)


## `count` pieces around a ring `r` wide, facing out and folding to `open`.
## The ones nearest the camera (+Z) are shorter and lie flatter, so they
## don't hide who is inside.
static func ring(count: int, r: float, size: Vector3, open: float, delay := 0.0, rough := 0.25, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var a := turn + TAU * (i + rough * (RiseFx.odd(i + count) - 0.5)) / count
		var near := maxf(cos(a), 0.0)
		var big := (1.0 + rough * (RiseFx.odd(i * 3 + 1) - 0.5) * 1.4) * (1.0 - 0.25 * near)
		var here := Vector3(sin(a), 0, cos(a)) * r * (1.0 + rough * 0.5 * (RiseFx.odd(i * 5 + 2) - 0.5))
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(size * big), here),
			delay + 0.08 * rough * RiseFx.odd(i * 7), open * (1.0 + 0.25 * near)])
	return out


## The petals of one flower `size` tall at `at`: add several flowers' lists
## together to draw a whole bed in one go.
static func flower(at: Vector3, size: float, petals: int, open: float, delay := 0.0, turn := 0.0) -> Array:
	var out := []
	for i in petals:
		var a := turn + TAU * i / petals
		out.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * size), at + Vector3(sin(a), 0, cos(a)) * size * 0.08), delay, open])
	return out


# ----------------------------------------------------------------- meshes

## A broad petal, cupped, with a soft point.
static func petal() -> ArrayMesh:
	return _sheet("petal", func(v: float) -> float: return 0.62 * pow(sin(PI * pow(v * 0.97 + 0.02, 0.62)), 0.75), 0.42, 0.16)


## A slim pointed leaf.
static func leaf() -> ArrayMesh:
	return _sheet("leaf", func(v: float) -> float: return 0.36 * pow(sin(PI * pow(v * 0.98 + 0.01, 0.72)), 0.9), 0.55, 0.1)


## A reed or blade of grass.
static func blade() -> ArrayMesh:
	return _sheet("blade", func(v: float) -> float: return 0.1 * (1.0 - v * v) + 0.006, 0.4, 0.12)


## A strip of bark with a torn top, curved to close around a body.
static func bark() -> ArrayMesh:
	return _sheet("bark", func(v: float) -> float: return 0.44 * (1.0 - 0.35 * pow(v, 5.0)) * (0.92 + 0.08 * sin(v * 23.0)), -0.75, -0.05, 0.10)


## Half of a hard shell: wide, deeply bowed, ending in a point.
static func shell() -> ArrayMesh:
	return _sheet("shell", func(v: float) -> float: return 0.95 * pow(sin(PI * pow(v * 0.97 + 0.02, 0.8)), 0.6), -0.75, -0.34, 0.05)


## A bent vine with hooked thorns.
static func vine() -> ArrayMesh:
	return RiseFx._made("vine", func(st: SurfaceTool) -> void:
		var path := func(v: float) -> Vector3: return Vector3(0.10 * sin(v * 5.0), v, 0.26 * v * v - 0.06 * sin(v * PI))
		_tube(st, path, func(v: float) -> float: return 0.085 * (1.0 - 0.85 * v) + 0.004, 10, func(v: float) -> float: return 0.35 * v)
		for i in 7:
			var v := 0.12 + 0.12 * i
			var a := i * 2.4
			var out := Vector3(cos(a), 0.35, sin(a)).normalized()
			_spike(st, path.call(v), out, 0.17 * (1.15 - 0.6 * v), 0.035))


## A capped mushroom.
static func mushroom() -> ArrayMesh:
	return RiseFx._made("mushroom", func(st: SurfaceTool) -> void:
		var rows := [Vector2(0.10, 0.0), Vector2(0.075, 0.25), Vector2(0.07, 0.55), Vector2(0.14, 0.60), Vector2(0.40, 0.56), Vector2(0.44, 0.62),
			Vector2(0.38, 0.78), Vector2(0.24, 0.93), Vector2(0.08, 0.995), Vector2(0.0, 1.0)]
		_lathe(st, rows, 12, func(k: int) -> float: return 0.0 if k < 4 else 0.45 + 0.09 * (k - 4)))


## A leaning palm: a ringed trunk and drooping fronds.
static func palm() -> ArrayMesh:
	return RiseFx._made("palm", func(st: SurfaceTool) -> void:
		var path := func(v: float) -> Vector3: return Vector3(0.03 * sin(v * 4.0), 0.78 * v, 0.20 * v * v)
		_tube(st, path, func(v: float) -> float: return 0.05 - 0.018 * v + 0.006 * sin(v * 60.0), 16, func(_v: float) -> float: return 0.0)
		var top: Vector3 = path.call(1.0)
		for i in 8:
			var a := TAU * i / 8.0 + 0.2
			var way := Vector3(cos(a), 0, sin(a))
			var far := 0.40 + 0.08 * RiseFx.odd(i)
			_patch(st, 2, 7, func(u: float, v: float) -> Vector3:
				var wide := 0.075 * sin(PI * pow(v * 0.94 + 0.04, 0.6))
				return top + way * far * v + Vector3.UP * (0.22 * sin(v * 2.2) - 0.30 * v * v - 0.05 * absf(u)) \
						+ way.cross(Vector3.UP) * u * wide,
				func(u: float, v: float) -> Color: return Color(0.65 + 0.35 * v, absf(u), 0)))


## A curved sheet one unit tall: `wide` is its width at each height, `cup` how
## much its sides curl forward, `belly` how far its middle bows back.
static func _sheet(key: String, wide: Callable, cup: float, belly: float, thick := 0.0) -> ArrayMesh:
	return RiseFx._made("grow:" + key, func(st: SurfaceTool) -> void:
		var at := func(u: float, v: float) -> Vector3:
			var w: float = wide.call(v)
			return Vector3(u * w * 0.5, v, cup * u * u * w - belly * sin(PI * v))
		var paint := func(u: float, v: float) -> Color: return Color(v * 0.8 + 0.2 * absf(u), absf(u), 0)
		_patch(st, 4, 9, at, paint)
		if thick > 0.0:
			_patch(st, 4, 9, func(u: float, v: float) -> Vector3: return at.call(u * 0.96, v * 0.98) - Vector3(0, 0, thick), paint))


## A grid of `cols` x `rows` over u -1..1 and v 0..1, smoothly lit.
static func _patch(st: SurfaceTool, cols: int, rows: int, at: Callable, paint: Callable) -> void:
	var put := func(u: float, v: float) -> void:
		var e := 0.02
		var across: Vector3 = at.call(minf(u + e, 1.0), v) - at.call(maxf(u - e, -1.0), v)
		var along: Vector3 = at.call(u, minf(v + e, 1.0)) - at.call(u, maxf(v - e, 0.0))
		var n := across.cross(along)
		st.set_normal(n.normalized() if n.length_squared() > 1e-12 else Vector3.BACK)
		st.set_color(paint.call(u, v))
		st.add_vertex(at.call(u, v))
	for j in rows:
		for i in cols:
			var u0 := i * 2.0 / cols - 1.0
			var u1 := (i + 1) * 2.0 / cols - 1.0
			var v0 := float(j) / rows
			var v1 := float(j + 1) / rows
			for c in [[u0, v0], [u1, v1], [u1, v0], [u0, v0], [u0, v1], [u1, v1]]:
				put.call(c[0], c[1])


## A round tube along `path` (0 to 1), `radius` thick at each point.
static func _tube(st: SurfaceTool, path: Callable, radius: Callable, rows: int, paint: Callable) -> void:
	_patch(st, 7, rows, func(u: float, v: float) -> Vector3:
		return path.call(v) + Vector3(cos(PI * u), 0, -sin(PI * u)) * radius.call(v),
		func(_u: float, v: float) -> Color: return Color(paint.call(v), 0.5, 0))


## A thorn from `at` pointing `way`.
static func _spike(st: SurfaceTool, at: Vector3, way: Vector3, long: float, wide: float) -> void:
	var a := way.cross(Vector3.UP).normalized()
	var b := way.cross(a)
	for i in 4:
		var p := (a * cos(TAU * i / 4.0) + b * sin(TAU * i / 4.0)) * wide
		var q := (a * cos(TAU * (i + 1) / 4.0) + b * sin(TAU * (i + 1) / 4.0)) * wide
		for v: Array in [[at + p, 0.2], [at + way * long + Vector3.UP * long * 0.25, 1.0], [at + q, 0.2]]:
			st.set_normal((p + q).normalized())
			st.set_color(Color(v[1], 0.5, 0))
			st.add_vertex(v[0])


## A turned shape: `rows` are (radius, height) from the bottom up.
static func _lathe(st: SurfaceTool, rows: Array, sides: int, paint: Callable) -> void:
	for k in rows.size() - 1:
		var lo: Vector2 = rows[k]
		var hi: Vector2 = rows[k + 1]
		var slope := Vector2(hi.y - lo.y, lo.x - hi.x).normalized()
		for i in sides:
			var a := TAU * i / sides
			var b := TAU * (i + 1) / sides
			for c in [[a, lo, k], [a, hi, k + 1], [b, hi, k + 1], [a, lo, k], [b, hi, k + 1], [b, lo, k]]:
				var way := Vector3(cos(c[0]), 0, sin(c[0]))
				st.set_normal((way * slope.x + Vector3.UP * slope.y).normalized())
				st.set_color(Color(paint.call(c[2]), 0.5, 0))
				st.add_vertex(way * c[1].x + Vector3.UP * c[1].y)
