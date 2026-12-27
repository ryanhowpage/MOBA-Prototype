extends "res://entities/models/flyby.gd"
## Hummingbird (Deep Space): Flyby. Pivots of the skin's own, for the animators.
## Her wings are the base model's `_wings` (0 right, 1 left; rotation.y sweeps
## them back, rotation.z lifts them) and the vine loops its `_rings`.

## The outer half of wing i, from the wrist. rotation.z bends the tip up
## (left: positive), rotation.y folds it back (left: positive).
var _tips: Array[Node3D] = []
var _tail: Node3D  ## The tail fan, at the small of her back. rotation.x lifts it (positive).
## Its five feathers, from her right to her left. rotation.z opens the fan.
var _fan: Array[Node3D] = []
var _throat: Node3D  ## The shimmering throat patch. A little scale makes it flash.


func _build() -> void:
	super()
	for s in [-1.0, 1.0]:
		_tips.append(pivot(Vector3(0.17 * s, 0.12, -0.05), _wings[_tips.size()]))
	_tail = pivot(Vector3(0, 0.1, -0.1), torso)
	for i in 5:
		_fan.append(pivot(Vector3(0.022 * (i - 2), 0, -0.004 * absi(i - 2)), _tail))
	_throat = pivot(Vector3(0, 0.66, 0.08), torso)
