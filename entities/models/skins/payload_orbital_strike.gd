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
	acts_recall = true
	step_scale = 0.81
	foot_lift = 0.125


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		_sats.rotation = RING_TILT
		return
	_reset_lift()
	var run := minf(stride_scale, 1.0 - idle_weight())
	var lag := gait_wave(-0.6)
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - ease01(4.0 * maxf(maxf(windup_blend, attack_kick), spell))
	var ft := motion.fidget_t(time)
	var gesture := minf(1.0, 3.1 * flourish())
	var dismiss := smoothstep(0.49, 0.77, ft)
	var count := time * 1.33
	var tick := floorf(count) + smoothstep(0.64, 1.0, fposmod(count, 1.0))
	var scan := sin(time * 1.18) if form != 2 else sin(tick * PI / 3.0)
	var look := -0.48 if form == 1 else (-0.27 if form == 2 else -0.14)
	var march := 0.74 if form == 1 else (0.57 if form == 2 else 0.38)
	torso.rotation = torso.rotation.lerp(Vector3(0.09 * run, -0.17 * lag + 0.11 * scan, 0.03 * lag), free)
	head.rotation = head.rotation.lerp(Vector3(look + 0.78 * gesture * (1.0 - dismiss), 0.46 * scan, 0.16 * gesture), free)
	var left := Vector3(-0.21, 0.24, 0.31)
	if form == 2:
		left = Vector3(-0.13 + 0.24 * scan, 0.12, 0.47)
	elif form == 3:
		left = Vector3(-0.43, -0.17, 0.24)
	var right := Vector3(0.42, -0.22, 0.23) if form == 3 else Vector3(-0.14, -0.92, 0.29)
	_direct(arm_l, left.lerp(Vector3(0.18, -0.91, march * gait_wave()), run), free)
	_direct(arm_r, right.lerp(Vector3(-0.17, -0.93, -march * gait_wave()), run), free)
	_direct(arm_l, Vector3(0.19 + 0.66 * dismiss, -0.76 + 1.19 * dismiss, 0.62), gesture)
	_rifle.quaternion = _rifle.quaternion.slerp(arm_r.quaternion.inverse(), free)
	_mast.rotation = _mast.rotation.lerp(Vector3(-0.17 - 0.16 * run, 0, -0.13 - 0.06 * lag), free)
	_sats.position = Vector3(0, 0.61 + 0.03 * sin(time * 2.1), -0.02 - 0.36 * run)
	_sats.basis = Basis.from_euler(RING_TILT) * Basis(Vector3.UP, lerpf(tick * PI / 3.0, roundf(tick) * PI / 3.0, run) + spell * 1.4)
	_cannon.basis = torso.basis.inverse() * Basis(Vector3.UP, 0.12 * scan) * Basis(Vector3.RIGHT, 0.10 + 0.30 * spell - 0.10 * attack_kick + 0.17 * gesture)
	_cannon.position = CANNON + Vector3(0, 0.03 * sin(time * 1.2), -0.05 * attack_kick - 0.11 * run)
	_coils.rotation.z = time * 0.5 + 2.0 * spell
	_cape.rotation = Vector3(0.46 * run + 0.04 * sin(time * 1.3) - 0.5 * torso.rotation.x, 0, 0.09 * lag)
	_cape_low.rotation = Vector3(0.24 * run + 0.09 * sin(time * 1.3 - 0.9), 0, 0.15 * gait_wave(-1.08))


func _direct(arm: Node3D, direction: Vector3, w: float) -> void:
	arm.quaternion = arm.quaternion.slerp(Quaternion(Vector3.DOWN, direction.normalized()), w).normalized()


