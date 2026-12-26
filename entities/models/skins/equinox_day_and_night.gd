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
	acts_recall = true
	death_style = "kneel"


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
	_blade_r.scale = Vector3.ONE
	_blade_l.scale = Vector3.ONE
	_mask_sun.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.17, 0.1))
	_mask_moon.transform = _mask_sun.transform
	# Swing each front panel with its own thigh, including the high right kick.
	_robe_r.rotation.x += minf(leg_r.rotation.x, 0.0) * 1.1
	_robe_l.rotation.x += minf(leg_l.rotation.x, 0.0) * 1.1
	if dying:
		return
	var owner_node := get_parent()
	if owner_node != null and owner_node.get("parry_time") != null and owner_node.parry_time > 0.0:
		return
	var free := (1.0 - ease01(4.0 * maxf(cast_pulse, maxf(attack_kick, windup_blend)))) * (1.0 - ease01(recall_w))
	var lift := flourish() * free
	var tap := pow(maxf(0, sin(time * 9.0)), 2) * idle_weight() * free * (1.0 - lift)
	var spring := leg_pose(PI).y
	var drag := leg_pose(0.0).y
	leg_r.position.y += 0.09 * tap + 0.13 * spring * free
	leg_r.rotation.x -= 0.16 * tap
	leg_l.position.y *= 1.0 - 0.56 * free
	_robe_r.rotation.x -= 0.17 * tap + 0.21 * spring * free
	torso.rotation.z += (-0.14 - 0.13 * drag + 0.32 * spring) * free + 0.21 * lift
	torso.rotation.x += free * (0.11 * drag - 0.17 * spring)
	head.rotation.z += -0.27 * free + 0.31 * lift
	head.rotation.x += 0.2 * free - 0.46 * lift
	var turn := sin(time * 4.8)
	_arm(arm_l, Vector3(-0.1 - 0.14 * lag, 0, 0.14), free)
	_arm(arm_r, Vector3(-0.71 + 0.27 * turn - 0.55 * spring, 0, -0.41 - 0.25 * spring), free)
	reach_for(arm_r, Vector3(0.09, 0.7, 0.26), lift)
	_point_sword(arm_l, _blade_l, Vector3(0.37, -0.67, 0.8), free)
	var flick := Vector3(-0.63 + 0.43 * cos(time * 4.8), 0.34 + 0.64 * turn, 0.53)
	_point_sword(arm_r, _blade_r, flick.lerp(Vector3(-1, 0.13, 0.22), lift), free)
	_cloak_r.rotation.x += 0.4 * spring * free
	_sleeve_r.rotation.z -= 0.32 * lift


# Both swords point down their own +Z. Keep the clock hands independent
# of the angle of the arm and the slope of the shoulders.
func _point_sword(arm: Node3D, blade: Node3D, direction: Vector3, w: float) -> void:
	if w <= 0.0:
		return
	var frame := hips.basis * torso.basis * arm.basis
	var target := frame.inverse() * Basis(Quaternion(Vector3.BACK, direction.normalized()))
	blade.basis = blade.basis.orthonormalized().slerp(target.orthonormalized(), w).orthonormalized()


