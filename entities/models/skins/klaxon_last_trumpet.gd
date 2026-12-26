extends "res://entities/models/klaxon.gd"
## Last Trumpet, a skin for Klaxon: a school bugler, a herald with six horns, a
## golden trumpet angel.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## first horn of each side is on Klaxon's own _horns, the lunch box and the
## herald's seal on _tags, the cap badge, plume or flame on _beacon.

var _horn_up: Array[Node3D] = []  ## Form 2 and 3: the horns that stand over the shoulders, right and left.
var _horn_out: Array[Node3D] = []  ## The horns that point out to the sides, right and left.
var _bells: Array[Node3D] = []  ## The front half of each horn, from its middle to the bell, a child of the horn: right and left of _horns, of _horn_up, of _horn_out. They droop on rotation.x and swell on scale.
var _wing_l: Node3D  ## Form 3: the left golden wing. Opens on rotation.y and rotation.z.
var _wing_r: Node3D  ## The right one.
var _sound: Array[Node3D] = []  ## Form 3: the rings of sound behind the head, small to big. They pulse on scale and turn on rotation.z.
var _robe_f: Node3D  ## Form 2 and 3: the tabard or robe in front, from the belt. Swings on rotation.x.
var _robe_b: Node3D  ## Form 2 and 3: the cape down the back, from the shoulders. Trails on rotation.x (plus is up and back).


func _build() -> void:
	super()
	for s in [-1.0, 1.0]:
		_horn_up.append(pivot(Vector3(0.30 * s, 0.78, -0.16), torso))
		_horn_out.append(pivot(Vector3(0.42 * s, 0.70, -0.14), torso))
	for h in [_horns[0], _horns[1], _horn_up[0], _horn_up[1], _horn_out[0], _horn_out[1]]:
		_bells.append(pivot(Vector3(0, 0.12, 0.10), h))
	_wing_l = pivot(Vector3(0.20, 0.58, -0.32), torso)
	_wing_r = pivot(Vector3(-0.20, 0.58, -0.32), torso)
	for i in 3:
		_sound.append(pivot(Vector3(0, 0.98, -0.30 - 0.03 * i), torso))
	_robe_f = pivot(Vector3(0, 0.02, 0.27), hips)
	_robe_b = pivot(Vector3(0, 0.68, -0.31), torso)
	acts_recall = true
	foot_lift = 0.21
	stride = 0.71
	arm_swing = 0.61
	step_scale = 1.04


func _pipe(i: int) -> Node3D:
	if i < 2:
		return _horns[i]
	return _horn_up[i - 2] if i < 4 else _horn_out[i - 4]


# Each pair is built pointing a different way. Aim the bell axis first,
# then pitch the whole instrument through the front for the downward blast.
func _conduct(i: int, pitch: float, fan: float, w: float) -> void:
	var side := -1.0 if i % 2 == 0 else 1.0
	var axis := Vector3(0, 0.025, 0.26)
	if i >= 4:
		axis = Vector3(0.32 * side, 0.27, 0.02)
	elif i >= 2:
		axis = Vector3(0.1 * side, 0.44, 0.10)
	var front := Quaternion(axis.normalized(), Vector3.BACK)
	var aim := Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.UP, fan * side) * front
	var horn := _pipe(i)
	horn.quaternion = horn.quaternion.slerp(aim.normalized(), w).normalized()


func _reset_brass() -> void:
	hips.scale = Vector3.ONE
	torso.scale = Vector3.ONE
	for i in 6:
		_pipe(i).rotation = Vector3.ZERO
		_bells[i].rotation = Vector3.ZERO
		_bells[i].scale = Vector3.ONE
	for ring in _sound:
		ring.scale = Vector3.ONE
		ring.rotation = Vector3.ZERO


func _wings(open: float, trail: float, w: float) -> void:
	_wing_l.rotation = _wing_l.rotation.lerp(Vector3(trail, 0.31 * open, open), w)
	_wing_r.rotation = _wing_r.rotation.lerp(Vector3(trail, -0.31 * open, -open), w)


