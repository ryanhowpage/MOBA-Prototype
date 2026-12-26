extends "res://entities/models/drone_druid.gd"
## Clockwork Swarm, a skin for the Drone Druid: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _key: Node3D  ## The winding key on his back. Turns on rotation.z.
var _perch: Node3D  ## The big beetle asleep on his hood, legs and all.
var _perch_key: Node3D  ## Its key. Turns on rotation.y.
var _gear_big: Node3D  ## The great wheel at the head of the staff, its hub in the brood's color. Turns on rotation.z.
var _gear_small: Node3D  ## The wheel it drives, 18 teeth to 11. Turns the other way.
var _mantle: Node3D  ## The brass wheel round his shoulders. Turns on rotation.y.


func _build() -> void:
	super()
	_key = pivot(Vector3(0, 0.34, -0.34), torso)
	_perch = pivot(Vector3(0, 0.31, -0.03), head)
	_perch_key = pivot(Vector3(0, 0.085, -0.03), _perch)
	_gear_big = pivot(Vector3(0.05, 1.28, 0), _staff)
	_gear_small = pivot(Vector3(-0.21, 1.115, 0), _staff)
	_mantle = pivot(Vector3(0, 0.66, -0.01), torso)
