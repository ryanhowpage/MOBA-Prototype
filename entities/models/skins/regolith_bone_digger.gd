extends "res://entities/models/regolith.gd"
## Bone Digger, a skin for Regolith: a dinosaur's bones on a mining rig.
## _lantern carries the big museum tag, _ore what is in the bin.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _skull: Node3D  ## The skull on its iron stand, turning at the neck.
var _jawbone: Node3D  ## The lower jaw, hinged at the back: + on X opens it.
var _ribs_l: Node3D  ## His left ribs, hinged on the backbone: + on Z opens them.
var _ribs_r: Node3D  ## His right ribs: - on Z opens them.
var _label: Node3D  ## The small tag hanging from his right horn.
var _tail_a: Node3D  ## The tail from the stern ...
var _tail_b: Node3D  ## ... and its thin half.


func _build() -> void:
	super()
	_skull = pivot(Vector3(0, 1.0, 0.03), _body)
	_jawbone = pivot(Vector3(0, 0.045, 0.03), _skull)
	_jawbone.rotation.x = 0.2
	_label = pivot(Vector3(-0.2, 0.5, 0.055), _skull)
	_ribs_l = pivot(Vector3(0, 0.98, -0.45), _body)
	_ribs_r = pivot(Vector3(0, 0.98, -0.45), _body)
	_tail_a = pivot(Vector3(0, 0.45, -0.55), _body)
	_tail_b = pivot(Vector3(0, 0.14, -0.94) - _tail_a.position, _tail_a)
