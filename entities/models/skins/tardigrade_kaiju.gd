extends "res://entities/models/tardigrade.gd"
## Kaiju, a Flagship skin for Tardigrade: a rubber monster suit, the real
## monster, the king of monsters. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/tardigrade_kaiju.py), are the same in all three
## forms and rest at zero turn.

var _tail: Array[Node3D] = []  ## Root to tip, four joints, each on the one before. It lies curled to his right: turn y to sweep it, x to lift it.
var _jaw_l: Node3D  ## His left tusks beside the mouth (form 1: that half of the cardboard teeth). y -0.4 opens them, on the right y +0.4.
var _jaw_r: Node3D
var _plates: Array[Node3D] = []  ## Six back plates from the neck (0) to the tail root (5), hinged at their foot. z rattles them.
var _copters: Array[Node3D] = []  ## Two tiny helicopters (form 3), each at its own middle, nose to +Z. They circle him.
var _rotors: Array[Node3D] = []  ## Their rotors, on the helicopters. Turn y.
var _skyline: Node3D  ## The cardboard city strapped to his back (form 1). It wobbles: x and z.
## The light inside each plate (form 3), same order as _plates.
var _plate_mats: Array[StandardMaterial3D] = []
## The glowing seams of his belly and throat (form 3).
var _seam_mat: StandardMaterial3D


func _build() -> void:
	super()
	var body_at := _at(0, 0.55, 0.6)
	var chest_at := _at(0, 0.1, 0.95)
	var head_at := _at(0, -0.42, 1.5)
	var on: Node3D = _body
	var was := body_at
	for p: Vector3 in [_at(0, 1.24, 0.50), _at(-0.03, 1.48, 0.34), _at(-0.14, 1.66, 0.22), _at(-0.33, 1.74, 0.16)]:
		on = pivot(p - was, on)
		was = p
		_tail.append(on)
	_jaw_l = pivot(_at(0.13, -0.78, 1.47) - head_at, head)
	_jaw_r = pivot(_at(-0.13, -0.78, 1.47) - head_at, head)
	_plates.append(pivot(_at(0, -0.24, 1.72) - head_at, head))
	_plates.append(pivot(_at(0, 0.08, 1.54) - chest_at, _chest))
	_plates.append(pivot(_at(0, 0.34, 1.36) - chest_at, _chest))
	_plates.append(pivot(_at(0, 0.62, 1.15) - body_at, _body))
	_plates.append(pivot(_at(0, 0.90, 0.95) - body_at, _body))
	_plates.append(pivot(_at(0, 1.14, 0.82) - body_at, _body))
	_skyline = pivot(_at(0, 0.36, 1.30) - chest_at, _chest)
	for i in 2:
		var c := pivot(_copter_at(i, 0.0), self)
		_copters.append(c)
		_rotors.append(pivot(Vector3(0, 0.062, 0), c))
	for i in 6:
		_plate_mats.append(DarkRelay.glow_mat(Color("FFA63A"), 2.0))
	_seam_mat = DarkRelay.glow_mat(Color("FFB04A"), 1.7)
	acts_recall = true
	step_scale = 1.92
	stride = 0.56
	motion_style({
		"breath_rate": 1.32, "breath": 0.6, "sway_rate": 0.68, "sway": 0.4,
		"fidget": "bob", "fidget_every": 9.4, "fidget_len": 3.1,
		"bounce": 0.24, "hip_roll": 0.3, "swagger": 1.2, "nod": 0.25,
		"atk_lean": 0.0, "atk_twist": 0.0, "atk_recoil": 0.0, "atk_follow": 2.6,
		"cast_snap": 2.4, "cast_accent": "hop", "cast_amp": 0.0,
	})


## Where helicopter `i` is at `t` seconds on its round.
func _copter_at(i: int, t: float) -> Vector3:
	var a := (0.7 + PI * i) + t * (0.55 if i == 0 else -0.45)
	return Vector3(sin(a) * 0.80, 1.52 + 0.20 * i + 0.05 * sin(t * 1.3 + i), cos(a) * 0.72)


