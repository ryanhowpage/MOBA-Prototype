extends "res://entities/models/capcom.gd"
## Mission Zero, a skin for Capcom: a desk operator, his whole control room, and
## a conductor of satellites. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/capcom_mission_zero.py). A pivot is empty in the
## forms that have no part for it.

var _tie: Node3D  ## Form 1: the tie, from its knot. Swings about X and Z.
var _desk_l: Node3D  ## Form 2: the console floating behind his left shoulder. Screen to +Z.
var _desk_r: Node3D  ## Form 2: the right one.
var _desk_b: Node3D  ## Form 2: the big screen behind his head.
var _cape: Node3D  ## Form 3: the planet map cape, from the shoulders. Swings about X.
var _cape_low: Node3D  ## Form 3: its lower half.
var _tails: Node3D  ## Forms 2 and 3: the coat's tails, from the back of the belt.
var _orbit_a: Node3D  ## Form 3: an orbit with two satellites. Turns about its own Y.
var _orbit_b: Node3D  ## Form 3: a second orbit, tilted the other way.

const TILT_A := Vector3(0.30, 0, 0.26)
const TILT_B := Vector3(-0.24, 0, -0.34)


func _build() -> void:
	super()
	_tie = pivot(Vector3(0, 0.645, 0.150), torso)
	_desk_l = pivot(Vector3(0.43, 0.60, -0.26), torso)
	_desk_r = pivot(Vector3(-0.43, 0.60, -0.26), torso)
	_desk_b = pivot(Vector3(0, 0.98, -0.36), torso)
	_cape = pivot(Vector3(0, 0.70, -0.16), torso)
	_cape_low = pivot(Vector3(0, -0.60, -0.14), _cape)
	_tails = pivot(Vector3(0, 0.12, -0.13), hips)
	_orbit_a = pivot(Vector3(0, 0.62, 0), torso)
	_orbit_b = pivot(Vector3(0, 0.62, 0), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		_orbit_a.rotation = TILT_A
		_orbit_b.rotation = TILT_B
		return
	var lag := sin(gait_phase - 0.6) * move_blend
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	_tie.rotation = Vector3(-0.16 * absf(lag) - 0.14 * spell, 0, 0.12 * lag)
	_desk_l.position = Vector3(0.43, 0.60 + 0.022 * sin(time * 1.3), -0.26)
	_desk_r.position = Vector3(-0.43, 0.60 + 0.022 * sin(time * 1.3 + 2.0), -0.26)
	_desk_b.position = Vector3(0, 0.98 + 0.018 * sin(time * 1.1 + 4.0), -0.36)
	_cape.rotation = Vector3(0.26 * move_blend + 0.04 * sin(time * 1.3) + 0.12 * spell - 0.5 * torso.rotation.x, 0, 0.03 * lag)
	_cape_low.rotation = Vector3(0.16 * move_blend + 0.05 * sin(time * 1.3 - 0.9), 0, 0.05 * lag)
	_tails.rotation = Vector3(0.24 * move_blend + 0.04 * sin(time * 1.5) + 0.12 * spell, 0, -0.05 * lag)
	_orbit_a.basis = Basis.from_euler(TILT_A) * Basis(Vector3.UP, time * 0.6 + spell * 1.2)
	_orbit_b.basis = Basis.from_euler(TILT_B) * Basis(Vector3.UP, -time * 0.45 - spell * 1.2)
