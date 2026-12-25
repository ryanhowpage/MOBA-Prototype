extends "res://entities/models/quasar.gd"
## Spiral Arm, a skin for Quasar: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _galaxy: Node3D  ## The galaxy behind her shoulders.
var _crown: Node3D  ## The silver crown.
var _cape: Node3D  ## The cape.


func _build() -> void:
	super()
	_galaxy = pivot(Vector3(0, 0.72, -0.34), torso)
	_crown = pivot(Vector3(0, 0.14, 0), head)
	_cape = pivot(Vector3(0, 0.72, -0.24), torso)
