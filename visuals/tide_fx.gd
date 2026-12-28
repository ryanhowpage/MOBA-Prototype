class_name TideFx
extends RefCounted
## Water for ability effects (visuals/shaders/fx_tide.gdshader): a ring-shaped
## wave that rolls out from a spot, or in toward it, with its crest curling
## over and spray coming off the top.

const SHADER := preload("res://visuals/shaders/fx_tide.gdshader")
const AROUND := 72
const UP := 9

static var _wall: ArrayMesh


class Wave extends MeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	var life := 1.0
	## How high it stands off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		mat.set_shader_parameter("age", age)
		if age >= life:
			visible = false
			set_process(false)


## Rolls a wave `tall` meters high from `r_from` to `r_to` meters around `root`
## over `life` seconds. `colors` are [deep water, lit water, foam]. `look` sets
## the shader's curl, swirl and thick; "spray" false leaves the spray out.
static func wave(root: Node3D, colors: Array, r_from: float, r_to: float, tall: float, life: float, look := {}) -> Wave:
	colors = SkinKit.toned_all(colors)
	var w := Wave.new()
	w.name = "Tide"
	w.mesh = _strip()
	w.life = life
	w.tall = tall
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var far := maxf(r_from, r_to) + tall
	w.custom_aabb = AABB(Vector3(-far, -0.2, -far), Vector3(far * 2.0, tall * 1.6 + 0.2, far * 2.0))
	w.mat = ShaderMaterial.new()
	w.mat.shader = SHADER
	for i in 3:
		w.mat.set_shader_parameter(["deep", "mid", "foam"][i], Color(colors[i]))
	w.mat.set_shader_parameter("r_from", r_from)
	w.mat.set_shader_parameter("r_to", r_to)
	w.mat.set_shader_parameter("tall", tall)
	w.mat.set_shader_parameter("life", life)
	for k: String in look:
		if k != "spray":
			w.mat.set_shader_parameter(k, look[k])
	w.material_override = w.mat
	root.add_child(w)
	if look.get("spray", true):
		_spray(root, Color(colors[2]), r_from, r_to, tall, life)
	return w


## Foam thrown up where the crest breaks.
static func _spray(root: Node3D, foam: Color, r_from: float, r_to: float, tall: float, life: float) -> void:
	var r := lerpf(r_from, r_to, 0.55)
	var inward := -1.0 if r_to < r_from else 1.0
	PuffFx.burst(root, foam.darkened(0.25), foam, PuffFx.ring(clampi(int(r * 7.0), 10, 26), r, tall * 0.5, inward * absf(r_to - r_from) * 0.9, tall * 1.6, life * 0.18),
			life * 0.75, 0.5, {"dense": 0.25, "grow": 1.8})
	AbilityFx.particles(root, {"tex": "dot", "col": Color(foam, 0.9), "pos": Vector3(0, tall * 0.6, 0), "ring": [r * 0.9, r], "ring_axis": Vector3.UP,
		"once": true, "amount": clampi(int(r * 9.0), 14, 40), "life": life * 0.8, "speed": tall * 2.2, "dir": Vector3.UP, "spread": 35.0,
		"gravity": Vector3(0, -7, 0), "size": 0.07})


## The wall, wound around UV.x and up UV.y; the shader puts it in place.
static func _strip() -> ArrayMesh:
	if _wall != null:
		return _wall
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in AROUND + 1:
		for j in UP + 1:
			var a := TAU * i / AROUND
			verts.append(Vector3(sin(a), float(j) / UP, cos(a)))
			uvs.append(Vector2(float(i) / AROUND, float(j) / UP))
	for i in AROUND:
		for j in UP:
			var k := i * (UP + 1) + j
			idx.append_array([k, k + 1, k + UP + 1, k + 1, k + UP + 2, k + UP + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	_wall = ArrayMesh.new()
	_wall.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _wall
