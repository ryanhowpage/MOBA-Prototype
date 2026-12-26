extends "res://entities/models/equinox.gd"
## Twin Blades, a skin for Equinox: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## scales of the default body are gone, so _yoke, _pan_l and _pan_r are empty.

var _gown_l: Node3D  ## Left half of the hakama, all forms. Hangs on the thigh.
var _gown_r: Node3D  ## The right half.
var _hat: Node3D  ## Form 1: the straw hat, at the crown of the head. May be tipped or taken off.
var _scabbard: Node3D  ## Forms 1 and 2: the black sheath at the left hip, from the belt. Points back and down.
var _sash_l: Node3D  ## All forms: the left end of the belt's knot, at the back.
var _sash_r: Node3D  ## The right end.
var _twin: Node3D  ## Form 2: the ink twin, standing behind the left shoulder. Turns about its own feet.
var _twin_arm_l: Node3D  ## Form 2: the twin's left arm with its blade, from the shoulder.
var _twin_arm_r: Node3D  ## Form 2: the twin's right arm with its blade.
var _enso: Node3D  ## Form 3: the brush circle behind the shoulders, half white, half ink. Turns about Z.
var _hair_l: Node3D  ## Forms 2 and 3: the ink scarf, later the ink hair, from the left of the nape.
var _hair_r: Node3D  ## Form 3: the white hair on the right.


func _build() -> void:
	super()
	_gown_l = pivot(Vector3.ZERO, leg_l)
	_gown_r = pivot(Vector3.ZERO, leg_r)
	_hat = pivot(Vector3(0, 0.12, 0), head)
	_scabbard = pivot(Vector3(0.21, 0.08, 0.02), hips)
	_sash_l = pivot(Vector3(0.04, 0.1, -0.18), hips)
	_sash_r = pivot(Vector3(-0.04, 0.1, -0.18), hips)
	_twin = pivot(Vector3(0.26, -0.98, -0.34), hips)
	_twin_arm_l = pivot(Vector3(0.22, 1.58, 0), _twin)
	_twin_arm_r = pivot(Vector3(-0.22, 1.58, 0), _twin)
	_enso = pivot(Vector3(0, 0.66, -0.26), torso)
	_hair_l = pivot(Vector3(0.05, 0.74, -0.13), torso)
	_hair_r = pivot(Vector3(-0.05, 0.74, -0.13), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var walk := minf(stride_scale, 1.0)
	var sway := sin(time * 1.3)
	_scabbard.rotation.x = 0.06 * gait_wave(-0.4)
	_sash_l.rotation = Vector3(0.25 * walk + 0.05 * sway, 0, 0.05 * sway)
	_sash_r.rotation = Vector3(0.25 * walk - 0.05 * sway, 0, 0.05 * sway)
	_hair_l.rotation = Vector3(0.4 * walk + 0.06 * sway, 0, 0.06 * sin(time * 0.9))
	_hair_r.rotation = Vector3(0.4 * walk - 0.06 * sway, 0, 0.06 * sin(time * 0.9 + 1.0))
	_enso.rotation.z = 0.12 * sin(time * 0.4)
	# The twin moves a breath behind: it leans out when the blades are raised.
	var out := maxf(windup_blend, attack_kick)
	_twin.rotation = Vector3(0, 0.10 * sin(time * 0.8) - 0.35 * out, 0)
	_twin_arm_l.rotation = Vector3(-0.35 - 1.1 * out + 0.04 * sway, 0, 0.12)
	_twin_arm_r.rotation = Vector3(-0.35 - 0.9 * out - 0.04 * sway, 0, -0.12)
