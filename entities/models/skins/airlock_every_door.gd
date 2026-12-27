extends "res://entities/models/airlock.gd"
## Every Door (Flagship), a skin for Airlock: pivots of its own, the same in
## every form. The mesh hangs on them
## (tools/voyager_meshes/skins/airlock_every_door.py). The keys are the two
## blades (`_blades`). `_ring` turns only the small doors (form 3), and
## `_panels` hold nothing.

## How far the big door stands open at rest in each form (radians).
const AJAR := [0.0, 0.0, 1.1, 1.3]

## The big door's frame on its back. It does not turn with `_ring`.
var _frame: Node3D
## The door leaf, hinged at its left (+X). rotation.y opens it backward, away
## from the body: 0 is shut, -1.9 all the way back. Form 3's leaf is two halves,
## and this is the left one.
var _leaf: Node3D
var _leaf_r: Node3D  ## Form 3's right half (rotation.y is positive to open); empty before.
var _flap: Node3D  ## The letter slot's flap on the leaf. rotation.x lifts it (negative is out).
var _ivy: Node3D  ## Loose ivy on the frame's upper corner (form 2; a gold garland in form 3). rotation.x and z sway it.
## The six small doors round the frame (form 3 only): each its own little
## leaf, hinged at its side. A negative rotation.y opens it.
var _small: Array[Node3D] = []


func _build() -> void:
	super()
	_frame = pivot(Vector3(0, 0.5, -0.17), torso)
	_leaf = pivot(Vector3(0.215, 0, -0.03), _frame)
	_leaf_r = pivot(Vector3(-0.215, 0, -0.03), _frame)
	_flap = pivot(Vector3(-0.215, 0.012, -0.022), _leaf)
	_ivy = pivot(Vector3(-0.22, 0.38, -0.05), _frame)
	for i in 6:
		var a := TAU * i / 6.0
		var hold := pivot(Vector3(sin(a), cos(a), 0.0) * 0.372, _ring)
		hold.rotation.z = -a
		_small.append(pivot(Vector3(0.042, 0, -0.024), hold))


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var open: float = AJAR[clampi(form, 1, 3)]
	_leaf.rotation.y = -open
	_leaf_r.rotation.y = open
