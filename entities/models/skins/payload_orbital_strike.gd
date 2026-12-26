extends "res://entities/models/payload.gd"
## Orbital Strike, a skin for Payload: a field spotter, a ring of satellites,
## and the cannon they were aiming. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/payload_orbital_strike.py). A pivot is empty in
## the forms that have no part for it.

var _sats: Node3D  ## Form 2: the ring of satellites round her shoulders. Turns about its own Y.
var _cannon: Node3D  ## Form 3: the orbital cannon over her head, muzzle to +Z. Tips about X.
var _coils: Node3D  ## Form 3: the cannon's sight ring at the muzzle. Turns about Z.
var _cape: Node3D  ## Forms 2 and 3: the cape, from the shoulders. Swings about X.
var _cape_low: Node3D  ## Its lower half.

const RING_TILT := Vector3(0.16, 0, -0.14)
const CANNON := Vector3(0, 1.27, -0.14)


func _build() -> void:
	super()
	_sats = pivot(Vector3(0, 0.60, -0.02), torso)
	_cannon = pivot(CANNON, torso)
	_coils = pivot(Vector3(0, 0, 0.40), _cannon)
	_cape = pivot(Vector3(0, 0.66, -0.15), torso)
	_cape_low = pivot(Vector3(0, -0.52, -0.16), _cape)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		_sats.rotation = RING_TILT
		return
	var lag := sin(gait_phase - 0.6) * move_blend
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	_sats.basis = Basis.from_euler(RING_TILT) * Basis(Vector3.UP, time * 0.5 + spell * 1.4)
	# The cannon stays level with the field and looks where she looks.
	var level := torso.basis.inverse()
	_cannon.basis = level * Basis(Vector3.UP, 0.10 * sin(time * 0.6)) * Basis(Vector3.RIGHT, 0.10 + 0.30 * spell - 0.10 * attack_kick)
	_cannon.position = CANNON + Vector3(0, 0.03 * sin(time * 1.2), -0.05 * attack_kick)
	_coils.rotation.z = time * 0.5 + 2.0 * spell
	_cape.rotation = Vector3(0.28 * move_blend + 0.04 * sin(time * 1.3) - 0.5 * torso.rotation.x, 0, 0.03 * lag)
	_cape_low.rotation = Vector3(0.16 * move_blend + 0.05 * sin(time * 1.3 - 0.9), 0, 0.05 * lag)
