extends "res://entities/models/vigil.gd"
## Grave Guard, a skin for Vigil. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/vigil_grave_guard.py) and rest at zero turn.
## The headstone hangs on Vigil's own _shield.

## Six candles on the ledge behind her shoulders, from her right to her left.
## Each stands on its pivot: scale y melts it, and its flame follows.
var _candles: Array[Node3D] = []
var _ivy: Array[Node3D] = []  ## Loose strands: left end of the ledge, right end, back of the helm. Turn x or z to swing them.
var _sword: Node3D  ## The stone sword, in the right fist; it leans 35 degrees forward of the arm.
var _cloak: Node3D  ## Turn x to blow it back (positive swings it out).


func _build() -> void:
	super()
	for a in [-88.0, -68.0, -50.0, 50.0, 68.0, 88.0]:
		_candles.append(pivot(Vector3(sin(deg_to_rad(a)) * 0.43, 0.77, -0.02 - cos(deg_to_rad(a)) * 0.215), torso))
	_ivy.append(pivot(Vector3(0.46, 0.7, 0.02), torso))
	_ivy.append(pivot(Vector3(-0.46, 0.7, 0.02), torso))
	_ivy.append(pivot(Vector3(0, 0.2, -0.185), head))
	_sword = pivot(Vector3(0, -0.02, 0), hand_r)
	_cloak = pivot(Vector3(0, 0.65, -0.21), torso)
