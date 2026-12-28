class_name OrbFx
extends RefCounted
## Suns, crescent moons and eclipses for ability effects
## (visuals/shaders/fx_orb.gdshader): a painted ball with soft light streaming
## off it, always facing the camera. Each body is [where its middle is, its
## radius, delay in seconds, tilt in radians]; the tilt is where a crescent's
## bright side and an eclipse's last bead of light point (0 right, PI / 2 up).
## Move the node that hang() returns to make one rise, fall or orbit.

const SHADER := preload("res://visuals/shaders/fx_orb.gdshader")
enum { SUN, MOON, ECLIPSE }

static var _quad: QuadMesh


## Any number of bodies in one draw.
class Orbs extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## When its last piece is over (RiseFx.over_by). It stops then: nothing draws or runs it.
	var ends := INF
	## How high it reaches off the deck.
	var tall := 0.0
	var power := 1.0:
		set(v):
			power = v
			mat.set_shader_parameter("power", v)

	func _process(delta: float) -> void:
		age += delta
		if age > ends:
			RiseFx.stop_drawing(self)
			set_process(false)
			return
		mat.set_shader_parameter("age", age)


## Hangs `orbs` of one `kind` under `root` for `life` seconds each, in
## `colors`: the outer light, the body, the heart. `look` sets any of the
## shader's swell, dawn, dusk, reach, boil and power.
static func hang(root: Node3D, kind: int, colors: Array, orbs: Array, life: float, look := {}) -> Orbs:
	colors = SkinKit.toned_all(colors)
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad
	mm.instance_count = orbs.size()
	var swell: Vector2 = look.get("swell", Vector2.ONE)
	var far := maxf(swell.x, swell.y) * float(look.get("reach", 2.6))
	var box := AABB(orbs[0][0] if not orbs.is_empty() else Vector3.ZERO, Vector3.ZERO)
	var ends := 0.0
	for i in orbs.size():
		var o: Array = orbs[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(o[1])), o[0]))
		var when := Color(o[2] if o.size() > 2 else 0.0, maxf(life, 0.05), RiseFx.odd(i * 3 + kind + 1), o[3] if o.size() > 3 else 0.6)
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		box = box.merge(AABB(o[0], Vector3.ZERO).grow(float(o[1]) * far))
	var out := Orbs.new()
	out.name = "Orbs"
	out.multimesh = mm
	out.ends = ends
	out.custom_aabb = box
	out.tall = box.end.y
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	out.mat.set_shader_parameter("kind", kind)
	for i in 3:
		out.mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(colors[i]))
	for k: String in look:
		out.mat.set_shader_parameter(k, look[k])
	out.material_override = out.mat
	root.add_child(out)
	return out
