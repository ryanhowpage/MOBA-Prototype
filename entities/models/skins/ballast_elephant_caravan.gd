extends "res://entities/models/ballast.gd"
## Elephant Caravan, a skin for Ballast: pivots of its own. The howdah rides on
## the container's pivot (_crate), so it shrugs, drops and flies as that does.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _ear_l: Node3D  ## The elephant mask's ears, at their front edges.
var _ear_r: Node3D
var _trunk: Node3D  ## The trunk, at the brow.
var _trunk_mid: Node3D  ## Halfway down it.
var _trunk_tip: Node3D  ## The last bend.
var _trunk_end: Node3D  ## Its curled end.
var _canopy: Node3D  ## The howdah's roof, at the top of its posts.
var _lamps: Array[Node3D] = []  ## The four lanterns under the corners of the roof: front left, front right, back left, back right.
var _lamp_mats: Array[StandardMaterial3D] = []  ## Their flames. They go out one by one in his death.


func _build() -> void:
	super()
	_ear_l = pivot(Vector3(0.17, 0.1, -0.02), head)
	_ear_r = pivot(Vector3(-0.17, 0.1, -0.02), head)
	_trunk = pivot(Vector3(0, 0.02, 0.24), head)
	_trunk_mid = pivot(Vector3(0, -0.22, 0.1), _trunk)
	_trunk_tip = pivot(Vector3(0, -0.2, 0.02), _trunk_mid)
	_trunk_end = pivot(Vector3(0, -0.16, 0.03), _trunk_tip)
	_canopy = pivot(Vector3(0, 0.42, 0), _crate)
	for z in [0.36, -0.36]:
		for x in [0.5, -0.5]:
			_lamps.append(pivot(Vector3(x, -0.02, z), _canopy))
			_lamp_mats.append(DarkRelay.glow_mat(Color("FFC860"), 2.6))
	acts_recall = true
	death_style = "power_down"
	stride = 0.49
	foot_lift = 0.115
	motion_style({
		"breath_rate": 1.23, "breath": 1.1, "sway_rate": 0.75, "sway": 0.75,
		"fidget": "sigh", "fidget_every": 11.0, "fidget_len": 2.8,
		"bounce": 0.54, "hip_roll": 0.2, "swagger": 0.4, "nod": 0.14, "tilt": 0.22,
		"atk_lean": 0.6, "atk_twist": 0.3, "atk_follow": 2.6,
		"cast_snap": 1.8, "cast_accent": "brace", "cast_amp": 1.3,
	})


# The chains counter the tilt of the load before adding their own delayed swing.
func _lanterns(swing: float, pitch: float, glow: float) -> void:
	var ceiling := (hips.basis * torso.basis * _crate.basis * _canopy.basis).orthonormalized()
	for i in 4:
		var lag := 0.86 if i >= 2 else 1.0
		_lamps[i].basis = ceiling.inverse() * Basis.from_euler(Vector3(pitch * lag, 0, swing * lag))
		_lamp_mats[i].emission_energy_multiplier = glow


