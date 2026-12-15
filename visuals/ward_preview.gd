class_name WardPreview
extends MeshInstance3D
## While the ward key is held, shows on the ground what a ward placed at the
## cursor would see: its sight radius cut by walls, blocks and rocks
## (SightBlockers.visibility_polygon), at the spot the ward would really land
## (pulled in to the item's place range). Presentation only; letting go
## places the ward (core/player_controller.gd).

var _champ = null
var _item: ItemData = null
var _cam = null
var _last := Vector2(INF, INF)
var _last_in := Vector4(INF, INF, INF, INF)
var _mat: StandardMaterial3D


func setup(champ, item: ItemData, cam) -> void:
	_champ = champ
	_item = item
	_cam = cam


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.vertex_color_use_as_albedo = true
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_update()


func _process(_delta: float) -> void:
	_update()


## Where the ward would land for a cursor at `p`.
func landing(p: Vector3) -> Vector2:
	var dest: Vector3 = _champ.ward_landing(p, _item)
	return Vector2(dest.x, dest.z)


func _update() -> void:
	if _champ == null or not is_instance_valid(_champ) or _cam == null:
		return
	# Same cursor and same Voyager spot: same landing, so skip the search.
	var m: Vector3 = _cam.mouse_ground_point()
	var gp: Vector3 = _champ.global_position
	var key := Vector4(m.x, m.z, gp.x, gp.z)
	if key.is_equal_approx(_last_in):
		return
	_last_in = key
	var o := landing(m)
	if o.distance_to(_last) < 0.15:
		return
	_last = o
	var r: float = _item.param("sight_radius", 9.0)
	var poly := SightBlockers.current().visibility_polygon(o, r, 64)
	var col := Color(_champ.team_color, 0.16)
	var edge := Color(_champ.team_color, 0.6)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := poly.size()
	for i in n:
		var a := poly[i] - o
		var b := poly[(i + 1) % n] - o
		for v in [Vector2.ZERO, a, b]:
			st.set_color(col)
			st.add_vertex(Vector3(v.x, 0.0, v.y))
		# A thin brighter band along the edge.
		var na := a.normalized() * 0.08
		var nb := b.normalized() * 0.08
		var q := [a - na, a + na, b + nb, b - nb]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_color(edge)
			st.add_vertex(Vector3(q[k].x, 0.0, q[k].y))
	mesh = st.commit()
	global_position = Vector3(o.x, 0.11, o.y)
