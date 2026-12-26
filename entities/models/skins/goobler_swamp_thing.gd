extends "res://entities/models/goobler.gd"
## Swamp Thing, a skin for Goobler: a walking heap of moss with a frog on top.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _frog: Node3D  ## The frog and the lily pad it sits on, on top of the cowl.
var _moss: Node3D  ## Fronds hanging from the shoulders, front and back.
var _skirt_f: Node3D  ## Fronds hanging from the belt in front ...
var _skirt_b: Node3D  ## ... and behind.
var _reeds_l: Node3D  ## Cattails and grass standing behind his left shoulder ...
var _reeds_r: Node3D  ## ... and his right.
const MARSH := Color(0.8, 1.0, 0.36)


func _build() -> void:
	super()
	_frog = pivot(Vector3(0, 0.262, 0.0), head)
	_moss = pivot(Vector3(0, 0.7, 0.0), torso)
	_skirt_f = pivot(Vector3(0, 0.09, 0.2), hips)
	_skirt_b = pivot(Vector3(0, 0.09, -0.2), hips)
	_reeds_l = pivot(Vector3(0.23, 0.42, -0.4), torso)
	_reeds_r = pivot(Vector3(-0.23, 0.42, -0.4), torso)
	acts_recall = true
	death_style = "power_down"
	stride = 0.55
	foot_lift = 0.12
	motion_style({
		"breath_rate": 1.58, "breath": 1.2, "sway_rate": 0.95, "sway": 1.4,
		"fidget": "shift", "fidget_every": 8.0, "fidget_len": 2.0,
		"bounce": 0.65, "hip_roll": 0.32, "swagger": 1.1, "nod": 0.24, "tilt": 0.38,
		"atk_lean": 0.4, "atk_twist": 0.2, "atk_recoil": 0.5, "atk_follow": 3.8,
		"cast_snap": 2.4, "cast_accent": "hop", "cast_amp": 0.24,
	})


func _pose(delta: float) -> void:
	super(delta)
	# Eyes and marsh gas keep the swamp's color whatever he casts.
	_crack_mat.emission = MARSH
	_crack_mat.albedo_color = MARSH
	_jet_mat.emission = MARSH
	_jet_mat.albedo_color = MARSH
	if time <= 0.0:
		return
	hips.visible = true
	hips.scale = Vector3.ONE
	torso.scale = Vector3.ONE
	var action := maxf(maxf(attack_kick, windup_blend), cast_env() if cast_pulse > 0.0 else 0.0)
	var calm := 1.0 - ease01(action * 4.0)
	var walk := minf(stride_scale, 1.0)
	var sway := sin(time * 1.48) * idle_weight() + 1.18 * gait_wave()
	var drag := sin(time * 1.48 - 0.73) * idle_weight() + 1.38 * gait_wave(-0.87)
	var hop := ease01((flourish_t() - 0.29) / 0.32)
	var side := -1.0 if int(floorf((time - motion._first()) / motion.fidget_every)) % 2 else 1.0
	var across := side * (1.0 - 2.0 * hop)
	var air := 4.0 * hop * (1.0 - hop) * flourish()
	var crouch := sin(PI * ease01((flourish_t() - 0.1) / 0.2)) + sin(PI * ease01((flourish_t() - 0.61) / 0.19))
	var watch := ease01(flourish() * 1.4)
	torso.rotation = torso.rotation.lerp(Vector3(0.21 + 0.13 * walk - 0.1 * air, -0.28 * walk + 0.16 * drag, 0.135 * sway), calm)
	head.rotation = head.rotation.lerp(Vector3(-0.08 - 0.39 * air, 0.41 * across * watch - 0.08 * drag, -0.1 * sway + 0.14 * watch * across), calm)
	_arm(arm_l, Vector3(-0.08 - 0.4 * gait_wave(-0.65), 0, 0.25 - 0.1 * drag), calm)
	_arm(arm_r, Vector3(-0.21 + 0.34 * gait_wave(-0.55), 0, -0.27 - 0.1 * drag), calm)
	_frog.position = Vector3(0.137 * across, 0.263 + 0.34 * air - 0.02 * absf(across), 0.04 * air)
	_frog.rotation = Vector3(-0.11 + 0.34 * air * (2.0 * hop - 1.0), 0.88 * tanh(3.0 * sin(2.13 * time)) - 0.29 * across, -0.16 * across)
	_frog.scale = Vector3(1.0 + 0.11 * crouch, 1.0 - 0.29 * crouch + 0.14 * air, 1)
	_reeds_l.rotation = Vector3(-0.16 * walk - 0.24 * action, 0, 0.24 * drag - 0.19 * gait_wave(-1.55))
	_reeds_r.rotation = Vector3(-0.23 * walk - 0.29 * action, 0, 0.18 * drag - 0.26 * gait_wave(-1.27))
	_moss.rotation = Vector3(-0.12 * walk, 0.13 * drag, -0.14 * drag)
	_skirt_f.rotation = Vector3(-0.38 * absf(gait_wave(-0.33)), 0, 0.09 * drag)
	_skirt_b.rotation = Vector3(0.29 * walk, 0, 0.12 * drag)
	_lasso.rotation.z += 0.19 * drag


