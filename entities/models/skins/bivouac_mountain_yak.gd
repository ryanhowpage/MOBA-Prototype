extends "res://entities/models/bivouac.gd"
## Mountain Yak, a skin for Bivouac. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/bivouac_mountain_yak.py) and rest at zero turn.

var _ear_l: Node3D  ## Drooping ears: turn z to lift them, x to flick them.
var _ear_r: Node3D
var _flags: Node3D  ## Both poles and the string of flags, from the bedroll up.
## The long hair from the belt to the knees, front, back, left and right:
## turn x to swing it to the front or back, z to the sides.
var _wool_f: Node3D
var _wool_b: Node3D
var _wool_l: Node3D
var _wool_r: Node3D
var _bell: Node3D  ## Under the chin; turn x and z to ring it.
var _kettle: Node3D  ## Hangs from the left fist; its spout points forward (+Z).


func _build() -> void:
	super()
	_ear_l = pivot(Vector3(0.24, 0.16, 0.04), head)
	_ear_r = pivot(Vector3(-0.24, 0.16, 0.04), head)
	_flags = pivot(Vector3(0, 0.82, -0.4), torso)
	_wool_f = pivot(Vector3(0, 0.05, 0.25), hips)
	_wool_b = pivot(Vector3(0, 0.05, -0.25), hips)
	_wool_l = pivot(Vector3(0.3, 0.05, 0), hips)
	_wool_r = pivot(Vector3(-0.3, 0.05, 0), hips)
	_bell = pivot(Vector3(0, 0.665, 0.36), torso)
	_kettle = pivot(Vector3(0, -0.075, 0.01), hand_l)
	acts_recall = true
	stride = 0.59
	foot_lift = 0.13
	arm_swing = 0.24
	motion_style({
		"breath_rate": 1.72, "breath": 1.1, "sway_rate": 0.85, "sway": 0.6,
		"fidget": "sigh", "fidget_every": 9.0, "fidget_len": 2.4,
		"bounce": 0.22, "hip_roll": 0.14, "swagger": 0.65, "nod": 0.28,
		"atk_lean": 0.4, "atk_twist": 0.4, "atk_follow": 3.0,
		"cast_snap": 1.9, "cast_accent": "sway", "cast_amp": 1.1,
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		head.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.98, 0.02))
		torso.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	var walk := minf(stride_scale, 1.0)
	var idle := idle_weight()
	var active := maxf(maxf(attack_kick, windup_blend), cast_env() if cast_pulse > 0.0 else 0.0)
	var calm := 1.0 - ease01(active * 5.0)
	if _hop_t >= 0.0 or _rip_t >= 0.0:
		calm = 0.0
	var rock := sin(1.63 * time) * idle + cos(gait_phase) * walk
	var chew := sin(time * 3.6) * idle
	var u := flourish_t()
	var shake := ease01((u - 0.1) / 0.2) * (1.0 - ease01((u - 0.58) / 0.36)) * flourish()
	var phase := TAU * 4.0 * u
	var toss := shake * sin(phase)
	var ripple := shake * sin(phase - 1.35)
	var lag := shake * sin(phase - 2.6)
	var nod := 0.5 * (1.0 - cos(2.0 * gait_phase - 0.65)) * walk
	hips.position.x += calm * (0.047 * rock + 0.032 * lag)
	torso.position.y = lerpf(torso.position.y, 0.024 * sin(time * 1.72) * idle - 0.048 * nod + 0.044 * ripple, calm)
	torso.rotation = torso.rotation.lerp(Vector3(0.09 + 0.11 * walk, 0.26 * ripple, -0.105 * rock + 0.16 * ripple), calm)
	head.rotation = head.rotation.lerp(Vector3(0.07 + 0.17 * nod + 0.04 * chew - 0.18 * shake,
			0.11 * rock + 0.56 * toss, 0.05 * chew + 0.24 * toss), calm)
	_arm(arm_l, Vector3(-0.4 - 0.28 * gait_wave(), 0, 0.38 + 0.48 * shake), calm)
	_arm(arm_r, Vector3(-0.16 + 0.33 * gait_wave(), 0, -0.32 - 0.53 * shake), calm)
	var trailing := 0.12 * sin(1.63 * time - 0.6) * idle + 0.2 * gait_wave(-0.87) + 0.36 * lag
	_wool_f.rotation = Vector3(-0.29 * absf(gait_wave(-0.45)) - 0.22 * shake - 0.13 * active, 0, trailing)
	_wool_b.rotation = Vector3(0.28 * walk + 0.24 * shake, 0, trailing)
	_wool_l.rotation = Vector3(0.41 * gait_wave(-0.6), 0, trailing + 0.34 * shake)
	_wool_r.rotation = Vector3(-0.41 * gait_wave(-0.6), 0, trailing - 0.34 * shake)
	_flags.rotation = Vector3(-0.09 * nod - 0.16 * active, 0.13 * sin(4.6 * time) + 0.3 * lag, -trailing)
	_bell.rotation = Vector3(-0.21 - 0.28 * nod - 0.26 * active, 0, 0.8 * lag + 0.19 * rock)
	_ear_l.rotation = Vector3(0.11 * chew + 0.4 * ripple, 0, 0.62 * shake + 0.26 * lag - 0.17 * nod)
	_ear_r.rotation = Vector3(-0.13 * chew - 0.4 * ripple, 0, -0.62 * shake + 0.26 * lag + 0.17 * nod)
	_hang_kettle(Vector3(0.16 * sin(time * 1.9) + 0.38 * gait_wave(-0.84) + 0.31 * active, 0, trailing))


