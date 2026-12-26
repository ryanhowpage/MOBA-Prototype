extends "res://entities/models/oort.gd"
## Mammoth, a skin for Oort. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/oort_mammoth.py) and rest at zero turn.

var _trunk: Array[Node3D] = []  ## Root, middle and tip; each hangs on the one before. Turn x to curl it.
var _ear_l: Node3D
var _ear_r: Node3D
## The long hair from the belt to the shins, left and right half: turn x to
## swing it to the front or back, z to the sides.
var _wool_l: Node3D
var _wool_r: Node3D
var _shield: Node3D  ## The painted hide on the right forearm.


func _build() -> void:
	super()
	var at := head
	for p in [Vector3(0, 0.02, 0.26), Vector3(0, -0.25, 0.1), Vector3(0, -0.24, 0.01)]:
		at = pivot(p, at)
		_trunk.append(at)
	_ear_l = pivot(Vector3(0.21, 0.1, -0.02), head)
	_ear_r = pivot(Vector3(-0.21, 0.1, -0.02), head)
	_wool_l = pivot(Vector3(0.2, 0.06, 0), hips)
	_wool_r = pivot(Vector3(-0.2, 0.06, 0), hips)
	_shield = pivot(Vector3.ZERO, hand_r)
