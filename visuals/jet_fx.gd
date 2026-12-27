class_name JetFx
extends RefCounted
## Columns of steam and meltwater for ability effects
## (visuals/shaders/fx_jet.gdshader). They burst up out of the deck, fan out at
## the head, then dry up from the foot. A jet is [where it stands, width,
## height, delay in seconds, optional direction]; any number draw in one go.

const SHADER := preload("res://visuals/shaders/fx_jet.gdshader")

static var _quad: QuadMesh


class Jets extends MultiMeshInstance3D:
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


## Sends up `jets` under `root`, each for about `life` seconds, in `colors`:
## the ragged edge, the body, the heart.
static func burst(root: Node3D, colors: Array, jets: Array, life: float) -> Jets:
	colors = SkinKit.toned_all(colors)
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
		_quad.center_offset = Vector3(0, 0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad
	mm.instance_count = jets.size()
	var reach := AABB()
	var ends := 0.0
	for i in jets.size():
		var j: Array = jets[i]
		var axis: Vector3 = j[4].normalized() if j.size() > 4 else Vector3.UP
		var turn := Basis(Quaternion(Vector3.UP, axis))
		mm.set_instance_transform(i, Transform3D(turn * Basis.from_scale(Vector3(j[1], j[2], j[1])), j[0]))
		var odd := RiseFx.odd(i * 3 + jets.size())
		var when := Color(j[3], life * (0.85 + 0.3 * odd), odd * 7.3, 0)
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		reach = reach.expand(j[0]).expand(j[0] + axis * j[2] * 1.2)
	var out := Jets.new()
	out.name = "Jets"
	out.multimesh = mm
	out.ends = ends
	out.custom_aabb = reach.grow(1.5)
	out.tall = reach.end.y
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	for i in 3:
		out.mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(colors[i]))
	out.material_override = out.mat
	root.add_child(out)
	return out


## `count` jets in a ring `r` wide, uneven, leaning `lean` (radians) outward.
## The ones nearest the camera (+Z) are lower, so they don't hide who is inside.
static func ring(count: int, r: float, width: float, height: float, delay := 0.0, lean := 0.15) -> Array:
	var out := []
	for i in count:
		var odd := RiseFx.odd(i * 5 + count)
		var a := TAU * (i + 0.5 * odd) / count
		var way := Vector3(cos(a), 0, sin(a))
		out.append([way * r * (0.88 + 0.24 * RiseFx.odd(i + 3)), width * (0.8 + 0.4 * odd),
			height * (0.7 + 0.6 * RiseFx.odd(i * 3 + 1)) * (1.0 - 0.4 * maxf(way.z, 0.0)),
			delay + 0.08 * odd, Vector3.UP + way * lean])
	return out
