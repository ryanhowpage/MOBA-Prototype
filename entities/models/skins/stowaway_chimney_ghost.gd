extends "res://entities/models/stowaway.gd"
## Chimney Ghost, a skin for Stowaway: a sweep who never came down.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## Her stovepipe hat, turning where it sits on the glass.
var _tail_l: Node3D  ## The left tail of her coat, from the waist down. Both hang on _tarp.
var _tail_r: Node3D  ## The right tail.
var _scarf: Array[Node3D] = []  ## The loose end of her scarf, two joints.
var _brush: Node3D  ## The chimney brush slung across her back, its pole along +Y.
var _lantern: Node3D  ## The storm lamp on her left hip, hanging from its ring.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.135, 0.0), head)
	_hat.rotation_degrees = Vector3(-17, 0, -6)
	_tail_l = pivot(Vector3.ZERO, _tarp)
	_tail_r = pivot(Vector3.ZERO, _tarp)
	_scarf.append(pivot(Vector3(0.05, 0.6, -0.15), torso))
	_scarf.append(pivot(Vector3(0.05, -0.17, -0.185), _scarf[0]))
	_brush = pivot(Vector3(-0.07, 0.36, -0.235), torso)
	_brush.rotation_degrees = Vector3(-6, 0, 28)
	_lantern = pivot(Vector3(0.215, 0.15, 0.05), torso)
