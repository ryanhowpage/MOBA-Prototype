extends "res://entities/models/compactor.gd"
## Mimic, a Deep Space skin for Compactor: a treasure chest that eats people.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). What
## was there already carries something new:
##   torso           the chest, with the lower teeth along its front edge
##   _door_l/_door_r the two oak halves of its front, open as before
##   _cube           the heap of coins under the lid (it may still bob and dip)
##   _ram            the coin-studded plate, _warn the one coin that spins on the corner
##   _can            the ring of keys at its back
##   head            only holds _eyes: nothing else is on it
## The tongue hangs out over the doors: swing it up or to a side before they
## open wider than 0.3.

var _lid: Node3D  ## The barrel lid, hinged at the back edge. rotation.x 0 is ajar, 0.30 shuts it, -1.2 throws it open.
var _jaw: Node3D  ## The lower lip with its teeth. +Z pushes it out, rotation.x tips it.
var _eyes: Node3D  ## Both eyes in the dark under the lid. scale.y toward 0 shuts them.
## The tongue in four joints, each hung on the one before: root, lip, bend, tip.
## rotation.x lifts (-) or curls under (+), rotation.y swings it aside.
var _tongue: Array[Node3D] = []
var _lock: Node3D  ## The padlock, hanging open from its hasp on the lid's front.


func _build() -> void:
	super()
	_lamp_mat.albedo_color = Color(1.0, 0.72, 0.08)
	_lamp_mat.emission = Color(1.0, 0.66, 0.05)
	_bay_mat.albedo_color = Color(1.0, 0.76, 0.3)
	_bay_mat.emission = Color(1.0, 0.72, 0.25)
	_lid = pivot(Vector3(0, 1.03, -0.4), torso)
	_jaw = pivot(Vector3(0, 0.98, 0.37), torso)
	_eyes = pivot(Vector3(0, 0.02, -0.12), head)
	_tongue.append(pivot(Vector3(0, 1.06, 0.1), torso))
	_tongue.append(pivot(Vector3(0, 0.06, 0.3), _tongue[0]))
	_tongue.append(pivot(Vector3(0, -0.08, 0.19), _tongue[1]))
	_tongue.append(pivot(Vector3(0, -0.18, 0.05), _tongue[2]))
	_lock = pivot(Vector3(0.0, 0.03, 0.84), _lid)
