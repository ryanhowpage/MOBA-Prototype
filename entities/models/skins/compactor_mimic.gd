extends "res://entities/models/compactor.gd"
## Mimic, a Deep Space skin for Compactor: a treasure chest that eats people.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). What
## was there already carries something new:
##   torso           the chest, with the lower teeth along its front edge
##   _door_l/_door_r the two oak halves of its front, open as before
##   _cube           the heap of coins under the lid (it may still bob and dip)
##   _ram            the coin-studded plate, _warn the one coin that spins on the corner
##   _can            the ring of keys at its back
##   head            only holds _eyes: nothing else is on it
## The tongue hangs out over the doors: swing it up or to a side before they
## open wider than 0.3.

var _lid: Node3D  ## The barrel lid, hinged at the back edge. rotation.x 0 is ajar, 0.30 shuts it, -1.2 throws it open.
var _jaw: Node3D  ## The lower lip with its teeth. +Z pushes it out, rotation.x tips it.
var _eyes: Node3D  ## Both eyes in the dark under the lid. scale.y toward 0 shuts them.
## The tongue in four joints, each hung on the one before: root, lip, bend, tip.
## rotation.x lifts (-) or curls under (+), rotation.y swings it aside.
var _tongue: Array[Node3D] = []
var _lock: Node3D  ## The padlock, hanging open from its hasp on the lid's front.


func _build() -> void:
	super()
	_lamp_mat.albedo_color = Color(1.0, 0.72, 0.08)
	_lamp_mat.emission = Color(1.0, 0.66, 0.05)
	_bay_mat.albedo_color = Color(1.0, 0.76, 0.3)
	_bay_mat.emission = Color(1.0, 0.72, 0.25)
	_lid = pivot(Vector3(0, 1.03, -0.4), torso)
	_jaw = pivot(Vector3(0, 0.98, 0.37), torso)
	_eyes = pivot(Vector3(0, 0.02, -0.12), head)
	_tongue.append(pivot(Vector3(0, 1.06, 0.1), torso))
	_tongue.append(pivot(Vector3(0, 0.06, 0.3), _tongue[0]))
	_tongue.append(pivot(Vector3(0, -0.08, 0.19), _tongue[1]))
	_tongue.append(pivot(Vector3(0, -0.18, 0.05), _tongue[2]))
	_lock = pivot(Vector3(0.0, 0.03, 0.84), _lid)
	acts_recall = true
	motion_style({
		"breath_rate": 1.3, "breath": 0.16, "sway": 0.08, "nod": 0.05, "tilt": 0.06,
		"fidget": "", "fidget_every": 7.2, "fidget_len": 2.65, "bounce": 0.95,
		"hip_roll": 0.79, "swagger": 0.65, "crouch": 0.02,
		"atk_lean": 0.5, "atk_twist": 0.3, "atk_recoil": 0.1, "atk_follow": 2.7,
		"cast_snap": 2.0, "cast_accent": "recoil", "cast_amp": 0.2,
	})


const CORNER := Vector3(-0.435, 1.09, 0.29)


func _fold(amount: float) -> void:
	for limb in [arm_l, arm_r, leg_l, leg_r]:
		limb.scale = Vector3.ONE * (1.0 - 0.99 * amount)
		limb.visible = amount < 0.98


