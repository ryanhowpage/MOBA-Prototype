class_name QuasarCoreFx
extends RefCounted
## The black hole in Quasar's hands: a small one, its bright disc bent over it
## (visuals/shaders/fx_quasar_core.gdshader). One quad that faces the camera.

const SHADER := preload("res://visuals/shaders/fx_quasar_core.gdshader")

static var _quad: QuadMesh


class Hole extends MeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	var life := 1.0
	## How high it reaches off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)
		visible = age < life

	## Closes it now.
	func close(secs := 0.3) -> void:
		if life - age > secs:
			life = age + secs
			mat.set_shader_parameter("shut", secs)
			mat.set_shader_parameter("life", life)


## Opens one `wide` meters across (its disc included) at `at` under `root`
## for `life` seconds, in `colors`: the outer glow, the disc, the hottest light.
## `look` sets the shader's open, shut, face, lean, speed and power.
static func open(root: Node3D, at: Vector3, wide: float, colors: Array, life: float, look := {}) -> Hole:
	colors = SkinKit.toned_all(colors)
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
	var h := Hole.new()
	h.name = "Hole"
	h.mesh = _quad
	h.life = life
	h.tall = at.y + wide * 0.4
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.custom_aabb = AABB(Vector3.ONE * -0.7, Vector3.ONE * 1.4)
	h.mat = ShaderMaterial.new()
	h.mat.shader = SHADER
	for i in 3:
		h.mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(colors[i]))
	h.mat.set_shader_parameter("life", life)
	for k: String in look:
		h.mat.set_shader_parameter(k, look[k])
	h.material_override = h.mat
	root.add_child(h)
	h.position = at
	h.scale = Vector3.ONE * wide
	return h
