extends "res://entities/models/lagrange.gd"
## Balancing Stones, a skin for Lagrange. The pivots hold parts of the skin's
## mesh (tools/voyager_meshes/skins/lagrange_balancing_stones.py) and rest at
## zero turn. Each stone turns round its own middle.

var _core: Array[Node3D] = []  ## The body's three stones: belly, ribs, shoulders.
var _stack: Array[Node3D] = []  ## The three stones over the face stone, bottom to top.
var _tree: Node3D  ## The ledge at the back with the bonsai; its foot is the stone's middle.


func _build() -> void:
	super()
	for y in [0.17, 0.385, 0.62]:
		_core.append(pivot(Vector3(0, y, 0), torso))
	for y in [0.225, 0.352, 0.452]:
		_stack.append(pivot(Vector3(0, y, 0), head))
	_tree = pivot(Vector3(0.1, 0.86, -0.3), torso)
	acts_recall = true
	motion_style({
		"breath_rate": 1.55, "breath": 0.35, "sway_rate": 0.75, "sway": 0.3,
		"fidget": "tilt", "fidget_every": 10.5, "fidget_len": 2.0,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 0.5, "crouch": 0.0, "tilt": 0.0,
		"atk_lean": 0.5, "atk_twist": 0.2, "atk_follow": 2.9,
		"cast_snap": 2.0, "cast_accent": "dip", "cast_amp": 1.2,
	})


const BODY_Y := Vector3(0.17, 0.385, 0.62)
const CROWN_Y := Vector3(0.225, 0.352, 0.452)


# Reset pivots the underlying pose doesn't write, including the offsets
# of children whose parent rolled away underneath them.
func _rest_stones() -> void:
	head.position = Vector3(0, 0.7875, 0)
	_gyro.position = Vector3(0, 0.02, 0)
	_tree.transform = Transform3D(Basis.IDENTITY, Vector3(0.1, 0.86, -0.3))
	for i in 3:
		_core[i].transform = Transform3D(Basis.IDENTITY, Vector3(0, BODY_Y[i], 0))
		_stack[i].transform = Transform3D(Basis.IDENTITY, Vector3(0, CROWN_Y[i], 0))
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var hand := hand_l if i == 0 else hand_r
		var leg := leg_l if i == 0 else leg_r
		arm.position = Vector3(0.385 * side, 0.59, 0)
		hand.transform = Transform3D(Basis.IDENTITY, Vector3(0, -ARM_LEN, 0))
		leg.position = Vector3(0.18 * side, 0, 0)
		_buoys[i].rotation = Vector3.ZERO
		_fins[i].position = Vector3(-0.14 * side, 0.42, -0.22)


func _pose(delta: float) -> void:
	if time > 0.0:
		_rest_stones()
	super(delta)
	if time <= 0.0:
		return
	var actor := get_parent()
	var jumping: bool = actor != null and actor.get("jump_time") != null and actor.jump_time > 0.0
	var winding: bool = actor != null and actor.get("orbit_windup") != null and actor.orbit_windup > 0.0
	var busy := maxf(maxf(windup_blend, attack_kick), cast_env() if cast_pulse > 0.0 else 0.0)
	var calm := 0.0 if jumping or winding else 1.0 - ease01(busy * 4.0)
	var glide := move_blend
	var ft := flourish_t()
	var tip := flourish() * (1.0 - smoothstep(0.42, 0.71, ft))
	var counter := flourish() * sin(PI * smoothstep(0.21, 0.93, ft))
	var drift := sin(time * 1.55)
	hips.position = hips.position.lerp(Vector3(0, hip_height + 0.055 + 0.075 * glide + 0.012 * drift, 0), calm)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, calm)
	torso.rotation = torso.rotation.lerp(Vector3(0.05 * glide, 0, -0.16 * counter), calm)
	head.rotation = head.rotation.lerp(Vector3(-0.05 * glide, 0.075 * drift, -0.14 * counter), calm)
	head.position += Vector3(0.045 * counter, 0.073 + 0.027 * sin(time * 1.55 - 1.8), -0.12 * glide) * calm
	for i in 3:
		var pulse := sin(time * 1.55 - i * 0.54)
		var wake := glide * sin(gait_phase - 0.54 * i)
		_core[i].position += Vector3(0.035 * wake, 0.024 * i + 0.021 * pulse, -glide * 0.036 * i + 0.034 * wake) * calm
		_core[i].rotation.z = (0.035 * pulse - 0.08 * counter) * calm
		var lag := sin(gait_phase - 1.7 - i * 0.47)
		_stack[i].position += Vector3(-0.045 * i * tip + 0.035 * glide * lag,
				0.026 * (i + 1) + 0.019 * sin(time * 1.55 - 2.3 - 0.54 * i),
				glide * (0.04 * lag - 0.03 * i)) * calm
		_stack[i].rotation.z = calm * (tip * (0.08 + 0.18 * i * i) - 0.21 * counter)
	_tree.rotation.x = 0.065 * drift + 0.22 * glide * sin(gait_phase - 1.4) + 0.23 * busy
	_tree.rotation.z = -0.23 * counter
	_tree.position.z -= 0.16 * glide * calm
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var leg := leg_l if i == 0 else leg_r
		leg.rotation = leg.rotation.lerp(Vector3(0.14 * glide + side * 0.05 * glide * sin(gait_phase), 0, 0.045 * side), calm)
		leg.position.y *= 1.0 - calm
		_arm(arm, Vector3(0.26 * glide, 0, 0.19 * side + 0.39 * counter), calm)
		_buoys[i].position.y += calm * (0.032 + 0.03 * sin(time * 1.55 + side))
	_gyro.rotation.x *= 1.0 - 0.88 * calm


