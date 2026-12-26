extends "res://entities/models/redshift.gd"
## Neon Ronin, a skin for Redshift: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/redshift_neon_ronin.py).

var _hat: Node3D  ## The straw hat, at the crown of the helmet. At death it falls off.
## The plated shoulder guards, at the shoulders and moving with the arms.
## rotation.z lifts one off the arm (left: positive, right: negative).
var _sode_l: Node3D
var _sode_r: Node3D
## The empty sheath at her left hip, its mouth toward the front.
var _sheath: Node3D
var _cords: Node3D  ## The tassels that hang from the hat, at its crown.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.13, -0.01), head)
	_cords = pivot(Vector3(0, 0.13, -0.01), head)
	_sode_l = pivot(Vector3(0.05, 0.07, 0), arm_l)
	_sode_r = pivot(Vector3(-0.05, 0.07, 0), arm_r)
	_sheath = pivot(Vector3(0.18, 0.12, 0.02), hips)


func _pose(delta: float) -> void:
	super(delta)
	if dying:
		return
	# Until the animation pass: loose things trail when she runs.
	var step := sin(2.0 * gait_phase) * move_blend
	_hat.rotation = Vector3(-0.1 * move_blend + 0.02 * step, 0, 0.012 * sin(time * 1.7))
	_cords.rotation = Vector3(0.2 * move_blend + 0.05 * step, 0, 0.04 * sin(time * 2.0))
	_sode_l.rotation.z = 0.06 + 0.05 * step + 0.1 * cast_env()
	_sode_r.rotation.z = -0.06 - 0.05 * step - 0.1 * cast_env()
	_sheath.rotation.x = 0.07 * step - 0.12 * move_blend
