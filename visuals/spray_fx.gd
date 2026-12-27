class_name SprayFx
extends RefCounted
## Light or liquid bits an ability sprays: molten drops that cool in the air and
## flatten where they land, foil that drifts and glints (solid pieces that bounce
## are TossFx). One draw for all of them, moved by
## visuals/shaders/fx_spray.gdshader.

const SHADER := preload("res://visuals/shaders/fx_spray.gdshader")


class Bits extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	var life := 1.0

	func _process(delta: float) -> void:
		age += delta
		if age >= 0.0:
			mat.set_shader_parameter("age", age)
		if age > life:  # all of them have shrunk away
			RiseFx.stop_drawing(self)
			set_process(false)


## Throws `count` copies of `mesh`, `size` big, from `from` and a ring `r`
## around it. Each leaves outward at up to `out` m/s and up at up to `up`.
## `look` sets any of the shader's uniforms (cold, hot, gravity, drag, splat,
## glow, cool, glint, tumble). `toward` adds a common speed.
static func burst(root: Node3D, mesh: Mesh, count: int, from: Vector3, r: float, out: float, up: float, size: float, life: float, look: Dictionary, toward := Vector3.ZERO, delay := 0.0) -> Bits:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var a := TAU * (i + RiseFx.odd(i + 3)) / count
		var way := Vector3(cos(a), 0, sin(a))
		var big := size * (0.55 + 0.9 * RiseFx.odd(i * 5 + 1))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * big), from + way * r))
		var v := way * out * (0.35 + 0.65 * RiseFx.odd(i * 7 + 2)) + Vector3.UP * up * (0.45 + 0.55 * RiseFx.odd(i * 3)) + toward
		mm.set_instance_custom_data(i, Color(v.x, v.y, v.z, RiseFx.odd(i * 11 + 5)))
	var bits := Bits.new()
	bits.name = "Spray"
	bits.multimesh = mm
	bits.age = -delay
	bits.life = look.get("life", life)
	var room := (out + toward.length()) * life + r + 0.5
	bits.custom_aabb = AABB(from - Vector3(room, from.y + 0.5, room), Vector3(room * 2.0, from.y + (up + maxf(toward.y, 0.0)) * life + 1.5, room * 2.0))
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bits.mat = ShaderMaterial.new()
	bits.mat.shader = SHADER
	bits.mat.set_shader_parameter("life", life)
	bits.mat.set_shader_parameter("age", 0.0)
	for k: String in look:
		bits.mat.set_shader_parameter(k, SkinKit.toned(look[k]) if look[k] is Color else look[k])
	bits.material_override = bits.mat
	root.add_child(bits)
	return bits