# Higher ranks float first and leave first. The lift is measured from the
# floor, so a child never gets its parent's rise twice.
func _lift(rank: float) -> float:
	var spread := smoothstep(0.23 * (9.0 - rank), 0.23 * (9.0 - rank) + 0.78, recall_t)
	var exit := maxf(0.0, 1.5 - recall_left - 0.103 * (9.0 - rank))
	return (0.16 + rank * 0.084) * spread + 6.0 * smoothstep(0.0, 0.91, exit)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var turn := 0.56 * recall_t
	var fan := smoothstep(0.2, 2.5, recall_t)
	var base := _lift(1.0)
	var face := _lift(6.0)
	hips.position = hips.position.lerp(Vector3(0, hip_height + base, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3.ZERO, w)
	head.position = head.position.lerp(Vector3(0, 0.7875 + face - base, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0, 0.32 * sin(turn), 0), w)
	for i in 3:
		var side := 1.0 if i != 1 else -1.0
		var body := _core[i]
		body.position = body.position.lerp(Vector3(0.07 * side * fan, BODY_Y[i] + _lift(i + 2.0) - base, 0.025 * i), w)
		body.quaternion = body.quaternion.slerp(Quaternion(Vector3.UP, side * turn), w)
		var cap := _stack[i]
		cap.position = cap.position.lerp(Vector3(0, CROWN_Y[i] + _lift(i + 7.0) - face, 0), w)
		cap.quaternion = cap.quaternion.slerp(Quaternion(Vector3.UP, -side * turn * 1.35), w)
	_tree.position = _tree.position.lerp(Vector3(0.1 + 0.23 * fan, 0.86 + _lift(5.5) - base, -0.3 - 0.19 * fan), w)
	_tree.rotation = _tree.rotation.lerp(Vector3(0, 0.5 * sin(turn), 0), w)
	_gyro.rotation.x *= 1.0 - w
	_gyro.position.y = lerpf(_gyro.position.y, 0.02 + _lift(1.5) - base, w)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var hand := hand_l if i == 0 else hand_r
		var leg := leg_l if i == 0 else leg_r
		var lift := _lift(3.5)
		arm.position = arm.position.lerp(Vector3((0.385 + 0.34 * fan) * side, 0.59 + lift - base, 0), w)
		arm.rotation = arm.rotation.lerp(Vector3(0, side * 0.62 * sin(turn), 0), w)
		hand.position.y = lerpf(hand.position.y, -ARM_LEN + _lift(2.0) - lift, w)
		_buoys[i].position.y = lerpf(_buoys[i].position.y, 0.12 + _lift(5.0) - lift, w)
		_buoys[i].quaternion = _buoys[i].quaternion.slerp(Quaternion(Vector3.UP, side * turn), w)
		leg.position = leg.position.lerp(Vector3(side * (0.18 + 0.12 * fan), _lift(0.0) - base, 0), w)
		leg.rotation = leg.rotation.lerp(Vector3(0, 0.44 * side * sin(turn), 0), w)
		_fins[i].position = _fins[i].position.lerp(Vector3(-side * 0.45, 0.42 + _lift(4.4) - base, -0.42), w)
		_fins[i].rotation = _fins[i].rotation.lerp(Vector3(0, 0.47 * sin(turn), -0.4 * side), w)


func _death_extra(d: float) -> void:
	# A single loose cap, a beat of stillness, then the support goes.
	position.y = 0.0
	scale = Vector3.ONE
	rotation = Vector3.ZERO
	var slip := smoothstep(0.0, 0.19, d)
	var fall := pow(clampf((d - 0.34) / 0.34, 0.0, 1.0), 2.0)
	var roll := smoothstep(0.36, 0.93, d)
	var hop := sin(PI * clampf((d - 0.68) / 0.15, 0.0, 1.0))
	var low := lerpf(0.915, 0.125, fall) + 0.048 * hop
	hips.position = Vector3(0, low, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3.ZERO
	_gyro.rotation = Vector3(0, _spin + 0.86 * roll, 0)
	_gyro.position.y = lerpf(0.02, -0.04, fall)
	head.position = Vector3(-0.06 * roll, lerpf(0.86, 0.025, fall) + 0.13 * hop, 0.81 * roll)
	head.rotation = Vector3(-0.18 * roll, -0.36 * roll, TAU * roll)
	for i in 3:
		var side := 1.0 if i != 1 else -1.0
		var body := _core[i]
		body.position = Vector3((0.44 if i == 0 else -0.46 if i == 1 else 0.0) * roll,
				lerpf(BODY_Y[i] + 0.024 * i, 0.012 * i - 0.025, fall) + 0.085 * hop,
				(0.34 if i < 2 else -0.49) * roll)
		body.rotation = Vector3(0, side * roll, side * PI * roll)
		# The crown has to leave the spinning face in model space.
		var cap := _stack[i]
		var loose := slip if i == 2 else 0.0
		var at := Vector3(0.17 * loose + (i - 1) * 0.72 * roll,
				lerpf(0.86 + CROWN_Y[i] + 0.026 * (i + 1) - 0.04 * loose, -0.061, fall) + 0.16 * hop,
				(1.09 if i == 1 else 0.72) * roll)
		var spin := Basis(Vector3.BACK, -0.62 * loose + side * TAU * roll)
		cap.transform = head.transform.affine_inverse() * Transform3D(spin, at)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var leg := leg_l if i == 0 else leg_r
		leg.rotation = Vector3(1.57 * fall, -0.49 * side * roll, 0)
		leg.position = Vector3(side * (0.18 + 0.26 * roll), 0.025 * fall + 0.19 * sin(PI * fall), -0.13 * roll)
		arm.position = Vector3(side * (0.385 + 0.49 * roll), 0.59 * (1.0 - fall), -0.31 * roll)
		arm.rotation = Vector3(-1.57 * fall, 0.16 * side * roll, 0.19 * side * (1.0 - fall))
		var pebble := Vector3(side * (0.42 + 0.64 * roll), lerpf(0.75, -0.055, fall) + 0.1 * hop, -0.57 * roll)
		_buoys[i].transform = arm.transform.affine_inverse() * Transform3D(Basis(Vector3.BACK, side * TAU * roll), pebble)
		_fins[i].position = Vector3(-side * (0.14 + 0.36 * roll), lerpf(0.42, -0.047, fall), -0.22 - 0.74 * roll)
		_fins[i].rotation = Vector3(-0.17 * (1.0 - fall), 0, -side * (0.14 + 1.43 * fall))
	# Let the broad rear stone finish rolling before the garden touches it.
	var land := pow(clampf((d - 0.37) / 0.52, 0.0, 1.0), 2.0)
	var nod := sin(PI * clampf((d - 0.89) / 0.1, 0.0, 1.0))
	_tree.position = Vector3(0.1 * (1.0 - roll), lerpf(1.775, 0.30, land) - low + 0.028 * nod, -0.3 - 0.19 * roll)
	_tree.rotation = Vector3(0, 0.42 * roll, 0.26 * sin(PI * land) - 0.08 * nod)
