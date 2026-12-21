class_name FlameFx
extends RefCounted
## Real fire for ability effects: tongues that shoot up off the deck, tear
## loose and burn out (visuals/shaders/fx_flame.gdshader). A fire is a list of
## tongues, each [where it stands, width, height, delay in seconds].

const SHADER := preload("res://visuals/shaders/fx_flame.gdshader")


## One fire: any number of tongues in one draw. `power` scales the whole fire.
class Fire extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## How high it reaches off the deck.
	var tall := 0.0
	var power := 1.0:
		set(v):
			power = v
			mat.set_shader_parameter("power", v)

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)


## Lights `tongues` under `root`, each burning for `life` seconds (about; no
## two burn quite as long), in `colors`: the ragged edge, the body, the heart.
static func light(root: Node3D, colors: Array, tongues: Array, life: float) -> Fire:
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	quad.center_offset = Vector3(0, 0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = tongues.size()
	var reach := AABB()
	for i in tongues.size():
		var f: Array = tongues[i]
		var tall: float = f[2]
		# A tongue licks straight up unless it is given a direction.
		var axis: Vector3 = f[4] if f.size() > 4 else Vector3.UP
		var turn := Basis(Quaternion(Vector3.UP, axis))
		mm.set_instance_transform(i, Transform3D(turn * Basis.from_scale(Vector3(f[1], tall, f[1])), f[0]))
		var odd := RiseFx.odd(i)
		mm.set_instance_custom_data(i, Color(f[3], life * (0.85 + 0.3 * odd), odd * 9.7, tall * 0.45))
		reach = reach.expand(f[0] + axis * tall * 1.6)
	var fire := Fire.new()
	fire.name = "Fire"
	fire.multimesh = mm
	fire.custom_aabb = reach.grow(1.0)
	fire.tall = reach.end.y
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.mat = ShaderMaterial.new()
	fire.mat.shader = SHADER
	fire.mat.set_shader_parameter("deep", Color(colors[0]))
	fire.mat.set_shader_parameter("mid", Color(colors[1]))
	fire.mat.set_shader_parameter("hot", Color(colors[2]))
	fire.material_override = fire.mat
	root.add_child(fire)
	return fire


## `count` tongues standing in a ring `r` wide, uneven like a real fire. The
## ones nearest the camera (+Z) are lower, so they don't hide who is inside.
static func ring(count: int, r: float, width: float, height: float, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var odd := RiseFx.odd(i + count)
		var a := TAU * (i + 0.35 * odd) / count
		out.append([Vector3(cos(a), 0, sin(a)) * r * (0.92 + 0.16 * odd), width * (0.85 + 0.3 * odd),
			height * (0.75 + 0.5 * RiseFx.odd(i * 3 + 1)) * (1.0 - 0.4 * maxf(sin(a), 0.0)), delay + 0.07 * odd])
	return out
