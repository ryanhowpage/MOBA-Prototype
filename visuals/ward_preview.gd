class_name WardPreview
extends MeshInstance3D
## While the ward key is held, shows on the ground what a ward placed at the
## cursor would see: its sight radius cut by walls, blocks and rocks
## (SightBlockers.visibility_polygon), at the spot the ward would really land
## (pulled in to the item's place range). Presentation only; letting go
## places the ward (core/player_controller.gd).
##
## Lit Hull look (visuals/sight_cue.gd): a faint fill, a glow toward the
## dashed edge crawling along the outline, motes rising off it, and a small
## NpcCue marker with inward chevrons where the ward will stand.

var _champ = null
var _item: ItemData = null
var _cam = null
var _last := Vector2(INF, INF)
var _last_in := Vector4(INF, INF, INF, INF)
var _mat: ShaderMaterial
var _motes: CPUParticles3D


func setup(champ, item: ItemData, cam) -> void:
	_champ = champ
	_item = item
	_cam = cam


func _ready() -> void:
	var tc: Color = _champ.team_color if _champ != null and is_instance_valid(_champ) else DarkRelay.SIGNAL
	_mat = SightCue.material(Color(tc, 0.85), 0.1, 0.26)
	material_override = _mat
	NpcCue.marker(self, 0.45, Color(tc, 0.9), 0, 0.02, 0.2)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_update()


func _process(_delta: float) -> void:
	_update()


## Where the ward would land for a cursor at `p`.
func landing(p: Vector3) -> Vector2:
	var reach: float = _item.param("place_range", 6.0)
	var here := Vector2(_champ.global_position.x, _champ.global_position.z)
	var dest := Vector2(p.x, p.z)
	if here.distance_to(dest) > reach:
		dest = here + (dest - here).normalized() * reach
	return dest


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
	mesh = SightCue.mesh(poly, o, true)
	_motes = SightCue.edge_motes(self, poly, o, _champ.team_color, 10, _motes)
	global_position = Vector3(o.x, 0.11, o.y)
