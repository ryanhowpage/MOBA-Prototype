class_name ShotLook
extends RefCounted
## Shots of light and the wakes round them (visuals/shaders/fx_shot.gdshader).
## Each is one quad that lies along the way it flies and faces the camera, so a
## shot costs one draw however much it boils. Materials are shared by look:
## never change one, give the shot another.

const SHADER := preload("res://visuals/shaders/fx_shot.gdshader")
## Kept materials are dropped past this many.
const ROOM := 256

static var _mats := {}
static var _comet: ArrayMesh
static var _tip: ArrayMesh
static var _wake: QuadMesh


## A comet under `parent`: its nose is at `nose`, pointing along +Z, `half`
## meters to either side and `long` meters back. `look` sets any of the
## shader's heat, power, boil, flow and point.
static func comet(parent: Node3D, col: Color, half: float, long: float, look := {}, nose := Vector3.ZERO) -> MeshInstance3D:
	if _comet == null:
		_comet = _strip(-1.0)
	return _add(parent, _comet, material(col, look), nose, half, long)


## The same, but from its tail: it starts at `parent` and its nose is `long`
## meters ahead, so stretching it along Z throws the nose forward. Its material
## is its own, so its power can fade.
static func stab(parent: Node3D, col: Color, half: float, long: float, look := {}) -> MeshInstance3D:
	if _tip == null:
		_tip = _strip(0.0)
	return _add(parent, _tip, _make(col, look), Vector3.ZERO, half, long)


## Whose shot this is: a bow wave in team color `tc` round a shot `w` meters
## wide, wider and brighter when it is `hostile`.
static func wake(parent: Node3D, tc: Color, w: float, hostile: bool, faint := 1.0) -> MeshInstance3D:
	if _wake == null:
		# A QuadMesh, which GunShots.fit takes for a halo and keeps in sight.
		_wake = QuadMesh.new()
		_wake.orientation = PlaneMesh.FACE_Y
		_wake.size = Vector2(2.0, 1.0)
		_wake.center_offset = Vector3(0, 0, -0.5)
		_wake.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 1))
	var half := w * (0.95 if hostile else 0.78)
	var mat := material(tc, {"wake": 1.0, "power": (2.1 if hostile else 1.4) * faint, "flow": 4.0})
	return _add(parent, _wake, mat, Vector3(0, 0, w * 0.8), half, w * (3.0 if hostile else 2.5))


static func material(col: Color, look := {}) -> ShaderMaterial:
	var key := [col, look]
	if not _mats.has(key):
		if _mats.size() > ROOM:
			_mats.clear()
		_mats[key] = _make(col, look)
	return _mats[key]


static func _make(col: Color, look: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("color", col)
	for k: String in look:
		m.set_shader_parameter(k, look[k])
	return m


static func _add(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, half: float, long: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.scale = Vector3(half, half, long)
	parent.add_child(mi)
	return mi


## A strip one meter long whose tail is at z = `from`, UV.y 0 at the nose.
static func _strip(from: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
		st.set_uv(Vector2(v.x * 0.5 + 0.5, v.y))
		st.add_vertex(Vector3(v.x, 0.0, from + 1.0 - v.y))
	var mesh := st.commit()
	mesh.custom_aabb = AABB(Vector3(-1, -1, from), Vector3(2, 2, 1))
	return mesh
