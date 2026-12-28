extends "res://entities/models/salvor.gd"
## Kraken Hook, a skin for Salvor: a brass kraken helmet, six arms of the real
## thing growing round his winch, and a ship's anchor for a hook (_hook).
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The big arms, at their roots on his back: 0 to 2 on his left from top to
## bottom, 3 to 5 on his right. rotation.z raises one (left: positive),
## rotation.y sweeps it forward (left: negative).
var _arms: Array[Node3D] = []
## The outer half of each, from its middle joint: same axes as the root, so
## more rotation.z curls it up. Children of _arms.
var _arm_tips: Array[Node3D] = []
## The four arms hanging from the helmet like a beard, from his right to his left.
var _beard: Array[Node3D] = []
## The helmet's two fins. rotation.z flaps one (left: positive lifts it).
var _fin_l: Node3D
var _fin_r: Node3D


func _build() -> void:
	super()
	for s in [1.0, -1.0]:
		for y in [0.62, 0.50, 0.38]:
			_arms.append(pivot(Vector3(0.26 * s, y, -0.30), torso))
			var i := (_arms.size() - 1) % 3
			var mid: Vector3 = [Vector3(0.27, 0.27, 0.02), Vector3(0.38, 0.06, 0.06), Vector3(0.36, -0.13, 0.08)][i]
			_arm_tips.append(pivot(Vector3(mid.x * s, mid.y, mid.z), _arms[-1]))
	for x in [-0.165, -0.055, 0.055, 0.165]:
		_beard.append(pivot(Vector3(x, -0.13, 0.20), head))
	_fin_l = pivot(Vector3(0.17, 0.42, -0.14), head)
	_fin_r = pivot(Vector3(-0.17, 0.42, -0.14), head)
	acts_recall = true
	motion_style({
		"breath_rate": 1.8, "breath": 0.75, "sway_rate": 1.0, "sway": 0.5,
		"fidget": "tilt", "fidget_every": 7.0, "fidget_len": 1.8,
		"bounce": 0.35, "hip_roll": 0.85, "swagger": 0.4, "nod": 0.25, "crouch": 0.2, "tilt": 0.75,
		"atk_lean": 0.5, "atk_twist": 1.0, "atk_recoil": 0.1, "atk_follow": 3.0,
		"cast_snap": 2.0, "cast_accent": "brace", "cast_amp": 1.7,
	})


const SEA_ARMS := ["arms/a", "arms/b", "arms/c", "arms/d"]


var _carry_weight := 0.0


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var action := maxf(maxf(windup_blend, attack_kick), cast_env() if cast_pulse > 0.0 else 0.0)
	var calm := 1.0 - ease01(action * 3.5)
	var roll := gait_wave()
	_carry_weight = move_toward(_carry_weight, move_blend, delta * 9.0)
	var carry := _carry_weight
	var lean_on := 1.0 - carry
	var ft := flourish_t()
	var tap := flourish() * (1.0 - smoothstep(0.41, 0.62, ft))
	var look := flourish() * smoothstep(0.27, 0.55, ft)
	torso.rotation = torso.rotation.lerp(Vector3(0.25 - 0.12 * carry, 0.14 * roll - 0.37 * look, 0.24 * lean_on + 0.19 * roll), calm)
	head.rotation = head.rotation.lerp(Vector3(-0.17 + 0.09 * sin(time * 1.8), -1.14 * look + 0.16 * sin(time), -0.16 * lean_on - 0.11 * roll), calm)
	_arm(arm_l, Vector3(0.08 + 0.61 * roll, 0, 0.32 + 0.49 * look), calm)
	_arm(arm_r, Vector3(-0.51 - 1.85 * carry, 0, -0.31 - 0.16 * carry), calm)
	# Rest the crown of the anchor on the deck. When he lifts it, the
	# shank rotates back past the outside of the shoulder.
	var palm := _hand_tf()
	var grip := palm.origin + Vector3(-0.025, 0.042, 0.0)
	grip.y = lerpf(0.635, grip.y, carry)
	var angle := carry * (1.43 + 0.12 * roll)
	_anchor_at(palm, grip, Basis(Vector3.RIGHT, angle) * Basis(Vector3.UP, -0.32), calm)
	for i in 6:
		var side := 1.0 if i < 3 else -1.0
		var phase := time * 1.92 - 0.83 * i
		var bounce := gait_wave(-0.58 * i)
		var curl := 0.23 * sin(phase) + 0.26 * bounce
		var reach := 0.22 * sin(phase - 0.5) + 0.23 * action
		var tip := 0.44 * sin(phase - 0.95) + 0.27 * gait_wave(-0.58 * i - 0.8)
		var stretch := 1.0
		if i == 0:
			# The high arm combs the brass helmet.
			var scratch := smoothstep(0.08, 0.97, sin(time * 1.3 + 0.7)) * lean_on * calm
			curl += 0.49 * scratch
			reach += 0.57 * scratch
			tip += (1.54 + 0.22 * sin(time * 13.0)) * scratch
		elif i == 1:
			curl += 0.34 * tap
			reach += 0.93 * tap
			tip += (1.86 + 0.35 * sin(ft * TAU * 4.0)) * tap
		elif i == 2:
			var probe := smoothstep(-0.4, 0.82, sin(time * 1.67 + 0.2)) * lean_on * calm
			curl = lerpf(curl, -1.07, probe)
			tip = lerpf(tip, -0.82, probe)
			stretch += 0.91 * probe
		_arms[i].scale = Vector3.ONE * stretch
		_arms[i].rotation = Vector3(0.12 * sin(phase), -side * reach, side * (curl + 0.25 * action))
		_arm_tips[i].rotation = Vector3(0, -side * 0.29 * sin(phase - 0.9), side * (tip + 0.37 * action))
	for i in 4:
		_beard[i].rotation = Vector3(-0.12 + 0.14 * sin(time * 2.1 - i) + 0.21 * roll, 0, 0.12 * sin(time * 1.7 + i) + (i - 1.5) * 0.12 * action)
	_fin_l.rotation.z = 0.15 * sin(time * 1.5) + 0.52 * look + 0.25 * action
	_fin_r.rotation.z = -0.13 * sin(time * 1.5 - 0.6) - 0.33 * look - 0.25 * action


