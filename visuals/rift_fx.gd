class_name RiftFx
extends RefCounted
## Tears in space for ability effects (visuals/shaders/fx_rift.gdshader): slits
## of starry night that rip open and snap shut (void doors, wounds, an opening
## eye), and black suns. Each tear is [its foot, width, the way it runs and how
## far (m), delay in seconds]; a black sun is [its middle, width, anything,
## delay]. Colors are always [what is behind it, the glow, the burning lip].

const SHADER := preload("res://visuals/shaders/fx_rift.gdshader")

static var _quad: QuadMesh


## Any number of tears in one draw. `power` fades them.
class Rifts extends MultiMeshInstance3D:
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


## Rips `tears` open under `root` for `life` seconds each. `look` sets any of
## the shader's rag, halo, stars.
static func open(root: Node3D, colors: Array, tears: Array, life: float, look := {}) -> Rifts:
	return _made(root, colors, tears, life, look)


## Black suns: round, burning around the edge, always facing the camera.
static func sun(root: Node3D, colors: Array, suns: Array, life: float, look := {}) -> Rifts:
	return _made(root, colors, suns, life, look.merged({"disc": 1.0}))


static func _made(root: Node3D, colors: Array, tears: Array, life: float, look: Dictionary) -> Rifts:
	colors = SkinKit.toned_all(colors)
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad
	mm.instance_count = tears.size()
	var reach := AABB(tears[0][0] if not tears.is_empty() else Vector3.ZERO, Vector3.ZERO)
	var wide := 0.0
	var ends := 0.0
	for i in tears.size():
		var r: Array = tears[i]
		var way: Vector3 = r[2] if not look.has("disc") else Vector3.UP * r[1]
		var far := maxf(way.length(), 0.01)
		mm.set_instance_transform(i, Transform3D(turned(way / far) * Basis.from_scale(Vector3(r[1], far, r[1])), r[0]))
		var when := Color(r[3] if r.size() > 3 else 0.0, maxf(life, 0.05), RiseFx.odd(i * 3 + 5), 0)
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		reach = reach.expand(r[0]).expand(r[0] + way)
		wide = maxf(wide, r[1])
	var out := Rifts.new()
	out.name = "Rifts"
	out.multimesh = mm
	out.ends = ends
	out.custom_aabb = reach.grow(wide * 1.5 + 0.5)
	out.tall = reach.end.y
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	for i in 3:
		out.mat.set_shader_parameter(["dark", "mid", "hot"][i], Color(colors[i]))
	for k: String in look:
		out.mat.set_shader_parameter(k, look[k])
	out.material_override = out.mat
	root.add_child(out)
	return out


## Turns up to point along `way` (one unit long).
static func turned(way: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, way)) if way.dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)


## `count` tears standing in a ring `r` wide, `lean` radians outward. The ones
## nearest the camera (+Z) are lower, so they don't hide who is inside.
static func ring(count: int, r: float, width: float, height: float, lean := 0.0, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var odd := RiseFx.odd(i * 3 + count)
		var a := TAU * (i + 0.4 * odd) / count
		var side := Vector3(cos(a), 0, sin(a))
		var near := maxf(side.z, 0.0)
		out.append([side * r * (0.93 + 0.14 * odd), width * (0.8 + 0.4 * odd) * (1.0 - 0.35 * near),
			(Vector3.UP + side * lean * (1.0 - 0.8 * near)) * height * (0.75 + 0.5 * RiseFx.odd(i * 5 + 1)) * (1.0 - 0.4 * near), delay + 0.06 * odd])
	return out
