extends "res://entities/models/cordon.gd"
## Castle Gate, a skin for Cordon: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _gate: Node3D  ## The barred gate, hanging from the top of the shield.
var _flag: Node3D  ## The little flag, at the foot of its pole.


func _build() -> void:
	super()
	_gate = pivot(Vector3(0.055, 0.7, 0.08), _shield)
	_flag = pivot(Vector3(0, 0.42, -0.05), head)
