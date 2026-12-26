extends "res://entities/models/oort.gd"
## Mammoth, a skin for Oort. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/oort_mammoth.py) and rest at zero turn.

var _trunk: Array[Node3D] = []  ## Root, middle and tip; each hangs on the one before. Turn x to curl it.
var _ear_l: Node3D
var _ear_r: Node3D
## The long hair from the belt to the shins, left and right half: turn x to
## swing it to the front or back, z to the sides.
var _wool_l: Node3D
var _wool_r: Node3D
var _shield: Node3D  ## The painted hide on the right forearm.


func _build() -> void:
	super()
	var at := head
	for p in [Vector3(0, 0.02, 0.26), Vector3(0, -0.25, 0.1), Vector3(0, -0.24, 0.01)]:
		at = pivot(p, at)
		_trunk.append(at)
	_ear_l = pivot(Vector3(0.21, 0.1, -0.02), head)
	_ear_r = pivot(Vector3(-0.21, 0.1, -0.02), head)
	_wool_l = pivot(Vector3(0.2, 0.06, 0), hips)
	_wool_r = pivot(Vector3(-0.2, 0.06, 0), hips)
	_shield = pivot(Vector3.ZERO, hand_r)
	acts_recall = true
	stride = 0.56
	arm_swing = 0.23
	foot_lift = 0.082
	motion_style({
		"breath_rate": 1.12, "breath": 1.15, "sway_rate": 1.12, "sway": 0.68,
		"fidget": "chest", "fidget_every": 10.0, "fidget_len": 2.8,
		"bounce": 1.24, "hip_roll": 0.74, "swagger": 1.04, "nod": -0.56, "tilt": 0.69,
		"atk_lean": 0.4, "atk_twist": 0.8, "atk_recoil": 0.2, "atk_follow": 2.6,
		"cast_snap": 1.9, "cast_accent": "dip", "cast_amp": 1.3,
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		scale = Vector3.ONE
		position = Vector3.ZERO
	super(delta)
	if time <= 0.0:
		return
	var live := 0.0 if dying else 1.0
	var calm := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env()) * live
	var quiet := idle_weight() * calm
	var rock := sin(time * 1.12) * quiet
	var trail := sin(time * 1.12 - 0.82) * quiet
	var call := flourish() * live
	var ring := sin(time * 19.0) * call * call
	var load := gait_wave(PI / 2) * calm
	var lag := gait_wave(-0.85) * live
	var hit := pow(absf(sin(gait_phase - 0.3)), 6.0) * move_blend * calm
	var react := (attack_kick + cast_env()) * live
	# Let the shoulder take the impact. The great ivory tips stay level.
	hips.position.x += 0.074 * rock + 0.027 * load
	leg_l.rotation.z -= 0.08 * rock
	leg_r.rotation.z -= 0.08 * rock
	torso.rotation.z -= 0.115 * rock + 0.12 * load
	torso.rotation.x += 0.06 * hit - 0.12 * call
	head.rotation.z += 0.075 * rock + 0.1 * load
	head.rotation.y += 0.17 * trail - 0.11 * lag * calm
	head.rotation.x -= 0.49 * call + 0.094 * hit + 0.035 * move_blend * calm
	arm_l.rotation.z += 0.21 * calm + 0.34 * call
	arm_r.rotation.z -= 0.22 * calm + 0.36 * call
	arm_r.rotation.x -= 0.2 * calm
	# The lower joints trail the root on the way up and unroll on release.
	var u := flourish_t()
	var curl := call * ease01(u / 0.38)
	var swing := (1.0 - call) * (0.33 * trail + 0.28 * lag)
	_trunk[0].rotation = Vector3(-0.09 - 0.94 * call - 0.27 * react + 0.08 * lag, 0, swing)
	_trunk[1].rotation = Vector3(-0.12 - 0.69 * curl + 0.1 * lag, 0, 0.54 * swing + 0.056 * ring)
	_trunk[2].rotation = Vector3(-0.23 - 0.34 * curl + 0.16 * trail, 0, -0.27 * swing + 0.09 * ring)
	_ear_l.rotation = Vector3(0, -0.36 * call + 0.09 * lag, 0.24 * call + 0.12 * ring)
	_ear_r.rotation = Vector3(0, 0.36 * call - 0.09 * lag, -0.24 * call - 0.12 * ring)
	_wool_l.rotation = Vector3(0.29 * lag + 0.13 * react, 0, 0.13 * trail + 0.11 * ring + 0.16 * call)
	_wool_r.rotation = Vector3(-0.29 * lag + 0.13 * react, 0, 0.13 * trail - 0.11 * ring - 0.16 * call)
	_shield.rotation = Vector3(0.16 * lag, 0.17 * quiet, -0.09 * ring)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var wall: Node3D = props["wall"]
	wall.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		wall.transform = Transform3D.IDENTITY
		return
	var t := recall_t
	var up := ease01(t / 0.87)
	var phase := clampf((t - 0.55) / maxf(0.1, t + recall_left - 2.05), 0.0, 1.0)
	var turn := ease01(phase / 0.26)
	var touch := sin(PI * ease01((phase - 0.23) / 0.28))
	var back := ease01((phase - 0.47) / 0.22)
	var retreat := ease01((phase - 0.66) / 0.34)
	var profile := ease01((phase - 0.75) / 0.25)
	var lift := 0.73 * ease01((1.39 - recall_left) / 1.39)
	wall.transform = Transform3D.IDENTITY
	wall.scale = Vector3(1, maxf(0.001, up * w), 1)
	wall.position.y = (lift - 0.08 * sin(PI * up)) * w
	# Step round to the herd. Reach for the worn centre, draw back, then
	# retrace the last two steps into the gap below the sun.
	var pace := turn * 2.0 + back * 2.0 + retreat * 2.0
	var step_wave := sin(TAU * pace)
	var march := sin(PI * pace)
	var yaw := PI * (turn - back) + PI * 0.5 * ease01((phase - 0.72) / 0.19)
	hips.rotation = hips.rotation.lerp(Vector3(0, yaw, 0), w)
	hips.position = hips.position.lerp(Vector3(0.052 * step_wave - 0.09 * profile,
			hip_height + 0.025 * absf(march) - 0.047 * touch + lift,
			0.31 * turn * (1.0 - back) - 0.57 * retreat), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.23 * march - 0.19 * profile, 0, 0), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.23 * march + 0.21 * profile, 0, 0), w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.09 * maxf(0, step_wave), w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.09 * maxf(0, -step_wave), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.13 * touch, 0.18 * march, -0.06 * step_wave), w)
	head.rotation = head.rotation.lerp(Vector3(0.16 * touch, 0.42 * sin(PI * turn) - 0.39 * sin(PI * back), 0), w)
	_arm(arm_l, Vector3(0.28 * march + 0.19 * profile, 0, 0.16), w)
	_arm(arm_r, Vector3(-0.31 * march - 0.27 * profile, 0, -0.2), w)
	_trunk[0].rotation = _trunk[0].rotation.lerp(Vector3(-0.46 * touch + 0.2 * profile, 0, 0.18 * march), w)
	_trunk[1].rotation = _trunk[1].rotation.lerp(Vector3(-0.21 * touch, 0, 0.13 * march), w)
	_trunk[2].rotation = _trunk[2].rotation.lerp(Vector3(-0.43 * touch - 0.2 * profile, 0, 0), w)
	var still := 1.0 - w * retreat
	_ear_l.rotation *= still
	_ear_r.rotation *= still
	_wool_l.rotation *= still
	_wool_r.rotation *= still
	_shield.rotation *= still
	_ring.rotation.z *= still
	_collar.rotation.y *= still
	_tongs.rotation *= still
	_charm.rotation *= still
	for chain in _chains:
		chain.rotation.z *= still
	# Press the entire silhouette into the stone, including the root-bound
	# hem. Keep the slab itself in world proportions as the figure flattens.
	var flat := w * profile
	var slab := wall.transform
	scale = Vector3.ONE.lerp(Vector3(0.46, 0.57, 0.05), flat)
	position = hips.position * (Vector3.ONE - scale) - Vector3.UP * 0.14 * flat
	wall.transform = transform.affine_inverse() * slab
	if fx != null:
		fx.visible = flat < 0.55


