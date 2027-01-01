extends "res://entities/models/hoo_ahn.gd"
## Say Cheese, an Orbit skin for Hoo-Ahn: a museum's folding camera on wooden
## tripod legs. It opens its own way: the front drops down like the bed of a
## plate camera, the two halves of its top fold out, and pleated bellows
## stretch between the box and the lens as the tubes run out.

const BELLOWS_AT := Vector3(0, 0, 0.52)
## How long the bellows are drawn: from there to the lens board, run out.
const BELLOWS := 1.44
## The edges the front and the top turn on (left side).
const BED := Vector3(0.30, 0.335, 0.665)
const TOP := Vector3(0.545, 0.93, 0.0)

var _bellows: Node3D


func _build() -> void:
	super()
	_bellows = pivot(BELLOWS_AT, _cradle)


func _fold(k: float) -> void:
	super(k)
	var bed := _stage(k, 0.05, 0.5)
	var top := _stage(k, 0.12, 0.6)
	_front_l.rotation = Vector3(1.36 * bed, 0, 0)
	_front_r.rotation = _front_l.rotation
	_side_l.rotation = Vector3(0, 0, -2.5 * top)
	_side_r.rotation = -_side_l.rotation
	# The halves part to let the lens through, and meet again below it.
	_front_l.position.x = 0.30 + 0.24 * sin(PI * bed)
	_front_r.position.x = -_front_l.position.x


func _pose(delta: float) -> void:
	super(delta)
	_follow()


func _death_pose(d: float) -> void:
	super(d)
	_follow()


func _follow() -> void:
	_bellows.scale.z = maxf(0.05, 1.0 - (2.0 * RUN - _tube_a.position.z - _tube_b.position.z) / BELLOWS)
	for s: float in [1.0, -1.0]:
		var side := Vector3(s, 1, 1)
		var front := _front_l if s > 0.0 else _front_r
		var x := front.position.x
		front.position = (BED - _mount.position) * side + front.basis * ((PLATE_AT - BED) * side)
		front.position.x = x
		var top := _side_l if s > 0.0 else _side_r
		top.position = TOP * side + top.basis * ((SIDE_AT - TOP) * side)
