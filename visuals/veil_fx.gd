class_name VeilFx
extends RefCounted
## Round walls of moving air for ability effects
## (visuals/shaders/fx_veil.gdshader): a storm that turns around someone, a
## curtain of cold light at the edge of a zone.

const SHADER := preload("res://visuals/shaders/fx_veil.gdshader")
const SIDES := 56
const ROWS := 6

static var _tube: ArrayMesh


class Veil extends MeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	var life := 1.0
	## How high it stands off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)
		if age > life:  # it has blown over
			RiseFx.stop_drawing(self)
			set_process(false)


## Raises a wall `r` wide and `height` tall under `root` for `life` seconds, in
## `colors`: its shadow, its body, the threads of wind in it. `look` sets any of
## the shader's spin, climb, grain, cover, thick, glow, flare and seed.
static func raise(root: Node3D, colors: Array, r: float, height: float, life: float, look := {}) -> Veil:
	colors = SkinKit.toned_all(colors)
	var out := Veil.new()
	out.name = "Veil"
	out.mesh = _wall()
	out.scale = Vector3(r, height, r)
	out.life = look.get("life", life)
	out.tall = height
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.custom_aabb = AABB(Vector3(-1.4, 0, -1.4), Vector3(2.8, 1.1, 2.8))
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	for i in 3:
		out.mat.set_shader_parameter(["low", "high", "glint"][i], Color(colors[i]))
	out.mat.set_shader_parameter("life", life)
	for k: String in look:
		out.mat.set_shader_parameter(k, look[k])
	out.material_override = out.mat
	root.add_child(out)
	return out


static func _wall() -> ArrayMesh:
	if _tube == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for y in ROWS + 1:
			for i in SIDES + 1:
				var a := TAU * i / SIDES
				st.add_vertex(Vector3(cos(a), float(y) / ROWS, sin(a)))
		for y in ROWS:
			for i in SIDES:
				var k := y * (SIDES + 1) + i
				for v in [k, k + SIDES + 1, k + 1, k + 1, k + SIDES + 1, k + SIDES + 2]:
					st.add_index(v)
		_tube = st.commit()
	return _tube
