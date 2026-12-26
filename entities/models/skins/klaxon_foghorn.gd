extends "res://entities/models/klaxon.gd"
## Foghorn, a skin for Klaxon: a diver's helmet, two bells and a lighthouse.
## _horns carry the bells, _beacon the turning lamp, _tags a glass float in its
## net, _mast a ship's bell and _sock the bell's clapper.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _collar: Node3D  ## The brass collar round his neck, in torso's own space: tilts and rattles.
var _kelp_l: Node3D  ## Kelp hanging in front from the collar, his left ...
var _kelp_r: Node3D  ## ... and his right.
var _kelp_b: Node3D  ## Kelp down his back.


func _build() -> void:
	super()
	_collar = pivot(Vector3.ZERO, torso)
	_kelp_l = pivot(Vector3(0.26, 0.77, 0.27), torso)
	_kelp_r = pivot(Vector3(-0.24, 0.77, 0.28), torso)
	_kelp_b = pivot(Vector3(0.05, 0.77, -0.28), torso)
	acts_recall = true
	death_style = "power_down"
	motion_style({
		"breath_rate": 1.36, "breath": 1.1, "sway_rate": 0.83, "sway": 0.38,
		"fidget": "chest", "fidget_every": 6.2, "fidget_len": 2.48, "bounce": 0.72,
		"hip_roll": 0.55, "swagger": 0.64, "nod": -0.18, "tilt": 0.46, "atk_lean": 0.6,
		"atk_twist": 0.4, "atk_follow": 2.6, "cast_snap": 1.9, "cast_accent": "lean",
		"cast_amp": 0.45,
	})


func _kelp(trail: float, swing: float, shake: float) -> void:
	_kelp_l.rotation = Vector3(-0.13 - 0.33 * trail - 0.54 * shake, 0, 0.31 * swing)
	_kelp_r.rotation = Vector3(-0.09 + 0.3 * trail - 0.41 * shake, 0, 0.23 * swing - 0.2 * shake)
	_kelp_b.rotation = Vector3(0.15 + 0.28 * absf(trail) + 0.31 * shake, 0, 0.38 * swing)


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		torso.scale = Vector3.ONE
		_beacon.position = Vector3(0, 0.2, 0)
		_horns[1].transform = Transform3D(Basis.IDENTITY, Vector3(0.36, 0.74, -0.02))
	super(delta)
	if time <= 0.0:
		return
	var run := move_blend
	var breath := sin(time * 1.36)
	var lag := sin(gait_phase - 1.05) * run
	var stomp := pow(absf(sin(gait_phase - 0.21)), 6.0) * run
	var calm := ease01(time / 0.35) * (1.0 - cast_env()) * (1.0 - ease01(maxf(windup_blend, attack_kick) / 0.4))
	var t := flourish_t()
	var f := flourish() if not dying else 0.0
	# The two bells listen in turn. Both dip for air before the little blast.
	var dip := sin(PI * ease01((t - 0.04) / 0.32)) * f
	var fill := ease01((t - 0.15) / 0.28) * (1.0 - ease01((t - 0.47) / 0.13)) * f
	var toot := sin(PI * ease01((t - 0.44) / 0.18)) * f
	var rattle := sin(9.0 * PI * (t - 0.47)) * sin(PI * ease01((t - 0.47) / 0.44)) * f
	var spread := (0.03 * breath + 0.16 * fill - 0.09 * toot) * calm
	torso.scale = Vector3(1.0 + spread, 1.0 + 0.46 * spread - 0.05 * stomp * calm, 1.0 + spread)
	torso.rotation.x += (0.21 * dip - 0.14 * fill - 0.16 * toot + 0.045 * rattle) * calm
	_arm(arm_l, Vector3(-0.23 - 0.39 * step, 0, 0.34 + 0.22 * fill), calm)
	_arm(arm_r, Vector3(-0.23 + 0.39 * step, 0, -0.34 - 0.22 * fill), calm)
	for i in 2:
		var side := i * 2.0 - 1.0
		var listen := 0.17 * sin(time * 2.43 + 1.74 * i) * (1.0 - run)
		_horns[i].rotation = _horns[i].rotation.lerp(Vector3(0.13 + listen + 0.24 * stomp + 0.09 * lag + 0.53 * dip - 0.38 * toot, 0.17 * side, 0.09 * lag), calm)
	_beacon.rotation.y = 0.5 * _turn
	_collar.rotation = Vector3(0.034 * rattle + 0.027 * stomp, 0, 0.024 * lag)
	_kelp(lag, sin(gait_phase - 1.5) * run + 0.19 * breath, rattle + 0.47 * attack_kick + 0.52 * cast_env())
	_sock.rotation = Vector3(0.62 * lag + 0.41 * rattle, 0, 0.19 * breath)
	_tags.rotation.z += 0.31 * lag + 0.17 * rattle


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		return
	var inhale := ease01(recall_t / 1.44)
	var brace := ease01(recall_t / 0.45)
	var blow := ease01((1.5 - recall_left) / 0.24)
	var launch := ease01((1.32 - recall_left) / 1.32)
	var last := ease01((0.83 - recall_left) / 0.83)
	var shake := sin(recall_t * 37.0) * inhale * (1.0 - blow)
	var swell := 0.26 * inhale + 0.02 * shake - 0.28 * blow
	# Remove the normal beacon travel during the breath, leaving one revolution.
	var angle := 0.5 * _turn - 1.1 * recall_t + TAU * ease01(recall_t / 2.24)
	_beacon.rotation.y = lerp_angle(_beacon.rotation.y, angle, w)
	hips.position.y = lerpf(hips.position.y, hip_height - 0.08 * brace + 0.1 * blow + 1.02 * launch, w)
	hips.scale = Vector3.ONE.lerp(Vector3(1.0 - 0.54 * launch, 1.0 + 0.29 * launch, 1.0 - 0.54 * launch), w)
	torso.scale = torso.scale.lerp(Vector3(1.0 + swell, 1.0 + 0.51 * swell, 1.0 + swell), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.22 * brace - 0.39 * inhale - 0.16 * blow, 0, 0.027 * shake), w)
	head.rotation = head.rotation.lerp(Vector3(0.16 * inhale, 0, 0), w)
	_arm(arm_l, Vector3(-0.39 + 0.78 * blow, 0, 0.46 + 0.49 * inhale - 0.67 * blow), w)
	_arm(arm_r, Vector3(-0.39 + 0.78 * blow, 0, -0.46 - 0.49 * inhale + 0.67 * blow), w)
	for i in 2:
		var side := i * 2.0 - 1.0
		_horns[i].rotation = _horns[i].rotation.lerp(Vector3(0.3 - 0.82 * inhale - 0.41 * blow + 0.039 * shake, 0.12 * side, 0), w)
	_beacon.position.y += 0.34 * (last - launch) * w
	_kelp(0.0, 0.1 * shake * w, (0.28 * shake + 0.8 * blow - 0.65 * launch) * w)
	_level_foot(leg_l, _foot_l)
	_level_foot(leg_r, _foot_r)


