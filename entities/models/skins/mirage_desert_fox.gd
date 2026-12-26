extends "res://entities/models/mirage.gd"
## Desert Fox, a skin for Mirage: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _ear_l: Node3D  ## The fox mask's tall ears, at their roots.
var _ear_r: Node3D
var _tail: Node3D  ## The big tail, at the small of the back.
var _tail_mid: Node3D  ## Its bend.
var _tail_tip: Node3D  ## The bend back up.
var _tail_end: Node3D  ## The cream end.
var _skirt_top: Node3D  ## The skirt's three layers, on the robe's own pivot (_robe): rust, cream, turquoise.
var _skirt_mid: Node3D
var _skirt_low: Node3D
var _head_veil: Node3D  ## The short veil under the ears, down the back of the head.
var _veil: Node3D  ## The long turquoise veil down the back.


func _build() -> void:
	super()
	_ear_l = pivot(Vector3(0.095, 0.245, -0.02), head)
	_ear_r = pivot(Vector3(-0.095, 0.245, -0.02), head)
	_tail = pivot(Vector3(-0.02, 0.02, -0.17), hips)
	_tail_mid = pivot(Vector3(-0.24, -0.27, -0.3), _tail)
	_tail_tip = pivot(Vector3(-0.27, 0.16, -0.04), _tail_mid)
	_tail_end = pivot(Vector3(-0.1, 0.24, 0), _tail_tip)
	_skirt_top = pivot(Vector3(0, 0.1, 0), _robe)
	_skirt_mid = pivot(Vector3(0, -0.12, 0), _robe)
	_skirt_low = pivot(Vector3(0, -0.32, 0), _robe)
	_head_veil = pivot(Vector3(0, 0.12, -0.12), head)
	_veil = pivot(Vector3(0, 0.7, -0.15), torso)