func _pose(delta: float) -> void:
	super(delta)
	# The shared fade only discovers automatic glow surfaces. Each new mesh
	# also needs the animated amber materials in its death and revive snapshot.
	if form == 3 and sculpted != null and not sculpted.lights.has(_seam_mat):
		sculpted.lights.append_array(_plate_mats)
		sculpted.lights.append(_seam_mat)
	if time <= 0.0 or dying:
		return
	_frame.rotation = Vector3.ZERO
	var run := minf(stride_scale, 1.0)
	var suit := 1.0 if form == 1 else 0.0
	var king := 1.0 if form == 3 else 0.0
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var weight := 1.0 - ease01(3.0 * maxf(maxf(windup_blend, attack_kick), maxf(cast, maxf(_stretch, maxf(_cling_w, _drink_w)))))
	if stunned or _ball_w > 0.0 or _husk_w > 0.0:
		weight = 0.0
	var breath := sin(1.35 * time - 0.6)
	var lurch := sin(3.9 * time) * suit
	var u := flourish_t()
	var show := ease01(4.0 * flourish())
	var load_up := sin(PI * clampf(u / 0.22, 0.0, 1.0)) * show
	var roar := smoothstep(0.16, 0.32, u) * (1.0 - smoothstep(0.50, 0.67, u)) * show
	var check := smoothstep(0.60, 0.73, u) * (1.0 - smoothstep(0.85, 1.0, u)) * show * suit
	# Hold the weight over the planted diagonal. The shoulders arrive after the hips.
	var rock := clampf(1.75 * sin(gait_phase), -1.0, 1.0) * run
	var stamp := pow(absf(sin(gait_phase - 0.18)), 8.0) * run
	var trip := suit * pow(maxf(0.0, sin(gait_phase - 0.43)), 5.0) * run
	var lean_in := 0.26 * load_up - 0.24 * roar + 0.17 * trip
	var idle := 1.0 - run
	var sway := (0.055 * sin(time * 0.83) + 0.08 * lurch) * idle
	var lift := 0.038 * breath * idle + 0.082 * roar - 0.055 * load_up - 0.052 * stamp
	_body.position = _body.position.lerp(_at(0, 0.55, 0.6) + Vector3(0.083 * rock - sway, lift, 0), weight)
	_body.rotation = _body.rotation.lerp(Vector3(0.42 * lean_in, 0.13 * rock, sway + 0.095 * rock), weight)
	var pitch := -0.07 - 0.13 * king + 0.10 * run + 0.08 * stamp - 0.076 * breath * idle
	_chest.rotation = _chest.rotation.lerp(Vector3(pitch + lean_in, -0.28 * rock + 0.54 * check, -0.08 * rock + 0.12 * suit * sin(time * 3.9 - 1.2) * idle - 0.23 * check), weight)
	head.rotation = head.rotation.lerp(Vector3(0.13 + 0.07 * king - 0.65 * roar + 0.16 * trip, 0.34 * sin(time * 0.74) * idle + 0.78 * check + 0.1 * rock, 0.12 * sway + 0.28 * check + 0.055 * sin(32.0 * time) * roar), weight)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var upper := i < 2
		var lag := sin(gait_phase - 0.7 - 0.36 * i) * run
		var reach := check if i == 0 else 0.0
		var swing := 0.14 * sin(time * 1.35 - i) * idle + 0.39 * side * lag
		var spread := 0.18 + 0.13 * king + 0.57 * roar + 0.38 * trip
		var raise := (-0.32 if upper else 0.24) + swing - (0.88 if upper else 0.47) * roar - 0.50 * trip
		_arms[i].rotation = _arms[i].rotation.lerp(Vector3(raise + 0.17 * reach, side * (spread + 2.55 * reach), side * (0.24 * roar + 0.33 * reach)), weight)
		_fores[i].rotation.x = lerpf(_fores[i].rotation.x, -0.22 + 0.2 * swing + 0.30 * reach + 0.31 * load_up, weight)
		# Recover the travel the base gait gives up to protect the short legs.
		# Ease the correction out at full extension so the hip stays in the belly.
		var foot := leg_pose(TAU * BEAT[i])
		var travel := sin(foot.x) * hip_height * step_scale
		_legs[i].position.z -= clampf(0.37 * travel, -0.095, 0.095) * weight
		_legs[i].position.y += 0.048 * foot.y * weight
		var sweep := (0.27 - 0.16 * suit) * sin(time * 1.25 - 0.54 * i) * idle
		_tail[i].rotation = Vector3(0.036 + 0.045 * sin(time * 1.5 - i) + 0.065 * stamp, sweep - 0.21 * sin(gait_phase - 0.48 * i) * run + 0.13 * cast, 0)
	var gape := 0.12 + 0.07 * breath + 0.56 * roar + 0.33 * attack_kick + 0.39 * cast
	_jaw_l.rotation.y = -gape
	_jaw_r.rotation.y = gape
	_skyline.rotation = Vector3(0.18 * sin(gait_phase - 0.7) * run - 0.20 * trip + 0.15 * cast, 0, 0.19 * sin(time * 3.9 - 2.0) * idle + 0.24 * sin(gait_phase - 1.1) * run + 0.15 * sin(time * 23.0) * roar)
	for i in 6:
		_plates[i].rotation.z = 0.06 * sin(time * 1.35 - i) * idle + 0.14 * gait_wave(-0.3 * i) + 0.09 * sin(time * 23.0 - i) * (cast + roar)
		var wave := pow(maxf(0.0, cos(time * 2.5 - (5 - i) * 0.72)), 4.0)
		_plate_mats[i].emission_energy_multiplier = 0.48 + 3.4 * wave + 1.6 * (roar + cast)
	_seam_mat.emission_energy_multiplier = 1.45 + 0.42 * breath + 1.5 * roar
	_flight(time, 1.0)


