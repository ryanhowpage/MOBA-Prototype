extends "res://entities/models/orrery.gd"
## Grand Design, a skin for Orrery: a bench model, a cathedral's clockwork, and
## the solar system itself. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/orrery_grand_design.py). A pivot is empty in the
## forms that have no part for it.

var _wheel: Node3D  ## Forms 2 and 3: the second wheel behind her head; turns against _gear, about Z.
var _pendulum: Node3D  ## Form 2: the pendulum under the clock on her back. Swings about Z.
var _belt: Node3D  ## Form 3: the asteroid belt round her hips. Turns about Y.
var _train: Node3D  ## Form 3: the night sky she trails. Swings about X.
var _train_low: Node3D  ## Its lower half.


func _build() -> void:
	super()
	_wheel = pivot(Vector3(0, 0.06, -0.20), head)
	_pendulum = pivot(Vector3(0, 0.36, -0.20), torso)
	_belt = pivot(Vector3(0, 0.02, 0), hips)
	_train = pivot(Vector3(0, 0.62, -0.13), torso)
	_train_low = pivot(Vector3(0, -0.55, -0.14), _train)


func _pose(delta: float) -> void:
	super(delta)
	if dying or time <= 0.0:
		return
	var lag := sin(gait_phase - 0.6) * move_blend
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	_wheel.rotation = Vector3(_gear.rotation.x, 0, -_gear.rotation.z * 0.6)
	_pendulum.rotation.z = 0.30 * sin(time * 2.2)
	_belt.rotation = Vector3(0.16 + 0.03 * sin(time * 0.8), -time * 0.35 - spell, -0.10)
	_train.rotation = Vector3(0.24 * move_blend + 0.04 * sin(time * 1.3) - 0.5 * torso.rotation.x, 0, 0.03 * lag)
	_train_low.rotation = Vector3(0.16 * move_blend + 0.05 * sin(time * 1.3 - 0.9), 0, 0.05 * lag)
