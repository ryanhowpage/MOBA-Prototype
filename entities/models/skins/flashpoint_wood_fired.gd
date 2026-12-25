extends "res://entities/models/flashpoint.gd"
## Wood-Fired, a skin for Flashpoint: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The tall white hat.
var _peel: Node3D  ## The wooden peel and its pizza.
var _apron: Node3D  ## The checkered apron.
var _door: Node3D  ## The oven door, hinged on its right edge.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.2, 0), head)
	_peel = pivot(Vector3(0, 0, 0.1), hand_r)
	_apron = pivot(Vector3(0, 0.05, 0.36), hips)
	_door = pivot(Vector3(-0.17, 0.27, 0.44), torso)
