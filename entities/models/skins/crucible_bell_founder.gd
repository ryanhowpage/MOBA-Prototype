extends "res://entities/models/crucible.gd"
## Bell Founder, a skin for Crucible: she wears the bells she casts.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _bell_l: Node3D  ## The bell on her left shoulder, hanging from its loop: it swings.
var _bell_r: Node3D  ## The same on her right shoulder.
var _striker: Node3D  ## The striker in her right hand, its shaft along +Y with the head on top; it turns in the fist.
var _chimes: Array[Node3D] = []  ## Five small bells hanging from the ring round her.


func _build() -> void:
	super()
	_bell_l = pivot(Vector3(0.03, 0.27, 0), arm_l)
	_bell_r = pivot(Vector3(-0.03, 0.27, 0), arm_r)
	_striker = pivot(Vector3.ZERO, hand_r)
	_striker.basis = Basis(Quaternion(Vector3.UP, Vector3(-0.42, 0.58, 0.72).normalized()))
	for i in 5:
		var a := deg_to_rad(i * 72.0)
		_chimes.append(pivot(Vector3(cos(a) * 0.9, 0, sin(a) * 0.9), _ring))
	acts_recall = true
	death_style = "back"
	foot_lift = 0.12
	motion_style({
		"breath_rate": 1.65, "breath": 1.12, "sway_rate": 1.24, "sway": 1.3,
		"fidget": "chest", "fidget_every": 8.4, "fidget_len": 2.2, "bounce": 1.03,
		"hip_roll": 1.1, "swagger": 1.2, "crouch": 0.1, "tilt": 0.14, "atk_lean": 0.6,
		"atk_twist": 0.49, "atk_follow": 2.25, "cast_snap": 1.65,
		"cast_accent": "brace", "cast_amp": 0.38,
	})


# The fist and shaft are one piece. Aim in model space about the grip.
func _hammer(pitch: float, flare: float, weight: float) -> void:
	var grip := hips.basis * torso.basis * arm_r.basis * hand_r.basis
	var target := grip.transposed() * Basis(Vector3.BACK, flare) * Basis(Vector3.RIGHT, pitch)
	target = target.orthonormalized()
	_striker.basis = target if weight >= 1.0 else _striker.basis.orthonormalized().slerp(target, weight)


func _swing_bells(roll: float, pitch: float, spread: float) -> void:
	_bell_l.rotation = Vector3(-0.58 * arm_l.rotation.x + pitch, 0, roll + spread)
	_bell_r.rotation = Vector3(-0.58 * arm_r.rotation.x - pitch, 0, roll - spread)
	for i in _chimes.size():
		var a := TAU * i / 5.0
		_chimes[i].rotation = Vector3(pitch + sin(a) * spread, 0, roll - cos(a) * spread)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_striker.basis = Basis(Quaternion(Vector3.UP, Vector3(-0.42, 0.58, 0.72).normalized()))
	if dying:
		return
	var work := maxf(cast_env(), ease01(maxf(windup_blend, attack_kick) * 2.0))
	var free := 1.0 - work
	var stand := idle_weight() * free
	var trail := gait_wave(-0.82)
	var tick := sin(3.4 * time) * stand
	var f := ease01(flourish() * 2.1) * free
	var u := flourish_t()
	var tap := (ease01((u - 0.10) / 0.14) - ease01((u - 0.24) / 0.16)) * f
	var hear := (ease01((u - 0.29) / 0.16) - ease01((u - 0.63) / 0.12)) * f
	var nod := sin(PI * ease01((u - 0.66) / 0.21)) * f
	var after := maxf(0.0, u - 0.24)
	var peal := sin(45.0 * after) * exp(-7.0 * after) * f

	leg_l.rotation.z += 0.22 * stand
	leg_r.rotation.z -= 0.22 * stand
	torso.rotation.y += (0.24 + 0.08 * tick) * stand - 0.32 * tap
	torso.rotation.z += 0.13 * trail - 0.15 * hear
	head.rotation = head.rotation.lerp(Vector3(-0.13 + 0.29 * tap + 0.47 * nod,
			-0.18 + 0.52 * hear, -0.37 * hear), stand)
	_arm(arm_r, Vector3(-1.45 + 0.28 * trail, 0, -0.35), free)
	_arm(arm_l, Vector3(-0.28 - 0.63 * trail - 0.48 * f, 0, 0.39 + 0.13 * tick), free)
	_arm(arm_l, Vector3(-1.0, -0.84, -0.04), tap)
	hand_l.rotation.z -= 0.8 * tap
	_hammer(-0.88 + 0.14 * trail + 0.06 * tick, 0.21, free)
	_ring.rotation.z += 0.17 * trail + 0.09 * peal
	_ring.position.y += 0.08 * peal + 0.09 * move_blend
	var recoil := sin(PI * attack_kick) + sin(PI * cast_t()) * cast_env()
	_swing_bells(0.19 * tick - 0.54 * trail + 0.32 * peal, 0.36 * step + 0.19 * peal,
			0.15 + 0.12 * tick + 0.38 * recoil + 0.28 * peal)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var bell: Node3D = props["bell"]
	var clapper: Node3D = props["bell/clapper"]
	bell.visible = false
	hips.visible = true
	_ring.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		bell.transform = Transform3D.IDENTITY
		clapper.rotation = Vector3.ZERO
		return

	# One blow. The crown comes down in three catches of the chain.
	var raise := ease01(recall_t / 0.41)
	var strike := ease01((recall_t - 0.41) / 0.23)
	var recover := ease01((recall_t - 0.68) / 0.65)
	var bend := strike - recover
	var back := raise - strike
	var recoil := sin(PI * ease01((recall_t - 0.64) / 0.32))
	var first := ease01((recall_t - 1.12) / 0.57)
	var second := ease01((recall_t - 1.82) / maxf(0.57, (recall_t + recall_left - 5.1) * 0.5))
	var last := ease01((2.79 - recall_left) / 0.59)
	var tuck := second * w
	hips.position.y = lerpf(hips.position.y, hip_height, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.78 * bend - 0.19 * back, 0, -0.06 * bend), w)
	head.rotation = head.rotation.lerp(Vector3(-0.58 * recover - 0.28 * bend, 0.21 * second, 0), w)
	_arm(arm_r, Vector3(-1.45 - 0.94 * back + 0.66 * bend + 1.14 * recover, 0, -0.28 + 0.16 * second), w)
	_arm(arm_l, Vector3(-0.41 + 0.81 * bend, 0, 0.35 + 0.67 * bend - 0.24 * second), w)
	_hammer(-0.88 + 1.04 * raise + 2.96 * strike - 2.78 * recover - 0.24 * recoil, 0.18 - 0.15 * strike, w)
	_ring.position.y = lerpf(_ring.position.y, 0.93 - 0.48 * bend + 0.16 * recoil, w)
	_ring.scale *= 1.0 - 0.99 * tuck
	_ring.visible = tuck < 0.98
	_bell_l.rotation.x += (0.47 * bend - 0.53 * recoil) * w
	_bell_r.rotation.x += (0.53 * bend - 0.47 * recoil) * w

	# The clapper strikes from within, then hangs free over the empty floor.
	var age := maxf(0.0, 2.06 - recall_left)
	var clang := sin(23.0 * age) * exp(-2.55 * age)
	var lift := ease01((0.84 - recall_left) / 0.84)
	var sway := 0.19 * clang + 0.04 * sin(4.4 * recall_t) * first * (1.0 - last)
	var high := 2.78 - 0.93 * first - 0.88 * second - 0.97 * last + 2.65 * lift
	bell.visible = first > 0.0
	bell.scale = Vector3.ONE * maxf(0.001, w * (0.58 + 0.42 * first))
	bell.position = Vector3(0.63 * sway, high + absf(sway) + 2.6 * (1.0 - w), 0)
	bell.rotation.z = sway * w
	clapper.rotation.z = (-0.62 * sin(10.0 * age) * exp(-0.82 * age) + 0.29 * sin(PI * lift)) * w
	hips.visible = last * w < 0.98
	if fx != null:
		fx.visible = hips.visible


