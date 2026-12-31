extends "res://entities/models/vela.gd"
## Silk Road, a skin for Vela: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _plume: Node3D  ## The feather on the front of the turban, at its brooch.
var _scarf: Node3D  ## The turban's long tail, down the back.
var _coat_l: Node3D  ## The two front skirts of the open coat, at the sash.
var _coat_r: Node3D
var _coat_back: Node3D  ## The coat's back skirt.
var _sail_tips: Array[Node3D] = []  ## The outer half of each silk sail, on _sails: right, then left. Turn on z to fold it.
var _bells: Node3D  ## The string of camel bells across the hips.
var _carpet: Node3D  ## The rolled carpet across the small of the back.


func _build() -> void:
	super()
	_plume = pivot(Vector3(0, 0.17, 0.17), head)
	_scarf = pivot(Vector3(0.03, 0.08, -0.17), head)
	_coat_l = pivot(Vector3(0.1, 0.08, 0.02), hips)
	_coat_r = pivot(Vector3(-0.1, 0.08, 0.02), hips)
	_coat_back = pivot(Vector3(0, 0.08, -0.13), hips)
	for i in _sails.size():
		_sail_tips.append(pivot(Vector3(-0.24 if i == 0 else 0.24, 0.24, 0), _sails[i]))
	_bells = pivot(Vector3(0, 0.05, 0.15), hips)
	_carpet = pivot(Vector3(0, 0.05, -0.2), hips)
	acts_recall = true
	death_style = "power_down"
	motion_style({
		"breath_rate": 2.15, "breath": 1.0, "sway_rate": 1.3, "sway": 1.3,
		"fidget": "nod", "fidget_every": 6.9, "fidget_len": 3.1,
		"bounce": 0.32, "hip_roll": 0.61, "nod": 0.15, "crouch": 0.1, "tilt": 0.18,
		"atk_twist": -0.1, "atk_recoil": 1.2, "atk_follow": 5.2,
		"cast_snap": 2.7, "cast_accent": "recoil", "cast_amp": 0.38,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var run := move_blend
	var sway := sin(time * 2.15)
	var lag := sin(gait_phase - 0.82) * run
	var gust := cast_env() + attack_kick
	var calm := ease01(time / 0.36) * (1.0 - cast_env()) * (1.0 - ease01(maxf(windup_blend, attack_kick) / 0.22))
	var rest := (1.0 - run) * calm
	var t := flourish_t()
	var f := flourish() if not dying else 0.0
	var toss := clampf((t - 0.22) / 0.29, 0.0, 1.0)
	var arc := 4.0 * toss * (1.0 - toss)
	var flick := sin(PI * ease01((t - 0.15) / 0.17)) * f
	var dip := sin(PI * ease01((t - 0.48) / 0.14)) * f
	var check := ease01((t - 0.54) / 0.13) * (1.0 - ease01((t - 0.83) / 0.14)) * f
	var turn := ease01((t - 0.69) / 0.07)
	hips.position.x += 0.09 * rest
	leg_l.rotation.z += 0.09 * rest
	leg_r.rotation.z -= 0.26 * rest
	torso.rotation = torso.rotation.lerp(Vector3(-0.04 + 0.16 * run - 0.11 * flick, 0.22 - 0.39 * lag, 0.1 + 0.08 * sway - 0.09 * run), calm)
	head.rotation = head.rotation.lerp(Vector3(-0.06 - 0.61 * arc * f + 0.24 * check, -0.29 + 0.86 * f + 0.18 * lag, -0.11 + 0.23 * turn * check), calm)
	_arm(arm_r, Vector3(-1.05 - 0.19 * run, 0.47, -0.23), calm)
	_rifle.rotation.x = lerpf(_rifle.rotation.x, 0.79 + 0.12 * run, calm)
	_arm(arm_l, Vector3(-0.37 - 0.45 * lag - 0.82 * f - 0.51 * flick + 0.24 * dip - 0.49 * check, 0.49 * f, 0.48 - 0.26 * check), calm)
	# Borrow one of the three loose coins. The launch and dip follow the palm.
	var coins: Node3D = props["coins"]
	var coin: Node3D = props["coins/a"]
	coins.visible = f > 0.01 and not recalling and not dying
	props["coins/b"].visible = false
	props["coins/c"].visible = false
	var palm := hips.transform * torso.transform * arm_l.transform * hand_l.position
	coin.position = palm + Vector3(-0.13 * arc, 0.075 + 0.72 * arc, 0)
	coin.rotation = Vector3(-0.38 + TAU * 2 * toss + PI * turn, -0.42, 0.17)
	coin.scale = Vector3.ONE * (0.001 + 1.69 * f)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_sails[i].position = Vector3(0.06 * side, 0.6, -0.17)
		_sails[i].scale = Vector3.ONE
		_sails[i].rotation.y += (0.17 * side + 0.23 * lag) * calm
		_sail_tips[i].rotation = Vector3(0.16 * lag + 0.19 * gust, 0, side * (0.17 * sway + 0.29 * lag - 0.26 * gust))
	_plume.rotation = Vector3(0.18 * sway - 0.24 * flick, 0, 0.25 * lag)
	_scarf.rotation = Vector3(0.14 + 0.63 * run + 0.42 * gust, 0, 0.19 * sway + 0.27 * lag)
	_bells.rotation = Vector3(0.21 * lag, 0, 0.07 * sin(time * 5.0) + 0.18 * step)
	_coat_l.rotation.x = minf(0, leg_l.rotation.x) * 0.7
	_coat_r.rotation.x = minf(0, leg_r.rotation.x) * 0.7
	_coat_back.rotation = Vector3(0.12 + 0.35 * run + 0.21 * gust, 0, 0.12 * lag)


func _recall_pose(w: float) -> void:
	var rug: Node3D = props["carpet"]
	var flat: Node3D = props["carpet/flat"]
	var roll: Node3D = props["carpet/roll"]
	rug.visible = w > 0.0
	_carpet.scale = Vector3.ONE * (1.0 - 0.999 * w)
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		rug.transform = Transform3D.IDENTITY
		flat.scale = Vector3.ONE
		roll.transform = Transform3D(Basis.IDENTITY, Vector3(-0.72, 0.19, 0))
		return
	var flick := sin(PI * ease01(recall_t / 0.76))
	var unroll := ease01((recall_t - 0.12) / 0.74)
	var toe := sin(PI * ease01((recall_t - 0.75) / 0.78))
	var sit := ease01((recall_t - 1.47) / 0.96)
	var wink := sin(PI * ease01((recall_t - 2.39) / 0.38))
	var float_up := ease01((recall_t - 2.55) / 0.84)
	var ripple := sin(recall_t * 4.3) * float_up
	var wrap := ease01((2.73 - recall_left) / 1.37)
	var tuck := ease01((2.32 - recall_left) / 0.82)
	var fly := ease01((1.31 - recall_left) / 1.31)
	var width := unroll * (1.0 - wrap)
	var radius := 0.19 * (1.0 - unroll) + 0.36 * wrap
	# The cylinder always meets the unwound edge. It thickens as she rolls in.
	rug.scale = Vector3.ONE * maxf(w, 0.001)
	rug.position = Vector3(-0.85 * wrap, 0.17 * float_up + 0.034 * ripple + 0.94 * fly, -0.29 * fly)
	rug.rotation = Vector3(0.07 * ripple + 0.44 * fly, -0.65 * fly, 0.06 * ripple)
	flat.scale.x = maxf(0.001, width)
	roll.scale = Vector3(maxf(0.001, radius / 0.19), maxf(0.001, radius / 0.19), 1)
	roll.position = Vector3(0.85 - 1.7 * width, radius + 0.026, 0)
	roll.rotation.z = 9.0 * unroll - 6.7 * wrap
	var fold := ease01((2.57 - recall_left) / 1.07)
	var seat := Vector3(0.12 * toe, hip_height + 0.05 * unroll - 0.65 * sit, -0.12 * sit)
	var inside := rug.position + rug.quaternion * roll.position
	hips.position = hips.position.lerp((seat + Vector3.UP * rug.position.y).lerp(inside, tuck), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0, -0.16 * toe - 1.62 * fold), w)
	hips.scale = Vector3.ONE * (1.0 - 0.999 * tuck * w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.49 * sit, -0.78 * sit, -0.27 * sit), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.54 * toe - 1.39 * sit, 0.69 * sit, -0.16 * sit), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.3 * flick - 0.11 * sit, -0.47 * flick, 0.1 * ripple), w)
	head.rotation = head.rotation.lerp(Vector3(0.36 * toe + 0.19 * wink, 0.4 * wink, -0.34 * wink), w)
	_arm(arm_l, Vector3(-0.65 - 0.93 * flick, 0.35 - 1.1 * flick, 0.72 - 0.67 * sit), w)
	_arm(arm_r, Vector3(-1.08, 0.72 * sit, -0.18), w)
	_rifle.rotation.x = lerpf(_rifle.rotation.x, 1.1, w)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_sails[i].rotation = _sails[i].rotation.lerp(Vector3(-0.26, 0.57 * side, side * (-0.46 + 1.14 * fold)), w)
		_sail_tips[i].rotation.z = lerpf(_sail_tips[i].rotation.z, side * (1.81 * fold + 0.22 * ripple), w)
	if fx != null:
		fx.visible = tuck * w < 0.72


