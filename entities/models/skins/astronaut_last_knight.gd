extends "res://entities/models/astronaut.gd"
## The Last Knight From Home, a skin for Astronaut: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _plume: Node3D  ## The red plume.
var _tabard: Node3D  ## The red cloth in front.
var _cape: Node3D  ## The cape.
var _shield: Node3D  ## The star shield.
var _sword: Node3D  ## The longsword, at its grip.


func _build() -> void:
	super()
	_plume = pivot(Vector3(0, 0.22, -0.02), head)
	_tabard = pivot(Vector3(0, 0.05, 0.22), hips)
	_cape = pivot(Vector3(0, 0.72, -0.24), torso)
	_shield = pivot(Vector3(0.1, 0.02, 0.16), hand_l)
	_sword = pivot(Vector3(-0.02, -0.05, 0.02), hand_r)
