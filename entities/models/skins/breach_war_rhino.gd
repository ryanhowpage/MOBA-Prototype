extends "res://entities/models/breach.gd"
## War Rhino, a skin for Breach: a siege engine and the beast that pulled it.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _ears: Array[Node3D] = []  ## His ears, left then right: they turn and flick.
var _tower_l: Node3D  ## The castle tower on his left shoulder, turning at its foot: it can topple.
var _tower_r: Node3D  ## The same on his right shoulder.
var _banner_l: Node3D  ## The pennant on his left tower, hanging from its rod.
var _banner_r: Node3D  ## The same on his right tower.


func _build() -> void:
	super()
	_ears.append(pivot(Vector3(0.115, 0.185, -0.075), head))
	_ears.append(pivot(Vector3(-0.115, 0.185, -0.075), head))
	_tower_l = pivot(Vector3(0.49, 0.855, -0.01), torso)
	_tower_l.rotation_degrees.z = -7.0
	_tower_r = pivot(Vector3(-0.49, 0.855, -0.01), torso)
	_tower_r.rotation_degrees.z = 7.0
	_banner_l = pivot(Vector3(0, 0.235, 0.31), _tower_l)
	_banner_r = pivot(Vector3(0, 0.235, 0.31), _tower_r)