func _death_extra(d: float) -> void:
	# The chest is a single casting. She studies the fracture, shrugs and
	# falls back between the two shoulder bells. The hanging ring lands first.
	var crack := sin(PI * ease01(d / 0.16))
	var look := ease01((d - 0.06) / 0.19)
	var shrug := ease01((d - 0.29) / 0.17)
	var fall := ease01((d - 0.46) / 0.3)
	var rock := sin(PI * ease01((d - 0.76) / 0.16))
	var shake := sin(TAU * ease01((d - 0.88) / 0.12))
	var drop := ease01((d - 0.32) / 0.35)
	var tilt := -1.56 * fall + 0.18 * rock
	rotation = Vector3(tilt, 0, 0.055 * shake)
	position.y = 0.36 * fall + 0.04 * rock
	hips.position = Vector3(0, hip_height, 0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(-0.08 * fall, 0, 0.17 + 0.13 * fall)
	leg_r.rotation = Vector3(-0.06 * fall, 0, -0.19 - 0.16 * fall)
	torso.rotation = Vector3(0.24 * look - 0.31 * shrug + 0.1 * fall, 0, 0.08 * crack)
	head.rotation = Vector3(0.66 * look - 0.81 * shrug + 0.24 * fall, 0, 0.21 * shrug)
	arm_l.rotation = Vector3(-0.45 - 0.42 * look + 0.67 * fall, 0, 0.34 + 1.04 * shrug - 0.17 * rock)
	arm_r.rotation = Vector3(-1.28 + 0.41 * look + 0.75 * fall, 0, -0.38 - 0.98 * shrug + 0.21 * rock)
	_hammer(-0.88 + 1.14 * look - 0.56 * fall + 0.15 * rock, 0.34 * (1.0 - fall), 1.0)
	_swing_bells(0.43 * crack + 0.41 * rock + 0.22 * shake, 0.36 * shrug, 0.55 * shrug - 0.42 * fall)
	var center := Vector3(0, 1.0 - 0.74 * drop + 0.075 * rock, 0)
	var level := Basis.from_euler(Vector3(0.12 * rock, 0.61 * drop, 0.21 * crack + 0.05 * shake))
	_ring.transform = Transform3D(basis, Vector3.UP * position.y).affine_inverse() * Transform3D(level, center)
	_apron.rotation = Vector3(-0.14 * fall, 0, 0)
	_tail.rotation = Vector3(0.19 * fall, 0, 0)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