func _reset_lift() -> void:
	hips.scale = Vector3.ONE
	_mast.position = Vector3(0.09, 0.68, -0.24)
	_mast.scale = Vector3.ONE
	_sats.scale = Vector3.ONE
	_cannon.scale = Vector3.ONE
	var lift: Node3D = props["lift"]
	lift.visible = false
	lift.transform = Transform3D.IDENTITY
	props["lift/ring"].position.y = 0.1


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var raise := smoothstep(0.0, 0.35, t)
	var wave := sin(2.0 * TAU * smoothstep(0.22, 1.69, t))
	var plant := smoothstep(1.68, 2.02, t)
	var check := smoothstep(1.96, 2.39, t) * smoothstep(2.19, 3.02, left)
	var tap := pow(maxf(0.0, sin(12.0 * (t - 2.06))), 2.0) * check
	var arrive := smoothstep(3.25, 2.51, left)
	var board := smoothstep(2.51, 1.99, left)
	var salute := smoothstep(2.21, 1.77, left) * smoothstep(1.21, 0.86, left)
	var ascent := smoothstep(1.5, 0.0, left)
	var size := 1.0 - 0.999 * smoothstep(0.33, 0.015, left)
	var up := 1.12 * ascent * ascent
	var at := Vector3(0, up + (hip_height + 0.043 * board) * size, 0.18 * board)
	hips.position = hips.position.lerp(at, w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.14 * check, -0.11 * wave, 0.083 * wave), w)
	head.rotation = head.rotation.lerp(Vector3(-0.38 * (1.0 - plant) + 0.85 * check - 0.17 * board, 0.43 * check, 0), w)
	var high := Vector3(0.46 + 0.64 * wave, 0.86, 0.32)
	# Approach the overhead wave via the front so the shoulder never
	# has to choose between two opposite half turns.
	_direct(arm_l, Vector3(0.14, 0.0, 1.0), sin(PI * raise * w))
	_direct(arm_l, high, raise * w)
	_direct(arm_l, Vector3(0.37, -0.92, 0.24), plant * w)
	_direct(arm_l, Vector3(-0.46, -0.18, 0.72), check * w)
	_direct(arm_l, Vector3(0.06, -1, 0), board * w)
	_direct(arm_r, Vector3(-0.07, -1.0, 0.11), w)
	_direct(arm_l, Vector3(-0.32, 0.48, 0.63), salute * w)
	_rifle.quaternion = _rifle.quaternion.slerp(arm_r.quaternion.inverse(), w)
	var step_l := sin(PI * smoothstep(2.51, 2.21, left))
	var step_r := sin(PI * smoothstep(2.25, 1.99, left))
	leg_l.position.y = lerpf(leg_l.position.y, 0.14 * step_l, w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.09 * tap + 0.14 * step_r, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.32 * step_l, 0, 0.13 * (1.0 - board)), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.23 * tap - 0.32 * step_r, 0, -0.13 * (1.0 - board)), w)
	# The field mast leaves its bracket for two signals, then locks to the deck.
	var frame := hips.transform * torso.transform
	var palm := frame * arm_l.transform * hand_l.position
	var flag := Transform3D(Basis(Vector3.BACK, -0.27 - 0.75 * wave), palm)
	var post := Transform3D(Basis.IDENTITY, Vector3(0.49, up + 0.04 * board, 0.18))
	_mast.transform = _mast.transform.interpolate_with(frame.affine_inverse() * flag.interpolate_with(post, plant), w * raise)
	_mast.scale = Vector3(1, 1.0 + 1.04 * plant * w, 1)
	_pennant.rotation.x += 0.49 * wave * w
	_sats.position.z -= 0.27 * raise * w
	_cannon.rotation.z += 0.23 * wave * w
	_cannon.position.y += 0.18 * raise * (1.0 - plant) * w
	hips.scale = Vector3.ONE * lerpf(1.0, size, w)
	var lift: Node3D = props["lift"]
	lift.visible = arrive * w > 0.001
	lift.scale = Vector3.ONE * maxf(0.001, arrive * w * size)
	lift.position = Vector3(0, 0.67 * (1.0 - arrive) + up, 0.18)
	lift.rotation.y = 0.63 * arrive + 0.39 * ascent
	props["lift/ring"].position.y = 0.055 + 0.17 * board + 0.04 * sin(6.0 * t)


func _death_extra(d: float) -> void:
	rotation = Vector3.ZERO
	position.y = 0.0
	var point := smoothstep(0.0, 0.16, d) * (1.0 - smoothstep(0.31, 0.58, d))
	var knee := smoothstep(0.32, 0.61, d)
	var back := smoothstep(0.51, 0.8, d)
	var drop := smoothstep(0.66, 0.94, d)
	var bump := sin(PI * smoothstep(0.8, 0.93, d))
	hips.position = Vector3(0, hip_height - 0.46 * knee - 0.27 * back + 0.05 * bump, 0.15 * knee)
	hips.rotation = Vector3(-PI * 0.5 * back, 0, 0)
	torso.rotation = Vector3(-0.14 * point, 0, 0)
	head.rotation = Vector3(-0.91 * point + 0.12 * bump, 0, 0)
	_direct(arm_l, Vector3(0.42, -1.0, 0.11).lerp(Vector3(0.27, 1.0, 0.42), point), 1.0)
	_direct(arm_r, Vector3(-0.53, -1.0, 0), 1.0)
	_rifle.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(1.05 * knee * (1.0 - back), 0, 0.16)
	leg_r.rotation = Vector3(1.13 * knee * (1.0 - back), 0, -0.23)
	leg_l.position.y = 0
	leg_r.position.y = 0
	var frame := hips.transform * torso.transform
	var upright := Transform3D(Basis(Vector3.BACK, -0.15), Vector3(0.44, 0, -0.2))
	var across := Transform3D(Basis(Vector3.BACK, 1.53), Vector3(0.49, 0.31, -0.27))
	_mast.transform = _mast.transform.interpolate_with(frame.affine_inverse() * upright.interpolate_with(across, drop), knee)
	_mast.scale = Vector3(1, 1.0 + 0.4 * knee, 1)
	_mast_top.position.y = 0.4
	_pennant.rotation = Vector3(0.37 * drop, -0.85 * drop, 0.24 * drop)
	_cannon.transform = Transform3D(Basis.IDENTITY, CANNON).interpolate_with(frame.affine_inverse() * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.13, 0.38, -0.045)), drop)
	_coils.rotation.z = 3.2 * drop
	_sats.transform = Transform3D(Basis.from_euler(RING_TILT), Vector3(0, 0.6, -0.02)).interpolate_with(frame.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, -0.29)), back)
	_cape.rotation = Vector3(-0.1 * back, 0, 0)
	_cape_low.rotation = Vector3.ZERO
	_scarf.rotation = Vector3(-0.19 * back, 0, 0.28 * back)
	_braid.rotation = Vector3(0, 0, 0.22 * back)
	_sling.rotation = Vector3.ZERO
	_beam.visible = false


func on_revive() -> void:
	super()
	_reset_lift()