func _death_extra(d: float) -> void:
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var sag := ease01(d / 0.29)
	var choke := sin(PI * ease01((d - 0.22) / 0.29)) * sin((d - 0.22) * TAU * 10.0)
	var fall := ease01((d - 0.42) / 0.36)
	var thud := sin(PI * ease01((d - 0.78) / 0.13))
	var spin := ease01(d / 0.28)
	var skip := sin(PI * ease01((d - 0.29) / 0.08))
	_beacon.rotation.y = 0.5 * _turn + 0.42 * spin + 0.19 * skip + 0.14 * ease01((d - 0.39) / 0.06)
	hips.rotation = Vector3(-1.52 * fall, 0, 0)
	hips.position = Vector3(0, hip_height * cos(1.52 * fall) + 0.36 * fall + 0.035 * thud, 0.04 * fall)
	torso.rotation = Vector3(0.17 * sag * (1.0 - fall) + 0.11 * choke, 0, 0.08 * choke)
	torso.scale = Vector3.ONE * (1.0 + 0.046 * choke)
	head.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(0.26 * fall, 0, 0)
	leg_r.rotation = leg_l.rotation
	_arm(arm_l, Vector3(-0.17, 0, 0.34 - 0.19 * fall), 1.0)
	_arm(arm_r, Vector3(-0.17, 0, -0.34 - 0.65 * fall), 1.0)
	_collar.rotation = Vector3(0.04 * choke, 0, 0)
	_mast.rotation = Vector3(0.54 * fall, 0, -0.43 * fall)
	_sock.rotation = Vector3(0.44 * choke, 0, -0.52 * thud)
	_tags.rotation = Vector3(0.43 * fall, 0, 0.36 * choke)
	_crank.rotation.x = 0.56 * sag
	_kelp(0.0, choke, 0.47 * choke + 0.63 * fall)
	_horns[0].rotation = Vector3(0.11 + 0.71 * sag + 0.19 * choke - 0.27 * thud, -0.13, 0)
	# The loose bell rolls around the flared rim, independently of the shoulder.
	var drop := clampf((d - 0.48) / 0.26, 0.0, 1.0)
	var roll := 1.0 - pow(1.0 - clampf((d - 0.74) / 0.25, 0.0, 1.0), 2.0)
	var bounce := 0.09 * sin(PI * ease01((d - 0.74) / 0.12))
	var chest := hips.transform * torso.transform
	var home := chest * Transform3D(Basis.from_euler(Vector3(0.13 + 0.72 * sag + 0.19 * choke, 0.14, 0)), Vector3(0.36, 0.74, -0.02))
	var hub := Vector3(0.21, 0.426, 0.34)
	var center := (home * hub).lerp(Vector3(1.02 + 0.39 * roll, 0.27 + bounce, -0.58), drop)
	center.x += 0.17 * sin(PI * drop)
	center.y += 0.49 * sin(PI * drop)
	var axis := Vector3(0.28, 0.29, 0.91).normalized()
	var rest := Basis(Vector3.FORWARD, 1.48 * roll) * Basis(Quaternion(axis, Vector3.BACK))
	var bearing := home.basis.orthonormalized().slerp(rest, drop)
	_horns[1].transform = chest.affine_inverse() * Transform3D(bearing, center - bearing * hub)
	_beacon_mat.emission_energy_multiplier = 2.1 * (1.0 - spin + skip)
	_strobe_mat.emission_energy_multiplier = 1.7 * (1.0 - spin + skip)
	_horn_mat.emission_energy_multiplier = 1.5 * (1.0 - sag)


func on_revive() -> void:
	_turn = 0.0
	super()
