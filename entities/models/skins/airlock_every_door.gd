extends "res://entities/models/airlock.gd"
## Every Door (Flagship), a skin for Airlock: pivots of its own, the same in
## every form. The mesh hangs on them
## (tools/voyager_meshes/skins/airlock_every_door.py). The keys are the two
## blades (`_blades`). `_ring` turns only the small doors (form 3), and
## `_panels` hold nothing.

## How far the big door stands open at rest in each form (radians).
const AJAR := [0.0, 0.0, 1.1, 1.3]

## The big door's frame on its back. It does not turn with `_ring`.
var _frame: Node3D
## The door leaf, hinged at its left (+X). rotation.y opens it backward, away
## from the body: 0 is shut, -1.9 all the way back. Form 3's leaf is two halves,
## and this is the left one.
var _leaf: Node3D
var _leaf_r: Node3D  ## Form 3's right half (rotation.y is positive to open); empty before.
var _flap: Node3D  ## The letter slot's flap on the leaf. rotation.x lifts it (negative is out).
var _ivy: Node3D  ## Loose ivy on the frame's upper corner (form 2; a gold garland in form 3). rotation.x and z sway it.
## The six small doors round the frame (form 3 only): each its own little
## leaf, hinged at its side. A negative rotation.y opens it.
var _small: Array[Node3D] = []


func _build() -> void:
	super()
	_frame = pivot(Vector3(0, 0.5, -0.17), torso)
	_leaf = pivot(Vector3(0.215, 0, -0.03), _frame)
	_leaf_r = pivot(Vector3(-0.215, 0, -0.03), _frame)
	_flap = pivot(Vector3(-0.215, 0.012, -0.022), _leaf)
	_ivy = pivot(Vector3(-0.22, 0.38, -0.05), _frame)
	for i in 6:
		var a := TAU * i / 6.0
		var hold := pivot(Vector3(sin(a), cos(a), 0.0) * 0.372, _ring)
		hold.rotation.z = -a
		_small.append(pivot(Vector3(0.042, 0, -0.024), hold))
	acts_recall = true
	foot_lift = 0.029
	lean = 0.075


const MOUNT := Vector3(0, 0.5, -0.17)
const SOCKET := Vector3(0, -0.45, 0.07)
var _start_hips := Transform3D.IDENTITY
var _start_chest := Vector3.ZERO
var _start_head := Vector3.ZERO
var _start_l := Vector3.ZERO
var _start_r := Vector3.ZERO
var _start_open := 0.0
var _start_spin := 0.0


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_start_hips = hips.transform
		_start_chest = torso.rotation
		_start_head = head.rotation
		_start_l = arm_l.rotation
		_start_r = arm_r.rotation
		_start_open = -_leaf.rotation.y
		_start_spin = _ring.rotation.z
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	_frame.transform = Transform3D(Basis.IDENTITY, MOUNT)
	_ring.position = MOUNT
	_ring.rotation.x = 0.0
	_ring.rotation.y = 0.0
	for blade in _blades:
		blade.transform = Transform3D(Basis.IDENTITY, SOCKET)
	if dying:
		return

	var walk := move_blend
	var calm := 1.0 - maxf(cast_env(), maxf(windup_blend, attack_kick))
	if stunned:
		calm = 0.0
	var ft := flourish_t()
	var ready := ease01(flourish() * 2.0)
	var fist := ready * ease01(ft / 0.18) * ease01((0.76 - ft) / 0.22)
	var tap := _rap(ft, 0.24, 0.095) + _rap(ft, 0.46, 0.095)
	var hear := ready * ease01((ft - 0.48) / 0.16) * ease01((1.0 - ft) / 0.16)
	var breath := 0.5 - 0.5 * cos(time * 1.42)
	var tilt := 0.055 if form == 1 else (-0.052 if form == 3 else 0.015)
	var fold := (0.69 if form == 1 else (0.4 if form == 2 else 0.18)) * (1.0 - walk)
	var swing := gait_wave() * walk * 0.12
	torso.rotation = torso.rotation.lerp(Vector3(tilt + 0.08 * walk + 0.12 * hear, -0.34 * ready + 0.08 * swing, -0.15 * hear), calm)
	head.rotation = head.rotation.lerp(Vector3(0.085 * walk - tilt - 0.11 * hear, -0.72 * ready + 0.46 * hear + 0.11 * sin(time), -0.41 * hear), calm)
	_arm(arm_l, Vector3(-0.16 - fold - swing, 0, 0.23 - 0.57 * fold), calm)
	_arm(arm_r, Vector3(-0.15 - fold + swing, 0, -0.23 + 0.57 * fold), calm)
	_arm(arm_r, Vector3(-1.83 + 0.51 * tap, 0.17, -0.21), fist * calm)
	# Bend the keys across the chest. On the knock the key lays back
	# alongside the arm, leaving the knuckle clear.
	_blades[0].rotation.z = -0.48 * fold * calm
	_blades[1].rotation.z = (0.51 * fold + 0.65 * fist) * calm
	_blades[1].rotation.x = 2.28 * fist * calm

	var angle: float = AJAR[clampi(form, 1, 3)]
	if form == 2:
		angle = 1.23 * breath
	elif form == 3:
		angle += 0.13 * sin(time * 1.42)
	_leaf.rotation.y = -angle
	_leaf_r.rotation.y = angle
	_flap.rotation.x = -0.61 * _rap(fposmod(time, 3.7), 1.4, 0.33) - 0.39 * tap * ready
	_ivy.rotation = Vector3(0.21 * walk + 0.08 * sin(time * 1.42 - 0.55), 0, -0.17 * swing - 0.13 * hear)
	# Keep the kit's extra rotations during an ability, but replace the
	# ratchet underneath with a slow continuous procession.
	_ring.rotation.z += time * 0.43 - _spin
	for j in 6:
		var phase := fposmod(time * 1.52 - j, 6.0)
		_small[j].rotation.y = -1.48 * _rap(phase, 0.88, 0.86)