func _dry() -> void:
	for key in props:
		if key == "pond" or key == "puddle":
			props[key].visible = false
			props[key].scale = Vector3.ONE
	if fx != null:
		fx.visible = true


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		_dry()
		return
	var pond: Node3D = props["pond"]
	var t := recall_t
	var sit := ease01((t - 0.16) / 0.86)
	var back := ease01((t - 1.04) / 1.29)
	var sigh := sin(PI * ease01((t - 1.72) / 0.93))
	var sink := ease01((t - 2.39) / maxf(0.1, t + recall_left - 4.0))
	var emerge := ease01((t - 1.39) / 0.92)
	var float_up := ease01((0.58 - recall_left) / 0.58)
	var look := ease01((1.54 - recall_left) / 0.29) - 2.0 * ease01((1.12 - recall_left) / 0.34) + ease01((0.75 - recall_left) / 0.29)
	var squat := sin(PI * ease01((0.81 - recall_left) / 0.27))
	pond.visible = true
	pond.scale = Vector3.ONE * maxf(0.001, w * ease01(t / 0.57))
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.61 * sit - 0.04 * back - 0.38 * sink, 0.035 * sit), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.41 * sit, 0, 0.31 * sit), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.34 * sit, 0, -0.36 * sit), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.26 * sit - 1.72 * back - 0.086 * sigh, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.14 * sit + 0.12 * sigh, 0.1, 0), w)
	_arm(arm_l, Vector3(-0.53 - 2.55 * back, -0.54 * back, 0.64 + 0.3 * sigh), w)
	_arm(arm_r, Vector3(-0.53 - 2.55 * back, 0.54 * back, -0.64 - 0.3 * sigh), w)
	_reeds_l.rotation.x += 0.94 * back * w
	_reeds_r.rotation.x += 0.94 * back * w
	hips.scale = Vector3.ONE * (1.0 - 0.96 * ease01((sink - 0.41) / 0.59) * w)
	var neck := hips.transform * torso.transform * head.transform
	var leap := 4.0 * emerge * (1.0 - emerge)
	var pad := Vector3(0.12 * sin(1.8 * t), 0.052 + 0.56 * leap + 1.46 * float_up * float_up, -0.1 + 0.07 * sin(2.41 * t))
	var frog := Transform3D(Basis.from_euler(Vector3(-0.36 * float_up, 1.31 * look + 0.16 * sin(t * 3.0), 0)), pad)
	frog.basis = frog.basis * Basis.from_scale(Vector3(1.1, 1.1 - 0.52 * squat + 0.34 * float_up, 1.1))
	var perch := neck * _frog.transform
	_frog.transform = neck.affine_inverse() * perch.interpolate_with(frog, emerge * w)
	if fx != null:
		fx.visible = sink * w < 0.47


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation.x = 0.0
	rotation.z = 0.0
	scale = Vector3.ONE
	var slump := ease01(d / 0.53)
	var drain := ease01((d - 0.23) / 0.52)
	var spread := ease01((d - 0.08) / 0.72)
	var bloom := ease01((d - 0.54) / 0.31)
	hips.position = Vector3(0, hip_height - 1.02 * drain, 0)
	hips.rotation = Vector3.ZERO
	torso.rotation = Vector3(0.19 + 0.29 * slump, 0, 0.13 * slump)
	head.rotation = Vector3(0.31 * slump, 0, 0)
	arm_l.rotation = Vector3(-0.19, 0, 0.25 + 0.84 * slump)
	arm_r.rotation = Vector3(-0.19, 0, -0.25 - 0.84 * slump)
	torso.scale = Vector3.ONE * (1.0 - 0.71 * slump)
	hips.scale = Vector3.ONE * (1.0 - 0.94 * drain)
	hips.visible = drain < 0.98
	var pool: Node3D = props["puddle"]
	var lily: Node3D = props["puddle/lily"]
	pool.visible = spread > 0.0
	pool.scale = Vector3.ONE * maxf(0.001, 1.32 * sqrt(spread))
	lily.scale = Vector3.ONE * maxf(0.001, bloom)
	lily.rotation.y = 4.6 * (1.0 - pow(1.0 - d, 1.5))
	if fx != null:
		fx.visible = d < 0.42


func on_revive() -> void:
	super()
	_dry()
	props["puddle/lily"].rotation = Vector3.ZERO
	props["puddle/lily"].scale = Vector3.ONE
