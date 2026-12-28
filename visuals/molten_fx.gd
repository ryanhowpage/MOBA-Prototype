class_name MoltenFx
extends RefCounted
## Liquid metal for ability effects (visuals/shaders/fx_molten.gdshader).

const SHADER := preload("res://visuals/shaders/fx_molten.gdshader")

static var _ring: ArrayMesh
static var _drop: SphereMesh


class Metal extends MeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)


## Liquid metal over `mesh`, or a ring of it when `mesh` is null. `look` sets
## any of the shader's uniforms.
static func pour(root: Node3D, mesh: Mesh, life: float, look: Dictionary) -> Metal:
	var out := Metal.new()
	out.name = "Molten"
	out.mesh = mesh if mesh != null else _band()
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	out.mat.set_shader_parameter("life", life)
	for k: String in look:
		out.mat.set_shader_parameter(k, SkinKit.toned(look[k]) if look[k] is Color else look[k])
	if mesh == null:
		out.mat.set_shader_parameter("ring", 1.0)
		var r: float = look.get("r_to", 2.0) + 1.0
		out.custom_aabb = AABB(Vector3(-r, -0.2, -r), Vector3(r * 2.0, 3.0, r * 2.0))
	out.material_override = out.mat
	root.add_child(out)
	return out


## A wave of metal rolling out from `from` to `to` meters, throwing drops.
static func wave(root: Node3D, from: float, to: float, tall: float, life: float) -> Metal:
	var w := pour(root, null, life, {"r_from": from, "r_to": to, "roll": life * 0.55, "tall": tall, "wide": 0.75})
	drops(root, 22, Vector3(0, 0.3, 0), to * 0.55, to * 1.1, 4.2, 0.1, life + 0.35, life * 0.15)
	return w


## Drops of metal that arc out, splash and set.
static func drops(root: Node3D, count: int, from: Vector3, r: float, out: float, up: float, size: float, life: float, delay := 0.0, toward := Vector3.ZERO) -> SprayFx.Bits:
	return SprayFx.burst(root, drop(), count, from, r, out, up, size, life,
			{"cold": Color("3A2620"), "hot": Color("FF9A1E"), "splat": 1.0, "glow": 2.4, "cool": life * 0.8}, toward, delay)


## A round drop, one unit wide.
static func drop() -> SphereMesh:
	if _drop == null:
		_drop = SphereMesh.new()
		_drop.radial_segments = 8
		_drop.rings = 5
	return _drop


## The ring's mesh: only its UVs matter, the shader places every point.
static func _band() -> ArrayMesh:
	if _ring == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var around := 72
		var over := 7
		for i in around + 1:
			for j in over + 1:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(float(i) / around, float(j) / over))
				st.add_vertex(Vector3(i, j, 0) * 0.01)
		for i in around:
			for j in over:
				var k := i * (over + 1) + j
				for c in [k, k + 1, k + over + 1, k + 1, k + over + 2, k + over + 1]:
					st.add_index(c)
		_ring = st.commit()
	return _ring
