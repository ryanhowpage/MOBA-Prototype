extends "res://entities/models/cadence.gd"
## Last Aria, a skin for Cadence: an opera singer, a black swan, a voice of light.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Her
## hair or veil hangs on Cadence's own _braid; the gown bends with her legs.

var _train: Node3D  ## The train of the gown, from the back of the waist. Trails on rotation.x, sways on rotation.y.
var _wing_l: Node3D  ## Form 2: the left swan wing, folded close. Opens on rotation.y and rotation.z.
var _wing_r: Node3D  ## The right one.
var _fan_l: Node3D  ## Form 3: the left half of the fan of organ pipes. Opens and shuts on rotation.z.
var _fan_r: Node3D  ## The right half.
var _ribbon_l: Node3D  ## The long sleeve, plume or ribbon of light behind the left shoulder.
var _ribbon_r: Node3D  ## The right one.
var _mask: Node3D  ## Form 2: the cracked mask over the visor. It can lift off.


func _build() -> void:
	super()
	_train = pivot(Vector3(0, 0.03, -0.13), hips)
	_wing_l = pivot(Vector3(0.10, 0.52, -0.12), torso)
	_wing_r = pivot(Vector3(-0.10, 0.52, -0.12), torso)
	_fan_l = pivot(Vector3(0.02, 0.36, -0.20), torso)
	_fan_r = pivot(Vector3(-0.02, 0.36, -0.20), torso)
	_ribbon_l = pivot(Vector3(0.15, 0.60, -0.08), torso)
	_ribbon_r = pivot(Vector3(-0.15, 0.60, -0.08), torso)
	_mask = pivot(Vector3(0, 0, 0.12), head)
