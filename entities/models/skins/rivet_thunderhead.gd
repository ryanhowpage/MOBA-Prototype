extends "res://entities/models/rivet.gd"
## Thunderhead, a skin for Rivet: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _wing_l: Node3D  ## The helmet's left wing.
var _wing_r: Node3D  ## The right one.
var _beard: Node3D  ## The storm-cloud beard.
var _cape: Node3D  ## The cape.


func _build() -> void:
	super()
	_wing_l = pivot(Vector3(0.21, 0.12, -0.04), head)
	_wing_r = pivot(Vector3(-0.21, 0.12, -0.04), head)
	_beard = pivot(Vector3(0, -0.12, 0.16), head)
	_cape = pivot(Vector3(0, 0.76, -0.32), torso)
	acts_recall = true
	death_style = "kneel"
	stride = 0.51
	foot_lift = 0.14
	lean = 0.09
	motion_style({
		"breath_rate": 1.65, "breath": 1.6, "sway_rate": 0.85, "sway": 1.2,
		"fidget": "nod", "fidget_every": 6.2, "fidget_len": 1.85, "bounce": 0.85,
		"hip_roll": 0.7, "swagger": 1.5, "nod": 0.4, "tilt": 0.3, "atk_lean": 0.8,
		"atk_twist": 0.5, "atk_follow": 3.2, "cast_snap": 2.1, "cast_accent": "lean",
		"cast_amp": 1.1,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var action := maxf(cast_env(), maxf(windup_blend, attack_kick))
	var free := (1.0 - ease01(action * 2.5)) * ease01(time / 0.32)
	var pace := minf(stride_scale, 1.0)
	var rest := free * (1.0 - pace)
	var roll := sin(gait_phase - 0.38) * pace
	var beat := sin(2.0 * gait_phase - 0.85) * pace
	var breath := sin(time * 1.65)
	var stroke := ease01(flourish() * 1.65)
	var comb := sin(TAU * (flourish_t() - 0.28)) * stroke

	# Chest up, knuckles tucked into the cloud, then draw them down the beard.
	leg_l.rotation.z += 0.21 * rest
	leg_r.rotation.z -= 0.21 * rest
	hips.position.y -= 0.015 * rest
	torso.rotation.x -= (0.105 + 0.034 * breath) * rest
	torso.rotation.y += 0.19 * rest - 0.12 * step * free
	torso.rotation.z += 0.055 * rest - 0.115 * roll * free
	head.rotation = head.rotation.lerp(Vector3(-0.08 - 0.21 * stroke + 0.045 * beat,
			-0.19 + 0.16 * sin(time * 0.85) + 0.15 * step, 0.09 * roll), free)
	_arm(arm_l, Vector3(-0.21 - 0.78 * step - 1.28 * stroke - 0.25 * comb,
			-0.74 * stroke, 0.35 + 0.09 * beat - 0.41 * stroke), free)
	_arm(arm_r, Vector3(-1.98 + 0.15 * roll - 0.05 * breath, -0.12, -0.31), free)
	_driver.rotation = _driver.rotation.lerp(Vector3(-2.48 - 0.19 * roll + 0.09 * beat, 0.0, 0.1), free)
	_beard.rotation = Vector3(-0.15 - 0.09 * sin(time * 2.7) - 0.24 * comb + 0.18 * beat,
			0.12 * sin(time * 1.8) - 0.18 * roll, 0.12 * roll + 0.08 * sin(time * 2.3))
	_cape.rotation = Vector3(0.14 + 0.06 * breath + 0.54 * pace + 0.21 * beat + 0.48 * action,
			0.19 * roll, 0.17 * sin(gait_phase - 1.12) * pace)
	_wings(0.08 * breath + 0.23 * beat + 0.22 * action + 0.25 * stroke)


func _wings(flap: float) -> void:
	_wing_l.rotation.z = flap
	_wing_r.rotation.z = -flap


func _recall_pose(w: float) -> void:
	if w <= 0.0 or time <= 0.0:
		return
	var high := ease01((recall_t - 1.05) / 1.45)
	var pull := ease01((1.2 - recall_left) / 0.43)
	var rise := ease01((0.88 - recall_left) / 0.88)
	# Integrate the accelerating turn analytically. Stop winding at full extension.
	var t := recall_t - maxf(0.0, 0.77 - recall_left)
	var angle := TAU * (0.77 * t + 0.111 * t * t)
	var sway := sin(angle) * (1.0 - pull)
	var reach := high * (1.0 - pull)
	hips.position.y += (0.013 * sway + 0.91 * rise) * w
	leg_l.rotation.x += 0.66 * rise * w
	leg_r.rotation.x += 0.28 * rise * w
	torso.rotation = torso.rotation.lerp(Vector3(0.14 - 0.26 * high, 0.24 * sway,
			-0.13 - 0.16 * reach + 0.065 * sway + 0.17 * pull), w)
	head.rotation = head.rotation.lerp(Vector3(-0.12 - 0.44 * high, -0.49 + 0.38 * high, 0.0), w)
	_arm(arm_l, Vector3(0.35 + 0.4 * rise, 0.0, 0.98 - 0.69 * pull + 0.19 * sway), w)
	_arm(arm_r, Vector3(-1.58 - 1.52 * high - 0.21 * sway, 0.0,
			-0.78 + 0.92 * high - 0.13 * reach + 0.12 * reach * cos(angle)), w)

	# Rotate the wheel from the side to overhead, then close its radius into a vertical lift.
	var shoulder := hips.basis * torso.basis * arm_r.basis * hand_r.basis
	var wheel := Basis(Vector3.BACK, high * PI * 0.5) * Basis(Vector3.RIGHT, -angle)
	var shaft := wheel * Basis(Vector3.BACK, -high * PI * 0.5) * Basis(Vector3.RIGHT, -PI * (0.5 + 0.5 * pull))
	_driver.basis = _driver.basis.orthonormalized().slerp((shoulder.inverse() * shaft).orthonormalized(), w)
	_driver.position = _driver.position.lerp(-_driver.basis.y * 0.08, w)
	_cape.rotation.x = lerpf(_cape.rotation.x, 0.65 + 0.26 * sway - 0.48 * rise, w)
	_cape.rotation.z += 0.41 * sway * w
	_beard.rotation.x += (0.35 * rise - 0.22 * sway) * w
	_wings(lerpf(_wing_l.rotation.z, 0.34 * sway + 0.48 * pull, w))


func _death_extra(d: float) -> void:
	var drop := ease01(d / 0.32)
	var heave := sin(PI * ease01((d - 0.34) / 0.27))
	var fall := ease01((d - 0.57) / 0.31)
	var land := sin(PI * ease01((d - 0.88) / 0.12))
	var release := ease01((d - 0.56) / 0.17)
	# Fold one leg behind him. The opposite boot braces for one last pull.
	rotation.x = 0.0
	position.y = 0.0
	hips.position = Vector3(0.22 * fall, 0.84 - 0.35 * drop + 0.07 * heave - 0.25 * fall + 0.04 * land, 0)
	hips.rotation = Vector3.ZERO
	var fold := acos(clampf(hips.position.y / hip_height, 0.0, 1.0))
	leg_r.rotation = Vector3(fold + 0.1 * drop, 0.0, -0.16)
	leg_l.rotation = Vector3(-fold, 2.52 * fall, 0.21)
	torso.rotation = Vector3(0.35 * drop - 0.27 * heave + 1.16 * fall - 0.1 * land,
			0.31 * fall, 0.11 * drop - 0.24 * fall)
	head.rotation = Vector3(0.39 * drop - 0.5 * heave - 0.42 * fall, -0.46 * drop + 1.29 * fall, 0.0)
	arm_l.rotation = Vector3(-0.21 - 0.44 * drop + 0.98 * heave - 1.73 * fall, 0, 0.45 + 0.57 * fall)
	# The head's gold bands are 0.156 m from its centre. Aim down the
	# handle and let the glove slide up the leather before losing its grip.
	var planted := Vector3(-0.56, 0.656, 0.51)
	var chest := hips.transform * torso.transform
	var offset := planted - chest * arm_r.position
	offset.y = -sqrt(maxf(0.0, 0.56 * 0.56 - offset.x * offset.x - offset.z * offset.z))
	var grip := Basis(Quaternion(Vector3.DOWN, (chest.basis.inverse() * offset).normalized()))
	arm_r.basis = Basis.from_euler(Vector3(-1.98, -0.12, -0.31)).slerp(grip, drop)
	arm_r.basis = arm_r.basis.slerp(Basis.from_euler(Vector3(-1.66, 0.0, -0.72)), release)
	var wrist := chest * arm_r.transform * hand_r.transform
	var carry := wrist.basis * Basis.from_euler(Vector3(-2.48, 0, 0.1))
	var hammer := carry.orthonormalized().slerp(Basis.IDENTITY, drop)
	var origin := wrist.origin - hammer.y * 0.08
	_driver.transform = wrist.affine_inverse() * Transform3D(hammer, origin.lerp(planted, ease01((drop - 0.73) / 0.27)))
	_cape.rotation = Vector3(0.45 * drop - 0.52 * fall + 0.18 * land, 0, 0.15 * fall)
	_beard.rotation = Vector3(-0.42 * drop + 0.34 * heave - 0.62 * fall, 0, 0.28 * fall)
	_wings(-0.36 * drop + 0.32 * heave - 0.25 * fall + 0.14 * land)
	_apron.rotation = Vector3.ZERO
	_piston_mat.emission_energy_multiplier = 1.2 * (1.0 - fall)
