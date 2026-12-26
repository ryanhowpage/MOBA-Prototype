extends "res://entities/models/equinox.gd"
## Day And Night, a skin for Equinox: a sun on the right, a moon on the left,
## joined in one round mask over the sealed helmet. The balance yoke is gone.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _mask_sun: Node3D  ## The gold half of the mask with its rays. Leans away about Z (minus is outward).
var _mask_moon: Node3D  ## The silver half with its crescent. Leans away about Z (plus is outward).
var _sleeve_l: Node3D  ## Night's wide sleeve, open round the left forearm. Swings about X and Z.
var _sleeve_r: Node3D  ## Day's wide sleeve.
var _robe_l: Node3D  ## Night's half of the robe, belt to shin. Swings about X and Z.
var _robe_r: Node3D  ## Day's half of the robe.
var _cloak_l: Node3D  ## Night's half of the short cloak on the back.
var _cloak_r: Node3D  ## Day's half of the short cloak.


func _build() -> void:
	super()
	_mask_sun = pivot(Vector3(0, -0.17, 0.1), head)
	_mask_moon = pivot(Vector3(0, -0.17, 0.1), head)
	_sleeve_l = pivot(Vector3(0, -0.28, 0), arm_l)
	_sleeve_r = pivot(Vector3(0, -0.28, 0), arm_r)
	_robe_l = pivot(Vector3(0.1, 0.1, 0), hips)
	_robe_r = pivot(Vector3(-0.1, 0.1, 0), hips)
	_cloak_l = pivot(Vector3(0.1, 0.72, -0.13), torso)
	_cloak_r = pivot(Vector3(-0.1, 0.72, -0.13), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var lag := sin(gait_phase - 0.7) * move_blend
	var swish := sin(PI * attack_kick)
	var spell := sin(PI * cast_t()) * cast_env() if cast_pulse > 0.0 else 0.0
	var air := sin(time * 1.5)
	_robe_l.rotation = Vector3(0.08 * move_blend + 0.03 * air, 0, 0.03 + 0.05 * lag + 0.12 * spell)
	_robe_r.rotation = Vector3(0.08 * move_blend - 0.03 * air, 0, -0.03 + 0.05 * lag - 0.12 * spell)
	_cloak_l.rotation = Vector3(0.1 + 0.34 * move_blend + 0.04 * air + 0.3 * spell, 0, 0.05 * lag + 0.1 * swish)
	_cloak_r.rotation = Vector3(0.1 + 0.34 * move_blend - 0.04 * air + 0.3 * spell, 0, 0.05 * lag - 0.1 * swish)
	# The open sleeves keep hanging a little as the arms lift.
	_sleeve_l.rotation = Vector3(clampf(-arm_l.rotation.x * 0.16, -0.2, 0.3), 0, -0.06 * air)
	_sleeve_r.rotation = Vector3(clampf(-arm_r.rotation.x * 0.16, -0.2, 0.3), 0, 0.06 * air)