func _flight(t: float, size: float) -> void:
	for i in 2:
		var c := _copters[i]
		c.position = _copter_at(i, t)
		var ahead := _copter_at(i, t + 0.1) - c.position
		c.rotation = Vector3(0.12, atan2(ahead.x, ahead.z), 0.1 if i == 0 else -0.1)
		c.scale = Vector3.ONE * maxf(0.001, size)
		_rotors[i].rotation.y = fmod(t * 22.0, TAU)


func _city(amount: float, tilt: float, window: float) -> void:
	if not props.has("city"):
		return
	var city: Node3D = props["city"]
	city.visible = amount > 0.0
	city.scale = Vector3(0.88, maxf(0.001, amount), 0.88)
	city.position = Vector3(0, 0, 0.12)
	props["city/t2"].rotation.z = tilt
	props["city/win"].scale = Vector3.ONE * window


func _recall_pose(w: float) -> void:
	if dying:
		return
	if fx != null:
		fx.visible = w < 0.99 or recall_left > 1.65
	if w <= 0.0:
		_city(0.0, 0.0, 1.0)
		return
	# A threat, a double take, then one very careful fingertip.
	var t := recall_t * clampf(5.0 / maxf(3.0, recall_t + recall_left - 3.0), 1.0, 1.36)
	var raise := smoothstep(0.02, 0.70, t) * (1.0 - smoothstep(1.24, 2.12, t))
	var look := smoothstep(1.05, 1.94, t) * smoothstep(2.92, 3.36, recall_left)
	var reach := smoothstep(1.86, 2.55, t) * (1.0 - smoothstep(3.22, 3.72, t))
	var fix := smoothstep(2.53, 3.16, t)
	var turn := 1.0 - smoothstep(2.12, 3.06, recall_left)
	var wade := 1.0 - smoothstep(1.49, 2.65, recall_left)
	var dive := 1.0 - smoothstep(0.13, 1.5, recall_left)
	var step := sin(8.4 * recall_left) * turn
	_city(w * smoothstep(0.0, 0.43, t), -0.31 * (1.0 - fix), 1.0)
	_frame.rotation.y = PI * turn * w
	_frame.position += Vector3(0.06 * step, -0.96 * wade - 0.33 * dive, -0.46 * wade) * w
	_frame.scale *= 1.0 - 0.999 * w * (1.0 - smoothstep(0.10, 0.66, recall_left))
	_body.position.z += 0.09 * reach * w
	_body.rotation = _body.rotation.lerp(Vector3(0.05 * look + 0.37 * wade, 0.0, 0.10 * step), w)
	_chest.rotation = _chest.rotation.lerp(Vector3(-0.18 * raise + 0.045 * look + 0.68 * wade + 0.024 * sin(3.0 * t), -0.08 * reach, 0.16 * look), w)
	head.rotation = head.rotation.lerp(Vector3(0.39 * raise + 0.31 * look + 0.24 * wade, -0.44 * look - 0.24 * turn, -0.39 * look * (1.0 - fix)), w)
	for i in 4:
		var side := 1.0 if i % 2 == 0 else -1.0
		var up := raise if i < 2 else 0.30 * raise
		var point := reach if i == 0 else 0.0
		var wave := 0.06 * sin(3.2 * t - i) * (1.0 - point) + 0.38 * step * side
		var arm := Vector3(-1.48 * up + wave + 0.28 * look, side * (0.18 + 0.26 * up + 0.31 * turn), 0.24 * side * up)
		arm = arm.lerp(Vector3(0.36, -0.27 - 0.30 * fix, 0.05), point)
		_arms[i].rotation = _arms[i].rotation.lerp(arm, w)
		_fores[i].rotation = _fores[i].rotation.lerp(Vector3(-0.24 * up + 0.08 * point, -0.12 * point, 0), w)
		var stride_beat := step * side * (1.0 if i < 2 else -1.0)
		_legs[i].rotation.x += 0.47 * stride_beat * w
		_legs[i].position.y += 0.10 * maxf(stride_beat, 0.0) * w
		_tail[i].rotation.x += 0.12 * wade * w
	for i in 2:
		_copters[i].scale = Vector3.ONE * maxf(0.001, 1.0 - w * wade)
	_jaw_l.rotation.y = lerpf(_jaw_l.rotation.y, -0.52 * raise - 0.06 * look, w)
	_jaw_r.rotation.y = -_jaw_l.rotation.y