func _reach(amount: float, curl: float) -> void:
	# Lift the brow first, arch the middle over the forehead, then hook the hem.
	head.rotation = head.rotation.lerp(Vector3(-0.86, 0.47, -0.13), amount)
	_trunk.rotation = _trunk.rotation.lerp(Vector3(-1.22, 0, 0.21), amount)
	_trunk_mid.rotation = _trunk_mid.rotation.lerp(Vector3(-1.1, 0, -0.13), amount)
	_trunk_tip.rotation = _trunk_tip.rotation.lerp(Vector3(-0.54 - 0.67 * curl, 0, 0.13), amount)
	_trunk_end.rotation = _trunk_end.rotation.lerp(Vector3(-0.34 - 0.68 * curl, 0, 0), amount)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# The four animated flame materials are not automatic glow surfaces.
	if sculpted != null and not sculpted.lights.has(_lamp_mats[0]):
		sculpted.lights.append_array(_lamp_mats)
	_lamps[1].position = Vector3(-0.5, -0.02, 0.36)
	var action := maxf(maxf(windup_blend, attack_kick), cast_env() if cast_pulse > 0.0 else 0.0)
	var calm := 1.0 - ease01(action * 4.0)
	var walk := minf(stride_scale, 1.0)
	var sway := cos(gait_phase) * walk + 0.49 * sin(1.25 * time) * idle_weight()
	var late := cos(gait_phase - 0.83) * walk + 0.41 * sin(1.25 * time - 0.64) * idle_weight()
	var fan := 0.5 + 0.5 * sin(1.84 * time + 0.56 * gait_wave())
	var reach := ease01(flourish() * 1.44) * calm
	var straighten := ease01((flourish_t() - 0.39) / 0.24)
	hips.position.x += 0.046 * sway * calm
	torso.rotation = torso.rotation.lerp(Vector3(0.085 + 0.1 * walk, 0.1 * gait_wave(), -0.145 * sway), calm)
	head.rotation = head.rotation.lerp(Vector3(0.085 + 0.07 * sin(1.25 * time) + 0.08 * absf(gait_wave()), 0.13 * late, 0.065 * sway), calm)
	_arm(arm_l, Vector3(-0.29 - 0.36 * gait_wave(-0.48), 0, 0.29 + 0.12 * late), calm)
	_arm(arm_r, Vector3(-0.29 + 0.36 * gait_wave(-0.48), 0, -0.29 + 0.12 * late), calm)
	_ear_l.rotation = Vector3(0.12 * late, -0.31 + 0.71 * fan, 0.14 * fan)
	_ear_r.rotation = Vector3(-0.12 * late, 0.31 - 0.71 * fan, -0.14 * fan)
	_trunk.rotation = Vector3(-0.18 - 0.21 * walk - 0.52 * action, 0, 0.26 * late)
	_trunk_mid.rotation = Vector3(-0.12 + 0.16 * sin(1.67 * time) - 0.32 * action, 0, 0.19 * sway)
	_trunk_tip.rotation = Vector3(-0.29 + 0.21 * sin(1.67 * time - 0.7), 0, 0.19 * gait_wave(-1.1))
	_trunk_end.rotation = Vector3(-0.19 + 0.22 * sin(1.67 * time - 1.4), 0, 0)
	_reach(reach, straighten)
	_crate.position = _crate.position.lerp(CRATE_AT, calm)
	_crate.rotation = _crate.rotation.lerp(Vector3(-0.09 * walk, -0.07 * gait_wave(-0.74), 0.16 * late), calm)
	_canopy.rotation = Vector3(0.035 * late, 0, 0.055 * late + reach * (0.14 - 0.16 * straighten))
	_lanterns(0.32 * gait_wave(-0.36) + 0.14 * sin(1.25 * time - 1.41), 0.1 * late + 0.39 * action, 2.6)


func _recall_pose(w: float) -> void:
	var silk: Node3D = props.get("curtain")
	if w <= 0.0:
		if silk != null:
			silk.visible = false
			silk.transform = Transform3D.IDENTITY
		return
	var t := recall_t
	var front := ease01(t / 0.64)
	var down := ease01((t - 0.42) / 0.82)
	var grunt := sin(PI * ease01((t - 1.01) / 0.47))
	var reach := ease01((t - 1.22) / 0.81) * (1.0 - ease01((t - 2.26) / 0.96))
	var shut := ease01((t - 2.14) / 0.91)
	var sleep := clampf((t - 3.13) / maxf(0.1, t + recall_left - 4.27), 0.0, 1.0)
	var breath := 0.5 - 0.5 * cos(TAU * 2.0 * sleep)
	var lift := ease01((1.19 - recall_left) / 1.19)
	var rock := sin(TAU * lift) * 0.14
	var sink := 0.17 * front + 0.4 * down + 0.046 * grunt
	hips.position = hips.position.lerp(Vector3(0, hip_height - sink + 0.81 * lift, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.62 * front + 0.73 * down, 0, 0.18 * down), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.48 * front + 0.87 * down, 0, -0.18 * down), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.58 * front - 0.42 * down + 0.14 * grunt - 0.14 * reach - 0.075 * breath, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.26 * front + 0.24 * shut - 0.11 * breath, 0, -0.13 * shut), w)
	_arm(arm_l, Vector3(-0.51 * front, 0, 0.47), w)
	_arm(arm_r, Vector3(-0.49 * front, 0, -0.47), w)
	_trunk.rotation = _trunk.rotation.lerp(Vector3(-0.16 - 0.58 * shut, 0, 0.24 * shut), w)
	_trunk_mid.rotation = _trunk_mid.rotation.lerp(Vector3(-0.32 - 0.35 * shut, 0, 0.56 * shut), w)
	_trunk_tip.rotation = _trunk_tip.rotation.lerp(Vector3(-0.43 - 0.52 * shut, 0, 0.21 * shut), w)
	_trunk_end.rotation.x = lerpf(_trunk_end.rotation.x, -0.52, w)
	_reach(reach * w, shut)
	_ear_l.rotation *= 1.0 - shut * w
	_ear_r.rotation *= 1.0 - shut * w
	_crate.position = _crate.position.lerp(CRATE_AT + Vector3.UP * (0.045 * breath - 0.075 * grunt), w)
	_crate.rotation = _crate.rotation.lerp(Vector3(-0.37 * front + 0.23 * down, 0, rock), w)
	_canopy.rotation *= 1.0 - w
	silk.visible = shut > 0.0
	silk.transform = hips.transform * torso.transform * _crate.transform * _canopy.transform
	silk.scale.y = maxf(0.001, w * shut)
	_lanterns(0.21 * grunt * w, (0.29 * sin(t * 5.0) * (1.0 - down) - 0.18 * grunt) * w, 2.6 + 4.4 * shut * w)


