class_name RibbonFx
extends RefCounted
## Fire and plasma drawn along a line (visuals/shaders/fx_ribbon.gdshader):
## flares that arch over the deck, orbits around a body and the burning cut of
## a blade. Colors are [edge, body, heart], like FlameFx's.

const SHADER := preload("res://visuals/shaders/fx_ribbon.gdshader")


class Ribbon extends MeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age >= 0.0:
			mat.set_shader_parameter("age", age)


## Strands of plasma through `paths` (each a list of points), `width` wide in
## the middle, all in one draw. The light runs along them in `sweep` seconds,
## holds and burns out over `fade`. `delay` holds the whole thing back.
static func strands(root: Node3D, colors: Array, paths: Array, width: float, sweep: float, hold: float, fade: float, delay := 0.0) -> Ribbon:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for path: Array in paths:
		var last := path.size() - 1
		for i in path.size():
			var u := float(i) / last
			var along: Vector3 = (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
			for v in 2:
				st.set_normal(along)
				st.set_uv(Vector2(u, v))
				# Halves its width toward the ends.
				st.set_color(Color(width * 0.5 * (0.5 + 0.5 * sin(PI * u)), 0, 0))
				st.add_vertex(path[i])
			if i < last:
				for k in [0, 1, 2, 1, 3, 2]:
					st.add_index(n + k)
			n += 2
	return _add(root, colors, st.commit(), 1.0, sweep, hold, fade, delay, width)


## A blade's burning cut: a crescent `reach` out from the middle of `root`,
## from `from` to `to` radians (0 faces +Z, counterclockwise from above),
## `deep` meters from its sharp outer edge to its ragged tail.
static func slash(root: Node3D, colors: Array, reach: float, deep: float, from: float, to: float, sweep: float, hold: float, fade: float) -> Ribbon:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := 28
	for i in last + 1:
		var u := float(i) / last
		var a := lerpf(from, to, u)
		var way := Vector3(sin(a), 0, cos(a))
		var wide := deep * (0.35 + 0.65 * sin(PI * u))
		for v in 2:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(u, v))
			st.add_vertex(way * (reach - wide * (1 - v)))
		if i < last:
			for k in [0, 1, 2, 1, 3, 2]:
				st.add_index(i * 2 + k)
	return _add(root, colors, st.commit(), 0.0, sweep, hold, fade, 0.0, 0.0)


static func _add(root: Node3D, colors: Array, mesh: Mesh, strand: float, sweep: float, hold: float, fade: float, delay: float, room: float) -> Ribbon:
	colors = SkinKit.toned_all(colors)
	var out := Ribbon.new()
	out.name = "Ribbon"
	out.mesh = mesh
	out.age = -delay
	out.extra_cull_margin = room + 0.2
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("deep", Color(colors[0]))
	m.set_shader_parameter("mid", Color(colors[1]))
	m.set_shader_parameter("hot", Color(colors[2]))
	m.set_shader_parameter("strand", strand)
	m.set_shader_parameter("sweep", sweep)
	m.set_shader_parameter("hold", hold)
	m.set_shader_parameter("fade", fade)
	m.set_shader_parameter("age", -1.0 if delay > 0.0 else 0.0)
	out.mat = m
	out.material_override = m
	root.add_child(out)
	return out


## Points of an arch from `a` to `b`, `tall` high, leaning `lean` meters to
## its side at the top.
static func arch(a: Vector3, b: Vector3, tall: float, lean := 0.0) -> Array:
	var out := []
	var side := (b - a).cross(Vector3.UP).normalized() * lean
	for i in 17:
		var u := i / 16.0
		var up := sin(PI * u)
		out.append(a.lerp(b, u) + Vector3(0, tall * pow(up, 0.8), 0) + side * up)
	return out


## Points of `turns` around the Y axis, `r` wide, from height `low` to `high`,
## opening by `flare` meters on the way.
static func coil(r: float, turns: float, low: float, high: float, start := 0.0, flare := 0.0) -> Array:
	var out := []
	var n := maxi(int(24.0 * absf(turns)), 8)
	for i in n + 1:
		var u := float(i) / n
		var a := start + TAU * turns * u
		out.append(Vector3(cos(a) * (r + flare * u), lerpf(low, high, u), sin(a) * (r + flare * u)))
	return out


## `count` arches standing in a ring `r` wide, like flares off the edge of a
## sun. The ones nearest the camera (+Z) are lower.
static func corona(count: int, r: float, tall: float, span := 0.8, turn := 0.0) -> Array:
	var out := []
	for i in count:
		var a := turn + TAU * (i + 0.3 * RiseFx.odd(i + count)) / count
		var half := span * TAU / count * 0.5
		var big := (0.7 + 0.6 * RiseFx.odd(i * 3 + 2)) * (1.0 - 0.45 * maxf(sin(a), 0.0))
		var p := Vector3(cos(a - half), 0, sin(a - half)) * r
		var q := Vector3(cos(a + half), 0, sin(a + half)) * r
		out.append(arch(p, q, tall * big, -0.35 * tall * big))
	return out
