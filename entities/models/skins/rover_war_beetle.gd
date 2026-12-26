extends "res://entities/models/rover.gd"
## War Beetle, a skin for Q.U.I.N.N.: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## The head, the long horn and the plow it pushes with are on the Voyager's
## own `_blade`: every ram is the horn coming down.

## The wing cases, at their front hinges, right and left. They open on
## rotation.y (right: positive, left: negative) and lift on rotation.x.
var _shells: Array[Node3D] = []
## The clear flying wings folded flat under them, right and left. They swing out
## on rotation.y (right: positive, left: negative) and beat on rotation.z.
var _wings: Array[Node3D] = []
var _wing_tips: Array[Node3D] = []  ## Their outer halves, folded on the same axes.
var _feelers: Array[Node3D] = []  ## The clubbed antennae on the head, right and left.
var _jaws: Array[Node3D] = []  ## The mandibles, right and left. They pinch on rotation.y.


func _build() -> void:
	super()
	for s in [-1.0, 1.0]:
		_shells.append(pivot(Vector3(0.1 * s, 0.42, 0.24), _body))
		_wings.append(pivot(Vector3(0.12 * s, 0.4, 0.12), _body))
		_wing_tips.append(pivot(Vector3(0.05 * s, 0, -0.46), _wings[-1]))
		_feelers.append(pivot(Vector3(0.17 * s, 0.27, 0.1), _blade))
		_jaws.append(pivot(Vector3(0.13 * s, 0.04, 0.24), _blade))
	acts_recall = true
	motion_style({
		"breath": 0.0, "sway": 0.0,
		"fidget": "scan", "fidget_every": 8.1, "fidget_len": 2.2,
		"swagger": 0.82, "atk_twist": 0.45, "atk_follow": 3.5,
		"cast_snap": 2.2, "cast_accent": "twist", "cast_amp": 0.34,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var drive := move_blend
	var still := 1.0 - drive
	var change := 4.0 * drive * still
	var free := 1.0 - maxf(cast_env(), maxf(windup_blend, attack_kick))
	var heave := sin(time * 2.48)
	var bump := sin(gait_phase * 2.0 - 0.46) * drive
	var test := smoothstep(0.28, 0.96, sin(time * 1.63))
	var scout := flourish()
	var u := flourish_t()
	var peek := smoothstep(0.04, 0.28, u) - smoothstep(0.72, 0.94, u)
	var slip := smoothstep(0.24, 0.44, u) - smoothstep(0.56, 0.74, u)
	var shut := sin(PI * smoothstep(0.91, 1.0, u))
	_body.position.y += free * (0.038 * heave * still - 0.056 * drive - 0.048 * change + 0.018 * bump)
	_body.rotation.x += free * (0.068 * heave * still + 0.14 * change + 0.034 * bump)
	_body.rotation.z += free * (0.044 * sin(time * 1.52) * still + 0.05 * gait_wave(-0.53))
	_blade.rotation.x += free * (0.13 * still - 0.35 * test * still + 0.33 * change + 0.06 * bump - 0.15 * scout)
	# Keep the axle frames level through the suspension travel. The
	# parent still drives wheel spin and every cast's suspension pose.
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var axle := _bogies[i]
		axle.position = Vector3(side * 0.5, -0.16 + _squat, 0)
		var ground := Transform3D(Basis.IDENTITY, Vector3(side * 0.5, 0.42, _body.position.z))
		axle.transform = axle.transform.interpolate_with(_body.transform.affine_inverse() * ground, free)
		var twitch := smoothstep(0.7, 1.0, sin(time * 4.2 - i * 1.71))
		var buzz := sin(time * 26.0 - i * 0.73)
		var tick := 0.028 * buzz * (drive + twitch) + 0.054 * shut + 0.08 * sin(PI * attack_kick)
		_feelers[i].rotation = Vector3(-0.44 * drive - 0.41 * twitch + 0.16 * bump, side * 0.37 * twitch,
				-side * (0.16 * heave + 0.24 * twitch + 0.46 * cast_env()))
		_jaws[i].rotation.y = side * (0.17 * test + 0.085 * twitch + 0.23 * attack_kick)
		var show := smoothstep(0.0, 0.5, scout) if i == 1 else 0.0
		_shells[i].rotation = Vector3(tick + 0.47 * peek * show, -side * (0.24 * peek * show + absf(tick)), side * tick)
		_wings[i].rotation = Vector3(0.28 * slip, -side * 1.51 * slip, side * 0.23 * slip * buzz) * show
		_wings[i].scale = Vector3.ONE.lerp(Vector3(1.75, 3.2, 1.24), slip * show)
		_wing_tips[i].rotation = Vector3(0.18, side * 0.66, -0.15) * slip * show


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	# Fit the false starts to either channel length, reserving a real
	# second and a half for the final climb. Wing beats stay in seconds.
	var wait := maxf(0.1, t + left - 1.5)
	var p := clampf(t / wait, 0.0, 1.0)
	var crouch := smoothstep(0.0, 0.35, t)
	var proud := smoothstep(0.29, 0.86, t)
	var first := smoothstep(0.36, 0.41, p) - smoothstep(0.49, 0.53, p)
	var second := smoothstep(0.57, 0.63, p) - smoothstep(0.72, 0.78, p)
	var hop := sin(PI * clampf((p - 0.615) / 0.14, 0.0, 1.0))
	var thump := sin(PI * smoothstep(0.75, 0.83, p))
	var effort := smoothstep(0.83, 0.99, p)
	var buzz := first + second + effort
	var fly := smoothstep(1.5, 0.0, left)
	var loose := smoothstep(1.19, 0.78, left)
	var air := smoothstep(0.52, 1.0, hop) + loose
	var sway := sin(7.5 * t - 0.3)
	var height := 0.58 - 0.074 * crouch + 0.43 * hop - 0.09 * thump + 0.96 * fly + 0.062 * loose * sway
	var pitch := -0.08 * proud - 0.17 * hop + 0.16 * thump - 0.1 * loose + 0.1 * sway * loose
	var roll := 0.04 * buzz * sin(23.0 * t) + 0.24 * air * sin(6.1 * t)
	_body.position = _body.position.lerp(Vector3(0.19 * loose * sway, height, 0.08 * hop + 0.14 * fly), w)
	_body.rotation = _body.rotation.lerp(Vector3(pitch, 0.19 * loose * sin(4.8 * t), roll), w)
	_blade.rotation.x = lerpf(_blade.rotation.x, 0.22 * crouch - 0.56 * proud + 0.33 * thump + 0.15 * loose * sway, w)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var open := smoothstep(0.075 + 0.088 * (1 - i), 0.215 + 0.088 * (1 - i), p)
		var spread := smoothstep(0.255, 0.37, p)
		var tip := smoothstep(0.29, 0.405, p)
		var beat := buzz * sin(47.0 * t + i * 0.16)
		var spring := sin(PI * open)
		var shell := Vector3(1.08 * open + 0.16 * spring - 0.19 * thump + 0.044 * beat, -side * 0.68 * open, side * 0.18 * open)
		_shells[i].rotation = _shells[i].rotation.lerp(shell, w)
		# Beat about the body's fore-aft axis after folding out sideways.
		var wing := Basis(Vector3.BACK, side * (0.24 * spread + 0.58 * beat)) * Basis(Vector3.UP, -side * 1.68 * spread)
		_wings[i].quaternion = _wings[i].quaternion.slerp(wing.get_rotation_quaternion(), w)
		_wings[i].scale = _wings[i].scale.lerp(Vector3(1.75, 3.2, 1.24), spread * w)
		_wing_tips[i].rotation = _wing_tips[i].rotation.lerp(Vector3(0.36 * buzz * sin(47.0 * t - 0.76),
				side * 1.8 * (spread - tip), 0), w)
		_feelers[i].rotation = _feelers[i].rotation.lerp(Vector3(-0.44 * air + 0.17 * beat, side * 0.4 * open, side * 0.27 * sway), w)
		_jaws[i].rotation.y = lerpf(_jaws[i].rotation.y, side * (0.28 * buzz + 0.16 * hop), w)
		var ground := Transform3D(Basis.IDENTITY, Vector3(side * 0.5, 0.42, 0))
		var hang := Transform3D(Basis.from_euler(Vector3(0.13 * sway, 0, side * 0.21)), Vector3(side * 0.47, -0.28, 0))
		var axle := (_body.transform.affine_inverse() * ground).interpolate_with(hang, air)
		_bogies[i].transform = _bogies[i].transform.interpolate_with(axle, w)
	for i in _wheels.size():
		_wheels[i].rotation.x += w * (1.1 * hop + 4.1 * fly + 0.26 * loose * sin(6.8 * t + i))


func on_revive() -> void:
	super()
	for wing in _wings:
		wing.scale = Vector3.ONE


func _death_extra(d: float) -> void:
	# Clear the generic power-down and roll across the outside tyres.
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var load := sin(PI * smoothstep(0.0, 0.21, d))
	var tip := smoothstep(0.09, 0.52, d)
	var land := sin(PI * smoothstep(0.51, 0.62, d))
	var first := sin(PI * smoothstep(0.56, 0.73, d))
	var last := sin(PI * smoothstep(0.76, 0.94, d))
	var kick := first + 0.7 * last
	var roll := PI * tip - 0.14 * load + 0.14 * land + 0.11 * first - 0.08 * last
	var swing := sin(PI * tip)
	_body.position = Vector3(death_side * (0.07 * load - 0.51 * tip), 0.58 + 0.29 * swing + 0.04 * tip + 0.057 * land + 0.06 * kick, 0)
	_body.rotation = Vector3(0.09 * kick, 0, death_side * roll)
	_blade.rotation = Vector3(0.75 * tip - 0.19 * kick, 0, 0)
	var wave := sin(39.0 * d) * (1.0 - smoothstep(0.7, 0.97, d))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_bogies[i].position = Vector3(0.5 * side, -0.16 - 0.14 * kick, 0)
		_bogies[i].rotation = Vector3(side * 0.31 * (first - last), 0, side * 0.34 * kick)
		_shells[i].rotation = Vector3(0.035 * land, -side * 0.08 * kick, 0)
		_wings[i].rotation = Vector3.ZERO
		_wings[i].scale = Vector3.ONE
		_wing_tips[i].rotation = Vector3.ZERO
		_feelers[i].rotation = Vector3(-0.4 * tip + side * 0.55 * wave, side * 0.49 * kick, side * 0.5 * wave)
		_jaws[i].rotation.y = side * 0.35 * kick
	for i in _wheels.size():
		_wheels[i].rotation.x = _roll + 5.0 * tip + (1.0 if i % 2 else -1.0) * (2.7 * first - 2.1 * last)
	head.rotation = Vector3.ZERO
	_panel.rotation.x = 0.21 * tip
	_dish.rotation = Vector3.ZERO
	_antenna.rotation = Vector3(-0.38 * tip, 0, 0)
	_pennants.rotation = Vector3(0.34 * tip, 0, 0)
	_armor_mat.emission_energy_multiplier = 0.5 * (1.0 - tip)
