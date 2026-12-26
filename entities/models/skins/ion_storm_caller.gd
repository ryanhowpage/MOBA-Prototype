extends "res://entities/models/ion.gd"
## Ion in Storm Caller: a kite flyer, then a coat full of weather, then a cloud
## giant behind them. New joints for the animation (all of them are there in
## every form; "empty" means nothing hangs on it):
##   _coat_l, _coat_r          the coat's skirt, their left and right half, from the
##                             waist; _coat_l_low and _coat_r_low from the knee.
##   _kite                     the kite on their back; _tail[0..2] its tail, three
##                             joints from the root to the tip.
##   _key                      the key on its cord at the chest (it swings).
##   _reel                     the string reel at the right hip.
##   _rods                     the lightning rods round the hood (form 3; empty before).
##   _storm[0..5]              the storm clouds in the coat's hem, three on each
##                             lower half, front to back (form 2; hidden in 1 and 3).
##   _storm[6..7]              one more over each shoulder (forms 2 and 3).
##   _giant                    the giant's face behind them (form 3).
##   _giant_l, _giant_r        his two open hands (form 3): move them freely, the
##                             lightning between them follows.
## Clouds, face and hands are cards drawn by a shader; they turn to the camera by
## themselves, so only their place and scale matter.

const CLOUD := preload("res://visuals/skins/cloud.gdshader")
const SMALL := preload("res://visuals/skins/clouds/small.png")
const FACE := preload("res://visuals/skins/clouds/giant_face.png")
const HAND := preload("res://visuals/skins/clouds/giant_hand.png")

var _coat_l: Node3D
var _coat_r: Node3D
var _coat_l_low: Node3D
var _coat_r_low: Node3D
var _kite: Node3D
var _tail: Array[Node3D] = []
var _key: Node3D
var _reel: Node3D
var _rods: Node3D
var _storm: Array[Node3D] = []
var _giant: Node3D
var _giant_l: Node3D
var _giant_r: Node3D
var _storm_mats: Array[ShaderMaterial] = []
var _face_mat: ShaderMaterial


func _build() -> void:
	super()
	_coat_l = pivot(Vector3(0.06, 0.12, 0), hips)
	_coat_r = pivot(Vector3(-0.06, 0.12, 0), hips)
	_coat_l_low = pivot(Vector3(0.10, -0.40, -0.02), _coat_l)
	_coat_r_low = pivot(Vector3(-0.10, -0.40, -0.02), _coat_r)
	_kite = pivot(Vector3(0, 0.50, -0.24), torso)
	_tail.append(pivot(Vector3(0, -0.36, -0.03), _kite))
	_tail.append(pivot(Vector3(0.03, -0.20, -0.04), _tail[0]))
	_tail.append(pivot(Vector3(-0.03, -0.20, -0.02), _tail[1]))
	_key = pivot(Vector3(0, 0.50, 0.20), torso)
	_reel = pivot(Vector3(-0.23, 0.08, 0.04), hips)
	_rods = pivot(Vector3(0, 0.14, -0.05), head)
	for i in 8:
		var c: Node3D
		if i < 6:
			var s := 1.0 if i < 3 else -1.0
			var a: float = [0.6, 1.5, 2.5][i % 3]
			c = pivot(Vector3((0.36 * sin(a) - 0.16) * s, -0.19, 0.34 * cos(a) + 0.02), _coat_l_low if i < 3 else _coat_r_low)
		else:
			c = pivot(Vector3(0.27 if i == 6 else -0.27, 0.72, -0.10), torso)
		var mat := _cloud(SMALL, 0.48 if i < 6 else 0.36, c)
		mat.set_shader_parameter("tile", Vector4((i * 3 % 4) * 0.25, 0, 0.25, 1))
		mat.set_shader_parameter("seed", i * 2.11)
		mat.set_shader_parameter("flip", 1.0 if i % 2 else -1.0)
		_storm_mats.append(mat)
		_storm.append(c)
	_giant = pivot(Vector3(0, 1.24, 0.0), torso)
	_face_mat = _cloud(FACE, 1.5, _giant)
	_face_mat.set_shader_parameter("back", 0.42)
	_face_mat.set_shader_parameter("eyes", 1.0)
	_face_mat.set_shader_parameter("solid", 0.86)
	_giant_l = pivot(Vector3(0.72, 0.50, -0.05), torso)
	_giant_r = pivot(Vector3(-0.72, 0.50, -0.05), torso)
	for h in [_giant_l, _giant_r]:
		var mat := _cloud(HAND, 0.62, h)
		mat.set_shader_parameter("flip", -1.0 if h == _giant_l else 1.0)
		mat.set_shader_parameter("solid", 0.9)
		mat.set_shader_parameter("seed", 5.0 if h == _giant_l else 9.0)
	for n in [_giant, _giant_l, _giant_r]:
		var mat: ShaderMaterial = (n.get_child(0) as MeshInstance3D).material_override
		mat.set_shader_parameter("lit", Color("DCD4FA"))
		mat.set_shader_parameter("shade", Color("3B3180"))
		mat.set_shader_parameter("inner", Color("D9C8FF"))
		mat.set_shader_parameter("storm", 0.6)
		mat.set_shader_parameter("relief", 1.7)
	_on_form()


## A cloud card of `size` meters on `at`.
func _cloud(shape: Texture2D, size: float, at: Node3D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = CLOUD
	mat.set_shader_parameter("shape", shape)
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mi := part(quad, mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, at)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mat


func _on_form() -> void:
	for i in 8:
		_storm[i].visible = form == 2 or (form == 3 and i >= 6)
		_storm_mats[i].set_shader_parameter("lit", Color("8F96B4" if form == 2 else "DDD6F6"))
		_storm_mats[i].set_shader_parameter("shade", Color("2A2D48" if form == 2 else "554C8C"))
		_storm_mats[i].set_shader_parameter("inner", Color("D2BEFF"))
		_storm_mats[i].set_shader_parameter("storm", 0.8)
	for n in [_giant, _giant_l, _giant_r]:
		n.visible = form == 3


func _pose(delta: float) -> void:
	super(delta)
	var run := move_blend
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var top: Node3D = [_coat_l, _coat_r][i]
		var low: Node3D = [_coat_l_low, _coat_r_low][i]
		var beat := 0.05 * sin(gait_phase - 0.5 + i * PI) * run
		top.rotation = Vector3(0.10 * run + beat, 0, 0.03 * run * s + 0.012 * sin(time * 1.5 + i))
		low.rotation = Vector3(0.20 * run + 1.4 * beat, 0, 0.015 * sin(time * 1.5 - 0.9 + i))
	for i in 3:
		_tail[i].rotation = Vector3(0.25 * run, 0, (0.10 + 0.10 * run) * sin(time * (2.0 + 2.5 * run) - 0.9 * i))
	_key.rotation = Vector3(-torso.rotation.x, 0, 0.10 * sin(time * 1.9))
	_giant.position.y = 1.24 + 0.03 * sin(time * 0.9)
	_giant_l.position.y = 0.50 + 0.04 * sin(time * 1.1 + 0.6)
	_giant_r.position.y = 0.50 + 0.04 * sin(time * 1.1 + 2.4)