func _death_extra(d: float) -> void:
	var brace := ease01(d / 0.29)
	var sit := ease01((d - 0.21) / 0.32)
	var bow := ease01((d - 0.41) / 0.28)
	var cover := ease01((d - 0.55) / 0.37)
	var curl := ease01((d - 0.77) / 0.21)
	position.y = 0.0
	hips.position = Vector3(0, hip_height - 0.24 * brace - 0.36 * sit, -0.26 * sit)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.79 * brace - 0.33 * sit + 0.61 * bow, 0, 0)
	head.rotation = Vector3(-0.42 * brace + 0.17 * sit - 0.29 * bow, 0, 0)
	leg_l.rotation = Vector3(-0.81 * brace - 0.52 * sit, 0, 0.19 * sit)
	leg_r.rotation = Vector3(-0.81 * brace - 0.52 * sit, 0, -0.19 * sit)
	_arm(arm_l, Vector3(-0.66, 0, 0.28), brace)
	_arm(arm_r, Vector3(-0.66, 0, -0.31), brace)
	_trunk[0].rotation = Vector3(-0.09 - 0.82 * bow, 0, 0.29 * sit)
	_trunk[1].rotation = Vector3(-0.12 - 0.37 * bow, 0, 0.36 * bow)
	_trunk[2].rotation = Vector3(-0.23 + 0.25 * bow - 1.06 * curl, 0, 0.31 * curl)
	_ear_l.rotation.z = -0.62 * bow
	_ear_r.rotation.z = 0.62 * bow
	_wool_l.rotation = Vector3(0.41 * sit, 0, 0.56 * sit)
	_wool_r.rotation = Vector3(0.41 * sit, 0, -0.56 * sit)
	_collar.rotation.y = _collar_release
	_ring.rotation.z = 0.0
	for chain in _chains:
		chain.rotation.z = 0.0
	var snow: Node3D = props["snow"]
	snow.visible = cover > 0.0
	snow.position.z = 0.06
	snow.scale = Vector3(1.18, 1.04, 1.24) * maxf(0.001, cover)
	if fx != null:
		fx.visible = cover < 0.4


func on_revive() -> void:
	super()
	var snow: Node3D = props["snow"]
	snow.visible = false
	snow.transform = Transform3D.IDENTITY
	_recall_pose(0.0)
