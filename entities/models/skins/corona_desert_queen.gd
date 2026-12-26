extends "res://entities/models/corona.gd"
## Desert Queen, a skin for Corona: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _crown: Node3D  ## The tall headdress with its cobra, at the back of the brow band. In her death it falls off.
var _ribbon_l: Node3D  ## The two ribbons hanging from the headdress, behind the neck.
var _ribbon_r: Node3D
var _collar: Node3D  ## The broad beaded collar, at the neck.
var _cape_l: Node3D  ## The pleated linen cape, one piece of cloth: its left half, from the shoulder.
var _cape_r: Node3D  ## Its right half.
var _cape_l_low: Node3D  ## The lower part of each half, at the thighs.
var _cape_r_low: Node3D
var _apron: Node3D  ## The lapis panel down the front of the skirt.


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.07, -0.02), head)
	_ribbon_l = pivot(Vector3(0.035, 0.05, -0.17), _crown)
	_ribbon_r = pivot(Vector3(-0.035, 0.05, -0.17), _crown)
	_collar = pivot(Vector3(0, 0.78, 0), torso)
	_cape_l = pivot(Vector3(0.14, 0.72, -0.14), torso)
	_cape_r = pivot(Vector3(-0.14, 0.72, -0.14), torso)
	_cape_l_low = pivot(Vector3(0.06, -0.6, -0.14), _cape_l)
	_cape_r_low = pivot(Vector3(-0.06, -0.6, -0.14), _cape_r)
	_apron = pivot(Vector3(0, 0.08, 0.16), hips)
