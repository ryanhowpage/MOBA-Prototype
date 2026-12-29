extends "res://entities/models/rivet.gd"
## Hammer Of Stars, a skin for Rivet: a plain hammer, a runed one, a small sun.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The long
## front cloth of forms 2 and 3 hangs on his own _apron (empty in form 1).

var _hammer: Node3D  ## The whole hammer, head and handle, in his right fist: its head is at -Y 0.5, its pommel at +Y 0.33. All forms.
var _sun: Node3D  ## Form 3: the small sun in the hammer's cage. Turns in place on any axis. Empty before.
var _runes_l: Node3D  ## The rune plates round his left forearm: turn round Y, slide along Y. Forms 2 and 3.
var _runes_r: Node3D  ## The ones round his right forearm.
var _tools: Node3D  ## The pouch and tools on his left hip: swings round X and Z. All forms.


func _build() -> void:
	super()
	_hammer = pivot(Vector3.ZERO, _driver)
	_sun = pivot(Vector3(0, -0.5, 0), _hammer)
	_runes_l = pivot(Vector3.ZERO, arm_l)
	_runes_r = pivot(Vector3.ZERO, arm_r)
	_tools = pivot(Vector3(0.32, 0.15, -0.02), torso)
	acts_recall = true
	step_scale = 1.08
	foot_lift = 0.12


var _tumble_angle := 0.0
var _tumble_turn := 0.0


func _pose(delta: float) -> void:
	if time > 0.0:
		_reset_grip()
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var busy := maxf(maxf(attack_kick, windup_blend), spell)
	var free := 1.0 - ease01(3.5 * busy)
	var run := minf(stride_scale, 1.0)
	var roll := gait_wave(-0.4)
	var shift := sin(time * 1.67)
	var sun := form == 3
	var study := (0.5 + 0.5 * sin(time * 1.9)) * idle_weight() if form == 2 else 0.0
	var ft := motion.fidget_t(time)
	var focus := minf(1.0, 3.0 * flourish())
	var flip := smoothstep(0.21, 0.75, ft)
	var flight := sin(PI * flip) * focus
	var recoil := sin(PI * smoothstep(0.74, 0.96, ft)) * focus
	var pull := 0.19 * shift if sun else 0.09 * shift
	var lean_in := 0.14 + (0.17 * run if sun else 0.0)
	hips.position.x += (0.1 * roll + pull * 0.49) * free
	torso.rotation = torso.rotation.lerp(Vector3(lean_in + 0.26 * recoil, -0.18 * roll, 0.14 + pull - 0.14 * roll + 0.16 * recoil), free)
	head.rotation = head.rotation.lerp(Vector3(0.11 + 0.31 * study - 0.91 * flight, -0.31 - 0.38 * focus + 0.85 * study, 0.12 * shift), free)
	_arm(arm_l, Vector3(-0.27 - 0.59 * roll - 1.16 * study, -0.48 * study, 0.26 + 0.34 * focus), free)
	var carry := -1.37 - 0.24 * shift if sun else -0.39 + 0.29 * roll - 0.15 * study
	_arm(arm_r, Vector3(lerpf(carry, -1.24 - 0.48 * flight + 0.49 * recoil, focus), 0, -0.34 - 0.17 * focus), free)
	# Counter-rotate the handle in the fist. The loose head leads the
	# tumble, then the hand dips under its weight as the grip closes.
	var pitch := -1.51 - 0.33 * shift if sun else 0.27 * gait_wave(-1.04) - 0.13
	var axis := Basis(Vector3.RIGHT, lerpf(pitch, -0.24, focus)) * Basis(Vector3.BACK, -0.21)
	var wrist := torso.basis * arm_r.basis * hand_r.basis
	_driver.quaternion = _driver.quaternion.slerp((wrist.inverse() * axis).get_rotation_quaternion(), free)
	# Choose a winding only while the whole turn is visible. A recall
	# interrupting the flip must not change direction at its halfway point.
	if focus <= 0.0:
		_tumble_turn = 0.0
	elif focus >= 1.0 and recall_w == 0.0:
		_tumble_turn = roundf(flip)
	_tumble_angle = TAU * (flip - _tumble_turn) * focus
	_hammer.basis = Basis(Vector3.RIGHT, _tumble_angle)
	_hammer.position = _driver.basis.inverse() * wrist.inverse() * Vector3(-0.21 * flight, 0.85 * flight, 0.03 * flight)
	_sun.rotation = Vector3(time * 1.6 + 2.2 * busy, time * 0.95, 0)
	for i in 2:
		var marks := _runes_l if i == 0 else _runes_r
		var cycle := time * 3.1 - 1.7 * i
		marks.position.y = 0.052 * sin(cycle)
		marks.rotation.y = 0.35 * sin(cycle - 0.6) + 0.33 * busy
	_tools.rotation = Vector3(0.31 * gait_wave(-0.86) + 0.25 * recoil, 0, 0.14 * shift + 0.19 * busy)
	_apron.rotation.x -= 0.19 * run + 0.09 * gait_wave(-1.22)


func _reset_grip() -> void:
	if fx != null:
		fx.visible = true
	hips.scale = Vector3.ONE
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	_hammer.transform = Transform3D.IDENTITY


