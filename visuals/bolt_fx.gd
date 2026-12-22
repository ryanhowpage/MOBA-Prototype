class_name BoltFx
extends RefCounted
## Lightning for ability effects (visuals/shaders/fx_bolt.gdshader): forked
## bolts between two points that jump to a new shape many times a second. Any
## number of them is one draw. A bolt is [from, to, width in m, delay in
## seconds]. Colors are [outer glow, body, heart], as in StrandFx.

const SHADER := preload("res://visuals/shaders/fx_bolt.gdshader")
const STEPS := 28

static var _mesh_made: ArrayMesh


## A set of bolts drawn at once.
class Bolts extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## How high they reach off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)


## Draws `bolts` under `root` for `life` seconds each. `look` sets any of the
## shader's rate, jag, jag_most, skip, draw_time, strength.
static func strike(root: Node3D, colors: Array, bolts: Array, life: float, look := {}) -> Bolts:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _forked()
	mm.instance_count = bolts.size()
	var reach := AABB()
	for i in bolts.size():
		var b: Array = bolts[i]
		var way: Vector3 = b[1] - b[0]
		# Only the Y axis is used; the others just keep the transform sound.
		var x := way.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(x, way, x.cross(way).normalized()), b[0]))
		mm.set_instance_custom_data(i, Color(b[3] if b.size() > 3 else 0.0, maxf(life, 0.05), RiseFx.odd(i * 3 + bolts.size()), b[2] * 0.5))
		reach = reach.expand(b[0]).expand(b[1])
	var out := Bolts.new()
	out.name = "Bolts"
	out.multimesh = mm
	out.custom_aabb = reach.grow(0.8)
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


## `count` bolts that leap from `from` to points on a ring `r` wide, `high`
## above it. The ones toward the camera (+Z) stay lower.
static func around(count: int, from: Vector3, r: float, high: float, width: float, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var odd := RiseFx.odd(i * 3 + count)
		var a := TAU * (i + 0.7 * odd) / count
		var near := maxf(sin(a), 0.0)
		out.append([from, Vector3(cos(a) * r, high * (0.4 + 0.9 * RiseFx.odd(i * 7)) * (1.0 - 0.7 * near), sin(a) * r),
			width * (0.7 + 0.6 * odd), delay + 0.05 * odd])
	return out


## One bolt with three forks, standing up the Y axis.
static func _forked() -> ArrayMesh:
	if _mesh_made != null:
		return _mesh_made
	var verts := PackedVector3Array()
	var thick := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	# [where it leaves, how far along it runs, how far out it leans, thickness]
	var strips := [[0.0, 1.0, 0.0, 1.0], [0.22, 0.28, 0.55, 0.5], [0.48, 0.26, 0.75, 0.55], [0.7, 0.2, 0.5, 0.4]]
	for s in strips.size():
		var f: Array = strips[s]
		var steps := STEPS if s == 0 else 8
		for i in steps + 1:
			var u := float(i) / steps
			for side in [0.0, 1.0]:
				verts.append(Vector3(f[2] * u, f[0] + f[1] * u, 0))
				thick.append(Color(f[3] * (1.0 - 0.5 * u * float(s > 0)), 0, 0))
				uvs.append(Vector2(u, side))
				uv2.append(Vector2(f[0], s))
			if i > 0:
				var k := verts.size() - 4
				idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_COLOR] = thick
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	_mesh_made = ArrayMesh.new()
	_mesh_made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _mesh_made
