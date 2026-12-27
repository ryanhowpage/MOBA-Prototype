extends "res://entities/models/rivet.gd"
## Thunderhead, a skin for Rivet: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _wing_l: Node3D  ## The helmet's left wing.
var _wing_r: Node3D  ## The right one.
var _beard: Node3D  ## The storm-cloud beard.
var _cape: Node3D  ## The cape.


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.21, 0.12, -0.04), head)
	_wing_r = pivot(Vector3(-0.21, 0.12, -0.04), head)
	_beard = pivot(Vector3(0, -0.12, 0.16), head)
	_cape = pivot(Vector3(0, 0.76, -0.32), torso)
