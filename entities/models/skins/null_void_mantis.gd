extends "res://entities/models/null.gd"
## Void Mantis, a skin for Null: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The folding blades. The claw turns at the shoulder and carries the spined
## arm; the shear is the violet blade, hinged at the arm's far end. At rest
## both are folded, as in prayer. shear.rotation.x: positive opens the blade.
var _claw_l: Node3D
var _claw_r: Node3D
var _shear_l: Node3D
var _shear_r: Node3D
var _feeler_l: Node3D  ## Antennae, on the brow. rotation.x tips them forward.
var _feeler_r: Node3D
## Green wing covers and the violet glass wings under them, on its back.
## rotation.z opens a wing (left: positive, right: negative).
var _wing_l: Node3D
var _wing_r: Node3D
var _hind_l: Node3D
var _hind_r: Node3D
var _abdomen: Node3D  ## Hangs behind the hips. rotation.x: positive lifts it.

const SHEAR := Vector3(0.30, -0.22, 0.30)  ## Blade hinge, from the shoulder.


func _build() -> void:
	super()
	_claw_l = pivot(Vector3(0.17, 0.55, -0.02), torso)
	_claw_r = pivot(Vector3(-0.17, 0.55, -0.02), torso)
	_shear_l = pivot(SHEAR, _claw_l)
	_shear_r = pivot(SHEAR * Vector3(-1, 1, 1), _claw_r)
	_feeler_l = pivot(Vector3(0.035, 0.10, 0.05), head)
	_feeler_r = pivot(Vector3(-0.035, 0.10, 0.05), head)
	_wing_l = pivot(Vector3(0.06, 0.50, -0.14), torso)
	_wing_r = pivot(Vector3(-0.06, 0.50, -0.14), torso)
	_hind_l = pivot(Vector3(0.05, 0.47, -0.125), torso)
	_hind_r = pivot(Vector3(-0.05, 0.47, -0.125), torso)
	_abdomen = pivot(Vector3(0, 0.04, -0.09), hips)
	acts_recall = true
	foot_lift = 0.21
	motion_style({
		"breath_rate": 1.9, "breath": 0.35, "sway": 0.2,
		"fidget": "hunch", "fidget_every": 5.6, "fidget_len": 1.4,
		"bounce": 0.1, "hip_roll": 0.1, "swagger": 0.5, "nod": -0.6, "crouch": 0.0,
		"atk_lean": 0.8, "atk_twist": 0.7, "atk_follow": 6.2,
		"cast_snap": 3.6, "cast_accent": "lean", "cast_amp": 0.55,
	})


func _pose(delta: float) -> void:
	super(delta)
	if _claw_l == null or time <= 0.0:
		return
	_restore_mantis()
	var run := move_blend
	var lash := maxf(attack_kick, cast_env() * sin(PI * cast_t()))
	var free := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env())
	var still := idle_weight() * free if not dying else 0.0
	var rock := sin(time * 1.9) * still
	var clean := flourish() if not dying else 0.0
	var draw := smoothstep(0.32, 0.78, flourish_t())
	var t := fmod(time, 4.1)
	var tick := 0.62 * (smoothstep(0.4, 0.49, t) - smoothstep(1.3, 1.39, t))
	tick -= 0.74 * (smoothstep(1.3, 1.39, t) - smoothstep(2.35, 2.46, t))
	torso.rotation.x += 0.095 * rock - 0.19 * run * free
	torso.rotation.z += 0.13 * cos(gait_phase) * run * free
	head.rotation = head.rotation.lerp(Vector3(-0.22 - 0.06 * rock + 0.38 * clean,
			tick * (1.0 - clean) + 0.6 * clean, -0.22 * clean), still)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.96, -0.55, 0.12), still)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.08, 0.57, -0.15), still)
	_stalk(leg_l, 0.0, run * free)
	_stalk(leg_r, PI, run * free)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var wipe := clean if i == 0 else 0.0
		var claw := _claw_l if i == 0 else _claw_r
		claw.rotation = Vector3(-0.15 * still + 0.22 * windup_blend - 0.42 * lash
				+ run * (0.1 + 0.23 * step * s) - wipe * (0.88 - 0.77 * draw),
				-s * (0.62 * still + 0.17 * run) + wipe * (0.04 + 0.42 * draw),
				s * (0.11 * still + 0.1 * windup_blend + 0.09 * run) + 0.28 * wipe)
		(_shear_l if i == 0 else _shear_r).rotation.x = 0.08 + 1.05 * lash + 0.28 * wipe
		(_feeler_l if i == 0 else _feeler_r).rotation = Vector3(0.1 * sin(time * 3.1 + s) - 0.35 * run, 0, 0.12 * rock - 0.25 * tick * still)
		var spread := 0.04 * rock + 0.20 * run + 0.55 * lash
		(_wing_l if i == 0 else _wing_r).rotation = Vector3(0.18 * run, 0, spread * s)
		(_hind_l if i == 0 else _hind_r).rotation = Vector3(0.1 * run + 0.03 * sin(time * 23.0) * (run + lash), 0, spread * 0.8 * s)
	_abdomen.rotation = Vector3(0.07 * rock + 0.41 * run + 0.22 * lash, -0.13 * step, 0)


# Only the airborne foot hesitates. Leave the supporting foot's travel intact.
func _stalk(leg: Node3D, offset: float, weight: float) -> void:
	var phase := fposmod(gait_phase + offset - PI * 0.5, TAU) / PI
	if phase >= 1.0:
		return
	var pause := 1.0 - smoothstep(0.09, 0.39, absf(phase - 0.5))
	leg.rotation.x = lerpf(leg.rotation.x, -0.21, pause * weight)
	leg.position.y = lerpf(leg.position.y, foot_lift, pause * weight)
	leg.rotation.z = (0.29 if leg == leg_l else -0.29) * pause * weight


