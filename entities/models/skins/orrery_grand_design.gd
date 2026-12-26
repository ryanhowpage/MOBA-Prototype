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
	acts_recall = true
	motion_style({
		"breath": 0.26, "sway": 0.1, "fidget": "tilt", "fidget_every": 7.5, "fidget_len": 1.5,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 0.6, "nod": 0.0, "tilt": 0.0, "crouch": 0.0,
		"atk_lean": 0.2, "atk_twist": 0.3, "atk_recoil": 0.1, "atk_follow": 4.5,
		"cast_snap": 2.3, "cast_accent": "twist", "cast_amp": 0.18,
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		_reset_design()
	super(delta)
	if time <= 0.0 or dying:
		return
	var clock := time * 3.0
	var smoothness := 0.5 * (form - 1)
	var pinned := floorf(clock) + smoothstep(0.68, 1.0, fposmod(clock, 1.0))
	var beat := lerpf(pinned, clock, smoothness) * PI / 3.0
	var free := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env())
	var quiet := idle_weight() * free
	var run := move_blend * free
	var glide := run * smoothness
	var lag := sin(gait_phase - 0.6) * (run - glide)
	var fw := smoothstep(0.06, 0.76, flourish())
	var notch := smoothstep(0.46, 0.56, flourish_t())
	torso.rotation = torso.rotation.lerp(Vector3(0, 0.11 * sin(beat) - 0.23 * fw, 0), quiet)
	head.rotation = head.rotation.lerp(Vector3(0.16 * fw, -0.21 * sin(beat) - 0.55 * fw, -0.13 * cos(beat)), quiet)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.72 + 0.41 * cos(beat), 0, 0.62 + 0.23 * sin(beat)), quiet)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.86 - 0.4 * cos(beat), 0, -0.51 + 0.25 * sin(beat)), quiet)
	hips.position.y = lerpf(hips.position.y, hip_height + 0.084, glide)
	hips.position.x *= 1.0 - glide
	hips.rotation *= 1.0 - glide
	torso.rotation = torso.rotation.lerp(Vector3(0.08, 0, 0), glide)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.34, 0, 0.91), glide)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.34, 0, -0.91), glide)
	for i in 2:
		var leg := leg_l if i == 0 else leg_r
		var phase := fposmod(gait_phase + i * PI - PI * 0.5, TAU) / PI
		if phase < 1.0:
			var ratchet := smoothstep(0.14, 0.33, phase) - smoothstep(0.7, 0.89, phase)
			leg.position.y += 0.084 * ratchet * (run - glide)
		leg.position.y *= 1.0 - glide
		leg.rotation *= 1.0 - glide
	for i in 3:
		_planets[i].position.z -= (0.11 + i * 0.075) * run
		_planets[i].rotation.y -= run * (0.27 + 0.12 * i) + 0.094 * lag
	if fw > 0.0:
		# Set the small correction against the same turn of the orbit for
		# the whole flourish, including when the angle wraps at midnight.
		var planet := _planets[0]
		var at := time - (flourish_t() - 0.5) * motion.fidget_len
		var stop := -0.66 + TAU * roundf((1.3 * at + 0.66) / TAU)
		planet.rotation.y = lerpf(1.3 * time, stop - PI / 6.0 * notch, fw)
		planet.position.y = lerpf(planet.position.y, 1.43, fw)
		var contact := planet.transform * Vector3(0, 0, 0.49)
		_grip(arm_r, (hips.transform * torso.transform).affine_inverse() * contact, fw)
	_wheel.rotation = Vector3(_gear.rotation.x, 0, -_gear.rotation.z * 0.6)
	_pendulum.rotation.z = 0.42 * sin(beat)
	_belt.rotation = Vector3(0.16 + 0.03 * sin(time * 0.8), -time * 0.35 - cast_env(), -0.10)
	_train.rotation = Vector3(0.53 * move_blend + 0.07 * sin(time * 1.3) - 0.5 * torso.rotation.x, 0, 0.08 * lag)
	_train_low.rotation = Vector3(0.23 * move_blend + 0.13 * sin(time * 1.3 - 0.9), 0, 0.09 * lag)


func _reset_design() -> void:
	hips.scale = Vector3.ONE
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	hand_l.rotation = Vector3.ZERO
	hand_r.rotation = Vector3.ZERO
	for planet in _planets:
		planet.position.z = 0.0
		planet.rotation.x = 0.0
	if props.has("key"):
		props["key"].visible = false
		props["sun"].visible = false


# Targets are in chest space. The brass arm telescopes along its own axis.
func _grip(arm: Node3D, target: Vector3, w: float) -> void:
	var delta := target - arm.position
	var aim := Basis(Quaternion(Vector3.DOWN, delta.normalized()))
	arm.basis = arm.basis.orthonormalized().slerp(aim, w)
	arm.scale.y = lerpf(1.0, delta.length() / 0.62, w)


