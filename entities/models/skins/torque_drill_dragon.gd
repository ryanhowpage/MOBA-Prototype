extends "res://entities/models/torque.gd"
## Drill Dragon, a skin for Torque: the rig is a stone dragon now, and what was
## his flywheel turns three drills. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins). Drills point along +Y and turn round it.

var _nose: Node3D  ## The drill on his snout.
var _tail: Array[Node3D] = []  ## His tail, four joints from root to tip.
var _tail_bit: Node3D  ## The drill at the end of the tail.
var _bit: Node3D  ## The drill on the end of his spanner.


func _build() -> void:
	super()
	_nose = pivot(Vector3(0, 0.13, 0.405), head)
	_nose.rotation_degrees.x = 38.0
	_tail.append(pivot(Vector3(0, 0.03, -0.17), hips))
	_tail.append(pivot(Vector3(0.04, -0.245, -0.31), _tail[0]))
	_tail.append(pivot(Vector3(0.06, -0.155, -0.16), _tail[1]))
	_tail.append(pivot(Vector3(0.1, -0.08, -0.17), _tail[2]))
	_tail_bit = pivot(Vector3(0.12, 0.03, -0.145), _tail[3])
	_tail_bit.basis = Basis(Quaternion(Vector3.UP, Vector3(0.62, 0.22, -0.75).normalized()))
	_bit = pivot(Vector3(0, 0.93, 0.25), _spanner)
	_bit.rotation_degrees.x = 15.0


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# The drills run off the same shaft: idling, faster with stored spin.
	_nose.basis = Basis(Vector3.RIGHT, deg_to_rad(38.0)) * Basis(Vector3.UP, _spin * 1.4)
	_bit.basis = Basis(Vector3.RIGHT, deg_to_rad(15.0)) * Basis(Vector3.UP, _spin)
	_tail_bit.basis = Basis(Quaternion(Vector3.UP, Vector3(0.62, 0.22, -0.75).normalized())) * Basis(Vector3.UP, -_spin * 1.2)