func _restore_mantis() -> void:
	hips.visible = true
	head.scale = Vector3(1, 1.1, 1.1)
	_claw_l.scale = Vector3.ONE
	arm_l.scale = Vector3.ONE
	leg_l.scale = Vector3.ONE
	leg_r.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if props.has("slit"):
		props["slit"].visible = false
		props["shell"].visible = false


func _recall_pose(w: float) -> void:
	if w <= 0.0 or time <= 0.0 or not props.has("slit"):
		return
	# Finish the crossing with 0.8 seconds left in either game mode.
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 0.8), 0.0, 1.0)
	var bow := smoothstep(0.04, 0.17, p) - smoothstep(0.26, 0.39, p)
	var look := smoothstep(0.34, 0.39, p)
	var reach := smoothstep(0.51, 0.63, p)
	var first := smoothstep(0.66, 0.81, p)
	var last := 1.0 - smoothstep(0.8, 1.52, recall_left)
	var close := 1.0 - smoothstep(0.08, 0.8, recall_left)
	var eye: Node3D = props["slit/slit"]
	var opening := smoothstep(0.12, 0.31, p) * w
	props["slit"].visible = opening > 0.0 and close < 1.0
	eye.position = Vector3(0.64, 1.05 + 0.82 * close, -0.04)
	eye.scale = Vector3(maxf(0.001, opening * (0.86 + 0.06 * sin(time * 4.0)) * (1.0 - close)), 1.0 - 0.98 * close, 1)
	hips.position.x += (0.13 * look + 0.04 * reach + 0.26 * first + 0.21 * last) * w
	hips.position.y += (-0.1 * bow + 0.05 * sin(PI * first)) * w
	hips.scale.x = lerpf(1.0, 1.0 - 0.56 * first - 0.35 * last, w)
	hips.scale.y = lerpf(1.0, 1.0 - 0.62 * last, w)
	hips.scale.z = lerpf(1.0, 1.0 - 0.9 * last, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.16 + 0.84 * bow, 0.68 * look, -0.64 * look + 0.54 * first), w)
	head.rotation = head.rotation.lerp(Vector3(0.31 * bow - 0.21, 0.97 * look, -0.22 * look), w)
	head.scale *= 1.0 - 0.999 * smoothstep(0.43, 0.52, p) * w
	_claw_l.rotation = _claw_l.rotation.lerp(Vector3(-0.33 - 0.28 * reach, -0.93 + 1.12 * reach, 0.16), w)
	_claw_r.rotation = _claw_r.rotation.lerp(Vector3(-0.33, 0.93, -0.16), w)
	_shear_l.rotation.x += 0.68 * reach * w
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.25, 0, 0.48 * reach), w)
	arm_l.scale *= 1.0 - 0.999 * smoothstep(0.54, 0.645, p) * w
	_claw_l.scale = arm_l.scale
	leg_l.position.y += 0.25 * sin(PI * first) * w
	leg_l.rotation.z += 0.52 * sin(PI * first) * w
	leg_r.rotation.z -= 0.44 * (first - last) * w
	leg_r.position.y += 0.23 * sin(PI * last) * w
	leg_l.scale *= 1.0 - 0.999 * smoothstep(0.77, 0.84, p) * w
	leg_r.scale *= 1.0 - 0.999 * smoothstep(0.26, 1.0, last) * w
	hips.visible = recall_left > 0.825 or w < 0.999
	if not hips.visible:
		# Hidden bones still have their rotations read by the mesh.
		hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = hips.visible
	for mote in _wisps:
		mote.visible = hips.visible and (w < 0.999 or first < 0.94)


func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	rotation = Vector3.ZERO
	var rear := smoothstep(0.0, 0.2, d)
	var split := smoothstep(0.36, 0.49, d)
	var flick := sin(TAU * clampf((d - 0.24) / 0.14, 0.0, 1.0))
	hips.position = Vector3(0, 0.72 + 0.08 * rear, 0)
	hips.scale = Vector3.ONE * (1.0 - 0.999 * split)
	torso.rotation = Vector3(0.25 - 0.63 * rear, 0, 0)
	head.rotation = Vector3(-0.3, 0, 0)
	_claw_l.rotation = Vector3(-1.09 * rear, -0.55 + 0.83 * rear, 0.34 * rear)
	_claw_r.rotation = _claw_l.rotation * Vector3(1, -1, -1)
	_feeler_l.rotation = Vector3(-0.32 * rear + 0.87 * flick, 0, 0.22 * flick)
	_feeler_r.rotation = _feeler_l.rotation * Vector3(1, 1, -1)
	hips.visible = split < 1.0
	if fx != null:
		fx.visible = hips.visible
	if not props.has("shell"):
		return
	var shell: Node3D = props["shell"]
	shell.visible = split > 0.0
	shell.scale = Vector3.ONE * (0.01 + 0.99 * split - 0.31 * smoothstep(0.5, 0.78, d))
	_fall_half(props["shell/half_l"], 1.0, d)
	_fall_half(props["shell/half_r"], -1.0, d - 0.055)


func _fall_half(half: Node3D, side: float, d: float) -> void:
	var fall := clampf((d - 0.46) / 0.33, 0.0, 1.0)
	var bounce := sin(PI * clampf((d - 0.79) / 0.12, 0.0, 1.0))
	half.rotation = Vector3(-0.69 * fall, (0.12 + 0.36 * side) * fall, -side * (1.57 * fall * fall - 0.14 * bounce))
	half.position = Vector3(side * (0.05 + 0.06 * fall), 0.03 + 0.21 * fall * fall, 0)


func on_revive() -> void:
	super()
	_restore_mantis()
