extends "res://entities/models/strafe.gd"
## Quick Draw, a skin for Strafe: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The wide hat.
var _poncho: Node3D  ## The striped poncho.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.12, 0), head)
	_poncho = pivot(Vector3(0, 0.55, 0), torso)
