extends "res://entities/models/coupler.gd"
## Ghost Train, a skin for Coupler: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _bell: Node3D  ## The brass bell on the boiler, hung from its yoke. Rings on rotation.x.
var _funnel: Node3D  ## The smokestack, from its foot. Smoke comes from its mouth, 0.44 up.
var _wheels: Array[Node3D] = []  ## Spoked driving wheels at the hips, right and left. Turn on rotation.x.
var _door: Node3D  ## The smokebox door with the lamp, hinged at its left edge (+X). Opens on rotation.y, positive.
## Its lamp, in the middle of that door. The lens is `_lamp_mat`: dim that to put it out.
var _lamp: Node3D
## The cab's lit windows with their passengers: front, his left (+X), his right,
## back. There is only dark behind them, so scale one to nothing and it is out.
var _panes: Array[Node3D] = []
var _cab: Node3D  ## The whole cab, from the middle of its floor. The windows ride on it.
var _catcher: Node3D  ## The cowcatcher, hung from the front beam. Tips up on rotation.x, negative.


func _build() -> void:
	super()
	_bell = pivot(Vector3(0, 1.06, 0.19), torso)
	_funnel = pivot(Vector3(0, 0.89, 0.44), torso)
	for s in [-1.0, 1.0]:
		_wheels.append(pivot(Vector3(0.36 * s, 0.24, -0.06), torso))
	_door = pivot(Vector3(0.3, 0.55, 0.62), torso)
	_lamp = pivot(Vector3(-0.3, 0.085, 0.035), _door)
	_cab = pivot(Vector3(0, 0.3, -0.45), torso)
	for at in [Vector3(0, 0.715, 0.195), Vector3(0.435, 0.715, 0), Vector3(-0.435, 0.715, 0), Vector3(0, 0.715, -0.195)]:
		_panes.append(pivot(at, _cab))
	_catcher = pivot(Vector3(0, 0.02, 0.36), hips)