# Both fists aim at the same shaft, a hand-width apart. Keep the head
# rigid even when the elbows give a little to meet it.
func _grasp(target: Transform3D, w: float, slide: float = 0.0) -> void:
	var chest := hips.transform * torso.transform
	for i in 2:
		var arm := arm_l if i == 0 else arm_r
		var hand := hand_l if i == 0 else hand_r
		var mark := target * Vector3(0, (0.16 if i == 0 else -0.02) - slide, 0)
		var reach := chest.affine_inverse() * mark - arm.position
		var aim := Quaternion(Vector3.DOWN, reach.normalized())
		arm.quaternion = arm.quaternion.slerp(aim, w).normalized()
		arm.scale.y = lerpf(1.0, clampf(reach.length() / hand.position.length(), 0.72, 1.26), w)
	var grip := chest * arm_r.transform * hand_r.transform * _driver.transform
	var local := grip.affine_inverse() * target
	# Blend the grip separately from the returning idle tumble so its
	# rotation cannot swap the interpolation arc during cancellation.
	_hammer.rotation = Vector3.ZERO
	_hammer.transform = local if w >= 1.0 else _hammer.transform.interpolate_with(local, w)
	if not dying:
		_hammer.rotate_object_local(Vector3.RIGHT, _tumble_angle * (1.0 - w))


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var wind := smoothstep(0.0, 0.64, t)
	var u := clampf((t - 0.31) / (t + left - 2.55), 0.0, 1.0)
	# Two full revolutions. The second takes less time. Only apply the
	# remaining angle on interruption, so the feet do not unwind twice.
	var phase := TAU * 2.0 * (0.37 * u + 0.63 * u * u)
	var turn := wrapf(phase, -PI, PI)
	var tension := wind * smoothstep(1.84, 2.48, left)
	var inhale := sin(PI * smoothstep(2.44, 1.42, left))
	var throw_up := smoothstep(1.5, 0.91, left)
	var rise := smoothstep(1.11, 0.0, left)
	var size := 1.0 - 0.999 * smoothstep(0.38, 0.02, left)
	var step_l := maxf(0.0, sin(phase * 2.0)) * tension
	var step_r := maxf(0.0, -sin(phase * 2.0)) * tension
	var yaw := Basis(Vector3.UP, turn * w)
	var center := yaw * Vector3(0, 0, -0.15 * tension)
	center.y = hip_height - 0.09 * tension + 0.045 * inhale + 1.1 * rise
	hips.position = hips.position.lerp(center, w)
	hips.rotation = hips.rotation.lerp(Vector3(0, turn, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.27 * tension - 0.12 * inhale, -0.12 * tension, 0.06 * sin(phase)), w)
	head.rotation = head.rotation.lerp(Vector3(0.11 * tension - 0.84 * inhale - 0.74 * throw_up, 0.19 * tension, 0), w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.15 * step_l, w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.15 * step_r, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.46 * step_l + 0.42 * rise, 0, 0.4 * tension), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.46 * step_r + 0.23 * rise, 0, -0.4 * tension), w)
	var angle := lerpf(-1.32 - 0.22 * tension, -PI, throw_up)
	var point := Vector3(-0.04, 0.55 + 0.12 * tension - 0.17 * inhale + 0.6 * throw_up, 0.48 - 0.26 * throw_up)
	# Keep the target in the same turning frame as the hips as the
	# recall fades. Otherwise the local hammer crosses the slerp seam.
	var target := Transform3D(yaw * Basis(Vector3.RIGHT, angle), center + yaw * point)
	_grasp(target, w * wind)
	hips.scale = Vector3.ONE * lerpf(1.0, size, w)
	if fx != null:
		fx.visible = hips.scale.x > 0.52
	_apron.rotation = _apron.rotation.lerp(Vector3(-0.26 * tension, 0.19 * tension, 0.34 * tension), w)
	_tools.rotation.z += 0.51 * tension * w
	_sun.rotation.y += phase * w


func _death_extra(d: float) -> void:
	rotation = Vector3.ZERO
	position.y = 0.0
	var hit := smoothstep(0.0, 0.23, d)
	var knee := smoothstep(0.23, 0.51, d)
	var pull := sin(PI * smoothstep(0.49, 0.73, d))
	var slide := smoothstep(0.7, 0.96, d)
	var thud := sin(PI * smoothstep(0.23, 0.33, d))
	hips.position = Vector3(0, hip_height - 0.43 * knee + 0.09 * pull - 0.13 * slide, 0.05 * knee)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.21 + 0.36 * hit - 0.28 * pull + 0.42 * slide + 0.05 * thud, 0, 0.07 * slide)
	head.rotation = Vector3(-0.19 + 0.34 * knee - 0.43 * pull + 0.38 * slide, -0.12, -0.2 * slide)
	leg_l.rotation = Vector3(1.09 * knee, 0, 0.28)
	leg_r.rotation = Vector3(1.2 * knee, 0, -0.28)
	leg_l.position.y = 0
	leg_r.position.y = 0
	arm_r.rotation = Vector3(-0.71, 0, -0.1)
	arm_l.rotation = Vector3(-0.28 - 0.81 * knee, 0, 0.23)
	_driver.rotation = Vector3(0.38, 0, 0)
	_hammer.transform = Transform3D.IDENTITY
	var floor_y: float = [0.57, 0.61, 0.72][form - 1]
	var at := Vector3(-0.06, floor_y + 0.42 * (1.0 - hit), 0.64)
	var planted := Transform3D(Basis.IDENTITY, at)
	# Let the fists slide while the iron stays planted.
	_grasp(planted, smoothstep(0.0, 0.19, d), 0.23 * slide)
	_tools.rotation = Vector3(-0.41 * knee, 0, 0.23 * slide)
	_apron.rotation = Vector3(-0.73 * knee, 0, 0.0)
	_sun.rotation = Vector3(0, 3.0 * hit + 0.8 * pull, 0)
	for marks in [_runes_l, _runes_r]:
		marks.rotation = Vector3.ZERO
		marks.position.y = -0.04 * slide
	_piston_mat.emission_energy_multiplier = 1.2 * (1.0 - knee)


func on_revive() -> void:
	super()
	_reset_grip()
