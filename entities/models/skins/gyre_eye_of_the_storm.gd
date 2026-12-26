extends "res://entities/models/gyre.gd"
## Gyre in Eye Of The Storm: a shepherd of nine small clouds, until the ninth
## one opens. New joints for the animation:
##   _clouds[0..8]  the nine small clouds, three on each storm ring (they ride
##                  round with _ring_parts). Each cloud's bell hangs under it.
##                  In the third form the ninth is gone: it is the eye.
##   _cape          her cloak at the shoulders, _cape_low its lower half.
##   _skirts[0..2]  three skirts, top to bottom (one in the first form); turn
##                  them round Y for a swirl.
##   _crook         the shepherd's crook on her back; _bell hangs from its curl.
##   _crown         her hat (form 1), the turning wind cups (form 2, round Y) or
##                  the fan of lashes (form 3).
##   _lids[0..1]    the two lid plates over her shoulders, left and right (form 3).
##   _eye           the pale eye behind her (form 3; hidden before that, and a
##                  recall may show it): scale it to make it bigger, and call
##                  open_eye(0..1) to open or shut it.
## The clouds and the eye are cards drawn by shaders (visuals/skins); they turn
## to the camera by themselves, so only their place and scale matter.

const CLOUD := preload("res://visuals/skins/cloud.gdshader")
const SMALL := preload("res://visuals/skins/clouds/small.png")
const LIDS := preload("res://visuals/skins/clouds/eye_lids.png")
const EYE := preload("res://visuals/skins/gyre_eye_of_the_storm_eye.gdshader")
## Lit side, shaded side and lightning of the small clouds, by form.
const CLOUDS := [["FFFFFF", "A9C4E6", 0.0], ["A7B0C2", "39415A", 0.75], ["FFFFFF", "8FA6D6", 0.12]]

var _clouds: Array[Node3D] = []
var _cape: Node3D
var _cape_low: Node3D
var _skirts: Array[Node3D] = []
var _crook: Node3D
var _bell: Node3D
var _crown: Node3D
var _lids: Array[Node3D] = []
var _eye: Node3D
var _cloud_mats: Array[ShaderMaterial] = []
var _eye_mat: ShaderMaterial


func _build() -> void:
	super()
	_cape = pivot(Vector3(0, 0.70, -0.12), torso)
	_cape_low = pivot(Vector3(0, -0.42, -0.16), _cape)
	for y in [0.10, 0.04, -0.06]:
		_skirts.append(pivot(Vector3(0, y, 0), hips))
	_crook = pivot(Vector3(-0.13, 0.42, -0.24), torso)
	_bell = pivot(Vector3(-0.27, 0.70, 0.0), _crook)
	_crown = pivot(Vector3(0, 0.15, -0.02), head)
	for s in [1.0, -1.0]:
		_lids.append(pivot(Vector3(0.27 * s, 0.68, -0.02), torso))
	for i in 9:
		var a := TAU * float(i / 3) / 3.0 + (i % 3) * 0.7
		var r: float = [0.46, 0.53, 0.60][i % 3]
		var c := pivot(Vector3(sin(a) * r, 0.03, cos(a) * r), _ring_parts[i % 3])
		var mat := ShaderMaterial.new()
		mat.shader = CLOUD
		mat.set_shader_parameter("shape", SMALL)
		mat.set_shader_parameter("tile", Vector4((i * 3 % 4) * 0.25, 0, 0.25, 1))
		mat.set_shader_parameter("seed", i * 1.37)
		mat.set_shader_parameter("flip", 1.0 if i % 2 else -1.0)
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * (0.27 + 0.03 * (i % 3))
		_plain(part(quad, mat, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3.ONE, c))
		_cloud_mats.append(mat)
		_clouds.append(c)
	_eye = pivot(Vector3(0, 1.08, 0.0), torso)
	_eye_mat = ShaderMaterial.new()
	_eye_mat.shader = EYE
	_eye_mat.set_shader_parameter("lids", LIDS)
	var card := QuadMesh.new()
	card.size = Vector2(1.8, 1.35)
	_plain(part(card, _eye_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _eye))
	_eye.visible = false


func _plain(mi: MeshInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 0 shut (a line of cloud) .. 1 wide open.
func open_eye(much: float) -> void:
	_eye_mat.set_shader_parameter("open", much)


func _on_form() -> void:
	_eye.visible = form == 3
	_clouds[8].visible = form < 3
	for m in _cloud_mats:
		m.set_shader_parameter("lit", Color(CLOUDS[form - 1][0]))
		m.set_shader_parameter("shade", Color(CLOUDS[form - 1][1]))
		m.set_shader_parameter("storm", CLOUDS[form - 1][2])


func _pose(delta: float) -> void:
	super(delta)
	for i in 9:
		_clouds[i].position.y = 0.03 + 0.025 * sin(time * 1.3 + i * 2.1)
	if form == 2:
		_crown.rotation.y = fposmod(time * 2.4, TAU)
