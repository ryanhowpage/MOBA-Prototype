extends "res://entities/models/coupler.gd"
## Ghost Train, a skin for Coupler: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _bell: Node3D  ## The brass bell on the boiler, hung from its yoke. Rings on rotation.x.
var _funnel: Node3D  ## The smokestack, from its foot. Smoke comes from its mouth, 0.44 up.
var _wheels: Array[Node3D] = []  ## Spoked driving wheels at the hips, right and left. Turn on rotation.x.
var _door: Node3D  ## The smokebox door with the lamp, hinged at its left edge (+X). Opens on rotation.y, positive.
var _catcher: Node3D  ## The cowcatcher, hung from the front beam. Tips up on rotation.x, negative.


func _build() -> void:
	super()
	_bell = pivot(Vector3(0, 1.06, 0.19), torso)
	_funnel = pivot(Vector3(0, 0.89, 0.44), torso)
	for s in [-1.0, 1.0]:
		_wheels.append(pivot(Vector3(0.36 * s, 0.24, -0.06), torso))
	_door = pivot(Vector3(0.3, 0.55, 0.62), torso)
	_catcher = pivot(Vector3(0, 0.02, 0.36), hips)
