extends "res://entities/models/rover.gd"
## War Beetle, a skin for Q.U.I.N.N.: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## The head, the long horn and the plow it pushes with are on the Voyager's
## own `_blade`: every ram is the horn coming down.

## The wing cases, at their front hinges, right and left. They open on
## rotation.y (right: positive, left: negative) and lift on rotation.x.
var _shells: Array[Node3D] = []
## The clear flying wings folded flat under them, right and left. They swing out
## on rotation.y (right: positive, left: negative) and beat on rotation.z.
var _wings: Array[Node3D] = []
var _wing_tips: Array[Node3D] = []  ## Their outer halves, folded on the same axes.
var _feelers: Array[Node3D] = []  ## The clubbed antennae on the head, right and left.
var _jaws: Array[Node3D] = []  ## The mandibles, right and left. They pinch on rotation.y.


func _build() -> void:
	super()
	for s in [-1.0, 1.0]:
		_shells.append(pivot(Vector3(0.1 * s, 0.42, 0.24), _body))
		_wings.append(pivot(Vector3(0.12 * s, 0.4, 0.12), _body))
		_wing_tips.append(pivot(Vector3(0.05 * s, 0, -0.46), _wings[-1]))
		_feelers.append(pivot(Vector3(0.17 * s, 0.27, 0.1), _blade))
		_jaws.append(pivot(Vector3(0.13 * s, 0.04, 0.24), _blade))
