extends "res://entities/models/payload.gd"
## Longbow, a skin for Payload: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/payload_longbow.py). The bow sits on _rifle:
## its grip and arrow run along _rifle's -Y, its limbs along Z.

## The string where the right hand holds it. position.y pulls it back
## (positive, 0.12 is a full draw) or lets it go straight (-0.16).
var _nock: Node3D
var _arrow: Node3D  ## The arrow on the string, at its nock. Hide it for a moment after a shot.
## The bow's limbs, at the grip. rotation.x bends one back (upper: positive,
## lower: negative).
var _limb_u: Node3D
var _limb_d: Node3D
var _cape: Node3D  ## The long cloak. Its lower half also follows the legs a little.
var _quiver: Node3D  ## The quiver on her right shoulder blade, at its strap.
var _hood: Node3D  ## The tip of the hood.


func _build() -> void:
	super()
	_limb_u = pivot(Vector3(0, -0.4, 0.06), _rifle)
	_limb_d = pivot(Vector3(0, -0.4, 0.06), _rifle)
	_nock = pivot(Vector3(0, 0, 0.06), _rifle)
	_arrow = pivot(Vector3(0, 0, 0.06), _rifle)
	_cape = pivot(Vector3(0, 0.6, -0.17), torso)
	_quiver = pivot(Vector3(-0.1, 0.6, -0.26), torso)
	_hood = pivot(Vector3(0, 0.2, -0.12), head)
	acts_recall = true
	death_style = "power_down"
	stride = 0.445
	foot_lift = 0.085
	motion_style({
		"breath_rate": 1.84, "breath": 0.6, "sway_rate": 0.86, "sway": 0.4,
		"fidget": "scan", "fidget_every": 8.0, "fidget_len": 2.0, "bounce": 0.08,
		"hip_roll": 0.08, "swagger": 0.55, "nod": -0.35, "crouch": 0.2, "atk_lean": 0.1,
		"atk_recoil": 0.15, "atk_twist": 0.0, "atk_follow": 3.6, "cast_snap": 4.0,
		"cast_accent": "snap", "cast_amp": 0.25,
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		arm_l.scale = Vector3.ONE
		_nock.position = Vector3(0, 0, 0.06)
		_limb_d.position = Vector3(0, -0.4, 0.06)
		_limb_d.rotation = Vector3.ZERO
		_limb_u.rotation = Vector3.ZERO
	super(delta)
	if dying:
		return
	# Snap the string on release, then ease the next arrow into place.
	var step := sin(2.0 * gait_phase) * move_blend
	var loosed := clampf(attack_kick * 1.6, 0.0, 1.0)
	_nock.position.y = lerpf(0.1 * windup_blend, -0.15, loosed)
	_arrow.position.y = _nock.position.y
	_arrow.visible = loosed < 0.35
	_cape.rotation = Vector3(0.03 + 0.32 * move_blend + 0.05 * step, 0, 0.03 * sin(time * 1.2))
	_quiver.rotation.z = 0.04 * step
	_hood.rotation.x = 0.12 * move_blend + 0.03 * sin(time * 1.5)
	if time <= 0.0:
		return
	var active := maxf(maxf(attack_kick, windup_blend), cast_env() if cast_pulse > 0.0 else 0.0)
	var calm := 1.0 - ease01(active * 4.0)
	var run := move_blend
	var u := flourish_t()
	var test := ease01(flourish() * 1.5)
	var raise := ease01((u - 0.29) / 0.22)
	var nod := sin(PI * ease01((u - 0.63) / 0.24)) * test
	torso.rotation = torso.rotation.lerp(Vector3(0.035 + 0.19 * run, -0.19 + 0.12 * gait_wave(), 0.045 * gait_wave(-0.9)), calm)
	head.rotation = head.rotation.lerp(Vector3(-0.13 - 0.19 * test + 0.34 * nod, 0.25 + 0.23 * test, -0.08 * test), calm)
	_arm(arm_r, Vector3(-0.45 - 0.33 * run + 0.12 * gait_wave(), 0, -0.44 + 0.16 * run), calm)
	arm_l.scale.y = 1.0 - 0.34 * test * (1.0 - raise) * calm
	var elbow := Vector3(-0.72 - 0.48 * gait_wave(), 0.12, 0.31)
	_arm(arm_l, elbow.lerp(Vector3(-2.03 - 0.75 * raise, -0.43 + 0.58 * raise, -0.08 + 0.45 * raise), test), calm)
	# Carry the grip in the right palm and roll the spare shaft through the left.
	var grip := _palm(arm_r, hand_r)
	var bow := Basis.from_euler(Vector3(-0.2 - 0.39 * run, 0.19, 0.08 * gait_wave()))
	var low := Transform3D(bow, grip.origin - bow * _limb_u.position)
	_rifle.transform = _rifle.transform.interpolate_with(grip.affine_inverse() * low, calm)
	var weapon := grip * _rifle.transform
	var roll := Basis.from_euler(Vector3(-0.78 - 0.31 * run, 0.31, 0)) * Basis(Vector3.UP, time * 2.45)
	var spare := Transform3D(roll, _palm(arm_l, hand_l).origin - roll * Vector3(0, -0.28, 0.044))
	_arrow.transform = Transform3D(Basis.IDENTITY, Vector3(0, _nock.position.y, 0.06)).interpolate_with(weapon.affine_inverse() * spare, calm * (1.0 - test))
	_nock.position.y = lerpf(_nock.position.y, -0.16, calm)
	_limb_u.rotation.x = -0.12 * windup_blend + 0.055 * loosed
	_limb_d.rotation.x = -_limb_u.rotation.x
	_cape.rotation = Vector3(0.07 + 0.51 * run + 0.105 * step + 0.19 * active, 0.11 * gait_wave(-0.72), 0.12 * sin(2.1 * time) + 0.09 * test)
	_quiver.rotation.z += 0.09 * gait_wave(-1.2) - 0.09 * active
	_hood.rotation.x += 0.11 * step - 0.13 * nod


func _palm(arm: Node3D, hand: Node3D) -> Transform3D:
	return hips.transform * torso.transform * arm.transform * hand.transform


# Intersection of two arm-length spheres, separated by the grip-to-string vector.
func _draw(up: float, draw: float, w: float) -> void:
	var bow := Basis(Vector3.RIGHT, -PI * 0.5 - up)
	var offset := bow * Vector3(0, -0.4 - draw, 0)
	var span := arm_l.position - arm_r.position - offset
	var axis := span.normalized()
	var pole := Vector3(0, -0.31, 1).slide(axis).normalized()
	var pull := 0.5 * span + pole * sqrt(maxf(0.0, 0.55 * 0.55 - span.length_squared() * 0.25))
	var push := pull - span
	arm_r.basis = arm_r.basis.slerp(Basis(Quaternion(Vector3.DOWN, pull.normalized())), w)
	var length := lerpf(arm_l.scale.y, 1.0, w)
	arm_l.basis = arm_l.basis.orthonormalized().slerp(Basis(Quaternion(Vector3.DOWN, push.normalized())), w)
	arm_l.scale.y = length
	var wrist := arm_r.basis.inverse() * bow
	_rifle.transform = _rifle.transform.interpolate_with(Transform3D(wrist, wrist * Vector3(0, -draw, -0.06)), w)
	_nock.position.y = lerpf(_nock.position.y, draw, w)
	_limb_u.rotation.x = lerpf(_limb_u.rotation.x, -draw * 0.79, w)
	_limb_d.rotation.x = -_limb_u.rotation.x


func _recall_pose(w: float) -> void:
	var ride: Node3D = props.get("arrow")
	if w <= 0.0:
		if ride != null:
			ride.visible = false
			ride.transform = Transform3D.IDENTITY
		return
	var ready := ease01(recall_t / 0.64)
	var sky := ease01((recall_t - 0.35) / 1.58)
	var strain := ease01((recall_t - 0.56) / maxf(0.1, recall_t + recall_left - 2.05))
	var snap := ease01((0.90 - recall_left) / 0.085)
	var mount := ease01((0.89 - recall_left) / 0.38)
	var fly := ease01((0.63 - recall_left) / 0.63)
	var tremor := 0.018 * strain * sin(recall_t * 37.0) * (1.0 - snap)
	var draw := lerpf(-0.15 + 0.29 * strain + tremor, -0.16, snap)
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.033 * ready - 0.24 * mount + 0.95 * fly, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.15 - 1.11 * mount, 0, 0.24 * ready), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.15 + 0.74 * mount, 0, -0.24 * ready), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.24 * sky + 0.7 * mount, 0, tremor), w)
	head.rotation = head.rotation.lerp(Vector3(-0.69 * sky + 0.22 * mount, 0, 0), w)
	_draw(0.15 + 1.18 * sky + tremor, draw, w * ease01(recall_t / 0.41))
	_arm(arm_r, Vector3(-0.8, 0, -0.29), mount * w)
	_arm(arm_l, Vector3(-1.35, -0.16, 0.16), mount * w)
	_cape.rotation = _cape.rotation.lerp(Vector3(0.28 * strain + 0.84 * mount, 0, 0.09 * sin(recall_t * 4.0)), w)
	_hood.rotation.x -= (0.28 * sky + 0.33 * mount) * w
	_arrow.visible = w * ready < 0.35
	ride.visible = true
	var start := _palm(arm_r, hand_r) * _rifle.transform * _nock.transform
	var nocked := Transform3D(start.basis * Basis(Vector3.RIGHT, PI), start.origin)
	var launch := Transform3D(Basis.IDENTITY, Vector3(0.22, 0.04 + 0.91 * fly, 0.39))
	ride.transform = nocked.interpolate_with(launch, mount)
	ride.scale = Vector3.ONE * maxf(0.001, w * ready * (0.44 + 0.15 * strain + 0.41 * mount))


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation.x = 0.0
	rotation.z = 0.0
	scale = Vector3.ONE
	var kneel := ease01(d / 0.32)
	var press := ease01((d - 0.18) / 0.22)
	var crack := ease01((d - 0.4) / 0.085)
	var lay := ease01((d - 0.48) / 0.24)
	var sleep := ease01((d - 0.64) / 0.34)
	hips.position = Vector3(-0.16 * sleep, hip_height - 0.53 * kneel - 0.175 * sleep, 0)
	hips.rotation = Vector3(0, 0, 1.48 * sleep)
	leg_l.rotation = Vector3(-1.22 * kneel + 0.66 * sleep, 0, 0.13 * kneel)
	leg_r.rotation = Vector3(1.23 * kneel - 1.54 * sleep, 0, 0)
	torso.rotation = Vector3(0.42 * press + 0.25 * crack - 0.49 * sleep, 0, 0)
	head.rotation = Vector3(0.29 * kneel - 0.14 * crack, 0, -0.12 * sleep)
	_cape.rotation = Vector3(0.22 * kneel, 0, -0.38 * sleep)
	_quiver.rotation = Vector3.ZERO
	_hood.rotation.x = 0.1 * press
	_arrow.visible = false
	var across := Basis(Vector3.UP, PI * 0.5)
	var center := Vector3(0.14, 0.94 - 0.42 * kneel - 0.17 * press, 0.41)
	var root := Transform3D(across, center)
	var rest := Transform3D(across * Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.56, 0.05, 0.73))
	var grip := root.interpolate_with(rest, lay)
	var shoulder := hips.transform * torso.transform
	var target := shoulder.affine_inverse() * grip.origin
	arm_l.basis = Basis(Quaternion(Vector3.DOWN, (target + Vector3(0.26, 0, 0) - arm_l.position).normalized()))
	arm_r.basis = Basis(Quaternion(Vector3.DOWN, (target - Vector3(0.24, 0, 0) - arm_r.position).normalized()))
	_arm(arm_l, Vector3(-0.76, 0, 0.11), sleep)
	_arm(arm_r, Vector3(-1.4, 0, 0.14), sleep)
	var handle := _palm(arm_r, hand_r).affine_inverse() * grip
	_rifle.transform = handle.translated_local(Vector3(0, 0.4, -0.06))
	_limb_u.rotation.x = -0.24 * press + 0.83 * crack - 0.59 * lay
	_limb_d.rotation.x = 0.24 * press - 0.83 * crack + 0.59 * lay
	_limb_d.rotation.y = -PI * lay
	_limb_d.position.x = 0.0
	_limb_d.position.y = -0.4 - 0.28 * lay
	_nock.position = Vector3(0, -0.16 - 0.31 * lay, 0.06 + 0.46 * lay)


func on_revive() -> void:
	super()
	_arrow.visible = true
	_recall_pose(0.0)
