extends "res://entities/models/klaxon.gd"
## Last Trumpet, a skin for Klaxon: a school bugler, a herald with six horns, a
## golden trumpet angel.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## first horn of each side is on Klaxon's own _horns, the lunch box and the
## herald's seal on _tags, the cap badge, plume or flame on _beacon.

var _horn_up: Array[Node3D] = []  ## Form 2 and 3: the horns that stand over the shoulders, right and left.
var _horn_out: Array[Node3D] = []  ## The horns that point out to the sides, right and left.
var _bells: Array[Node3D] = []  ## The front half of each horn, from its middle to the bell, a child of the horn: right and left of _horns, of _horn_up, of _horn_out. They droop on rotation.x and swell on scale.
var _wing_l: Node3D  ## Form 3: the left golden wing. Opens on rotation.y and rotation.z.
var _wing_r: Node3D  ## The right one.
var _sound: Array[Node3D] = []  ## Form 3: the rings of sound behind the head, small to big. They pulse on scale and turn on rotation.z.
var _robe_f: Node3D  ## Form 2 and 3: the tabard or robe in front, from the belt. Swings on rotation.x.
var _robe_b: Node3D  ## Form 2 and 3: the cape down the back, from the shoulders. Trails on rotation.x (plus is up and back).


func _build() -> void:
	super()
	for s in [-1.0, 1.0]:
		_horn_up.append(pivot(Vector3(0.30 * s, 0.78, -0.16), torso))
		_horn_out.append(pivot(Vector3(0.42 * s, 0.70, -0.14), torso))
	for h in [_horns[0], _horns[1], _horn_up[0], _horn_up[1], _horn_out[0], _horn_out[1]]:
		_bells.append(pivot(Vector3(0, 0.12, 0.10), h))
	_wing_l = pivot(Vector3(0.20, 0.58, -0.32), torso)
	_wing_r = pivot(Vector3(-0.20, 0.58, -0.32), torso)
	for i in 3:
		_sound.append(pivot(Vector3(0, 0.98, -0.30 - 0.03 * i), torso))
	_robe_f = pivot(Vector3(0, 0.02, 0.27), hips)
	_robe_b = pivot(Vector3(0, 0.68, -0.31), torso)
