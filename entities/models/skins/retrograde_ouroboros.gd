extends "res://entities/models/retrograde.gd"
## Ouroboros, a skin for Retrograde: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/retrograde_ouroboros.py). The great snake is
## the ring (`_halo`), the coil round the planet is `_band`.

## The great snake's lower jaw, at the top of the ring, biting its tail.
## rotation.x opens it (positive).
var _jaw: Node3D
var _tail_end: Node3D  ## The last piece of the snake's tail, in its mouth. position or rotation.z pulls it free.
## The coat tails below the default joint (`_tail_l`, `_tail_r`): the middle
## and the rattle at the end. rotation.x swings them back (positive).
var _tail_l2: Node3D
var _tail_l3: Node3D
var _tail_r2: Node3D
var _tail_r3: Node3D


func _build() -> void:
	super()
	_jaw = pivot(Vector3(-0.055, 0.408, 0.0), _halo)
	_tail_end = pivot(Vector3(0.13, 0.392, 0.0), _halo)
	_tail_l2 = pivot(Vector3(0.03, -0.24, -0.09), _tail_l)
	_tail_l3 = pivot(Vector3(0.03, -0.24, -0.07), _tail_l2)
	_tail_r2 = pivot(Vector3(-0.03, -0.24, -0.09), _tail_r)
	_tail_r3 = pivot(Vector3(-0.03, -0.24, -0.07), _tail_r2)
