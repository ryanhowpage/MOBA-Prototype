extends "res://entities/models/vigil.gd"
## Grave Guard, a skin for Vigil. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/vigil_grave_guard.py) and rest at zero turn.
## The headstone hangs on Vigil's own _shield.

## Six candles on the ledge behind her shoulders, from her right to her left.
## Each stands on its pivot: scale y melts it, and its flame follows.
var _candles: Array[Node3D] = []
var _ivy: Array[Node3D] = []  ## Loose strands: left end of the ledge, right end, back of the helm. Turn x or z to swing them.
var _sword: Node3D  ## The stone sword, in the right fist; it leans 35 degrees forward of the arm.
var _cloak: Node3D  ## Turn x to blow it back (positive swings it out).


func _build() -> void:
	super()
	for a in [-88.0, -68.0, -50.0, 50.0, 68.0, 88.0]:
		_candles.append(pivot(Vector3(sin(deg_to_rad(a)) * 0.43, 0.77, -0.02 - cos(deg_to_rad(a)) * 0.215), torso))
	_ivy.append(pivot(Vector3(0.46, 0.7, 0.02), torso))
	_ivy.append(pivot(Vector3(-0.46, 0.7, 0.02), torso))
	_ivy.append(pivot(Vector3(0, 0.2, -0.185), head))
	_sword = pivot(Vector3(0, -0.02, 0), hand_r)
	_cloak = pivot(Vector3(0, 0.65, -0.21), torso)
	acts_recall = true
	stride = 0.60
	foot_lift = 0.135
	step_scale = 1.04
	motion_style({
		"breath_rate": 1.5, "breath": 0.0, "sway": 0.0,
		"fidget": "tilt", "fidget_every": 10.0, "fidget_len": 2.0,
		"bounce": 0.08, "hip_roll": 0.05, "swagger": 0.28, "nod": 0.04, "crouch": 0.0, "tilt": 0.04,
		"atk_lean": 0.7, "atk_twist": 0.5, "atk_follow": 2.9,
		"cast_snap": 1.9, "cast_accent": "lean", "cast_amp": 1.2,
	})


# The sculpted blade points down, pitched 35 degrees from the fist.
# Orient the fist with it so the grip never leaves the palm.
func _turn(from: Basis, to: Basis, w: float) -> Basis:
	var a := from.orthonormalized().get_rotation_quaternion()
	var b := to.orthonormalized().get_rotation_quaternion()
	return Basis(a.slerp(b, w).normalized()).orthonormalized()


func _guard(w: float, march: float, salute: float, knee: float) -> void:
	if sculpted != null:
		sculpted.stiff[arm_r] = w
		sculpted.stiff[arm_l] = w
	if w <= 0.0:
		return
	var chest := hips.transform * torso.transform
	var shoulder := chest * arm_r.position
	var target := Vector3(-0.055 - 0.32 * march - 0.12 * salute, 1.163 + 0.12 * march + 0.38 * salute, 0.32 + 0.23 * knee)
	target.y += hips.position.y - lerpf(hip_height, 0.49, knee)
	target.z += hips.position.z
	var reach := chest.basis.inverse() * (target - shoulder).normalized()
	arm_r.basis = _turn(arm_r.basis, Basis(Quaternion(Vector3.DOWN, reach)), w)
	var blade := Basis(Vector3.RIGHT, deg_to_rad(35.0) - 0.55 * march - 2.96 * salute)
	hand_r.basis = _turn(hand_r.basis, (chest.basis * arm_r.basis.orthonormalized()).inverse() * blade, w)
	var shield_out := maxf(march, salute)
	var left := Vector3(-0.22 + 0.33 * shield_out + 0.14 * knee, -0.39 + 0.35 * knee, 0.41 + 0.12 * knee)
	arm_l.basis = _turn(arm_l.basis, Basis(Quaternion(Vector3.DOWN, left.normalized())), w)
	_shield.position = _shield.position.lerp(Vector3.ZERO, w)
	var face := Basis(Vector3.UP, 0.5 - 0.79 * shield_out)
	_shield.basis = _turn(_shield.basis, (chest.basis * arm_l.basis).inverse() * face, w)
	_fist_l.transform = _shield.transform


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var action := maxf(maxf(attack_kick, windup_blend), cast_env() if cast_pulse > 0.0 else 0.0)
	var guard := (1.0 - _stun_blend) * (1.0 - ease01(action / 0.22))
	var march := minf(stride_scale, 1.0)
	var listen := flourish()
	var ft := flourish_t()
	# The feet keep the measured distance of the shared walk. The weight
	# shifts early, then holds over the planted boot until the next step.
	var hold := clampf(1.75 * cos(gait_phase), -1.0, 1.0) * march
	hips.position.x = lerpf(hips.position.x, 0.057 * hold, guard)
	hips.position.y = lerpf(hips.position.y, gait_hip(), guard)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0.038 * step, 0), guard)
	torso.rotation = torso.rotation.lerp(Vector3(-0.042 * listen, -0.038 * step, -0.036 * hold), guard)
	head.rotation = head.rotation.lerp(Vector3(0.29 - 0.72 * listen - 0.26 * march,
			0.56 * listen * ease01((ft - 0.13) / 0.31), 0.05 * listen), guard)
	_guard(guard, march, 0.0, 0.0)
	_cloak.rotation = Vector3(0.36 * march + 0.16 * gait_wave(-0.91) + 0.32 * action, 0, 0.1 * hold)
	for i in _ivy.size():
		var lag := 0.6 * i
		_ivy[i].rotation = Vector3(0.22 * gait_wave(-lag) + 0.34 * action, 0,
				0.29 * gait_wave(-0.83 - lag) + 0.14 * listen * sin(TAU * ft - lag))


