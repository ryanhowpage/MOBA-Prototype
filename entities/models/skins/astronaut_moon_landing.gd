extends "res://entities/models/astronaut.gd"
## Moon Landing (Flagship), a skin for Astronaut: a school play costume, a
## flight suit, then a suit of moonlight. The tether, pack and glove move as
## they always do. Pivots of its own, for the animators:
##   _cape             the flag on its pole (form 2) and the moonlight cape (form 3): rotation.x swings it back
##   _cape_low         its lower half, a joint of _cape: rotation.x curls the hem
##   _star_l, _star_r  stars on strings from the shoulders (forms 1 and 3): they hang and swing
##   _crown            the crater crown and the crescent behind the head (form 3, on the head)
##   _earth            the marble of an Earth that floats beside him (form 3)

const EARTH := Vector3(0.55, 1.0, 0.06)

var _cape: Node3D
var _cape_low: Node3D
var _star_l: Node3D
var _star_r: Node3D
var _crown: Node3D
var _earth: Node3D


func _build() -> void:
	super()
	_cape = pivot(Vector3(0, 0.76, -0.19), torso)
	_cape_low = pivot(Vector3(0, -0.5, -0.09), _cape)
	_star_l = pivot(Vector3(0.245, 0.64, -0.215), torso)
	_star_r = pivot(Vector3(-0.245, 0.64, -0.215), torso)
	_crown = pivot(Vector3(0, 0.09, 0), head)
	_earth = pivot(EARTH, torso)
	acts_recall = true
	stride = 0.63
	step_scale = 1.24
	foot_lift = 0.14
	lean = 0.055
	motion_style({
		"breath_rate": 1.6, "breath": 1.1, "sway_rate": 0.8, "sway": 0.4,
		"fidget": "look", "fidget_every": 5.8, "fidget_len": 2.1,
		"bounce": 0.15, "swagger": 0.45, "nod": -0.2,
		"atk_lean": 0.25, "atk_twist": 0.31, "atk_recoil": 0.54, "atk_follow": 2.7,
		"cast_snap": 1.62, "cast_accent": "brace", "cast_amp": 0.38,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var gust := 0.05 * sin(time * 1.9) + 0.03 * sin(time * 3.1)
	_cape.rotation = Vector3(0.34 * move_blend + 0.22 * cast + gust * 0.6 + 0.05, 0, 0.04 * sin(time * 1.3) - 0.05 * step)
	_cape_low.rotation.x = 0.30 * move_blend + 0.10 * sin(time * 2.4 - 0.8) + 0.18 * cast
	for q: Array in [[_star_l, 0.0], [_star_r, 1.7]]:
		var s := sin(time * 2.6 + float(q[1]))
		(q[0] as Node3D).rotation = Vector3(0.16 * s + 0.5 * move_blend + 0.3 * cast, 0.5 * sin(time * 1.1 + float(q[1])), 0.12 * cos(time * 2.2 + float(q[1])))
	_earth.position = EARTH + Vector3(0.03 * sin(time * 0.9), 0.045 * sin(time * 1.4), 0.05 * cos(time * 0.9))
	_earth.rotation = Vector3(0.3, time * 0.5, 0)
	if dying:
		return
	var free := 1.0 - ease01(maxf(cast_pulse, maxf(windup_blend, attack_kick)) * 4.0)
	var calm := idle_weight() * free
	var joy := flourish() * free
	var float_y := _moon_hover(time)
	var hop := cos(gait_phase) * cos(gait_phase)
	var run := move_blend * free
	hips.position.y += float_y * calm + 0.22 * joy + hop * run * (0.11 + 0.045 * form)
	if form == 1:
		var shy := ease01((sin(time * 1.6 - 0.8) + 0.3) * 1.4)
		head.rotation.y += 0.43 * shy * calm
		head.rotation.z -= 0.16 * shy * calm
		_arm(arm_l, Vector3(-0.12 - 0.41 * shy, 0, 0.16 + shy * (2.17 + 0.22 * sin(time * 10.0))), calm)
		_arm(arm_r, Vector3(0, 0, -0.12), calm)
	elif form == 2:
		torso.rotation.x -= 0.18 * calm
		head.rotation.x += 0.09 * calm
		_arm(arm_l, Vector3(-0.025, 0, -0.08), calm)
		_arm(arm_r, Vector3(-0.025, 0, 0.08), calm)
	else:
		leg_l.rotation.x += 0.37 * calm
		leg_r.rotation.x -= 0.21 * calm
		var drift := sin(time * 1.7)
		_arm(arm_l, Vector3(-0.45, 0, 0.7 + 0.16 * drift), calm)
		_arm(arm_r, Vector3(-0.21, 0, -0.61 + 0.15 * drift), calm)
		_earth.position.y += 0.08 * drift * calm
	var spread := 0.12 + 0.15 * form + 0.37 * hop
	_arm(arm_l, Vector3(-0.29 - 0.58 * step, 0, spread), run)
	_arm(arm_r, Vector3(-0.29 + 0.58 * step, 0, -spread), run)
	_arm(arm_l, Vector3(-0.38, 0, 2.36), joy)
	_arm(arm_r, Vector3(-0.38, 0, -2.36), joy)
	head.rotation.x -= 0.39 * joy
	leg_l.rotation.x += 0.43 * joy
	leg_r.rotation.x += 0.31 * joy
	_cape.rotation.x += 0.27 * run * (1.0 + cos(2.0 * gait_phase - 0.83)) + 0.44 * joy
	_cape_low.rotation.x += 0.35 * run * cos(2.0 * gait_phase - 1.7) + 0.29 * joy
	_star_l.rotation.z += 0.32 * step
	_star_r.rotation.z -= 0.32 * step


func _moon_hover(t: float) -> float:
	return 0.18 + 0.05 * sin(t * 1.8) if form == 3 else 0.0


func _recall_pose(w: float) -> void:
	var flag: Node3D = props["flag"]
	var cloth: Node3D = props["flag/cloth"]
	arm_r.scale = Vector3.ONE
	flag.visible = w > 0.0
	flag.scale = Vector3.ONE
	if w <= 0.0:
		return
	var t := recall_t / maxf(0.1, recall_t + recall_left - 1.5)
	var show_flag := ease01(recall_t / 0.58)
	var plant := ease01((t - 0.13) / 0.1)
	var twist := sin(TAU * (t - 0.23) * 7.5) * sin(PI * ease01((t - 0.23) / 0.24))
	var release := ease01((t - 0.45) / 0.1)
	var back := ease01((t - 0.48) / 0.16)
	var salute := ease01((t - 0.6) / 0.13)
	var wave := sin(PI * ease01((t - 0.78) / 0.21))
	var rise := ease01((1.5 - recall_left) / 1.5)
	var push := plant * (1.0 - release)
	flag.scale = Vector3.ONE * maxf(0.01, 1.19 * show_flag * w)
	flag.position = Vector3(0.53, 0.36 * (1.0 - plant), 0.37)
	flag.rotation = Vector3(0, 0.61 * twist, -0.52 * (1.0 - show_flag))
	cloth.rotation.y = -0.25 * twist + 0.12 * sin(recall_t * 3.8)
	hips.position = hips.position.lerp(Vector3(-0.23 * back, hip_height - 0.095 * push + 1.08 * rise, -0.34 * back), w)
	leg_l.rotation.x += (0.39 * push - 0.28 * sin(PI * back)) * w
	leg_r.rotation.x += (-0.43 * push + 0.39 * sin(PI * back)) * w
	leg_r.position.y += 0.11 * sin(PI * back) * w
	torso.rotation = torso.rotation.lerp(Vector3(0.29 * push - 0.09 * salute, 0.2 * twist, -0.13 * push), w)
	head.rotation = head.rotation.lerp(Vector3(0.27 * push - 0.27 * rise, 0.58 * (1.0 - release) - 0.27 * wave, -0.14 * wave), w)
	# Slide the glove down the shaft, keeping the reach of a straight sleeve.
	var shoulder := hips.transform * torso.transform
	var socket := shoulder * arm_l.position
	var grip := flag.position
	var gap := Vector2(socket.x - grip.x, socket.z - grip.z)
	grip.y = socket.y - sqrt(maxf(0.0, 0.63 * 0.63 - gap.length_squared()))
	grip = shoulder.affine_inverse() * grip
	var line := (grip - arm_l.position).normalized()
	var hold := Vector3(atan2(-line.z, -line.y), 0, asin(clampf(line.x, -1.0, 1.0)))
	var hello := Vector3(-0.11 - 0.49 * wave, 0, 0.12 + wave * (2.16 + 0.27 * sin(recall_t * 12.0)))
	_arm(arm_l, hold.lerp(hello, release), w)
	_arm(arm_r, Vector3(0.47 * push, 0, -0.15 - 0.57 * push).lerp(Vector3(-2.32, 0, 0.34), salute), w)
	# Foreshorten the rigid sleeve to bring the glove to the visor.
	arm_r.scale.y = 1.0 - 0.34 * salute * w
	_cape.rotation.x += (0.28 * sin(PI * back) + 0.3 * sin(PI * rise)) * w
	_earth.position += Vector3(-0.21, 0.29, -0.35) * w


func _death_extra(d: float) -> void:
	super(d)
	rotation.x = 0.0
	position.y = 0.0
	var start := time - d * DEATH_TIME
	var fall := ease01(d / 0.61)
	var lift := sin(PI * clampf((d - 0.61) / 0.21, 0.0, 1.0))
	var skip := sin(PI * clampf((d - 0.82) / 0.12, 0.0, 1.0))
	var bounce := 0.15 * lift + 0.048 * skip
	var palms := ease01(d / 0.32)
	var wide := ease01((d - 0.39) / 0.47)
	var knee := ease01(d / 0.52) * (1.0 - ease01((d - 0.79) / 0.21))
	var height := hip_height + _moon_hover(start) + 0.22 * motion.fidget_env(start)
	hips.position = Vector3(0, lerpf(height, 0.28, fall * fall) + bounce, -0.12 * fall)
	hips.rotation = Vector3(-PI * 0.5 * fall + 0.5 * bounce, 0, 0)
	torso.rotation = Vector3.ZERO
	head.rotation = Vector3(0.21 * lift, 0, 0.15 * wide)
	leg_l.rotation = Vector3(-0.54 * knee, 0, 0.27 * fall)
	leg_r.rotation = Vector3(-0.18 * lift, 0, -0.22 * fall)
	var reach := lerpf(-2.39 * palms, 0.0, wide)
	var spread := lerpf(0.14 + 0.57 * palms, 1.56, wide)
	arm_l.rotation = Vector3(reach, 0, spread)
	arm_r.rotation = Vector3(reach, 0, -spread)
	_cape.rotation = Vector3(-0.09 * fall, 0, 0)
	_cape_low.rotation.x = -0.05 * fall
	_star_l.rotation = Vector3(-fall, 0, 0.65 * fall)
	_star_r.rotation = Vector3(-fall, 0, -0.65 * fall)
	_earth.position = EARTH.lerp(Vector3(0.72, 0.87, -0.15 + bounce), fall)
	_earth.rotation.y = start * 0.5 + TAU * fall