func _spill(coin: Node3D, t: float, end: Vector3, spins: float) -> void:
	var travel := 1.0 - pow(1.0 - t, 2.0)
	var tip := ease01((t - 0.63) / 0.37)
	coin.visible = t > 0.0
	coin.scale = Vector3.ONE * 1.64
	coin.position = Vector3(0, 0.075, 0.12).lerp(end, travel)
	coin.position.y = 0.013 - _floor_lift(death_t) + 0.062 * cos(tip * PI * 0.5) + 0.16 * sin(PI * ease01(t / 0.35))
	coin.rotation = Vector3(-PI * 0.5 * tip, 0.45 * sin(t * 22.0) * (1.0 - tip), spins * travel)


func _death_extra(d: float) -> void:
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var spin := ease01(d / 0.39)
	var sit := ease01((d - 0.18) / 0.27)
	var back := ease01((d - 0.44) / 0.29)
	var land := sin(PI * ease01((d - 0.45) / 0.14))
	var tent := ease01((d - 0.58) / 0.37)
	hips.position = Vector3(0, hip_height - 0.65 * sit + 0.09 * land, -0.18 * sit)
	hips.rotation = Vector3(0, PI * spin, 0)
	leg_l.rotation = Vector3(-1.39 * sit, 0.23 * sit, 0)
	leg_r.rotation = Vector3(-1.39 * sit, -0.23 * sit, 0)
	torso.rotation = Vector3(-1.48 * back, 0, 0)
	head.rotation = Vector3(0.27 * sit, 0, 0)
	_arm(arm_l, Vector3(-0.37 - 0.89 * sit, 0, 0.48 + 0.78 * sit), 1.0)
	_arm(arm_r, Vector3(-1.05 - 0.24 * back, 0.47 - 1.06 * sit, -0.23 - 0.68 * sit), 1.0)
	_rifle.rotation.x = 0.79 + 0.48 * back
	_scarf.rotation = Vector3(0.48 * spin - 0.86 * back, 0, 1.44 * back)
	_plume.rotation = Vector3(0.32 * back, 0, 0)
	_bells.rotation = Vector3(0.19 * land, 0, 0)
	_coat_l.rotation.x = -1.24 * sit
	_coat_r.rotation.x = -1.24 * sit
	_coat_back.rotation = Vector3(0.3 * sit, 0, 0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		# Unship the spars as her back touches down. The two hems meet
		# above the coat, with the peaks pointing toward her feet.
		var sail := _sails[i]
		var start := Basis.from_euler(Vector3(-0.16 + 1.34 * back, 0.52 * side * spin, -0.58 * side))
		var across := Vector3(-0.65, 0.76 * side, 0).normalized()
		var roof := Basis(across, Vector3.BACK, across.cross(Vector3.BACK))
		var back_frame := Basis(Vector3.RIGHT, -1.48 * back).inverse()
		sail.position = Vector3(0.06 * side, 0.6, -0.17).lerp(back_frame * Vector3(0.39 * side, -0.08, -0.59), tent)
		var folded := start.slerp((back_frame * roof).orthonormalized(), tent)
		sail.basis = folded * Basis.from_scale(Vector3(1.0 + 0.34 * tent, 1.0 + 0.25 * tent, 1))
		_sail_tips[i].rotation = Vector3(0, 0, side * (0.23 * spin - 0.28 * tent))
	props["coins"].visible = true
	_spill(props["coins/a"], clampf((d - 0.4) / 0.33, 0, 1), Vector3(-0.91, 0, 0.57), 12.0)
	_spill(props["coins/b"], clampf((d - 0.48) / 0.38, 0, 1), Vector3(0.87, 0, 0.45), -12.0)
	_spill(props["coins/c"], clampf((d - 0.52) / 0.48, 0, 1), Vector3(0.39, 0, 1.03), -22.0)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
