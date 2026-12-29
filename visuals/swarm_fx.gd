class_name SwarmFx
extends RefCounted
## Swarms for ability effects (visuals/shaders/fx_swarm.gdshader): bees,
## hornets and beetles that circle a spot or fly from one unit to another, and
## chunks of ice or rock that orbit. One swarm is one draw. For moving swarms
## only: a drone that a Voyager owns and keeps is a model.

const SHADER := preload("res://visuals/shaders/fx_swarm.gdshader")


## `count` of `mesh`, each about `size` m long, circling `r` m around `root`
## for `life` seconds. `look` sets any of the shader's glow, high, deep, laps,
## tumble, climb, wide.
static func circle(root: Node3D, mesh: Mesh, body: Color, light: Color, count: int, r: float, size: float, life: float, look := {}) -> RiseFx.Pieces:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(0.10 * RiseFx.odd(i * 5 + 1), (i + 0.4 * RiseFx.odd(i)) / count, RiseFx.odd(i * 3 + 2), size * (0.8 + 0.4 * RiseFx.odd(i * 7))))
	var wide: Vector2 = look.get("wide", Vector2(r, r))
	var high: float = look.get("high", 1.0)
	var far := maxf(wide.x, wide.y) * 1.3 + size + 0.2
	var tall: float = look.get("deep", 0.6) * 0.5 + size + 0.2
	var out := RiseFx.Pieces.new()
	out.name = "Swarm"
	out.multimesh = mm
	out.custom_aabb = AABB(Vector3(-far, high - tall, -far), Vector3(far * 2.0, tall * 2.0 + maxf(float(look.get("climb", 0.0)), 0.0) * life, far * 2.0))
	out.tall = out.custom_aabb.end.y
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	out.mat.set_shader_parameter("body", SkinKit.toned(body))
	out.mat.set_shader_parameter("light", SkinKit.toned(light))
	out.mat.set_shader_parameter("life", life)
	out.mat.set_shader_parameter("wide", wide)
	for k: String in look:
		out.mat.set_shader_parameter(k, look[k])
	out.material_override = out.mat
	root.add_child(out)
	return out


## A swarm on its way from a place to a unit. It hides whenever the viewer
## can't see the unit it hunts or the spot it is over.
class Flight extends Node3D:
	var to: Node3D
	var team := 0
	var secs := 0.4
	var life := 1.0
	var _from := Vector3.ZERO
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t > life or not AbilityFx._ok(to):
			queue_free()
			return
		visible = AbilityFx.viewer_sees(to) and Game.viewer_sees_landing(team, global_position)
		var u := clampf(_t / secs, 0.0, 1.0)
		var end := Vector3(to.global_position.x, 0, to.global_position.z)
		global_position = _from.lerp(end, u * u * (3.0 - 2.0 * u)) + Vector3.UP * sin(PI * u) * 0.5


## Sends a swarm from `from` to `to`, `secs` on the way, gone after `life`.
static func fly(from: Vector3, to: Node3D, team: int, mesh: Mesh, body: Color, light: Color, count: int, size: float, secs: float, life: float) -> Flight:
	var f := Flight.new()
	f.to = to
	f.team = team
	f.secs = maxf(secs, 0.05)
	f.life = life
	if not AbilityFx.spawn_into_world(f, Vector3(from.x, 0, from.z)):
		return null
	f._from = f.global_position
	circle(f, mesh, body, light, count, 0.6, size, life, {"wide": Vector2(0.4, 1.0), "laps": 1.1, "deep": 0.9, "high": 1.1})
	return f


# ----------------------------------------------------------------- meshes

## A fat round bee with lit stripes.
static func bee() -> ArrayMesh:
	return RiseFx._made("bee", func(st: SurfaceTool) -> void:
		_bug(st, [Vector2(0.0, -0.5), Vector2(0.16, -0.40), Vector2(0.27, -0.2), Vector2(0.29, 0.0), Vector2(0.22, 0.18), Vector2(0.20, 0.32), Vector2(0.0, 0.5)],
			[0.0, 1.0, 0.0, 1.0, 0.0, 0.0])
		_wings(st, 0.62, 0.2, 0.24))


## A narrow hornet: pinched waist, long lit tail and a sting.
static func hornet() -> ArrayMesh:
	return RiseFx._made("hornet", func(st: SurfaceTool) -> void:
		_bug(st, [Vector2(0.0, -0.75), Vector2(0.07, -0.52), Vector2(0.17, -0.34), Vector2(0.18, -0.14), Vector2(0.05, 0.0), Vector2(0.16, 0.14), Vector2(0.13, 0.3), Vector2(0.0, 0.45)],
			[1.0, 0.0, 1.0, 1.0, 0.0, 0.0, 0.4])
		_wings(st, 0.8, 0.14, 0.17))


## A domed beetle with its shell lit along the seam.
static func beetle() -> ArrayMesh:
	return RiseFx._made("beetle", func(st: SurfaceTool) -> void:
		_bug(st, [Vector2(0.0, -0.48), Vector2(0.24, -0.34), Vector2(0.34, -0.08), Vector2(0.30, 0.14), Vector2(0.17, 0.22), Vector2(0.15, 0.36), Vector2(0.0, 0.46)],
			[0.5, 0.75, 0.75, 1.0, 0.0, 0.0])
		_wings(st, 0.5, 0.12, 0.3))


## A rough lump of ice or rock.
static func chunk() -> ArrayMesh:
	return RiseFx._made("chunk", func(st: SurfaceTool) -> void:
		var tops := [Vector3(0.1, 0.5, 0.0), Vector3(-0.05, -0.48, 0.08)]
		var belt := []
		for i in 6:
			var a := TAU * i / 6.0
			belt.append(Vector3(cos(a), 0, sin(a)) * (0.34 + 0.2 * RiseFx.odd(i + 11)) + Vector3.UP * (0.34 * RiseFx.odd(i * 3 + 5) - 0.17))
		for i in 6:
			var p: Vector3 = belt[i]
			var q: Vector3 = belt[(i + 1) % 6]
			for tri: Array in [[p, tops[0], q], [q, tops[1], p]]:
				var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
				for v: Vector3 in tri:
					st.set_normal(n)
					st.set_color(Color(0.25 + 0.6 * RiseFx.odd(i * 2 + 3), 0, 0))
					st.add_vertex(v))


## A body turned around Z: `rows` are (radius, z) from tail to nose and
## `lit` how much each ring between them glows.
static func _bug(st: SurfaceTool, rows: Array, lit: Array) -> void:
	const SIDES := 7
	for k in rows.size() - 1:
		var lo: Vector2 = rows[k]
		var hi: Vector2 = rows[k + 1]
		var slope := Vector2(hi.y - lo.y, lo.x - hi.x).normalized()
		for i in SIDES:
			for c in [[i, lo], [i + 1, hi], [i, hi], [i, lo], [i + 1, lo], [i + 1, hi]]:
				var a: float = TAU * c[0] / SIDES
				var way := Vector3(cos(a), sin(a), 0)
				st.set_normal(way * slope.x + Vector3.BACK * slope.y)
				st.set_color(Color(lit[k], 0, 0))
				st.add_vertex(way * c[1].x + Vector3.BACK * c[1].y)


static func _wings(st: SurfaceTool, span: float, chord: float, high: float) -> void:
	for s in [-1.0, 1.0]:
		var root := Vector3(0.06 * s, high, 0.12)
		for v: Vector3 in [root, Vector3(span * s, high + 0.12, 0.14), Vector3(span * 0.85 * s, high + 0.08, 0.14 - chord * 2.0)]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(0, 0, 1))
			st.add_vertex(v)
