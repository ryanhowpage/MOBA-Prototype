extends "res://entities/models/vela.gd"
## Silk Road, a skin for Vela: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _plume: Node3D  ## The feather on the front of the turban, at its brooch.
var _scarf: Node3D  ## The turban's long tail, down the back.
var _coat_l: Node3D  ## The two front skirts of the open coat, at the sash.
var _coat_r: Node3D
var _coat_back: Node3D  ## The coat's back skirt.
var _sail_tips: Array[Node3D] = []  ## The outer half of each silk sail, on _sails: right, then left. Turn on z to fold it.
var _bells: Node3D  ## The string of camel bells across the hips.
var _carpet: Node3D  ## The rolled carpet across the small of the back.


func _build() -> void:
	super()
	_plume = pivot(Vector3(0, 0.17, 0.17), head)
	_scarf = pivot(Vector3(0.03, 0.08, -0.17), head)
	_coat_l = pivot(Vector3(0.1, 0.08, 0.02), hips)
	_coat_r = pivot(Vector3(-0.1, 0.08, 0.02), hips)
	_coat_back = pivot(Vector3(0, 0.08, -0.13), hips)
	for i in _sails.size():
		_sail_tips.append(pivot(Vector3(-0.24 if i == 0 else 0.24, 0.24, 0), _sails[i]))
	_bells = pivot(Vector3(0, 0.05, 0.15), hips)
	_carpet = pivot(Vector3(0, 0.05, -0.2), hips)