# Counterturn at the fist so the kettle hangs under its handle.
func _hang_kettle(angles: Vector3) -> void:
	var grip := hips.basis * torso.basis * arm_l.basis * hand_l.basis
	_kettle.basis = grip.orthonormalized().inverse() * Basis.from_euler(angles)


# The eight pale beads on the clay cup trace the pour, then return to the cup.
func _tea(cup: Node3D, flow: float) -> void:
	if cup.get_child_count() != 12:
		return
	var lip := Vector3(0, 0.14, 0)
	var spout := lip
	if flow > 0.0:
		var pot := hips.transform * torso.transform * arm_l.transform * hand_l.transform * _kettle.transform
		spout = cup.transform.affine_inverse() * (pot * Vector3(0, -0.185, 0.285))
	var last := spout
	for i in 8:
		var bead := cup.get_child(4 + i) as Node3D
		if flow <= 0.0:
			var a := TAU * i / 8.0
			bead.transform = Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.1, 0.09, sin(a) * 0.1))
			continue
		var t := (i + 1) / 8.0
		var end := spout.lerp(lip, t) + Vector3.UP * (0.52 * t * (1.0 - t))
		var ray := end - last
		bead.position = (last + end) * 0.5
		bead.basis = Basis(Quaternion(Vector3.DOWN, ray.normalized())) * Basis.from_scale(Vector3(0.83, ray.length() * 37.0, 0.83) * flow)
		last = end


func _put_away() -> void:
	var cup: Node3D = props.get("cup")
	var snow: Node3D = props.get("snow")
	if cup != null and cup.visible:
		_tea(cup, 0.0)
		cup.visible = false
		cup.transform = Transform3D.IDENTITY
	if snow != null:
		snow.visible = false
		snow.transform = Transform3D.IDENTITY
	if fx != null:
		fx.visible = true


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		_put_away()
		return
	var cup: Node3D = props["cup"]
	var snow: Node3D = props["snow"]
	var sit := ease01((recall_t - 0.06) / 0.61)
	var thud := sin(PI * ease01((recall_t - 0.53) / 0.37))
	var t := clampf((recall_t - 0.74) / maxf(0.1, recall_t + recall_left - 2.58), 0.0, 1.0)
	var pour := ease01((t - 0.03) / 0.17) * (1.0 - ease01((t - 0.43) / 0.13))
	var sip := ease01((t - 0.51) / 0.19) * (1.0 - ease01((t - 0.81) / 0.16))
	var tilt := ease01((t - 0.66) / 0.07) * (1.0 - ease01((t - 0.8) / 0.08))
	var sigh := sin(PI * ease01((t - 0.81) / 0.19))
	var drift := ease01((2.32 - recall_left) / 1.13)
	var buried := ease01((1.96 - recall_left) / 0.73) * w
	var rise := ease01((1.04 - recall_left) / 1.04) * w
	var settle := sit * w
	hips.position = hips.position.lerp(Vector3(0, 0.31 - 0.079 * thud, -0.09), settle)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.42, -0.47, 0.1), settle)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.28, 0.47, -0.1), settle)
	torso.position.y = lerpf(torso.position.y, 0.027 * sigh, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.19 * thud + 0.07 - 0.16 * sigh, 0, 0.05 * pour), w)
	head.rotation = head.rotation.lerp(Vector3(0.36 + 0.16 * thud - 0.23 * sip - 0.15 * tilt - 0.41 * sigh, 0.14 * pour - 0.19 * sip, 0), w)
	_arm(arm_l, Vector3(-1.16 - 0.99 * pour, -0.12 * pour, 0.68 - 0.25 * pour), w)
	_arm(arm_r, Vector3(-0.82 - 1.34 * sip, 0.36, 0.04), w)
	_mallet.visible = w < 0.35
	_wool_f.rotation = _wool_f.rotation.lerp(Vector3(-1.29, 0, 0), settle)
	_wool_l.rotation.z = lerpf(_wool_l.rotation.z, 0.96, settle)
	_wool_r.rotation.z = lerpf(_wool_r.rotation.z, -0.96, settle)
	_wool_b.rotation.x = lerpf(_wool_b.rotation.x, 1.19, settle)
	_flags.rotation.x -= (0.36 * thud + 0.23 * sit) * w
	_bell.rotation.x -= (0.32 * thud + 0.21 * sip) * w
	var carry := _kettle.basis
	_hang_kettle(Vector3(0.99 * pour, -1.22 * pour, 0))
	_kettle.basis = carry.slerp(_kettle.basis, w)
	var hand := hips.transform * torso.transform * arm_r.transform * hand_r.transform
	cup.visible = true
	cup.position = hand.origin + Vector3(0.105, -0.06 + 0.059 * sip, 0.09)
	cup.rotation.x = -0.92 * tilt
	cup.scale = Vector3.ONE * maxf(0.001, w * ease01((recall_t - 0.24) / 0.37))
	var flow := ease01((t - 0.19) / 0.04) * (1.0 - ease01((t - 0.41) / 0.045))
	_tea(cup, flow * w)
	snow.visible = drift > 0.0
	snow.scale = Vector3(1.65, 1.21, 1.65) * maxf(drift * w, 0.001)
	snow.position.y = 0.83 * rise
	if buried > 0.0:
		var neck := hips.transform * torso.transform * head.transform
		var horns := Transform3D(Basis.IDENTITY, Vector3(0, 0.6 + snow.position.y, 0))
		hips.scale = Vector3.ONE * (1.0 - 0.94 * buried)
		hips.position = hips.position.lerp(Vector3(0, 0.32 + snow.position.y, 0), buried)
		head.transform = (hips.transform * torso.transform).affine_inverse() * neck.interpolate_with(horns, buried)
		cup.position = cup.position.lerp(Vector3(-0.26, 0.86 + snow.position.y, 0.38), buried)
	if fx != null:
		fx.visible = buried < 0.5