func _death_extra(d: float) -> void:
	# Let the inherited fall carry all eight limbs, but keep the street level.
	var phase := maxf(0.0, (d - 0.24) / 0.76)
	var stagger := sin(PI * clampf(d / 0.42, 0.0, 1.0))
	var save := smoothstep(0.06, 0.22, d) * (1.0 - smoothstep(0.29, 0.47, d))
	var fall := smoothstep(0.36, 0.62, d)
	super(phase)
	_frame.transform = transform
	transform = Transform3D.IDENTITY
	_frame.position.z -= 0.29 * fall
	_frame.rotation.z += death_side * 0.18 * stagger
	_body.rotation.x += 0.13 * stagger
	_chest.rotation.x += 0.14 * save
	head.rotation.x += 0.23 * save
	var hand := 1 if death_side > 0 else 0
	_arms[hand].rotation = _arms[hand].rotation.lerp(Vector3(0.11, -0.14 * death_side, 0), save)
	_fores[hand].rotation = _fores[hand].rotation.lerp(Vector3(0.22, 0, 0), save)
	for i in 4:
		_tail[i].rotation = Vector3(0.08 * fall, 0.10 * stagger, -0.06 * death_side * fall)
	_skyline.rotation = Vector3(0.17 * save, 0, 0.22 * sin(d * 36.0) * (1.0 - smoothstep(0.62, 0.86, d)))
	_jaw_l.rotation.y = -0.44 * stagger - 0.07 * fall
	_jaw_r.rotation.y = -_jaw_l.rotation.y
	for i in 6:
		_plates[i].rotation.z = 0.14 * sin(31.0 * d - i) * stagger
		_plate_mats[i].emission_energy_multiplier = 2.0 * (1.0 - smoothstep(0.31 + 0.085 * i, 0.41 + 0.085 * i, d))
	_seam_mat.emission_energy_multiplier = 1.7 * (1.0 - smoothstep(0.34, 0.80, d))
	_flight(time if d < 0.53 else 0.0, 1.0 - smoothstep(0.20, 0.52, d))
	_city(smoothstep(0.0, 0.15, d), 0.0, 1.65 * smoothstep(0.85, 0.94, d))


func on_revive() -> void:
	super()
	_frame.rotation = Vector3.ZERO
	_city(0.0, 0.0, 1.0)
	if fx != null:
		fx.visible = true
