extends "res://entities/models/hush.gd"
## Moth, a skin for Hush: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## Fore and hind wings, at the shoulder blades. rotation.y folds a wing back
## (left: positive, right: negative), rotation.z lifts it (left: positive).
var _wing_l: Node3D
var _wing_r: Node3D
var _hind_l: Node3D
var _hind_r: Node3D
## The feelers: the root on the brow, the outer half on the tip. rotation.x
## tips them forward (positive), rotation.z spreads them (left: negative).
var _feeler_l: Node3D
var _feeler_r: Node3D
var _feeler_tip_l: Node3D
var _feeler_tip_r: Node3D
var _ruff: Node3D  ## The fur round her neck. A little scale makes it bristle.


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.07, 0.5, -0.13), torso)
	_wing_r = pivot(Vector3(-0.07, 0.5, -0.13), torso)
	_hind_l = pivot(Vector3(0.06, 0.4, -0.12), torso)
	_hind_r = pivot(Vector3(-0.06, 0.4, -0.12), torso)
	_feeler_l = pivot(Vector3(0.05, 0.12, 0.06), head)
	_feeler_r = pivot(Vector3(-0.05, 0.12, 0.06), head)
	_feeler_tip_l = pivot(Vector3(0.075, 0.15, 0.0), _feeler_l)
	_feeler_tip_r = pivot(Vector3(-0.075, 0.15, 0.0), _feeler_r)
	_ruff = pivot(Vector3(0, 0.55, 0), torso)
	acts_recall = true
	death_style = "kneel"
	stride = 0.52
	foot_lift = 0.12
	step_scale = 1.12
	lean = 0.19
	motion_style({
		"breath_rate": 2.4, "breath": 0.52, "sway_rate": 1.2, "sway": 0.5,
		"fidget": "tilt", "fidget_every": 6.8, "fidget_len": 1.2,
		"bounce": 0.13, "hip_roll": 0.28, "swagger": 0.64, "nod": -0.13, "crouch": 0.25,
		"atk_lean": 0.8, "atk_twist": 0.4, "atk_follow": 6.5,
		"cast_snap": 3.8, "cast_accent": "snap", "cast_amp": 0.8,
	})


func _fan(fold: float, lift: float, drag: float, w: float) -> void:
	_wing_l.rotation = _wing_l.rotation.lerp(Vector3(0, fold, lift), w)
	_wing_r.rotation = _wing_r.rotation.lerp(Vector3(0, -fold, -lift), w)
	_hind_l.rotation = _hind_l.rotation.lerp(Vector3(0, 0.84 * fold + drag, 0.52 * lift), w)
	_hind_r.rotation = _hind_r.rotation.lerp(Vector3(0, -0.84 * fold - drag, -0.52 * lift), w)


func _grip(i: int, turn: Vector3, w: float) -> void:
	_blades[i].rotation = _blades[i].rotation.lerp(turn, w)
	_fists[i].rotation = _blades[i].rotation