func _recall_pose(w: float) -> void:
	var arch: Node3D = props["arch"]
	arch.visible = w > 0.0
	if w <= 0.0:
		arch.transform = Transform3D.IDENTITY
		return
	var t := recall_t
	var rise := ease01(t / 1.1)
	var salute := ease01((t - 0.22) / 0.89) * (1.0 - ease01((t - 2.45) / 0.92))
	var back := ease01((t - 1.59) / 1.02)
	var plant := ease01((t - 2.96) / 0.52)
	var bow := ease01((t - 3.34) / 0.78)
	var lift := 0.92 * ease01((1.53 - recall_left) / 1.53)
	arch.scale = Vector3.ONE * maxf(0.001, w)
	arch.position.y = w * (-2.48 * (1.0 - rise) + lift)
	var first := ease01((t - 1.49) / 0.64)
	var second := ease01((t - 2.07) / 0.64)
	hips.position = hips.position.lerp(Vector3(0.07 * (first - second), hip_height + 0.08 * back + lift, -0.3 * back), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.3 * (first - back), 0, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.3 * (second - back), 0, 0), w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.14 * sin(PI * first), w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.14 * sin(PI * second), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.1 * salute + 0.055 * bow, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.22 - 0.48 * salute + 0.38 * bow, 0, 0), w)
	_guard(w, 0.0, salute, 0.0)
	_cloak.rotation = _cloak.rotation.lerp(Vector3(-0.16 * sin(PI * back), 0, 0), w)
	for i in _ivy.size():
		var trail := sin(PI * ease01((t - 1.62 - 0.07 * i) / 1.34))
		_ivy[i].rotation = _ivy[i].rotation.lerp(Vector3(-0.21 * trail, 0, 0.12 * sin(PI * plant)), w)
	_tag.rotation = _tag.rotation.lerp(Vector3.ZERO, w)
	_lamp.rotation = _lamp.rotation.lerp(Vector3.ZERO, w)
	_tail_l.rotation = _tail_l.rotation.lerp(Vector3.ZERO, w)
	_tail_r.rotation = _tail_r.rotation.lerp(Vector3.ZERO, w)


func _death_extra(d: float) -> void:
	# Keep the sword planted as the right knee drops and the helmet follows.
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	var knee := ease01((d - 0.09) / 0.43)
	var bow := ease01((d - 0.35) / 0.32)
	hips.position = Vector3(0, hip_height - 0.49 * knee, -0.09 * knee)
	hips.rotation = Vector3.ZERO
	leg_r.rotation = Vector3(0.395 * knee, 0, -0.09 * knee)
	leg_l.rotation = Vector3(-1.225 * knee, 0, 0.09 * knee)
	leg_l.position.y = foot_lift * knee
	leg_r.position.y = foot_lift * knee
	torso.rotation = Vector3(0.21 * bow, 0, 0)
	head.rotation = Vector3(0.26 + 0.58 * bow, 0, 0)
	_guard(1.0, 0.0, 0.0, knee)
	_cloak.rotation = Vector3(0.51 * knee, 0, 0)
	for i in _ivy.size():
		_ivy[i].rotation = Vector3(-0.21 * bow + 0.23 * sin(PI * ease01((d - 0.23 - 0.045 * i) / 0.4)), 0, 0)
	# A travelling line of spent wicks. The last light holds alone.
	for i in _candles.size():
		var start := 0.88 if i == 5 else 0.16 + 0.112 * i
		_candles[i].scale.y = 1.0 - 0.96 * ease01((d - start) / 0.095)


func on_revive() -> void:
	super()
	for candle in _candles:
		candle.scale = Vector3.ONE
	_recall_pose(0.0)