func _rap(t: float, centre: float, half_span: float) -> float:
	return ease01(1.0 - absf(t - centre) / half_span)


func _recall_pose(w: float) -> void:
	if not props.has("door"):
		return
	var door: Node3D = props["door"]
	var leaf: Node3D = props["door/leaf"]
	door.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		door.scale = Vector3.ONE
		leaf.rotation.y = 0.0
		return
	var t := recall_t
	var left := recall_left
	var u := clampf(t / maxf(t + left - 1.5, 0.1), 0.0, 1.0)
	var take := ease01(t / 0.45) * ease01((1.44 - t) / 0.45)
	var twist := ease01((t - 0.33) / 0.45) * ease01((1.31 - t) / 0.34)
	var appear := ease01((t - 0.52) / 0.65)
	var knock := _rap(u, 0.36, 0.045) + _rap(u, 0.455, 0.045)
	var raise := ease01((u - 0.24) / 0.08) * ease01((0.55 - u) / 0.08)
	var listen := _rap(u, 0.565, 0.109)
	var enter := ease01((u - 0.79) / 0.21)
	var glance := _rap(u, 0.8, 0.12)
	var vanish := ease01((u - 0.88) / 0.12)
	var shut := ease01((1.5 - left) / 0.64)
	var line := ease01((0.77 - left) / 0.57)
	# Put the doorway at an angle to keep the key hand and the light
	# visible from the match camera. The hinge swings away from the path.
	var yaw := -0.43
	var normal := Vector3(sin(yaw), 0, cos(yaw))
	var across := Vector3(normal.z, 0, -normal.x)
	door.position = -normal * 0.49
	door.rotation.y = yaw
	door.scale = Vector3(maxf(0.001, w * appear * (1.0 - 0.988 * line)), maxf(0.001, w * appear * ease01(left / 0.23)), maxf(0.001, w * appear))
	leaf.rotation.y = 1.61 * ease01((u - 0.61) / 0.13) * (1.0 - shut)
	var step_in := sin(PI * enter)
	var size := 1.0 - w * (0.18 * appear + 0.819 * vanish)
	var at := normal * (0.34 * ease01(t / 0.42) - 0.84 * enter - 0.10 * knock)
	at -= across * (0.16 * appear * (1.0 - enter))
	at.y = (hip_height + 0.045 * step_in) * size
	hips.position = hips.position.lerp(at, w)
	hips.rotation.y = lerpf(hips.rotation.y, (yaw + PI) * (0.59 * ease01(t / 0.41) + 0.41 * ease01((t - 0.72) / 0.6)), w)
	hips.scale = Vector3.ONE * size
	torso.rotation = torso.rotation.lerp(Vector3(0.12 * knock + 0.17 * listen, -0.79 * glance, 0.14 * listen), w)
	head.rotation = head.rotation.lerp(Vector3(0.21 * take, -1.42 * glance, 0.32 * listen), w)
	leg_l.rotation.x -= 0.52 * sin(TAU * enter) * w
	leg_r.rotation.x += 0.52 * sin(TAU * enter) * w
	leg_l.position.y += 0.12 * maxf(0.0, sin(TAU * enter)) * w
	leg_r.position.y += 0.12 * maxf(0.0, -sin(TAU * enter)) * w
	_arm(arm_l, Vector3(-0.24 - 0.84 * raise - 0.38 * knock, 0, 0.22), w)
	_arm(arm_r, Vector3(-0.28 - 0.89 * take, 0, -0.24 + 0.21 * take), w)
	_blades[0].rotation = _blades[0].rotation.lerp(Vector3(1.97 * raise, 0, -0.17), w)
	# Slide the bow from its forearm mounting into the palm and turn
	# around that point, then return the key to the mounting.
	var key := _blades[1]
	var grip := Vector3(-0.08, 0.085, -0.07)
	key.rotation = key.rotation.lerp(Vector3(-0.28 * take, 1.76 * twist, 0), w)
	key.position = SOCKET.lerp(Vector3(0, -0.7, 0) - key.basis * grip, take * w)
	if fx != null:
		fx.visible = vanish * w < 0.9