func _pose(delta: float) -> void:
	super(delta)
	if _wing_l == null or time <= 0.0 or dying:
		return
	var busy := maxf(cast_env(), ease01(2.7 * maxf(attack_kick, windup_blend)))
	var rest := idle_weight() * (1.0 - busy)
	var run := move_blend * (1.0 - busy)
	var breath := sin(2.4 * time)
	var flutter := sin(26.0 * time + 0.83 * sin(time * 5.0))
	var burst := ease01(0.48 + 0.62 * sin(time * 6.3) + 0.19 * sin(time * 11.0))
	var step_air := 1.0 - pow(absf(sin(gait_phase)), 3.0)
	hips.position.y += (0.09 + 0.12 * burst) * step_air * run - (0.044 + 0.015 * breath) * rest
	torso.rotation.x += 0.17 * rest - 0.09 * run * burst
	head.rotation.x += 0.13 * rest
	leg_l.rotation.x -= 0.33 * rest
	leg_r.rotation.x += 0.31 * rest
	_arm(arm_l, Vector3(-0.57, 0.25, 0.34), rest)
	_arm(arm_r, Vector3(-0.74, -0.24, -0.35), rest)
	_grip(0, Vector3(0.97, 0.17, 0), rest)
	_grip(1, Vector3(1.08, -0.15, 0), rest)

	# A flash at the fork draws her eyes across, then a full-body startle.
	var u := flourish_t()
	var f := ease01(2.0 * flourish()) * (1.0 - busy)
	var watch := f * (1.0 - ease01((u - 0.64) / 0.22))
	var pass_by := ease01((u - 0.15) / 0.43)
	var startle := sin(PI * ease01((u - 0.63) / 0.27)) * f
	var shake := sin(47.0 * u) * startle
	_arm(arm_r, Vector3(-1.21 - 0.24 * pass_by, -0.46 + 1.03 * pass_by, -0.09), watch)
	_grip(1, Vector3(-0.08 + 0.51 * pass_by, 0, -0.19), watch)
	head.rotation.y = lerpf(head.rotation.y, -0.81 + 1.18 * ease01((u - 0.23) / 0.42), watch)
	head.rotation.x -= 0.31 * watch + 0.19 * startle
	head.rotation.z += 0.26 * shake
	torso.rotation.y += 0.16 * shake
	hips.position.y += 0.085 * startle
	var hush := 0.44 + 0.36 * breath + 0.08 * flutter + 0.29 * watch
	var flight := 0.58 + (0.13 + 0.36 * burst) * flutter
	var fold := lerpf(hush, flight, move_blend) + 0.23 * busy - 0.64 * startle
	_fan(fold, 0.09 * breath - 0.28 * run + 0.29 * startle, 0.12 * sin(26.0 * time - 0.78) + 0.15 * shake, 1.0)
	_feeler_l.rotation = Vector3(0.21 * sin(time * 3.1) - 0.41 * run + 0.42 * watch, 0, -0.13 * breath)
	_feeler_r.rotation = Vector3(0.24 * sin(time * 3.1 + 1.3) - 0.41 * run + 0.33 * watch, 0, 0.18 * breath)
	_feeler_tip_l.rotation = Vector3(0.31 * sin(time * 3.1 - 0.59) + 0.24 * shake, 0, 0.12 * flutter)
	_feeler_tip_r.rotation = Vector3(0.3 * sin(time * 3.1 + 0.75) - 0.19 * shake, 0, -0.11 * flutter)
	_ruff.scale = Vector3.ONE * (1.0 + 0.03 * breath + 0.19 * startle + 0.09 * busy)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var lamp: Node3D = props["light"]
	var halo: Node3D = props["light/halo"]
	lamp.visible = false
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		lamp.transform = Transform3D.IDENTITY
		halo.scale = Vector3.ONE
		return
	var t := recall_t
	var spark := ease01(t / 0.31)
	var circle := ease01((t - 0.45) / maxf(1.0, t + recall_left - 2.96))
	var cup := ease01((3.38 - recall_left) / 1.61)
	var dust := ease01((1.53 - recall_left) / 0.81)
	var rise := ease01((1.09 - recall_left) / 0.98)
	var out := ease01((0.31 - recall_left) / 0.27)
	var flicker := sin(31.0 * t) * sin(13.0 * t)
	var glow := spark * (1.0 - out) * w
	lamp.visible = glow > 0.001
	lamp.position = Vector3(0, 1.27 + 0.045 * sin(t * 3.1) + 0.79 * rise, 0.59 - 0.49 * ease01(t / 1.4))
	lamp.scale = Vector3.ONE * maxf(0.001, glow * (1.38 + 0.71 * dust + 0.38 * flicker * rise))
	halo.scale = Vector3.ONE * (1.0 + 0.31 * flicker + 0.24 * sin(8.0 * t))
	# Turn inward throughout the orbit. The hands come together under
	# the light as the two forewings sweep forward around it.
	var angle := TAU * circle + 1.96 * dust
	var radius := (0.59 + 0.08 * sin(PI * circle) - 0.12 * cup) * (1.0 - dust)
	var center := lamp.position - Vector3(sin(angle) * radius, (0.46 - 0.09 * cup) * (1.0 - dust), cos(angle) * radius)
	center.y += 0.15 * sin(PI * circle) + 0.045 * sin(7.6 * t) * (1.0 - dust)
	hips.position = hips.position.lerp(center, w)
	hips.rotation.y = lerp_angle(hips.rotation.y, angle, w)
	hips.scale = Vector3.ONE * (1.0 - 0.999 * dust * w)
	hips.visible = dust * w < 0.992
	if fx != null:
		fx.visible = dust * w < 0.54
	torso.rotation = torso.rotation.lerp(Vector3(0.18 + 0.12 * cup, 0, -0.23 * sin(PI * circle)), w)
	head.rotation = head.rotation.lerp(Vector3(0.18 + 0.35 * cup, 0, 0.2 * sin(t * 3.5)), w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.34 + 0.21 * sin(t * 4.2), w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.48 - 0.21 * sin(t * 4.2), w)
	_arm(arm_l, Vector3(-1.09 - 0.31 * cup, -0.26 * cup, 0.43 - 0.39 * cup), w)
	_arm(arm_r, Vector3(-1.13 - 0.27 * cup, 0.26 * cup, -0.43 + 0.39 * cup), w)
	_grip(0, Vector3(1.51, 0.81, 0), w)
	_grip(1, Vector3(1.51, -0.81, 0), w)
	_fan(lerpf(0.41 + 0.37 * sin(18.0 * t), -1.64, cup), -0.24 * cup, 0.11 * sin(18.0 * t - 0.7) * (1.0 - cup), w)
	_feeler_l.rotation.x += 0.32 * cup * w
	_feeler_r.rotation.x += 0.32 * cup * w


