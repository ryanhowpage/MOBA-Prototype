class_name SlashFx
extends RefCounted
## Sweeping cuts for ability effects (visuals/shaders/fx_slash.gdshader): the
## crescent a blade of light or shadow leaves behind it. Each cut is
## [Transform3D, delay in seconds, 1 or -1 for the way it sweeps]. It lies flat
## and faces +Z, one unit in radius: scale it to the ability's reach and tip it
## with its transform.

const SHADER := preload("res://visuals/shaders/fx_slash.gdshader")

static var _meshes := {}


## A set of cuts drawn at once.
class Cuts extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## When its last piece is over (RiseFx.over_by). It stops then: nothing draws or runs it.
	var ends := INF
	## How high it reaches off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age > ends:
			RiseFx.stop_drawing(self)
			set_process(false)
			return
		mat.set_shader_parameter("age", age)


## Draws `cuts` that sweep `wide` radians under `root`, for `life` seconds
## each, in `colors`: the body's tail, the body, the cutting edge. `look` sets
## any of the shader's swell, sweep, body, dark and strength.
static func cut(root: Node3D, colors: Array, wide: float, cuts: Array, life: float, look := {}) -> Cuts:
	colors = SkinKit.toned_all(colors)
	var mesh := _ring(wide)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = cuts.size()
	var box := AABB()
	var ends := 0.0
	for i in cuts.size():
		mm.set_instance_transform(i, cuts[i][0])
		var when := Color(cuts[i][1], maxf(life, 0.05), RiseFx.odd(i * 5 + 1), cuts[i][2])
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		var here: AABB = cuts[i][0] * mesh.get_aabb()
		box = here if i == 0 else box.merge(here)
	var out := Cuts.new()
	out.name = "Cuts"
	out.multimesh = mm
	out.ends = ends
	out.custom_aabb = box.grow(0.5)
	out.tall = box.end.y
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


## A cut lying at `high` with its middle toward +Z turned by `turn` radians,
## reaching `r`, and rolled `tip` radians so one end is higher.
static func at(high: float, r: float, turn := 0.0, tip := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, tip) * Basis.from_scale(Vector3.ONE * r), Vector3(0, high, 0))


static func _ring(wide: float) -> ArrayMesh:
	var key := snappedf(wide, 0.01)
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps := clampi(int(key * 14.0), 12, 72)
		for i in steps + 1:
			var a := key * (float(i) / steps - 0.5)
			for k in 2:
				st.set_uv(Vector2(float(i) / steps, k))
				st.add_vertex(Vector3(sin(a), 0, cos(a)) * (0.2 if k == 0 else 1.0))
			if i > 0:
				var n := i * 2
				for j in [n - 2, n - 1, n, n - 1, n + 1, n]:
					st.add_index(j)
		_meshes[key] = st.commit()
	return _meshes[key]
