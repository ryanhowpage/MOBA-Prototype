class_name WaveFx
extends RefCounted
## Sound and radio waves for ability effects (visuals/shaders/fx_wave.gdshader):
## curtains of light that stand on a circle and roll outward, their top edge a
## waveform: a clean tone, a torn one, or the bars of a sound meter. Colors are
## [outer glow, body, heart], as in StrandFx.

const SHADER := preload("res://visuals/shaders/fx_wave.gdshader")
const STEPS := 224

static var _meshes := {}


class Waves extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## When its last piece is over (RiseFx.over_by). It stops then: nothing draws or runs it.
	var ends := INF
	## How high they stand off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age > ends:
			RiseFx.stop_drawing(self)
			set_process(false)
			return
		mat.set_shader_parameter("age", age)


## Rolls `rings` out under `root`, each [radius in m, height in m, delay in
## seconds], for `life` seconds each. `arc` below TAU draws only that much of
## the circle, centered on +Z. `look` sets any of the shader's swell, waves,
## run, depth, harsh, bars, foot, climb, veil, edge, strength.
static func roll(root: Node3D, colors: Array, rings: Array, life: float, look := {}, arc := TAU) -> Waves:
	colors = SkinKit.toned_all(colors)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _curtain(arc)
	mm.instance_count = rings.size()
	var far := 0.0
	var high := 0.0
	var ends := 0.0
	for i in rings.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(rings[i][0])), Vector3.ZERO))
		var when := Color(rings[i][2], life, RiseFx.odd(i * 5 + 1), rings[i][1])
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		far = maxf(far, rings[i][0])
		high = maxf(high, rings[i][1])
	var swell: Vector2 = look.get("swell", Vector2(0.1, 1.0))
	far *= maxf(swell.x, swell.y)
	var out := Waves.new()
	out.name = "Waves"
	out.multimesh = mm
	out.ends = ends
	out.tall = high + look.get("foot", 0.0)
	out.custom_aabb = AABB(Vector3(-far, 0, -far), Vector3(far * 2.0, out.tall + maxf(look.get("climb", 0.0), 0.0) * life, far * 2.0)).grow(0.3)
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


static func _curtain(arc: float) -> ArrayMesh:
	var key := snappedf(arc, 0.01)
	if not _meshes.has(key):
		var n := maxi(int(STEPS * arc / TAU), 24)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in n + 1:
			var u := float(i) / n
			var a := PI / 2.0 + arc * (u - 0.5)
			for y in [0.0, 1.0]:
				st.set_uv(Vector2(u * arc / TAU, y))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(cos(a), y, sin(a)))
			if i > 0:
				var k := i * 2
				for v in [k - 2, k - 1, k, k - 1, k + 1, k]:
					st.add_index(v)
		_meshes[key] = st.commit()
	return _meshes[key]
