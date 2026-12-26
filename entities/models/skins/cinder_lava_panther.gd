extends "res://entities/models/cinder.gd"
## Lava Panther, a skin for Cinder: a cat of black glass, molten inside.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _ears: Array[Node3D] = []  ## Her ears, left then right: they turn and fold back.
var _ruff_l: Node3D  ## The glass splinters on her left shoulder: hackles, they rise.
var _ruff_r: Node3D  ## The same on her right shoulder.
var _tail: Array[Node3D] = []  ## Her tail, four joints from root to tip.


func _build() -> void:
	super()
	_ears.append(pivot(Vector3(0.094, 0.15, -0.035), head))
	_ears.append(pivot(Vector3(-0.094, 0.15, -0.035), head))
	_ruff_l = pivot(Vector3(0.17, 0.665, -0.01), torso)
	_ruff_r = pivot(Vector3(-0.17, 0.665, -0.01), torso)
	_tail.append(pivot(Vector3(0, 0.01, -0.11), hips))
	_tail.append(pivot(Vector3(0.07, -0.35, -0.22), _tail[0]))
	_tail.append(pivot(Vector3(0.09, -0.22, -0.05), _tail[1]))
	_tail.append(pivot(Vector3(0.13, -0.11, -0.06), _tail[2]))
