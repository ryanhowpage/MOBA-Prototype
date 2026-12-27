extends "res://entities/models/torpor.gd"
## Queen Of Dreams (Flagship): Torpor. The same pivots in all three forms, for
## the animators. The four wings are the base model's `_wing_f` and `_wing_h`
## (0 left, 1 right), and the candle, the silver key and the moon she carries
## hang on its `_key`.

## The outer part of each wing; the wing bends softly between the two.
## rotation.y curls it back (left: positive), rotation.z lifts it (left: positive).
var _tip_f: Array[Node3D] = []
var _tip_h: Array[Node3D] = []
var _crown: Node3D  ## Between the antennae: a nightcap, then a small moon, then the crescent crown.
var _cap_tip: Node3D  ## The nightcap's tasseled end; the crown's hanging star in form 3.
var _train: Node3D  ## The silk train, at her waist: the ends of her blanket in form 1.
var _train_end: Node3D  ## Its lower half.
## Three stars on threads. rotation.x and rotation.z swing them.
var _stars: Array[Node3D] = []


func _build() -> void:
	super()
	for s in [1.0, -1.0]:
		_tip_f.append(pivot(Vector3(0.5 * s, 0.42, -0.06), _wing_f[_tip_f.size()]))
		_tip_h.append(pivot(Vector3(0.36 * s, -0.36, -0.05), _wing_h[_tip_h.size()]))
	_crown = pivot(Vector3(0, 0.17, 0.0), head)
	_cap_tip = pivot(Vector3(0.0, 0.2, -0.07), _crown)
	_train = pivot(Vector3(0, 0.08, -0.12), torso)
	_train_end = pivot(Vector3(0, -0.45, -0.16), _train)
	for i in 3:
		_stars.append(pivot([Vector3(0.24, 0.42, 0.14), Vector3(-0.24, 0.42, 0.14), Vector3(0, 0.02, 0.18)][i], torso))