func _anchor_at(palm: Transform3D, point: Vector3, facing: Basis, weight: float) -> void:
	if weight <= 0.0:
		return
	var start := _hook.quaternion
	_set_hook(_hook.position.lerp(palm.affine_inverse() * point, weight))
	var local := palm.basis.get_rotation_quaternion().inverse() * facing.get_rotation_quaternion()
	_hook.quaternion = start.slerp(local, weight).normalized()


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var sea: Node3D = props["arms"]
	sea.visible = w > 0.0
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		sea.transform = Transform3D.IDENTITY
		for i in 4:
			var limb: Node3D = props[SEA_ARMS[i]]
			limb.scale = Vector3.ONE
			limb.rotation = Vector3(0, deg_to_rad(225.0 + 90.0 * i), 0)
		return
	var t := recall_t
	var left := recall_left
	var inspect := smoothstep(0.0, 0.51, t) * (1.0 - smoothstep(1.39, 2.25, t))
	var shrug := sin(PI * smoothstep(1.95, 2.92, t))
	var give := smoothstep(2.62, 3.36, t)
	var take := smoothstep(3.25, 3.95, t)
	var wrap := smoothstep(3.65, maxf(4.34, t + left - 1.5), t)
	var lift := 1.0 - smoothstep(0.28, 1.5, left)
	var close := 1.0 - smoothstep(0.1, 0.83, left)
	var wave := 1.0 - smoothstep(1.09, 1.82, left)
	sea.position.y = 0.66 * lift * w
	sea.scale = Vector3.ONE * maxf(0.001, w * (1.0 - 0.38 * close))
	for i in 4:
		var limb: Node3D = props[SEA_ARMS[i]]
		var emerge := smoothstep(0.36 + i * 0.46, 1.15 + i * 0.46, t)
		var sway := sin(t * 2.2 - 1.63 * i)
		var height := emerge * (0.83 + 0.09 * sway + 0.47 * wrap + 0.35 * lift)
		if i == 0:
			# Leave a gap for his free hand until the last curl.
			height *= 1.0 - 0.47 * wave * (1.0 - close)
		var girth := emerge * (1.0 + 0.62 * wrap + 0.58 * close)
		limb.rotation = Vector3((-0.12 + 0.11 * sway + 0.13 * wrap + 0.34 * close) * w,
				deg_to_rad(225.0 + 90.0 * i) + (0.22 * sway + 0.12 * wrap) * w, 0.09 * sway * w)
		limb.scale = Vector3(girth, height, girth) + Vector3.ONE * 0.001
	hips.position = hips.position.lerp(Vector3(0.17 * wave * (1.0 - close), hip_height + 0.07 * shrug + 1.03 * lift, 0.14 * wave), w)
	hips.scale = Vector3.ONE * (1.0 - 0.24 * wrap * w - 0.73 * close * w)
	hips.visible = close * w < 0.82
	if fx != null:
		fx.visible = lift * w < 0.2
	torso.rotation = torso.rotation.lerp(Vector3(0.42 * inspect - 0.17 * shrug + 0.14 * give, -0.25 * give - 0.21 * wave, -0.13 * wave), w)
	head.rotation = head.rotation.lerp(Vector3(0.47 * inspect - 0.19 * shrug, 0.53 * sin(t * 2.4) - 0.42 * give, 0.21 * shrug), w)
	_arm(arm_r, Vector3(-0.6 - 0.83 * give + 1.19 * take, 0, -0.34 - 0.87 * shrug), w)
	_arm(arm_l, Vector3(-0.26 - 0.53 * shrug - 2.12 * wave, 0.0, 0.33 + 1.04 * shrug + wave * (0.29 + 0.54 * sin(left * 16.0))), w)
	var palm := _hand_tf()
	var offer := palm.origin + Vector3(0, 0.035, 0)
	var receiver: Node3D = props["arms/d"]
	var grasp := sea.transform * (receiver.transform * Vector3(0, 1.23, 0.31))
	_anchor_at(palm, offer.lerp(grasp, take), Basis(Vector3.RIGHT, take * 0.83), w)
	for i in 6:
		var side := 1.0 if i < 3 else -1.0
		var fold := smoothstep(0.05 * i, 0.68 + 0.05 * i, wrap)
		_arms[i].scale = _arms[i].scale.lerp(Vector3.ONE * (1.0 - 0.55 * fold), w)
		_arms[i].rotation.z = lerpf(_arms[i].rotation.z, side * (0.26 * shrug - 0.44 * fold), w * (0.55 + 0.45 * fold))
		_arm_tips[i].rotation.z += side * w * (0.47 * shrug + 0.76 * fold)


