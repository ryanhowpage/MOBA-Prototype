extends "res://entities/models/solstice.gd"
## Solstice in Longest Day: a priest at sunrise, a full eclipse and a sky split
## down the middle. Day is always her right side (-X), night her left (+X). New
## joints for the animation (all of them carry something in every form):
##   _sleeve_l, _sleeve_r           the long sleeves, from the elbow; they hang
##                                  down when an arm is raised.
##   _sleeve_l_low, _sleeve_r_low   their lower half.
##   _day_front, _day_back          the overrobe's four panels, on _robe: the two
##   _night_front, _night_back      halves can be folded over each other.
##   _disc                          behind her head: a half risen sun (form 1),
##                                  the eclipse (form 2), the wheel of day and
##                                  night (form 3). Turn it round Z.
##   _wheel                         the calendar round her waist; turn it round Y.
##   _tiles[0..11]                  its twelve tiles, January in front, each on
##                                  its own hinge at the top edge.
## The eclipse and the globe of sky are cards drawn by shaders; they turn to the
## camera by themselves, so only their place and scale matter.

const ECLIPSE := preload("res://visuals/skins/solstice_longest_day_eclipse.gdshader")
const GLOBE := preload("res://visuals/skins/solstice_longest_day_globe.gdshader")
const CLOTH := preload("res://visuals/skins/solstice_longest_day_cloth.gdshader")

var _sleeve_l: Node3D
var _sleeve_r: Node3D
var _sleeve_l_low: Node3D
var _sleeve_r_low: Node3D
var _day_front: Node3D
var _day_back: Node3D
var _night_front: Node3D
var _night_back: Node3D
var _disc: Node3D
var _wheel: Node3D
var _tiles: Array[Node3D] = []
var _eclipse: MeshInstance3D
var _globe: MeshInstance3D
var _eclipse_mat: ShaderMaterial
var _globe_mat: ShaderMaterial
var _sky_mat: ShaderMaterial  ## The sky woven into her clothes (form 3).


func _build() -> void:
	super()
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = CLOTH
	_sleeve_l = pivot(Vector3(0, -0.30, -0.02), arm_l)
	_sleeve_r = pivot(Vector3(0, -0.30, -0.02), arm_r)
	_sleeve_l_low = pivot(Vector3(0, -0.24, -0.07), _sleeve_l)
	_sleeve_r_low = pivot(Vector3(0, -0.24, -0.07), _sleeve_r)
	_day_front = pivot(Vector3(-0.09, 0.03, 0.11), _robe)
	_day_back = pivot(Vector3(-0.09, 0.03, -0.11), _robe)
	_night_front = pivot(Vector3(0.09, 0.03, 0.11), _robe)
	_night_back = pivot(Vector3(0.09, 0.03, -0.11), _robe)
	_disc = pivot(Vector3(0, 0.10, -0.17), head)
	_eclipse_mat = ShaderMaterial.new()
	_eclipse_mat.shader = ECLIPSE
	_eclipse = _card(_eclipse_mat, 1.5)
	_globe_mat = ShaderMaterial.new()
	_globe_mat.shader = GLOBE
	_globe = _card(_globe_mat, 1.5)
	_wheel = pivot(Vector3(0, -0.02, 0), hips)
	for i in 12:
		var a := TAU * i / 12.0
		var t := pivot(Vector3(0.40 * sin(a), 0.0, 0.40 * cos(a)), _wheel)
		_tiles.append(t)
	# A piece of cloth the mesh paints with the sky keeps its material here.
	var cloth := part(box(0.01, 0.01, 0.01), _sky_mat, Vector3(0, 0.4, 0), Vector3.ZERO, Vector3.ONE, torso)
	cloth.name = "SkyCloth"
	_on_form()


func _card(mat: ShaderMaterial, size: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mi := part(quad, mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _disc)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _on_form() -> void:
	_eclipse.visible = form == 2
	_globe.visible = form == 3


func _pose(delta: float) -> void:
	super(delta)
	var run := move_blend
	# The sleeves hang straight down, whatever the arm does.
	for i in 2:
		var arm: Node3D = [arm_l, arm_r][i]
		var top: Node3D = [_sleeve_l, _sleeve_r][i]
		var low: Node3D = [_sleeve_l_low, _sleeve_r_low][i]
		var hang := clampf(-0.55 * arm.rotation.x, -0.4, 1.0)
		top.rotation = Vector3(hang + 0.12 * run * sin(gait_phase + i * PI), 0, -0.3 * arm.rotation.z)
		low.rotation = Vector3(0.35 * hang + 0.05 * sin(time * 1.5 + i) + 0.12 * run, 0, 0)
	for i in 4:
		var p: Node3D = [_day_front, _night_front, _day_back, _night_back][i]
		var beat := sin(gait_phase + (i % 2) * PI) * run
		p.rotation = Vector3((-0.10 * maxf(beat, 0.0) if i < 2 else 0.10 * run + 0.05 * beat), 0, 0.01 * sin(time * 1.2 + i))
	if not dying:
		_wheel.rotation.y = fposmod(time * 0.16, TAU)
	for i in 12:
		_tiles[i].rotation = Vector3(0.10 * run + 0.03 * sin(time * 1.6 + i * 1.3), TAU * i / 12.0, 0)
	if form == 1:
		_disc.rotation.z = 0.0
	_sky_mat.set_shader_parameter("night_on", _night)
