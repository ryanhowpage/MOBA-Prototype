extends "res://entities/models/cadence.gd"
## Last Aria, a skin for Cadence: an opera singer, a black swan, a voice of light.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Her
## hair or veil hangs on Cadence's own _braid; the gown bends with her legs.

## All forms unless noted. Forms change at levels 6 and 12.
var _train: Node3D  ## The train of the gown (feathers, light), from the back of the waist. Plus on rotation.x trails up and back.
var _train_mid: Node3D  ## Its middle, 0.36 down, a child of _train.
var _train_tip: Node3D  ## Its end, 0.70 down, a child of _train_mid.
var _wing_l: Node3D  ## Form 2: the left swan wing, folded close. Opens on rotation.y and rotation.z.
var _wing_r: Node3D  ## The right one.
var _fan_l: Node3D  ## Form 3: the left half of the fan of organ pipes. Opens and shuts on rotation.z.
var _fan_r: Node3D  ## The right half.
var _ribbon_l: Node3D  ## The long end of the stole (form 1) or the stave of music (form 3) behind the left shoulder. Empty in form 2.
var _ribbon_r: Node3D  ## The right one.
var _mask: Node3D  ## Form 2: the cracked mask over the visor. It can lift off.


func _build() -> void:
	super()
	_train = pivot(Vector3(0, 0.03, -0.13), hips)
	_train_mid = pivot(Vector3(0, -0.34, -0.12), _train)
	_train_tip = pivot(Vector3(0, -0.34, -0.07), _train_mid)
	_wing_l = pivot(Vector3(0.10, 0.52, -0.12), torso)
	_wing_r = pivot(Vector3(-0.10, 0.52, -0.12), torso)
	_fan_l = pivot(Vector3(0.02, 0.36, -0.20), torso)
	_fan_r = pivot(Vector3(-0.02, 0.36, -0.20), torso)
	_ribbon_l = pivot(Vector3(0.15, 0.60, -0.08), torso)
	_ribbon_r = pivot(Vector3(-0.15, 0.60, -0.08), torso)
	_mask = pivot(Vector3(0, 0, 0.12), head)