func _pose(delta: float) -> void:
	super(delta)
	if dying:
		if death_t == 0.0:
			_shutdown["fold"] = (1.0 - arm_l.scale.x) / 0.99
			for joint in [_lid, _lock, _jaw, _eyes, _warn] + _tongue:
				_shutdown[joint] = joint.transform
		return
	if time <= 0.0:
		return
	var run := minf(stride_scale, 1.0)
	var free := (1.0 - ease01(maxf(windup_blend, maxf(attack_kick, cast_pulse)) * 3.0)) * (1.0 - _hold_blend)
	if stunned or _chew_t < 0.5 or _spit_t < 0.55:
		free = 0.0
	var rest := idle_weight() * free
	var wave := gait_wave()
	var trail := gait_wave(-0.72)
	var hop := absf(trail) * trail * trail * run
	var breath := smoothstep(0.1, 1.0, sin(time * 1.95 - 0.22)) * rest
	var lick := smoothstep(-0.4, 0.96, sin(time * 2.1 + 0.06))
	# Use the style clock without triggering the press's scrap shake.
	var u := flourish_t() if time >= 3.6 else 1.0
	var snap := smoothstep(0.09, 0.145, u) - smoothstep(0.55, 0.65, u)
	var hide := (smoothstep(0.0, 0.1, u) - smoothstep(0.74, 0.97, u)) * rest
	var peek := sin(PI * clampf((u - 0.54) / 0.35, 0.0, 1.0)) * rest
	var shut := snap * rest
	var dart := tanh(4.0 * sin(time * 1.74)) * (1.0 - shut)
	torso.rotation.z += 0.115 * wave * run * free
	torso.rotation.y += 0.12 * trail * run * free + 0.17 * dart * peek
	torso.rotation.x = lerpf(torso.rotation.x, -0.065 * breath, rest)
	hips.position.y += 0.043 * breath * (1.0 - hide) - 0.54 * hide
	head.rotation.y = lerpf(head.rotation.y, 0.35 * dart, rest)
	for arm: Node3D in [arm_l, arm_r]:
		var side := 1.0 if arm == arm_l else -1.0
		arm.rotation.x = lerpf(arm.rotation.x, -0.08 - 0.22 * breath - 0.64 * side * wave * run, free)
		arm.rotation.z = lerpf(arm.rotation.z, side * (0.045 + 0.13 * breath + 0.34 * run + 0.15 * hop), free)
	_fold(hide)
	_doors(lerpf(_door_l.rotation.y, 0.025 * breath + 0.06 * hop, free))
	var clear := smoothstep(0.065, 0.29, maxf(absf(_door_l.rotation.y), absf(_door_r.rotation.y)))
	_lid.rotation.x = lerpf(-0.18 * breath - 0.23 * hop - 0.36 * clear - 0.19 * attack_kick - 0.17 * peek, 0.30, shut)
	_lock.rotation = Vector3(-_lid.rotation.x + 0.24 * hop, 0, 0.42 * trail * run + 0.16 * dart * peek)
	_jaw.rotation.x = 0.13 * breath + 0.12 * hop + 0.19 * clear
	_eyes.scale.y = maxf(0.01, 1.0 - shut - 0.94 * smoothstep(0.986, 1.0, sin(time * 2.9)))
	_eyes.position.x = 0.066 * dart
	_cube.position.y += 0.12 * hop - 0.19 * shut
	_warn.position = CORNER + Vector3.UP * (0.22 * hop - 0.15 * shut)
	_warn.rotation.x = 0.0
	_warn.rotation.z = 0.46 * trail * run
	var reach := lerpf(0.46 + 0.54 * lick, 1.0, maxf(run, clear)) * (1.0 - 0.98 * hide)
	_tongue[0].scale = Vector3.ONE * reach
	_tongue[0].rotation = Vector3(-0.12 * hop - 0.25 * clear, 0.16 * dart * rest, 0)
	_tongue[1].rotation = Vector3(-0.16 * lick - 0.54 * clear, lerpf(0.72 * trail * run + 0.35 * dart * rest, 1.26, clear), 0)
	_tongue[2].rotation = Vector3(-0.46 * hop - 0.32 * lick, 0, 0.64 * gait_wave(-1.2) * run)
	_tongue[3].rotation = Vector3(-0.48 + 0.58 * sin(time * 4.2) + 0.55 * hop, 0, 0.52 * dart * rest)


func _recall_pose(w: float) -> void:
	if dying:
		return
	var pile: Node3D = props["dungeon"]
	pile.visible = w > 0.0
	pile.position = Vector3.ZERO
	pile.scale = Vector3.ONE
	props["dungeon/lid"].rotation.x = 0.0
	hips.scale = Vector3.ONE
	if w <= 0.0:
		return
	var t := recall_t
	var glance := smoothstep(0.0, 0.32, t) - 2.0 * smoothstep(0.42, 0.91, t) + smoothstep(1.03, 1.42, t)
	var tuck := smoothstep(1.03, 1.82, t)
	var seal := smoothstep(1.5, 1.8, t)
	var check := (smoothstep(2.37, 2.8, t) - smoothstep(0.0, 0.36, t - 3.91)) * smoothstep(1.48, 1.87, recall_left)
	var sink := 1.0 - smoothstep(0.09, 1.5, recall_left)
	var vanish := 1.0 - smoothstep(0.0, 0.72, recall_left)
	var look := tanh(4.0 * sin((t - 2.62) * 4.0))
	var spread := smoothstep(0.54, 1.82, t)
	pile.scale = Vector3.ONE * maxf(0.005, w * spread * (1.0 - vanish))
	pile.position.y = -0.085 * vanish
	props["dungeon/lid"].rotation.x = -1.1 * w * spread * (0.78 + 0.22 * sin(t * 4.0)) * (1.0 - sink)
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.49 * tuck - 0.13 * sink, 0), w)
	hips.scale = Vector3.ONE * (1.0 - 0.994 * sink * w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.1 * absf(glance), 0.61 * glance + 0.075 * check * look, -0.12 * glance), w)
	head.rotation = head.rotation.lerp(Vector3(0, 0.36 * (glance + check * look), 0), w)
	_fold(lerpf((1.0 - arm_l.scale.x) / 0.99, tuck, w))
	arm_l.rotation.z += w * 0.87 * sin(PI * tuck)
	arm_r.rotation.z -= w * 0.87 * sin(PI * tuck)
	_doors(_door_l.rotation.y * (1.0 - w))
	_cube.position.y = lerpf(_cube.position.y, 1.31 - 0.2 * seal, w)
	_warn.position = _warn.position.lerp(CORNER - Vector3.UP * (0.21 * seal), w)
	_tongue[0].scale = _tongue[0].scale.lerp(Vector3.ONE * (1.0 - 0.99 * smoothstep(0.88, 1.48, t)), w)
	_lid.rotation.x = lerpf(_lid.rotation.x, -0.26 + 0.56 * seal - 0.39 * check, w)
	_lock.rotation.x = lerpf(_lock.rotation.x, -_lid.rotation.x + 0.33 * sin(t * 16.0) * (1.0 - seal), w)
	_jaw.rotation.x *= 1.0 - w
	_eyes.scale.y = lerpf(_eyes.scale.y, maxf(0.01, 1.0 - seal + check), w)
	_eyes.position.x = lerpf(_eyes.position.x, 0.07 * (glance + check * look), w)
	_bay_mat.emission_energy_multiplier += w * (4.0 * sink + 0.15 * spread * sin(t * 4.0))


