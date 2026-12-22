class_name PuffFx
extends RefCounted
## Clouds for ability effects: dust, snow, steam, gas and foam that billow out,
## slow down and thin away (visuals/shaders/fx_puff.gdshader). A cloud is a list
## of puffs, each [where it starts, which way it is thrown (m/s), how wide it
## gets (m), delay in seconds], and draws in one go. For fire use FlameFx.

const SHADER := preload("res://visuals/shaders/fx_puff.gdshader")


## One cloud: any number of puffs in one draw.
class Cloud extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## How high it reaches off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)


## Throws `puffs` out under `root`, each lasting about `life` seconds, colored
## `low` underneath and `high` where the light falls. `thick` is how much they
## hide (0 to 1). `look` sets any of the shader's drag, grow, rise, dense, glow.
static func burst(root: Node3D, low: Color, high: Color, puffs: Array, life: float, thick := 0.7, look := {}) -> Cloud:
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = puffs.size()
	var drag := maxf(look.get("drag", 3.0), 0.01)
	var reach := AABB()
	for i in puffs.size():
		var p: Array = puffs[i]
		var size: float = p[2]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3(size, 0, 0), p[1], Vector3(0, 0, 1)), p[0]))
		mm.set_instance_custom_data(i, Color(p[3], life * (0.8 + 0.4 * RiseFx.odd(i * 5 + 3)), RiseFx.odd(i * 3 + 1), thick))
		reach = reach.expand(p[0]).expand(p[0] + p[1] / drag)
	var cloud := Cloud.new()
	cloud.name = "Puffs"
	cloud.multimesh = mm
	cloud.custom_aabb = reach.grow(2.0)
	cloud.tall = reach.end.y + 0.3
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.mat = ShaderMaterial.new()
	cloud.mat.shader = SHADER
	cloud.mat.set_shader_parameter("low", low)
	cloud.mat.set_shader_parameter("high", high)
	for k: String in look:
		cloud.mat.set_shader_parameter(k, look[k])
	cloud.material_override = cloud.mat
	root.add_child(cloud)
	return cloud


## `count` puffs `size` wide standing in a ring `r` wide, thrown `out` m/s away
## from the middle and `up` m/s off the deck. The ones nearest the camera (+Z)
## are smaller and stay low, so they don't hide who is inside.
static func ring(count: int, r: float, size: float, out: float, up: float, delay := 0.0) -> Array:
	var puffs := []
	for i in count:
		var odd := RiseFx.odd(i * 3 + count)
		var a := TAU * (i + 0.6 * odd) / count
		var way := Vector3(cos(a), 0, sin(a))
		var near := maxf(way.z, 0.0)
		puffs.append([way * r * (0.8 + 0.35 * RiseFx.odd(i + 7)) + Vector3(0, size * 0.22, 0),
			way * out * (0.7 + 0.6 * odd) + Vector3.UP * up * (0.6 + 0.8 * RiseFx.odd(i * 7)) * (1.0 - 0.6 * near),
			size * (0.75 + 0.5 * RiseFx.odd(i * 5)) * (1.0 - 0.3 * near), delay + 0.06 * odd])
	return puffs


## `count` puffs filling a disc `r` wide, drifting `drift` m/s around it.
static func disc(count: int, r: float, size: float, drift := 0.0, delay := 0.0) -> Array:
	var puffs := []
	for i in count:
		var a := i * 2.39996
		var way := Vector3(cos(a), 0, sin(a))
		var near := maxf(way.z, 0.0)
		puffs.append([way * r * sqrt((i + 0.5) / count) + Vector3(0, size * (0.2 + 0.2 * RiseFx.odd(i)), 0),
			way.cross(Vector3.UP) * drift * (0.6 + 0.8 * RiseFx.odd(i * 3)),
			size * (0.75 + 0.5 * RiseFx.odd(i * 5)) * (1.0 - 0.25 * near), delay + 0.12 * RiseFx.odd(i * 7)])
	return puffs
