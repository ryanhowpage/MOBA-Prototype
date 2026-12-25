extends "res://entities/models/cordon.gd"
## Castle Gate, a skin for Cordon: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _gate: Node3D  ## The iron portcullis, hanging from the top of the arch. The oak door behind it stays on the shield.
var _flag: Node3D  ## The little flag and its pole, at the pole's foot on the helmet's tower.


func _build() -> void:
	super()
	_gate = pivot(Vector3(0, 0.62, 0.066), _shield)
	_flag = pivot(Vector3(0, 0.19, -0.05), head)
