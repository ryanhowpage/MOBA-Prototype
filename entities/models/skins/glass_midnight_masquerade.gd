extends "res://entities/models/glass.gd"
## Midnight Masquerade, a skin for Glass: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The three-cornered hat and its feathers.
var _mask: Node3D  ## The gold half mask.
var _cape: Node3D  ## The cape.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.14, 0), head)
	_mask = pivot(Vector3(0, 0, 0.165), head)
	_cape = pivot(Vector3(0, 0.72, -0.24), torso)
