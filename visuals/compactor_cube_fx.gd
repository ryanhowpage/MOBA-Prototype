class_name CompactorCubeFx
extends Node3D
## Compactor's pressed cube: the one that flies (Scrap Cube) and the one that
## waits on the ground to be eaten, with a ring that runs down as it does.

const WIDE := 0.62
const RUST := Color("9A4E2C")
const SLATE := Color("5E7C8C")
const BONE := Color("C9C3AE")
const STEEL := Color("8F9498")
const PAINT := Color("BDB024")
const IRON := Color("2F322C")

static var _mesh: ArrayMesh
static var _mat: StandardMaterial3D
## The Compactor it belongs to, for the skin it is drawn in.
var by
var _cube: Node3D
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial


## The cube, WIDE across, centered on the origin. Each face is pressed out of
## odd bits of scrap, and two steel straps hold it together.
static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := WIDE * 0.5
	_box(st, Transform3D.IDENTITY, Vector3.ONE * (WIDE - 0.05), IRON)
	var colors := [RUST, SLATE, BONE, STEEL, PAINT, RUST.darkened(0.25), STEEL.darkened(0.3)]
	var n := 0
	for face: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI / 2.0), Basis(Vector3.UP, PI), Basis(Vector3.UP, -PI / 2.0), Basis(Vector3.RIGHT, PI / 2.0), Basis(Vector3.RIGHT, -PI / 2.0)]:
		# Rows of bits whose widths add up to the whole face.
		var y := -h + 0.03
		for row in 3:
			var tall := (WIDE - 0.06) / 3.0
			var cut := (WIDE - 0.06) * (0.3 + 0.4 * RiseFx.odd(n * 3 + 1))
			var x := -h + 0.03
			for wide: float in [cut, WIDE - 0.06 - cut]:
				var deep := 0.03 + 0.05 * RiseFx.odd(n * 5 + 2)
				var at := Vector3(x + wide * 0.5, y + tall * 0.5, h - 0.03)
				var turn := Basis(Vector3.BACK, 0.1 * (RiseFx.odd(n * 7) - 0.5))
				_box(st, Transform3D(face * turn, face * at), Vector3(wide - 0.018, tall - 0.018, deep), colors[(n * 5 + row) % colors.size()])
				x += wide
				n += 1
			y += tall
	for turn: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI / 2.0)]:
		for s in [-1.0, 1.0]:
			_box(st, Transform3D(turn, turn * Vector3(0, 0, s * (h + 0.03))), Vector3(0.07, WIDE + 0.12, 0.02), STEEL.lightened(0.35))
			_box(st, Transform3D(turn, turn * Vector3(0, s * (h + 0.03), 0)), Vector3(0.07, 0.02, WIDE + 0.12), STEEL.lightened(0.35))
	_mesh = st.commit()
	return _mesh


static func _box(st: SurfaceTool, at: Transform3D, size: Vector3, col: Color) -> void:
	var h := size * 0.5
	for f: Array in [[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP], [Vector3.UP, Vector3.BACK], [Vector3.DOWN, Vector3.BACK], [Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP]]:
		var out: Vector3 = f[0]
		var up: Vector3 = f[1]
		var side := up.cross(out)
		var c := [(out + side + up) * h, (out - side + up) * h, (out - side - up) * h, (out + side - up) * h]
		st.set_color(col)
		st.set_normal((at.basis * out).normalized())
		for i in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(at * c[i])


static func material() -> StandardMaterial3D:
	if _mat == null:
		_mat = DarkRelay.hull_mat(Color.WHITE)
		_mat.vertex_color_use_as_albedo = true
	return _mat


static func piece() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.material_override = material()
	return mi


func _ready() -> void:
	var rec := FxCatalog.recipe("compactor:Q", "", by)
	_cube = FxKit.for_rec(rec).model("cube", Color.WHITE, rec)
	add_child(_cube)
	_ring = MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(2, 2)
	_ring.mesh = quad
	_ring_mat = CompactorHoldFx.dial(rec.accent)
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.05
	add_child(_ring)


## `age` seconds after it landed, with `left` to go. `reach` is how close its
## owner has to come.
func show_at(age: float, left: float, team: int, reach: float) -> void:
	# Two bounces, then it lies still, and it crumbles at the end.
	var u := clampf(age / 0.5, 0.0, 1.0)
	var hop := 0.75 * maxf(0.0, 1.0 - u * 1.6) + 0.3 * sin(PI * clampf((u - 0.55) / 0.45, 0.0, 1.0))
	var fade := clampf(left / 0.35, 0.0, 1.0)
	_cube.position.y = WIDE * 0.5 + hop
	_cube.rotation = Vector3(-7.0 * (1.0 - u), 0.6, 0.0)
	_cube.scale = Vector3.ONE * maxf(fade, 0.01)
	_ring.visible = u >= 1.0
	_ring.scale = Vector3(reach + 0.15, 1.0, reach + 0.15)
	_ring_mat.set_shader_parameter("fill", clampf(left / maxf(age + left - 0.5, 0.1), 0.0, 1.0))
	_ring_mat.set_shader_parameter("back", Game.team_color(team))