func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation.x = 0.0
	rotation.z = 0.0
	scale = Vector3.ONE
	var give := ease01(d / 0.36)
	var slump := ease01((d - 0.24) / 0.44)
	var slide := ease01((d - 0.13) / 0.5)
	var tip := ease01((d - 0.32) / 0.34)
	var bump := sin(PI * ease01((d - 0.66) / 0.15))
	var curl := ease01((d - 0.56) / 0.39)
	hips.position = Vector3(-0.23 * slump, hip_height - 0.56 * give - 0.07 * slump, 0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(1.37 * give, 0, 0.21 * give)
	leg_r.rotation = Vector3(1.37 * give, 0, -0.21 * give)
	torso.rotation = Vector3(0.38 * give + 0.66 * slump, 0, 0.09 * slump)
	head.rotation = Vector3(0.15 * give - 0.56 * slump, 0.78 * curl, 0.08 * slump)
	arm_l.rotation = Vector3(-0.47 * give, 0, 0.32 + 0.52 * slump)
	arm_r.rotation = Vector3(-0.52 * give, 0, -0.32 - 0.63 * slump)
	_ear_l.rotation = Vector3(0.39 * slump, 0.37 * give, -0.25 * slump)
	_ear_r.rotation = Vector3(0.39 * slump, -0.37 * give, 0.25 * slump)
	_trunk.rotation = Vector3(-0.46 * give, 0, 0.93 * curl)
	_trunk_mid.rotation = Vector3(-0.19 * give + 0.33 * curl, 0, 0.26 * curl)
	_trunk_tip.rotation = Vector3(0.94 * curl, 0, 0.08 * curl)
	_trunk_end.rotation = Vector3(1.14 * curl, 0, 0)
	var carrier := hips.transform * torso.transform
	# Guide each section round the outside of the fallen lantern in model space.
	if curl > 0.0:
		var parent := carrier * head.transform
		parent = _bend(parent, _trunk, _trunk_mid.position, Vector3(-0.03, 0.25, 0.99), curl)
		parent = _bend(parent, _trunk_mid, _trunk_tip.position, Vector3(0.1, 0.09, 1.01), curl)
		parent = _bend(parent, _trunk_tip, _trunk_end.position, Vector3(0.27, 0.08, 0.98), curl)
		_bend(parent, _trunk_end, Vector3(0, -0.052, 0.15), Vector3(0.34, 0.09, 0.83), curl)
	var roof := Transform3D(Basis(Vector3.BACK, 1.52 * tip - 0.1 * bump),
			Vector3(0.93 * slide, 1.8 - 0.58 * give - 0.66 * tip + 0.075 * bump, -0.5 + 0.73 * slide))
	_crate.transform = carrier.affine_inverse() * roof
	_canopy.rotation = Vector3.ZERO
	_lanterns(-0.47 * slide + 0.32 * bump, -0.12 * slide, 2.6)
	for i in 4:
		var out := ease01((d - 0.54 - 0.1 * float((i + 2) % 4)) / 0.105)
		_lamp_mats[i].emission_energy_multiplier = 2.6 * (1.0 - out)
		if i % 2 == 1:
			_lamps[i].rotation.x += 1.39 * tip
	# The front lantern comes loose as the roof hits, rolling into the crook.
	var free := ease01((d - 0.59) / 0.22)
	var eaves := roof * _canopy.transform
	var lamp := eaves * _lamps[1].transform
	var fallen := Transform3D(Basis(Vector3.BACK, -1.48), Vector3(0.48, 0.115, 0.86))
	_lamps[1].transform = eaves.affine_inverse() * lamp.interpolate_with(fallen, free)


func _bend(parent: Transform3D, joint: Node3D, bone: Vector3, goal: Vector3, w: float) -> Transform3D:
	var toward := parent.affine_inverse() * goal - joint.position
	var turn := Quaternion((joint.basis * bone).normalized(), toward.normalized())
	joint.basis = Basis(Quaternion.IDENTITY.slerp(turn, w)) * joint.basis
	return parent * joint.transform


func on_revive() -> void:
	super()
	_recall_pose(0.0)
	for lamp in _lamp_mats:
		lamp.emission_energy_multiplier = 2.6