func _pose(delta: float) -> void:
	if time > 0.0:
		_reset_brass()
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - ease01(3.0 * maxf(spell, maxf(attack_kick, windup_blend)))
	var run := minf(stride_scale, 1.0)
	var march := gait_wave(-0.13)
	var beat := sin(2.0 * gait_phase - 0.91) * run
	var breath := sin(time * 1.83)
	var pupil := form == 1
	var angel := form == 3
	var ft := motion.fidget_t(time)
	var fuss := minf(1.0, 3.1 * flourish()) * free
	var wipe := fuss * (1.0 - smoothstep(0.33, 0.49, ft))
	var toot := sin(PI * smoothstep(0.37, 0.62, ft)) * fuss
	var shy := smoothstep(0.56, 0.71, ft) * fuss
	var crack := sin(44.0 * ft) * toot
	var proud := 0.14 if pupil else -0.09
	if angel:
		hips.position.y += (0.115 + 0.043 * breath) * idle_weight() * free
	torso.rotation = torso.rotation.lerp(Vector3(proud - 0.31 * toot + 0.26 * shy, -0.24 * march - 0.27 * wipe, 0.074 * march - 0.11 * shy), free)
	head.rotation = head.rotation.lerp(Vector3(-0.13 - 0.28 * toot + 0.44 * shy, -0.34 * wipe + 0.49 * shy, 0.19 * crack), free)
	var tuck := -0.88 if pupil else -0.21
	_arm(arm_l, Vector3(lerpf(tuck, -0.18, run) - 0.84 * march, 0, 0.16 + 0.21 * toot), free)
	_arm(arm_r, Vector3(-0.18 + 0.84 * march, 0, -0.16 - 0.22 * shy), free)
	var cloth := Vector3(0.25 + 0.14 * sin(18.0 * ft), 0.17, 0.39)
	arm_r.quaternion = arm_r.quaternion.slerp(Quaternion(Vector3.DOWN, cloth.normalized()), wipe).normalized()
	_beacon.rotation.y = lerp_angle(_beacon.rotation.y, 0.11 * breath, free)
	_tags.rotation = Vector3(0.38 * gait_wave(-0.8), 0, 0.19 * march)
	_robe_f.rotation.x = -0.47 * absf(march) - 0.07 * run
	_robe_b.rotation = Vector3(0.09 + 0.36 * run + 0.12 * breath, 0, 0.16 * gait_wave(-1.06))
	_wings(0.65 + 0.17 * breath + 0.15 * beat + 0.22 * spell, 0.28 * run, 1.0)
	for i in 6:
		var drift := sin(1.72 * time - 1.21 * i)
		var horn := _pipe(i)
		var pitch := 0.65 if pupil else 0.12
		if i >= 2:
			pitch = -0.18 if i < 4 else 0.21
		pitch += 0.14 * drift - 0.22 * beat - 0.73 * toot + 0.22 * crack + 0.31 * shy
		horn.rotation = horn.rotation.lerp(Vector3(pitch, 0.24 * drift, 0), free)
		_bells[i].rotation.x = 0.16 * beat + 0.18 * crack
		_bells[i].scale = Vector3.ONE * (1.0 + 0.21 * toot + 0.12 * spell)
	for i in 3:
		_sound[i].rotation.z = time * (0.18 if i != 1 else -0.28)
		_sound[i].scale = Vector3.ONE * (1.0 + 0.066 * sin(time * 2.1 - i) + 0.13 * spell)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var stand := smoothstep(0.0, 0.65, t)
	var blow := smoothstep(1.5, 1.13, left)
	var lift := smoothstep(1.21, 0.0, left)
	var kick := sin(PI * smoothstep(1.42, 0.84, left))
	var shrink := smoothstep(0.79, 0.05, left)
	var inhale := 0.0
	for i in 3:
		var start := 2.19 + i * (recall_t + recall_left - 3.79) / 3.0
		inhale += smoothstep(start, start + 0.58, t) / 3.0
	inhale *= 1.0 - blow
	var y := hip_height + 0.155 * inhale - 0.085 * kick + 3.3 * lift * lift
	hips.position = hips.position.lerp(Vector3(0, y, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	hips.scale = Vector3.ONE * (1.0 - 0.999 * shrink * w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.23 * inhale + 0.27 * blow, 0, 0), w)
	torso.scale = Vector3.ONE.lerp(Vector3(1.0 + 0.18 * inhale, 1.0 + 0.09 * inhale, 1.0 + 0.23 * inhale), w)
	head.rotation = head.rotation.lerp(Vector3(-0.32 * stand + 0.71 * blow, 0, 0), w)
	_beacon.rotation.y = lerp_angle(_beacon.rotation.y, 0, w)
	var salute := 0.18 + 0.81 * inhale + 0.25 * kick
	_arm(arm_l, Vector3(-0.49 * stand + 0.82 * blow, 0, salute), w)
	_arm(arm_r, Vector3(-0.49 * stand + 0.82 * blow, 0, -salute), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.13 * kick, 0, -0.23 * blow), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.13 * kick, 0, 0.23 * blow), w)
	_wings(0.37 + 0.68 * inhale + 0.44 * kick, 0.67 * blow, w)
	_robe_b.rotation.x = lerpf(_robe_b.rotation.x, 0.12 + 0.46 * kick, w)
	for i in 6:
		var face := smoothstep(0.13 * i, 0.54 + 0.13 * i, t)
		var up := smoothstep(1.09 + 0.14 * i, 1.66 + 0.14 * i, t)
		var spread := 0.13 if i < 2 else (0.38 if i < 4 else 0.78)
		_conduct(i, lerpf(-1.05 * up, 1.21, blow), spread, face * w)
		_bells[i].rotation.x *= 1.0 - w
		_bells[i].scale = _bells[i].scale.lerp(Vector3.ONE * (1.0 + 0.14 * inhale + 0.51 * kick + 0.19 * blow), w)
	for i in 3:
		var pulse := sin(PI * smoothstep(1.5 - i * 0.12, 0.63 - i * 0.12, left))
		_sound[i].scale = _sound[i].scale.lerp(Vector3.ONE * (1.0 + 0.53 * pulse), w)


