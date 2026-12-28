class_name TossFx
extends RefCounted
## Solid lit pieces thrown through the air by ability effects: shrapnel, spent
## casings, clock parts, chips of deck (visuals/shaders/fx_toss.gdshader). They
## fly, tumble, bounce once and shrink away, all in one draw.

const SHADER := preload("res://visuals/shaders/fx_toss.gdshader")

static var _meshes := {}


class Thrown extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## When its last piece is over (RiseFx.over_by). It stops then: nothing draws or runs it.
	var ends := INF
	## Roughly how high the pieces fly.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age > ends:
			RiseFx.stop_drawing(self)
			set_process(false)
			return
		mat.set_shader_parameter("age", age)


## Throws `count` of `mesh` from around `at`. `low` is the piece's own color,
## `high` the heat it glows with. `opts`:
##   out, up    speed away from the middle and upward, m/s
##   ring       how far from `at` they start
##   aim        a direction they are thrown toward instead of all around
##   size, life, heat, delay, and the shader's gravity, drag, spin, metal
static func fling(root: Node3D, mesh: Mesh, low: Color, high: Color, count: int, at: Vector3, opts := {}) -> Thrown:
	low = SkinKit.toned(low)
	high = SkinKit.toned(high)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var out_v: float = opts.get("out", 3.0)
	var up_v: float = opts.get("up", 4.0)
	var size: float = opts.get("size", 0.2)
	var life: float = opts.get("life", 0.9)
	var aim: Vector3 = opts.get("aim", Vector3.ZERO)
	var ends := 0.0
	for i in count:
		var odd := RiseFx.odd(i * 3 + count)
		var a := TAU * (i + 0.8 * odd) / count
		var side := Vector3(cos(a), 0, sin(a))
		var v := side * out_v * (0.5 + 0.7 * RiseFx.odd(i * 5 + 2))
		if aim != Vector3.ZERO:
			v = v * 0.35 + aim * out_v * (0.6 + 0.6 * odd)
		v.y += up_v * (0.55 + 0.65 * RiseFx.odd(i * 7 + 1))
		var big := size * (0.6 + 0.8 * RiseFx.odd(i * 11 + 4))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * big), at + side * float(opts.get("ring", 0.15))))
		mm.set_instance_color(i, Color(v.x, v.y, v.z, at.y))
		var when := Color(float(opts.get("delay", 0.0)) + 0.05 * odd, life * (0.75 + 0.35 * odd), RiseFx.odd(i + 9), opts.get("heat", 0.6))
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
	var n := Thrown.new()
	n.name = "Thrown"
	n.tall = at.y + up_v * up_v / (2.0 * float(opts.get("gravity", 14.0)))
	n.multimesh = mm
	n.ends = ends
	n.custom_aabb = AABB(at - Vector3(4, 2, 4), Vector3(8, 7, 8))
	n.mat = ShaderMaterial.new()
	n.mat.shader = SHADER
	n.mat.set_shader_parameter("low", low)
	n.mat.set_shader_parameter("high", high)
	for k in ["gravity", "drag", "spin", "metal", "rough", "deck"]:
		if opts.has(k):
			n.mat.set_shader_parameter(k, opts[k])
	n.material_override = n.mat
	root.add_child(n)
	return n


## A bent splinter of plating, about 1 m long.
static func shard() -> ArrayMesh:
	return _made("shard", func(st: SurfaceTool) -> void:
		var a := Vector3(-0.5, 0, 0.05)
		var b := Vector3(-0.05, 0.12, 0.26)
		var c := Vector3(0.5, -0.05, 0.0)
		var d := Vector3(0.02, -0.1, -0.24)
		var top := Vector3(0.0, 0.17, 0.0)
		var low := Vector3(0.05, -0.17, 0.02)
		for f in [[a, top, b], [b, top, c], [c, top, d], [d, top, a], [b, low, a], [c, low, b], [d, low, c], [a, low, d]]:
			RiseFx._face(st, f))


## A spent casing: a hollow tube with a rim, 1 m long along Y.
static func casing() -> ArrayMesh:
	return _made("casing", func(st: SurfaceTool) -> void:
		var tube := CylinderMesh.new()
		tube.top_radius = 0.17
		tube.bottom_radius = 0.2
		tube.height = 0.9
		tube.radial_segments = 10
		tube.rings = 1
		st.append_from(tube, 0, Transform3D.IDENTITY)
		var rim := CylinderMesh.new()
		rim.top_radius = 0.25
		rim.bottom_radius = 0.25
		rim.height = 0.1
		rim.radial_segments = 10
		rim.rings = 1
		st.append_from(rim, 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.45, 0))))


static func _made(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		build.call(st)
		_meshes[key] = st.commit()
	return _meshes[key]
