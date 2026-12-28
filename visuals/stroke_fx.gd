class_name StrokeFx
extends RefCounted
## Blade strokes for ability effects (visuals/shaders/fx_stroke.gdshader):
## crescents drawn in one sweep that cool into streaks. Each stroke is
## [Transform3D, delay in seconds]. The crescent lies flat, one unit in radius,
## its middle toward +Z, and is drawn from +X to -X (scale X by -1 to swing the
## other way). Colors are always [the inside, the body, the cutting edge].

const SHADER := preload("res://visuals/shaders/fx_stroke.gdshader")

static var _meshes := {}


## Any number of strokes in one draw.
class Strokes extends MultiMeshInstance3D:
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


## Draws `strokes`, each `wide` radians long and `thick` (a share of its
## radius) across the middle, under `root` over `life` seconds. `look` sets the
## shader's draw, cover, power.
static func sweep(root: Node3D, colors: Array, wide: float, thick: float, strokes: Array, life: float, look := {}) -> Strokes:
	colors = SkinKit.toned_all(colors)
	var mesh := crescent(wide, thick)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = strokes.size()
	var reach := AABB()
	var ends := 0.0
	for i in strokes.size():
		mm.set_instance_transform(i, strokes[i][0])
		var when := Color(strokes[i][1], maxf(life, 0.05), RiseFx.odd(i * 3 + 1), 0)
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		var box: AABB = strokes[i][0] * mesh.get_aabb()
		reach = box if i == 0 else reach.merge(box)
	var out := Strokes.new()
	out.name = "Strokes"
	out.multimesh = mm
	out.ends = ends
	out.custom_aabb = reach.grow(0.2)
	out.tall = reach.end.y
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	for i in 3:
		out.mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(colors[i]))
	for k: String in look:
		out.mat.set_shader_parameter(k, look[k])
	out.material_override = out.mat
	root.add_child(out)
	return out


## Where a stroke of radius `r` lies at `at`: turned `yaw` around, then tipped
## `roll` radians about its own middle line, so one side is higher.
static func at(pos: Vector3, r: float, yaw := 0.0, roll := 0.0, back := false) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(-r if back else r, r, r)), pos)


## A crescent across a target, seen face on: it stands up, `r` in radius and
## rolled `roll` radians, with the middle of the stroke cutting through `pos`.
static func across(pos: Vector3, r: float, roll: float, back := false) -> Transform3D:
	var turn := Basis(Vector3.RIGHT, -0.75) * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, -PI / 2.0) \
			* Basis.from_scale(Vector3(-r if back else r, r, r))
	return Transform3D(turn, pos - turn * Vector3(0, 0, 0.8))


static func crescent(wide: float, thick: float) -> ArrayMesh:
	var key := "%.2f/%.2f" % [wide, thick]
	if not _meshes.has(key):
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var idx := PackedInt32Array()
		for i in 33:
			var u := i / 32.0
			var a := (0.5 - u) * wide
			var out := Vector3(sin(a), 0, cos(a))
			var deep := thick * pow(sin(PI * clampf(u, 0.02, 0.98)), 0.7)
			# Four across, so the edge stays round.
			for j in 4:
				var v := j / 3.0
				verts.append(out * (1.0 - deep * (1.0 - v)))
				uvs.append(Vector2(u, v))
			if i > 0:
				for j in 3:
					var k := i * 4 + j
					idx.append_array([k - 4, k - 3, k, k - 3, k + 1, k])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_meshes[key] = mesh
	return _meshes[key]