func on_death() -> void:
	if not dying:
		set_meta(&"_fall_from", hips.position)
	super()


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	var try_again := smoothstep(0.0, 0.16, d)
	var quaver := sin(66.0 * d) * sin(PI * smoothstep(0.13, 0.42, d))
	var fail := smoothstep(0.28, 0.46, d)
	var sit := smoothstep(0.37, 0.64, d)
	var tip := smoothstep(0.58, 0.85, d)
	var shake := sin(99.0 * d) * sin(PI * smoothstep(0.82, 1.0, d))
	hips.position = Vector3(0.42 * tip, hip_height - 0.53 * sit + 0.22 * tip, 0)
	if form == 3 and d * DEATH_TIME < 0.15:
		var start: Vector3 = get_meta(&"_fall_from", hips.position)
		hips.position = start.lerp(hips.position, ease01(d * DEATH_TIME / 0.15))
	hips.rotation = Vector3(0, 0, 1.51 * tip)
	torso.rotation = Vector3(-0.17 * try_again + 0.39 * fail, 0, 0.06 * quaver)
	torso.scale = Vector3.ONE * (1.0 + 0.093 * (try_again - fail))
	head.rotation = Vector3(-0.21 * try_again + 0.49 * fail, 0, 0.13 * quaver)
	_beacon.rotation.y = 0.0
	leg_l.rotation = Vector3(-1.31 * sit + 0.32 * tip, 0, 0.16 * sit)
	leg_r.rotation = Vector3(-1.26 * sit + 0.15 * tip, 0, -0.16 * sit)
	for leg in [leg_l, leg_r]:
		leg.position.y = 0.0
		leg.position.z = 0.0
	arm_l.rotation = Vector3(-0.4 - 0.49 * sit + 1.14 * tip, 0, 0.17 + 0.22 * try_again - 0.55 * tip)
	arm_r.rotation = Vector3(-0.4 - 0.76 * sit, 0, -0.27)
	_wings(0.69 * (1.0 - fail) - 0.23 * sit, 0.53 * tip, 1.0)
	_robe_f.rotation.x = -1.14 * sit
	_robe_b.rotation = Vector3(0.79 * sit, 0, 0.21 * tip)
	_tags.rotation = Vector3(-0.82 * sit, 0, 0.38 * tip)
	for i in 6:
		var order := i * 4 if form == 1 else (i + 4) % 6
		var droop := smoothstep(0.31 + 0.064 * order, 0.49 + 0.064 * order, d)
		var last := shake if i == 1 else 0.0
		_conduct(i, -0.51 * try_again + 0.13 * quaver + 1.28 * droop - (0.46 * tip if i == 1 else 0.0) + 0.2 * last, 0.19 + 0.12 * i, 1.0)
		_bells[i].rotation.x = 0.38 * droop + 0.54 * last
		_bells[i].scale = Vector3.ONE * (1.0 + 0.18 * (try_again - fail) + 0.12 * last)
	for ring in _sound:
		ring.scale = Vector3.ONE * (1.0 - 0.999 * fail)
		ring.rotation = Vector3.ZERO


func on_revive() -> void:
	super()
	_reset_brass()
