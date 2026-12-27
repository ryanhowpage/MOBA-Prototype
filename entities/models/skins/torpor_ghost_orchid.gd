extends "res://entities/models/torpor.gd"
## Ghost Orchid (Deep Space): Torpor. Pivots of the skin's own, for the
## animators. The four petals are the base model's `_wing_f` and `_wing_h`
## (0 left, 1 right), the tendrils its `_ant_l` and `_ant_r`, the dew drop its
## `_key`. The lower body is a root skirt in place of the abdomen (`_tail`).

## The outer part of each petal; the petal bends softly between the two.
## rotation.y curls it back (left: positive), rotation.z lifts it (left: positive).
var _tip_f: Array[Node3D] = []
var _tip_h: Array[Node3D] = []
var _skirt: Node3D  ## The skirt of hanging roots, at her waist. rotation.x swings it.


func _build() -> void:
	super()
	for s in [1.0, -1.0]:
		_tip_f.append(pivot(Vector3(0.5 * s, 0.42, -0.06), _wing_f[_tip_f.size()]))
		_tip_h.append(pivot(Vector3(0.36 * s, -0.36, -0.05), _wing_h[_tip_h.size()]))
	_skirt = pivot(Vector3(0, 0.1, 0), torso)
