extends "res://entities/models/bivouac.gd"
## Mountain Yak, a skin for Bivouac. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/bivouac_mountain_yak.py) and rest at zero turn.

var _ear_l: Node3D  ## Drooping ears: turn z to lift them, x to flick them.
var _ear_r: Node3D
var _flags: Node3D  ## Both poles and the string of flags, from the bedroll up.
## The long hair from the belt to the knees, front, back, left and right:
## turn x to swing it to the front or back, z to the sides.
var _wool_f: Node3D
var _wool_b: Node3D
var _wool_l: Node3D
var _wool_r: Node3D
var _bell: Node3D  ## Under the chin; turn x and z to ring it.
var _kettle: Node3D  ## Hangs from the left fist; its spout points forward (+Z).


func _build() -> void:
	super()
	_ear_l = pivot(Vector3(0.24, 0.16, 0.04), head)
	_ear_r = pivot(Vector3(-0.24, 0.16, 0.04), head)
	_flags = pivot(Vector3(0, 0.82, -0.4), torso)
	_wool_f = pivot(Vector3(0, 0.05, 0.25), hips)
	_wool_b = pivot(Vector3(0, 0.05, -0.25), hips)
	_wool_l = pivot(Vector3(0.3, 0.05, 0), hips)
	_wool_r = pivot(Vector3(-0.3, 0.05, 0), hips)
	_bell = pivot(Vector3(0, 0.665, 0.36), torso)
	_kettle = pivot(Vector3(0, -0.075, 0.01), hand_l)