func _death_extra(d: float) -> void:
	# Check the fall halfway on six outstretched arms. Lose that support
	# one at a time, with the upper left arm hanging on for one last goodbye.
	var tip := smoothstep(0.0, 0.29, d)
	var drop := smoothstep(0.43, 0.70, d)
	var knock := sin(PI * clampf((d - 0.70) / 0.12, 0.0, 1.0))
	var fall := 0.79 * tip + 0.76 * drop
	rotation.x = -fall
	position.y = 0.04 * tip + 0.34 * drop + 0.045 * knock
	position.z = 0.41 * tip
	hips.position = Vector3(0, hip_height - 0.09 * tip, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(-0.08 * tip + 0.12 * drop, 0, 0)
	head.rotation = Vector3(0.32 * tip - 0.21 * drop, -0.21 * drop, 0)
	leg_l.rotation = Vector3(0.45 * drop, 0, 0.18 * tip)
	leg_r.rotation = Vector3(0.4 * drop, 0, -0.24 * tip)
	arm_l.rotation = Vector3(-1.08 * tip + 0.76 * drop, 0, 0.31 + 0.93 * tip)
	arm_r.rotation = Vector3(-0.51 - 0.45 * tip + 0.73 * drop, 0, -0.31 - 0.89 * tip)
	for i in 6:
		var side := 1.0 if i < 3 else -1.0
		var release := 0.36 + 0.066 * (5 - i) + (0.11 if i == 0 else 0.0)
		var limp := smoothstep(release, release + 0.15, d)
		var slap := sin(PI * clampf((d - release - 0.15) / 0.05, 0.0, 1.0))
		var goodbye := sin(PI * smoothstep(0.48, 0.91, d)) if i == 0 else 0.0
		var bye := goodbye * (1.0 + 0.26 * sin(TAU * smoothstep(0.57, 0.83, d)))
		var brace := tip * (1.0 - limp)
		_arms[i].scale = Vector3.ONE
		_arms[i].rotation = Vector3(0, side * (0.53 * brace - 1.68 * bye + 0.18 * limp - 0.12 * slap),
				side * (-0.62 * brace + (i % 3 - 1) * 0.45 * limp))
		_arm_tips[i].rotation = Vector3(0, side * (0.44 * brace - 0.67 * bye - 0.24 * slap), side * (-0.64 * brace - 0.53 * limp + 0.86 * goodbye * sin(TAU * smoothstep(0.56, 0.84, d))))
	for i in 4:
		_beard[i].rotation = Vector3(0.43 * tip + 0.17 * knock, 0, 0.17 * (i - 1.5) * drop)
	_fin_l.rotation.z = 0.34 * tip - 0.6 * drop
	_fin_r.rotation.z = -_fin_l.rotation.z
	_scale.rotation = Vector3(0.43 * drop, 0, 0.16 * tip)
	_tags.rotation = Vector3(0.36 * drop, 0, -0.24 * tip)
	_drum.rotation.x = TAU * smoothstep(0.0, 0.8, d)
	var palm := transform * _hand_tf()
	var slip := smoothstep(0.06, 0.48, d)
	var cargo := Vector3(-0.61 - 0.27 * slip, 0.635 - 0.42 * slip + 0.15 * sin(PI * slip), 0.18 + 0.27 * slip)
	_anchor_at(palm, cargo, Basis(Vector3.RIGHT, -1.54 * slip) * Basis(Vector3.UP, -0.32), 1.0)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
