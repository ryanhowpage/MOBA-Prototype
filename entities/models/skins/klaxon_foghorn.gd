extends "res://entities/models/klaxon.gd"
## Foghorn, a skin for Klaxon: a diver's helmet, two bells and a lighthouse.
## _horns carry the bells, _beacon the turning lamp, _tags a glass float in its
## net, _mast a ship's bell and _sock the bell's clapper.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _collar: Node3D  ## The brass collar round his neck, in torso's own space: tilts and rattles.
var _kelp_l: Node3D  ## Kelp hanging in front from the collar, his left ...
var _kelp_r: Node3D  ## ... and his right.
var _kelp_b: Node3D  ## Kelp down his back.


func _build() -> void:
	super()
	_collar = pivot(Vector3.ZERO, torso)
	_kelp_l = pivot(Vector3(0.26, 0.77, 0.27), torso)
	_kelp_r = pivot(Vector3(-0.24, 0.77, 0.28), torso)
	_kelp_b = pivot(Vector3(0.05, 0.77, -0.28), torso)
