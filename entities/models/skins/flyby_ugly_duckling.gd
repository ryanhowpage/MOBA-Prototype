extends "res://entities/models/flyby.gd"
## Ugly Duckling (Flagship): Flyby. The same pivots in all three forms, for the
## animators: small and fluffy in form 1, long and white in form 2, a swan's in
## form 3. Her wings start at the base model's `_wings` (0 right, 1 left;
## rotation.y sweeps them back, rotation.z lifts them), and the rings of reeds
## or water are its `_rings`.

## The second joint of wing i (elbow) and the third (wrist). rotation.z bends
## them up (left: positive), rotation.y folds them back (left: positive).
var _mids: Array[Node3D] = []
var _tips: Array[Node3D] = []
var _neck: Node3D  ## The feathers round her neck. A little scale makes them bristle.
var _train: Node3D  ## Tail feathers, at the small of her back. rotation.x lifts them (positive).
var _train_end: Node3D  ## The lower half of the train.
var _crown: Node3D  ## On her brow: a tuft of down, then a white crest, then the crown.


func _build() -> void:
	super()
	for s in [-1.0, 1.0]:
		var mid := pivot(Vector3(0.12 * s, 0.07, -0.035), _wings[_mids.size()])
		_mids.append(mid)
		_tips.append(pivot(Vector3(0.12 * s, 0.09, -0.035), mid))
	_neck = pivot(Vector3(0, 0.66, 0), torso)
	_train = pivot(Vector3(0, 0.1, -0.1), torso)
	_train_end = pivot(Vector3(0, -0.3, -0.13), _train)
	_crown = pivot(Vector3(0, 0.17, 0), head)