func _death_extra(d: float) -> void:
	var yawn := sin(PI * ease01(d / 0.42))
	var sway := sin(TAU * ease01(d / 0.51)) * 0.17
	var fall := clampf((d - 0.24) / 0.4, 0.0, 1.0)
	var land := sin(PI * ease01((d - 0.64) / 0.15))
	var kick := sin(PI * ease01((d - 0.61) / 0.24))
	var breath := sin(PI * ease01((d - 0.67) / 0.33))
	var slump := ease01((d - 0.26) / 0.26)
	var angle := 1.53 * fall * fall - 0.098 * land - sway
	hips.rotation = Vector3(0, 0, angle)
	hips.position = Vector3(-0.18 * fall, 0.9 * cos(angle) + 0.44 * sin(absf(angle)) + 0.04 * breath, 0)
	torso.position.y = 0.0
	torso.rotation = Vector3(0.06 - 0.21 * yawn, -0.16 * slump, -0.48 * sway)
	torso.scale = Vector3(1.0 + 0.11 * breath, 1, 1.0 + 0.06 * breath)
	head.rotation = Vector3(-0.5 * yawn + 0.39 * slump, -0.13 * slump, -0.16 * slump + 0.16 * land)
	arm_r.rotation = Vector3(-0.16 - 1.19 * slump, 0, -0.3 * (1.0 - slump))
	arm_l.rotation = Vector3(-0.4 - 0.57 * slump, 0, 0.38 + 0.66 * yawn - 0.51 * slump)
	leg_l.rotation = Vector3(-0.25 * slump - 0.72 * kick, 0, 0.37 * kick)
	leg_r.rotation = Vector3(0.12 * slump, 0, -0.09 * slump)
	_wool_f.rotation = Vector3(-0.26 * kick, 0, -0.35 * slump)
	_wool_b.rotation = Vector3(0.19 * land, 0, -0.33 * slump)
	_wool_l.rotation = Vector3(-0.38 * kick, 0, -0.13 * slump)
	_wool_r.rotation = Vector3(0, 0, -0.15 * slump)
	_bell.rotation = Vector3(-0.28 * yawn, 0, -0.91 * slump - 0.26 * land)
	_flags.rotation = Vector3(-0.26 * slump, 0, -0.22 * fall + 0.27 * land)
	_ear_l.rotation = Vector3(0, 0, -0.53 * slump + 0.23 * land)
	_ear_r.rotation = Vector3(0, 0, 0.44 * slump)
	_hang_kettle(Vector3(0.14 * yawn, 0, 0.35 * slump + 0.25 * land))


func on_revive() -> void:
	super()
	_put_away()
