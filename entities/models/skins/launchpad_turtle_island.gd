extends "res://entities/models/launchpad.gd"
## Turtle Island, a Deep Space skin for Launchpad: a great sea turtle with a
## beach on its back. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins). What was there already carries something new:
##   _deck       the shell with the beach, both coconuts, the palm's trunk and the lookout
##   head        the beach hut
##   _tower_arm  the driftwood boom, and _pad the woven raft that hangs from it
##   _legs/_rods the shoulder and the wrist of each flipper: the skin between
##               them stretches, so _jack() still walks it

var _neck: Node3D  ## The neck, where it leaves the shell. -Z pulls the head in (0.3 hides it).
var _face: Node3D  ## The turtle's head on the end of the neck. +X nods down.
var _lid_l: Node3D  ## Its left eyelid. rotation.x 0 is open, 1.35 is shut.
var _lid_r: Node3D  ## Its right eyelid, the same way.
## The four paddles in the order of the legs, each hinged at its wrist, 8 cm off
## the floor. rotation.z lifts the tip, rotation.y sweeps it.
var _paddles: Array[Node3D] = []
var _palm: Node3D  ## The palm's crown, on top of its trunk.
var _flag: Node3D  ## The lookout's flag, hinged on its pole (flies toward -X).
var _hammock: Node3D  ## The hammock at the back of the beach. rotation.x swings it.


func _build() -> void:
	super()
	_neck = pivot(Vector3(0, -0.02, 0.44), _deck)
	_face = pivot(Vector3(0, 0.17, 0.16), _neck)
	_lid_l = pivot(Vector3(0.1254, 0.0794, 0.224), _face)
	_lid_r = pivot(Vector3(-0.1254, 0.0794, 0.224), _face)
	for i in 4:
		_paddles.append(pivot(Vector3(0, -0.2, 0), _rods[i]))
	_palm = pivot(Vector3(-0.565, 1.2, -0.505), _deck)
	_flag = pivot(Vector3(-0.68, 1.16, -0.36), _deck)
	_hammock = pivot(Vector3(-0.1, 0.44, -0.545), _deck)