func _death_extra(d: float) -> void:
	rotation = Vector3.ZERO
	position.y = 0.0
	scale = Vector3.ONE
	var catch_up := ease01(d / 0.29)
	var swing := ease01(d / 0.21)
	var slam := ease01((d - 0.23) / 0.19)
	var recoil := _rap(d, 0.46, 0.07)
	var sit := ease01((d - 0.38) / 0.44)
	var slump := ease01((d - 0.68) / 0.24)
	var settle := _rap(d, 0.83, 0.089)
	var wide := 0.56 if form == 1 else 1.82
	var angle := lerpf(_start_open, wide, swing) * (1.0 - slam) + 0.09 * recoil
	_leaf.rotation.y = -angle
	_leaf_r.rotation.y = angle
	_flap.rotation.x = -0.96 * _rap(d, 0.89, 0.098)
	_ivy.rotation = Vector3(0.26 * recoil - 0.17 * settle, 0, -0.14 * settle)
	for j in 6:
		var opening := _rap(d, 0.13 + j * 0.023, 0.13)
		_small[j].rotation.y = -1.7 * opening - (0.96 * _rap(d, 0.89, 0.098) if j == 5 else 0.0)
	var height := hip_height - 0.84 * sit + 0.035 * settle
	hips.position = _start_hips.origin.lerp(Vector3(0, height, 0.16 * sit), catch_up)
	hips.basis = _start_hips.basis.orthonormalized().slerp(Basis.IDENTITY, catch_up)
	torso.rotation = _start_chest.lerp(Vector3(-0.25 * slam + 0.18 * slump + 0.08 * recoil, 0, 0.05 * slump), catch_up)
	head.rotation = _start_head.lerp(Vector3(-0.29 * slam + 0.94 * slump, -0.22 * slump, 0.16 * slump), catch_up)
	# The frame plants on the floor. The spine slides down its front.
	var mount := Vector3(0, lerpf(hip_height + 0.5, 0.54, ease01((d - 0.18) / 0.44)), -0.29)
	var anchor := (hips.transform * torso.transform).affine_inverse() * Transform3D(Basis.IDENTITY, mount)
	_frame.transform = Transform3D(Basis.IDENTITY, MOUNT).interpolate_with(anchor, slam)
	_ring.transform = _frame.transform * Transform3D(Basis(Vector3.BACK, _start_spin * (1.0 - slam)), Vector3.ZERO)
	var stretch := acos(clampf(height / hip_height, 0.0, 1.0))
	leg_l.rotation = Vector3(-stretch, 0.16 * sit, 0.025 * sit)
	leg_r.rotation = Vector3(-stretch, -0.25 * sit, -0.025 * sit)
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	arm_l.rotation = _start_l.lerp(Vector3(-0.37 - 0.31 * sit, 0, 0.44 - 0.07 * sit), catch_up)
	arm_r.rotation = _start_r.lerp(Vector3(-0.41 - 0.22 * sit, 0, -0.54 + 0.06 * sit), catch_up)
	_blades[0].rotation.x = -0.03 * sit
	_blades[1].rotation.x = -0.03 * sit
	_alarm_mat.emission_energy_multiplier = 1.3 * (1.0 - slam)
	_slit_mat.emission_energy_multiplier = 3.0 * (1.0 - slump)
	_frost_mat.emission_energy_multiplier = 1.6 * (1.0 - sit)


func on_revive() -> void:
	super()
	_frame.transform = Transform3D(Basis.IDENTITY, MOUNT)
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
