extends "res://entities/models/chorus.gd"
## Cathedral, a skin for Chorus: a small pipe organ, an organ with stained
## glass wings, a floating cathedral front.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## three clusters round the light at the top are Chorus's own _petals.

var _wing_l: Node3D  ## Form 2: the left stained glass wing. Form 3: the aisle windows behind the left tower. Hinged at the case, empty in form 1. Opens on rotation.y.
var _wing_r: Node3D  ## The right one.
var _rose: Node3D  ## Form 2 and 3: the round window over the heart (empty in form 1). Turns on rotation.z.
var _pipes: Array[Node3D] = []  ## Five groups of pipes, the biggest (lowest note) in the middle first, then left, right, far left, far right. They hop on position.y and can sink 0.3.
var _bellows: Node3D  ## The bellows under the case (form 3: the rock under the church). They breathe on scale.y (from the top down).
var _door_l: Node3D  ## Form 3: the left leaf of the door. Opens on rotation.y (minus is out).
var _door_r: Node3D  ## The right leaf (plus is out).
var _pedals: Array[Node3D] = []  ## Form 1 and 2: the foot pedals, left to right. They press on rotation.x.


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.19, 0.62, -0.07), _mast)
	_wing_r = pivot(Vector3(-0.19, 0.62, -0.07), _mast)
	_rose = pivot(Vector3(0, 0.92, 0.17), _mast)
	for at in [Vector3(0, 0.60, 0.02), Vector3(0.13, 0.60, 0.02), Vector3(-0.13, 0.60, 0.02), Vector3(0.24, 0.60, 0), Vector3(-0.24, 0.60, 0)]:
		_pipes.append(pivot(at, _mast))
	_bellows = pivot(Vector3(0, -0.02, 0), _mast)
	_door_l = pivot(Vector3(0.095, 0.28, 0.215), _mast)
	_door_r = pivot(Vector3(-0.095, 0.28, 0.215), _mast)
	for i in 5:
		_pedals.append(pivot(Vector3(0.14 - 0.07 * i, 0.10, 0.17), _mast))
