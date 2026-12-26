extends "res://entities/models/drogue.gd"
## Falling Star (Flagship), a skin for Drogue: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The pod's two door halves, hinged at the shoulder blades. In the first form
## they close round him, in the second and third they are his wings.
## rotation.y folds one back (left: positive, right: negative), rotation.z
## lifts it (left: positive).
var _wing_l: Node3D
var _wing_r: Node3D
## The wings' outer halves, at the wrist: the same turns.
var _tip_l: Node3D
var _tip_r: Node3D
var _crown: Node3D  ## Meteor Knight: the ring of embers over the helm. rotation.y turns it.
var _tabard: Node3D  ## The plates and cloth that hang behind his hips. rotation.x lifts them (positive).


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.12, 0.60, -0.17), torso)
	_wing_r = pivot(Vector3(-0.12, 0.60, -0.17), torso)
	_tip_l = pivot(Vector3(0.36, 0.20, -0.04), _wing_l)
	_tip_r = pivot(Vector3(-0.36, 0.20, -0.04), _wing_r)
	_crown = pivot(Vector3(0, 0.20, -0.03), head)
	_tabard = pivot(Vector3(0, 0.06, -0.14), hips)