func _recall_pose(w: float) -> void:
	if w <= 0.0 or time <= 0.0 or not props.has("key"):
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var take := smoothstep(0.0, 0.12, p)
	var insert := smoothstep(0.09, 0.23, p)
	var turns := smoothstep(0.23, 0.39, p) + smoothstep(0.43, 0.59, p) + smoothstep(0.63, 0.79, p)
	var tension := turns / 3.0
	var line := smoothstep(0.57, 0.94, p)
	var retract := 1.0 - smoothstep(0.93, 1.5, recall_left)
	var close := 1.0 - smoothstep(0.41, 1.02, recall_left)
	var lift := 1.0 - smoothstep(0.02, 0.66, recall_left)
	var angle := -TAU * turns
	var strain := 0.09 * sin(angle)
	var chest := Vector3(0, 0.48, 0.52)
	var handle := Vector3(-0.43, 0.24, 0.42).lerp(chest, insert)
	handle.z += 0.15 * sin(PI * insert)
	hips.position.y += (0.1 * tension - 0.24 * close + 1.0 * lift) * w
	hips.scale = Vector3.ONE * (1.0 - 0.49 * close * w)
	torso.rotation = torso.rotation.lerp(Vector3(0.2 - 0.32 * tension + strain + 1.57 * close, 0, strain), w)
	head.rotation = head.rotation.lerp(Vector3(0.36 - 0.45 * tension + 0.7 * close, 0, -strain), w)
	var key: Node3D = props["key"]
	key.visible = take > 0.0 and retract < 1.0
	var size := 1.44 * take * (1.0 - retract) * w
	var local := Transform3D(Basis(Vector3.BACK, angle), handle)
	key.transform = hips.transform * torso.transform * local
	key.scale = Vector3.ONE * maxf(size, 0.001)
	_grip(arm_r, local * Vector3(-0.075 * size, 0, 0), w * take)
	_grip(arm_l, local * Vector3(0.075 * size, 0, 0), w * smoothstep(0.11, 0.22, p))
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var leg := leg_l if i == 0 else leg_r
		arm.rotation = arm.rotation.lerp(Vector3(-0.23, 0, 0.13 * side), retract * w)
		arm.scale = arm.scale.lerp(Vector3.ONE, retract * w)
		leg.rotation.x -= 1.18 * close * w
	_gear.rotation.z += angle * w
	_wheel.rotation.z -= angle * w
	_key.rotation.z = lerp_angle(_key.rotation.z, angle, w)
	_train.rotation.x = lerpf(_train.rotation.x, -0.54, close * w)
	_train_low.rotation.x = lerpf(_train_low.rotation.x, -1.36, close * w)
	for i in 3:
		var planet := _planets[i]
		var rate := 1.3 - 0.35 * i
		var orbit := 2.1 * i + time * rate + TAU * tension
		var end := (time + recall_left - 1.5) * rate + 2.1 * i + TAU
		var heading := 1.83 + TAU * roundf((end - 1.83) / TAU)
		var fold := smoothstep(0.12 * i, 0.75 + 0.12 * i, retract)
		planet.rotation.y = lerp_angle(planet.rotation.y, lerpf(orbit, heading, line), w)
		planet.rotation.x = -1.25 * fold * w
		planet.scale = Vector3.ONE * (1.0 - 0.94 * fold * w)
		planet.position.y = lerpf(planet.position.y, hips.position.y + (0.2 + 0.19 * i) * (1.0 - close), w)


func _death_extra(d: float) -> void:
	super(d)
	var sink := 0.44 * smoothstep(0.0, 0.17, d) + 0.29 * smoothstep(0.22, 0.35, d)
	sink += 0.18 * smoothstep(0.41, 0.51, d) + 0.09 * smoothstep(0.57, 0.65, d)
	var tick := smoothstep(0.66, 0.69, d)
	var release := smoothstep(0.67, 0.74, d)
	position.y = 0.0
	rotation = Vector3.ZERO
	hips.position = Vector3(0, hip_height - 0.655 * sink, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.31 * sink, 0, 0.08 * tick)
	head.rotation = Vector3(0.64 * sink + 0.13 * tick, 0, -0.16 * sink)
	arm_l.rotation = Vector3(-0.68 + 0.45 * sink, 0, 0.39)
	arm_r.rotation = Vector3(-1.14 + 0.43 * sink, 0, -0.47 - 0.29 * release)
	hand_r.rotation.z = -1.21 * release
	leg_l.rotation = Vector3(-1.29 * sink, 0, 0.23 * sink)
	leg_r.rotation = Vector3(-1.29 * sink, 0, -0.23 * sink)
	_gear.rotation.z -= 0.36 * tick
	_wheel.rotation = Vector3(_gear.rotation.x, 0, -0.6 * _gear.rotation.z)
	_pendulum.rotation.z = 0.4 * sin(21.0 * d) * (1.0 - sink) - 0.12 * tick
	_belt.rotation = Vector3(0.16, -float(_phase[0]) * 0.35 - 0.53 * sink, -0.1)
	_train.rotation = Vector3(0.09 * sink, 0, 0)
	_train_low.rotation = Vector3(0.81 * sink, 0, 0)
	if props.has("sun"):
		var sun: Node3D = props["sun"]
		var palm := hips.transform * torso.transform * arm_r.transform * hand_r.position
		var drop := clampf((d - 0.72) / 0.11, 0.0, 1.0)
		var roll := 1.0 - pow(1.0 - clampf((d - 0.83) / 0.16, 0.0, 1.0), 2.0)
		sun.visible = release > 0.0
		sun.scale = Vector3.ONE * maxf(0.001, 1.21 * release)
		sun.position = palm + Vector3(-0.11 * drop - 0.31 * roll, 0, 0.08 * drop + 0.28 * roll)
		sun.position.y = lerpf(palm.y, 0.073, drop * drop) + 0.045 * sin(PI * roll)
		sun.rotation.z = 5.5 * roll


func on_revive() -> void:
	super()
	_reset_design()
