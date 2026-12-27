extends "res://entities/models/drogue.gd"
## Falling Star (Flagship), a skin for Drogue: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The pod's two door halves, hinged at the shoulder blades. In the first form
## they close round him, in the second and third they are his wings.
## rotation.y folds one back (left: positive, right: negative), rotation.z
## lifts it (left: positive).
var _wing_l: Node3D
var _wing_r: Node3D
## The wings' outer halves, at the wrist: the same turns.
var _tip_l: Node3D
var _tip_r: Node3D
var _crown: Node3D  ## Meteor Knight: the ring of embers over the helm. rotation.y turns it.
var _tabard: Node3D  ## The plates and cloth that hang behind his hips. rotation.x lifts them (positive).


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.12, 0.60, -0.17), torso)
	_wing_r = pivot(Vector3(-0.12, 0.60, -0.17), torso)
	_tip_l = pivot(Vector3(0.36, 0.20, -0.04), _wing_l)
	_tip_r = pivot(Vector3(-0.36, 0.20, -0.04), _wing_r)
	_crown = pivot(Vector3(0, 0.20, -0.03), head)
	_tabard = pivot(Vector3(0, 0.06, -0.14), hips)
	acts_recall = true
	step_scale = 1.12
	foot_lift = 0.115
	motion_style({
		"breath_rate": 1.6, "breath": 0.45, "sway_rate": 0.89, "sway": 0.36,
		"fidget": "glance", "fidget_every": 7.6, "fidget_len": 1.5,
		"bounce": 0.12, "hip_roll": 0.06, "swagger": 1.05, "nod": -0.12, "crouch": 0.1,
		"atk_lean": 0.8, "atk_twist": 0.35, "atk_follow": 5.6,
		"cast_snap": 3.0, "cast_accent": "hop", "cast_amp": 1.2,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_reset_shell()
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var blow := maxf(attack_kick, windup_blend)
	var ground := 1.0 - ease01(absf(_chute_t - 0.35) / 0.55) if _chute_t < 1.2 else 0.0
	var free := 1.0 - ease01(3.0 * maxf(maxf(cast, blow), ground))
	var run := minf(stride_scale, 1.0)
	var weight := pow(absf(sin(gait_phase - 0.32)), 6.0) * run
	var ft := motion.fidget_t(time)
	var look := minf(1.0, 2.4 * flourish()) * (1.0 - smoothstep(0.61, 0.98, ft))
	var rise := smoothstep(0.15, 0.49, ft) * (1.0 - smoothstep(0.56, 0.93, ft)) * minf(1.0, 3.0 * flourish())
	var breath := sin(time * 1.6)
	var sway := gait_wave(-0.34)
	var shell := form == 1
	var knight := form == 3
	var lean_in := 0.46 if shell else (0.02 if knight else 0.19)
	var sink := 0.0 if knight else weight * 0.051
	_plant((1.0 if shell else 0.74) * free)
	hips.position.x += (0.024 if knight else 0.079) * sway * free
	torso.position.y = ((hip_height - hips.position.y) * run if knight else -sink) * free
	var posture := Vector3(lean_in + 0.12 * run + 0.04 * breath - 0.31 * look, -0.18 if shell else 0.0, -0.09 * sway)
	torso.rotation = torso.rotation.lerp(posture, free)
	head.rotation = head.rotation.lerp(Vector3((0.18 if shell else -0.08) - 1.01 * look, 0.17 * breath, 0.13 * look), free)
	var left := Vector3(0.41, 0.1, 0.32) if shell else Vector3(-0.19 - 0.49 * sway, 0, 0.24 + 0.38 * rise)
	_arm(arm_l, left, free)
	_arm(arm_r, Vector3(-0.32 + 0.46 * sway - 0.38 * rise, 0, -0.16 - 0.44 * rise), free)
	var pulse := 0.5 + 0.5 * sin(time * 1.76)
	var fold := (0.26 if knight else 0.24 + 0.86 * pulse) + 0.37 * run - 0.46 * rise
	var lift := (0.14 if knight else -0.46 * pulse) + 0.74 * rise + 0.14 * gait_wave(-0.6)
	lift += 0.35 * cast + 0.23 * blow + 0.48 * ground
	if shell:
		fold = 0.035 * breath + 0.17 * run + 0.28 * rise
		lift = 0.052 * sway + 0.12 * rise + 0.12 * cast
	_doors(fold, lift, -0.32 * fold + 0.15 * sin(time * 1.76 - 0.74) + 0.28 * rise, 1.0)
	_crown.position = Vector3(0.04 * gait_wave(-1.1), 0.23 + 0.036 * breath + 0.072 * rise, -0.04 - 0.16 * run)
	_crown.rotation = Vector3(0.14 * run, time * 0.66, 0.13 * sin(time * 1.6 - 0.65))
	_tabard.rotation = Vector3(0.12 + 0.64 * run + 0.18 * gait_wave(-1.0) + 0.36 * cast, 0, 0.14 * sway)


func _doors(fold: float, lift: float, trail: float, w: float) -> void:
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var wing := _wing_l if i == 0 else _wing_r
		var tip := _tip_l if i == 0 else _tip_r
		wing.rotation = wing.rotation.lerp(Vector3(0, side * fold, side * lift), w)
		tip.rotation = tip.rotation.lerp(Vector3(0, side * fold * 0.65, side * trail), w)


func _reset_shell() -> void:
	hips.scale = Vector3.ONE
	hips.visible = true
	_wing_l.scale = Vector3.ONE
	_wing_r.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	for key in ["pod", "plate"]:
		var part_node: Node3D = props[key]
		part_node.visible = false
		part_node.transform = Transform3D.IDENTITY
	props["pod/half_l"].rotation = Vector3.ZERO
	props["pod/half_r"].rotation = Vector3.ZERO
	props["pod/line"].scale = Vector3.ONE
	props["pod/line"].rotation = Vector3.ZERO


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var knee := smoothstep(0.0, 0.71, t)
	var unfold := smoothstep(0.55, 1.35, t)
	var close := smoothstep(1.19, 2.36, t)
	var seal := smoothstep(1.51, 2.2, t) * w
	var taut := smoothstep(2.22, 3.53, t)
	var jerk := smoothstep(1.5, 1.32, left)
	var hang := smoothstep(1.32, 1.04, left)
	var leave := smoothstep(0.6, 0.0, left)
	var up := 0.42 * jerk - 0.13 * hang + 0.89 * leave
	var tug := sin(PI * jerk) - 0.45 * sin(PI * hang)
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.49 * knee + 0.2 * seal, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.position.y = lerpf(torso.position.y, 0, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.32 + 0.68 * knee, 0, -0.14 * knee), w)
	head.rotation = head.rotation.lerp(Vector3(0.37 * knee, 0, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.05 * knee, 0, 0.22), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(1.12 * knee, 0, -0.23), w)
	_arm(arm_r, Vector3(-0.31 + 1.06 * knee, 0, -0.18), w)
	_arm(arm_l, Vector3(-0.93 + 0.41 * knee, 0, 0.26), w)
	_doors((0.16 if form == 1 else 0.73) - 1.05 * close, -0.27 * knee, -0.48 * close, w)
	# Trade the folded wings for the same two sealed halves in every form.
	var retract := smoothstep(1.22, 1.9, t) * w
	_wing_l.scale = Vector3.ONE * (1.0 - 0.999 * retract)
	_wing_r.scale = _wing_l.scale
	hips.scale = Vector3.ONE * (1.0 - 0.999 * seal)
	hips.visible = seal < 0.995
	if fx != null:
		fx.visible = seal < 0.36
	var pod: Node3D = props["pod"]
	pod.visible = unfold * w > 0.001
	pod.position = Vector3(0.029 * sin(3.0 * t) * taut, up, 0)
	pod.rotation = Vector3(0.082 * tug, 0.085 * sin(2.35 * t) * taut, 0.066 * tug + 0.021 * sin(3.0 * t) * taut)
	pod.scale = Vector3.ONE * maxf(0.001, unfold * w * (1.0 - smoothstep(0.29, 0.015, left)))
	props["pod/half_l"].rotation.y = 1.18 * (1.0 - close)
	props["pod/half_r"].rotation.y = -1.18 * (1.0 - close)
	var cable: Node3D = props["pod/line"]
	cable.rotation.z = 0.62 * (1.0 - taut) - pod.rotation.z
	cable.scale = Vector3.ONE * maxf(0.001, smoothstep(2.17, 2.87, t))
	cable.scale.y *= 1.0 + 0.31 * taut - 0.42 * up


func _death_extra(d: float) -> void:
	rotation = Vector3.ZERO
	position.y = 0.0
	var open := smoothstep(0.0, 0.24, d)
	var kneel := smoothstep(0.16, 0.51, d)
	var sink := smoothstep(0.44, 0.76, d)
	var fade := smoothstep(0.22, 0.78, d)
	hips.position = Vector3(0, lerpf(hip_height - 0.49 * kneel, 0.023, sink), 0)
	hips.rotation = Vector3(-PI * 0.5 * sink, 0, 0)
	hips.scale = Vector3(1.0 - 0.62 * fade, 1.0 - 0.58 * fade, 1.0 - 0.96 * fade)
	torso.position.y = 0.0
	torso.rotation = Vector3(0.17 - 0.36 * open + 0.19 * sink, 0, 0)
	head.rotation = Vector3(-0.92 * open * (1.0 - sink), 0, 0)
	leg_l.rotation = Vector3(1.13 * kneel * (1.0 - sink), 0, 0.18)
	leg_r.rotation = Vector3(1.13 * kneel * (1.0 - sink), 0, -0.18)
	arm_l.rotation = Vector3(-0.28, 0, 0.22 + 1.19 * open)
	arm_r.rotation = Vector3(-0.28, 0, -0.22 - 1.19 * open)
	_doors(0.43 * (1.0 - open), 0.32 * open - 0.56 * sink, -0.21 * sink, 1.0)
	_tabard.rotation = Vector3.ZERO
	_crown.position = Vector3(0, 0.2 - 0.2 * fade, -0.03)
	_crown.rotation = Vector3(0, 2.1 * fade, 0)
	_chute_open.visible = false
	if fx != null:
		fx.visible = fade < 0.92
	var plate: Node3D = props["plate"]
	var fall := pow(smoothstep(0.44, 0.82, d), 2.0)
	var hum := sin(122.0 * (d - 0.82)) * (1.0 - smoothstep(0.82, 1.0, d)) if d > 0.82 else 0.0
	plate.visible = d > 0.38
	plate.scale = Vector3.ONE * maxf(0.001, smoothstep(0.38, 0.51, d))
	plate.position = Vector3(0.26 + 0.16 * (1.0 - fall), 2.1 * (1.0 - fall), 0.11)
	plate.rotation = Vector3(0, 0.51, 0.09 + 1.21 * (1.0 - fall) + 0.16 * hum)


func on_revive() -> void:
	super()
	_reset_shell()
