class_name RayFx
extends RefCounted
## Thick soft beams of light for ability effects: a strike from orbit standing
## on the deck, a targeting beam, the wake behind a railgun slug
## (visuals/shaders/fx_ray.gdshader). Each ray is [where it starts, which way
## and how far it runs, width, delay in seconds].

const SHADER := preload("res://visuals/shaders/fx_ray.gdshader")
## Light on the deck under a standing ray.
const GLOW := 0.45

static var _quad: QuadMesh


## Any number of rays in one draw. `power` scales their brightness.
class Rays extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## When its last piece is over (RiseFx.over_by). It stops then: nothing draws or runs it.
	var ends := INF
	var life := 1.0
	var glow: StandardMaterial3D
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
			if glow != null:
				glow.albedo_color.a = 0.0  # a child, so it still shows
			set_process(false)
			return
		mat.set_shader_parameter("age", age)
		if glow != null:
			glow.albedo_color.a = GLOW * minf(power, 1.0) * minf(age / 0.06, 1.0) * (1.0 - smoothstep(0.3, 1.0, age / life))


## Lights `rays` under `root` for `life` seconds each, in `colors`: the halo,
## the sheath, the core. `opts` are shader settings (flow, foot, tip, taper,
## boil, throat, open_by); "floor" is how wide a standing ray lights the deck.
static func light(root: Node3D, colors: Array, rays: Array, life: float, opts := {}) -> Rays:
	colors = SkinKit.toned_all(colors)
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
		_quad.center_offset = Vector3(0, 0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad
	mm.instance_count = rays.size()
	var reach := AABB(rays[0][0] if not rays.is_empty() else Vector3.ZERO, Vector3.ZERO)
	var ends := 0.0
	for i in rays.size():
		var r: Array = rays[i]
		var way: Vector3 = r[1]
		var far := maxf(way.length(), 0.01)
		var turn := Basis(Quaternion(Vector3.UP, way / far)) if way.normalized().dot(Vector3.UP) > -0.999 else Basis(Vector3.RIGHT, PI)
		mm.set_instance_transform(i, Transform3D(turn * Basis.from_scale(Vector3(r[2], far, r[2])), r[0]))
		var when := Color(r[3] if r.size() > 3 else 0.0, maxf(life, 0.05), RiseFx.odd(i + 3) * 9.0, 0)
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		reach = reach.expand(r[0]).expand(r[0] + way)
	var out := Rays.new()
	out.name = "Rays"
	out.multimesh = mm
	out.ends = maxf(ends, life)
	out.custom_aabb = reach.grow(1.5)
	out.tall = reach.end.y
	out.life = maxf(life, 0.05)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	out.mat.set_shader_parameter("deep", Color(colors[0]))
	out.mat.set_shader_parameter("mid", Color(colors[1]))
	out.mat.set_shader_parameter("hot", Color(colors[2]))
	for k: String in opts:
		if k != "floor":
			out.mat.set_shader_parameter(k, opts[k])
	out.material_override = out.mat
	root.add_child(out)
	if opts.has("floor"):
		var pool := AbilityFx.sprite(Color(colors[1]), opts.floor * 2.0, "smoke", Vector3(0, 0.07, 0))
		pool.rotation.x = -PI / 2.0
		out.add_child(pool)
		out.glow = pool.material_override
		out.glow.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		out.glow.albedo_color.a = 0.0
	return out


## A ray standing on the deck at `at`, reaching `tall` up out of view.
static func column(at: Vector3, width: float, tall := 11.0, delay := 0.0, lean := Vector3.ZERO) -> Array:
	return [at, Vector3(0, tall, 0) + lean, width, delay]


## A thin hoop of light standing across `way` at `at`, that opens to `r` and
## fades: what a coil leaves in the air.
static func hoop(root: Node3D, at: Vector3, way: Vector3, col: Color, r: float, life := 0.4, width := 0.1) -> MeshInstance3D:
	var ring := AbilityFx.shock_ring(root, Vector3.ZERO, col, r, life, width)
	ring.basis = Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(r, 1.0, r))
	ring.position = at
	return ring
