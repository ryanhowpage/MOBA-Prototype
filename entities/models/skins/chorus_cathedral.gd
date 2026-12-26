extends "res://entities/models/chorus.gd"
## Cathedral, a skin for Chorus: a small pipe organ, an organ with stained
## glass wings, a floating cathedral front.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## three clusters round the light at the top are Chorus's own _petals.

var _wing_l: Node3D  ## Form 2 and 3: the left stained glass wing, hinged at the case. Opens on rotation.y.
var _wing_r: Node3D  ## The right one.
var _rose: Node3D  ## The round window over the heart. Turns on rotation.z.
var _pipes_l: Node3D  ## The pipes left of the middle. They hop on position.y as they speak.
var _pipes_r: Node3D  ## The right ones.
var _pipes_m: Node3D  ## The tall ones in the middle.
var _door_l: Node3D  ## Form 3: the left leaf of the door. Opens on rotation.y (minus is out).
var _door_r: Node3D  ## The right leaf (plus is out).
var _pedals: Array[Node3D] = []  ## The foot pedals, left to right. They press on rotation.x.


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.19, 0.62, -0.07), _mast)
	_wing_r = pivot(Vector3(-0.19, 0.62, -0.07), _mast)
	_rose = pivot(Vector3(0, 0.92, 0.17), _mast)
	_pipes_l = pivot(Vector3(0.17, 0.52, 0.06), _mast)
	_pipes_r = pivot(Vector3(-0.17, 0.52, 0.06), _mast)
	_pipes_m = pivot(Vector3(0, 0.52, 0.10), _mast)
	_door_l = pivot(Vector3(0.095, 0.28, 0.215), _mast)
	_door_r = pivot(Vector3(-0.095, 0.28, 0.215), _mast)
	for i in 5:
		_pedals.append(pivot(Vector3(0.14 - 0.07 * i, 0.10, 0.17), _mast))