func _death_extra(d: float) -> void:
	super(d)
	var loose := smoothstep(0.0, 0.27, d)
	var spill := smoothstep(0.26, 0.68, d)
	var flop := smoothstep(0.05, 0.44, d)
	var bounce := sin(PI * clampf((d - 0.44) / 0.19, 0.0, 1.0))
	hips.scale = Vector3.ONE
	_fold(float(_shutdown["fold"]) * (1.0 - loose))
	_settle(_lid, Vector3(-1.19 + 0.21 * bounce, 0, 0), flop)
	_settle(_lock, Vector3(1.16 - 0.52 * bounce, 0, 0.08), smoothstep(0.09, 0.65, d))
	_settle(_jaw, Vector3(0.33, 0, 0), loose)
	var eye_start: Transform3D = _shutdown[_eyes]
	_eyes.position.x = lerpf(eye_start.origin.x, 0.0, loose)
	_eyes.scale.y = lerpf(eye_start.basis.get_scale().y, 0.006, smoothstep(0.37, 0.60, d))
	var root_start: Transform3D = _shutdown[_tongue[0]]
	_tongue[0].basis = root_start.basis.orthonormalized().slerp(Basis.from_euler(Vector3(-0.24, 0.32, 0)), loose)
	_tongue[0].scale = root_start.basis.get_scale().lerp(Vector3.ONE * 1.16, loose)
	_settle(_tongue[1], Vector3(-0.32 + 0.44 * spill, 1.22, 0), loose)
	_settle(_tongue[2], Vector3(-0.75 + 0.83 * spill, 0, 0.18), smoothstep(0.04, 0.34, d))
	_settle(_tongue[3], Vector3(-1.1 + 1.32 * spill, 0, 0), smoothstep(0.1, 0.41, d))
	# Trade the rigid heap inside the box for a fan of gold on the floor.
	_cube.position += Vector3(0, -0.61, 0.28) * spill
	_cube.scale = Vector3.ONE * (1.0 - 0.99 * spill)
	var pile: Node3D = props["dungeon"]
	pile.visible = spill > 0.0
	pile.position = Vector3(-0.16 * spill, 0, 0.26 + 0.52 * spill)
	pile.scale = Vector3(1.26, 0.62, 0.83) * maxf(0.005, spill)
	props["dungeon/lid"].rotation.x = -0.78 * bounce
	# The last doubloon spins on edge, hops once and tips flat.
	var drop := clampf((d - 0.57) / 0.32, 0.0, 1.0)
	var skip := sin(PI * clampf((d - 0.89) / 0.1, 0.0, 1.0))
	var coin: Transform3D = _shutdown[_warn]
	var target := Vector3(-1.21, 0.023 + 0.12 * skip, 1.02 + 0.18 * smoothstep(0.89, 1.0, d))
	var chest := hips.transform * torso.transform
	_warn.position = coin.origin.lerp(CORNER, loose).lerp(chest.affine_inverse() * target, drop * drop)
	_warn.position.y += 0.42 * sin(PI * drop)
	_warn.basis = coin.basis.orthonormalized().slerp(Basis.IDENTITY, loose) * Basis(Vector3.UP, TAU * 3.0 * drop)
	var flat := chest.basis.orthonormalized().inverse() * Basis(Vector3.RIGHT, PI / 2.0)
	_warn.basis = _warn.basis.orthonormalized().slerp(flat, smoothstep(0.88, 0.99, d))


func on_revive() -> void:
	super()
	_fold(0.0)
	hips.scale = Vector3.ONE
	_cube.scale = Vector3.ONE
	_warn.position = CORNER
	_turn = 0.0
	_warn.rotation = Vector3.ZERO
	_eyes.position.x = 0.0
	_eyes.scale = Vector3.ONE
	for joint in [_lid, _jaw, _lock] + _tongue:
		joint.transform = Transform3D(Basis.IDENTITY, joint.position)
	_recall_pose(0.0)
