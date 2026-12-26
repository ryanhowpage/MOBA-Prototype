extends "res://entities/models/kessler.gd"
## Shattered Moon, a skin for Kessler. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/kessler_shattered_moon.py) and rest at zero turn.
## Her seven stones hang on Kessler's own _scraps, the chips between on _ring.

var _halo: Node3D  ## The whole crescent behind her head: turn z to roll it.
var _moon: Array[Node3D] = []  ## Its two halves, each round the place where it cracked.
var _cape: Node3D  ## The night cloak: turn x to blow it back (positive swings it out).


func _build() -> void:
	super()
	_halo = pivot(Vector3(0, 0.72, -0.26), torso)
	for i in 2:
		_moon.append(pivot(Vector3(-0.36, -0.26, 0), _halo))
	_cape = pivot(Vector3(0, 0.61, -0.16), torso)