func _recall_pose(w: float) -> void:
	var sun: Node3D = props["sun"]
	var moon: Node3D = props["moon"]
	sun.visible = w > 0.0
	moon.visible = w > 0.0
	sun.scale = Vector3.ONE
	moon.scale = Vector3.ONE
	if w <= 0.0:
		sun.position = Vector3.ZERO
		moon.position = Vector3.ZERO
		sun.rotation.z = 0.0
		moon.rotation.z = 0.0
		return
	var travel := ease01(recall_t / maxf(0.1, recall_t + recall_left - 2.4))
	var level := ease01((2.4 - recall_left) / 0.9)
	var close := ease01((1.5 - recall_left) / 0.82)
	var rise := ease01((0.86 - recall_left) / 0.86)
	var tilt := (1.0 - 2.0 * travel) * (1.0 - level)
	var spread := ease01(recall_t / 1.38) * (1.0 - close)
	var height := 0.56 * rise
	var origin := Vector3(0, 1.67 + height, -0.08)
	var a := 0.98 - 0.63 * tilt - 0.76 * close
	var b := 0.98 + 0.63 * tilt - 0.76 * close
	sun.position = origin + Vector3(-sin(a), cos(a), 0)
	moon.position = origin + Vector3(sin(b), cos(b), 0)
	sun.rotation.z = -recall_t * 0.93
	moon.rotation.z = 0.45 * tilt
	sun.scale = Vector3.ONE * maxf(0.01, 1.23 * w)
	moon.scale = sun.scale
	hips.position.y += height * w
	torso.rotation.z = lerpf(torso.rotation.z, -0.32 * tilt, w)
	head.rotation = head.rotation.lerp(Vector3(-0.43, -0.73 * tilt, 0.23 * tilt), w)
	_arm(arm_r, Vector3(-0.94, 0, -0.54 * spread + 0.4 * close), w)
	_arm(arm_l, Vector3(-0.94, 0, 0.54 * spread - 0.4 * close), w)
	var sweep := 0.22 + 1.13 * spread - 0.33 * close
	var angle_r := sweep - 0.48 * tilt * spread
	var angle_l := sweep + 0.48 * tilt * spread
	_point_sword(arm_r, _blade_r, Vector3(-sin(angle_r), cos(angle_r), 0.12), w)
	_point_sword(arm_l, _blade_l, Vector3(sin(angle_l), cos(angle_l), 0.2), w)
	_cloak_l.rotation.x += 0.38 * rise * w
	_cloak_r.rotation.x += 0.38 * rise * w


func _death_extra(d: float) -> void:
	# Hold the shoulders up for the glance, then let the body fold between the halves.
	var fold := ease01((d - 0.42) / 0.44)
	position.y = 0.0
	rotation.x = 0.0
	hips.position = Vector3(0, 0.98 - 0.73 * fold, -0.19 * fold)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(1.48 * fold, 0, 0)
	head.rotation = Vector3(0.16 * fold, 0, 0)
	leg_l.rotation = Vector3(1.55 * sqrt(fold), 0, 0.14 * fold)
	leg_r.rotation = Vector3(1.55 * sqrt(fold), 0, -0.14 * fold)
	arm_l.rotation = Vector3(-0.53 - 2.21 * fold, 0, 0.11)
	arm_r.rotation = Vector3(-0.53 - 2.21 * fold, 0, -0.11)
	_robe_l.rotation = Vector3(1.48 * sqrt(fold), 0, 0.17 * fold)
	_robe_r.rotation = Vector3(1.48 * sqrt(fold), 0, -0.17 * fold)
	_cloak_r.rotation = Vector3(0.16, 0, -0.12 * fold)
	_cloak_l.rotation = Vector3(0.16, 0, 0.12 * fold)
	_sleeve_l.rotation = Vector3.ZERO
	_sleeve_r.rotation = Vector3.ZERO
	var body := hips.transform * torso.transform
	var slip := ease01((d - 0.09) / 0.5)
	_drop_blade(_blade_r, body * arm_r.transform * hand_r.transform, -1.0, slip)
	_drop_blade(_blade_l, body * arm_l.transform * hand_l.transform, 1.0, slip)
	var face := body * head.transform
	_split_mask(_mask_sun, face, -1.0, d)
	_split_mask(_mask_moon, face, 1.0, d)


func _split_mask(mask: Node3D, face: Transform3D, side: float, d: float) -> void:
	var split := ease01(d / 0.24)
	var glance := ease01((d - 0.21) / 0.16)
	var fall := ease01((d - 0.5) / 0.38)
	var bounce := sin(PI * ease01((d - 0.88) / 0.1))
	var target := Vector3(side * (0.41 + 0.57 * fall), 1.7 - 1.61 * fall + 0.074 * bounce, 0.36 - 0.15 * fall)
	var angles := Vector3(-1.52 * fall, -side * 1.1 * glance * (1.0 - fall), side * (0.54 - 0.45 * glance - 0.52 * fall))
	var world := Transform3D(Basis.from_euler(angles), target)
	mask.transform = mask.transform.interpolate_with(face.affine_inverse() * world, split)