func _death_extra(d: float) -> void:
	# A failing recovery between two descents. The wings still carry
	# her for a moment after the knees touch.
	var first := ease01((d - 0.07) / 0.22)
	var catch := sin(PI * ease01((d - 0.26) / 0.22))
	var second := ease01((d - 0.39) / 0.23)
	var flat := ease01((d - 0.55) / 0.26)
	var close := ease01((d - 0.64) / 0.27)
	var droop := ease01((d - 0.8) / 0.19)
	var pulse := sin(36.0 * d) * (1.0 - second)
	var sink := 0.36 * first + 0.64 * second
	position.y = 0.0
	rotation.x = 0.0
	hips.position = Vector3(0.12 * catch, hip_height - 0.59 * sink + 0.17 * catch, 0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(1.43 * sink + 0.29 * catch, -0.16 * sink, 0)
	leg_r.rotation = Vector3(1.43 * sink, 0.21 * sink, 0)
	torso.rotation = Vector3(0.24 + 0.17 * first - 0.21 * catch + 1.12 * flat, 0, 0.19 * catch)
	head.rotation = Vector3(0.23 * first - 0.24 * flat, 0.47 * flat, 0)
	arm_l.rotation = Vector3(-0.51 - 0.53 * catch + 0.42 * flat, 0, 0.48 + 0.48 * flat)
	arm_r.rotation = Vector3(-0.59 - 0.31 * catch + 0.51 * flat, 0, -0.53 - 0.41 * flat)
	_grip(0, Vector3(0.92 * (1.0 - flat), 1.52 * flat, 0), 1.0)
	_grip(1, Vector3(0.92 * (1.0 - flat), -1.52 * flat, 0), 1.0)
	_fan(0.34 + 0.45 * pulse + 0.54 * catch - 0.17 * close, -0.28 * first - 1.74 * close, 0.15 * pulse, 1.0)
	_hind_l.rotation.z -= 0.44 * close
	_hind_r.rotation.z += 0.44 * close
	_feeler_l.rotation = Vector3(-0.49 * flat + 0.54 * droop, 0, -0.29 * droop)
	_feeler_r.rotation = Vector3(-0.53 * flat + 0.51 * droop, 0, 0.33 * droop)
	_feeler_tip_l.rotation = Vector3(0.64 * droop, 0, -0.12 * droop)
	_feeler_tip_r.rotation = Vector3(0.7 * droop, 0, 0.15 * droop)
	_ruff.scale = Vector3.ONE * (1.0 + 0.12 * catch - 0.11 * flat)
	_tails.rotation.x = -0.75 * flat
	for dash in _static:
		dash.visible = false


func on_revive() -> void:
	super()
	_recall_pose(0.0)
