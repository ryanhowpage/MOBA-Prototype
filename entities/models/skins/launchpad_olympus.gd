extends "res://entities/models/launchpad.gd"
## Olympus (Flagship), a skin for Launchpad: a hill altar that becomes a temple
## and then the home of the gods. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins). What was there already carries something new:
##   _deck       the altar, the ring, the lamps along its front and both jars
##   head        the little shrine with its doors
##   _tower_arm  the arm on the lamp post, and _pad the slab that hangs from it
##   _legs/_rods the upper and the lower drum of each stone leg

var _sun: Node3D  ## The sun disc over the tower, facing front. rotation.y turns it. Form 3 only: empty before.
## Front-left, front-right, back-left, back-right, as the legs, standing on the
## deck. Form 1: a standing stone each. Form 2: marble columns. Form 3: columns
## that hang 8 cm above the deck (position.y -0.08 sets them down).
var _columns: Array[Node3D] = []
var _bowl: Node3D  ## The clay lamp (form 1) or the bowl of fire on top of the post.
## The two doors of the shrine, hinged on the outer edge: rotation.y opens them,
## the left one with a negative turn, the right one with a positive turn.
var _temple_l: Node3D
var _temple_r: Node3D
var _laurel: Node3D  ## The branches on the front edge: olive, then bronze and gold laurel. rotation.x tips them.


func _build() -> void:
	super()
	_beacon_mat.albedo_color = Color(1.0, 0.72, 0.3)
	_beacon_mat.emission = Color(1.0, 0.62, 0.22)
	_sun = pivot(Vector3(-0.58, 1.32, -0.48), _deck)
	for spot: Vector3 in LEG_SPOTS:
		_columns.append(pivot(Vector3(signf(spot.x) * 0.7, 0.17, signf(spot.z) * 0.6), _deck))
	_bowl = pivot(Vector3(-0.58, 1.1, -0.48), _deck)
	_temple_l = pivot(Vector3(-0.062, 0.02, 0.112), head)
	_temple_r = pivot(Vector3(0.062, 0.02, 0.112), head)
	_laurel = pivot(Vector3(0, 0.1, 0.69), _deck)
