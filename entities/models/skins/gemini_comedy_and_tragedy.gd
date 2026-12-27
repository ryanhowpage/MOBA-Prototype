extends "res://entities/models/gemini.gd"
## Comedy And Tragedy (Deep Space), a skin for Gemini: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## right half (_r) is Comedy in gold, the left half (_l) Tragedy in silver.

var _mask_r: Node3D  ## The laughing mask, hung from its peg over the brow. Small tilts on x and z; in the death it slides off and lies looking up.
var _mask_l: Node3D  ## The weeping mask, the same.
var _horns_r: Node3D  ## The two horns of the jester's cap, with their bells. Sway on x and z.
var _horns_l: Node3D
var _ruff_r: Node3D  ## The ruffled collars, lying on the shoulders. A small bob on y, a small tilt.
var _ruff_l: Node3D
var _cape_r: Node3D  ## The curtain, right half: swings out behind on rotation.x (positive), sideways on z.
var _cape_low_r: Node3D  ## Its lower half, a joint of its own (a child of the upper half; the same turns).
var _cape_l: Node3D
var _cape_low_l: Node3D
var _bells_r: Node3D  ## Two bells on points of cloth over each shoulder. Swing on x and z.
var _bells_l: Node3D


func _build() -> void:
	super()
	_mask_r = pivot(Vector3(0, 0.16, 0.13), _helm_r)
	_mask_l = pivot(Vector3(0, 0.16, 0.13), _helm_l)
	_horns_r = pivot(Vector3(0, 0.16, -0.03), _helm_r)
	_horns_l = pivot(Vector3(0, 0.16, -0.03), _helm_l)
	_ruff_r = pivot(Vector3(-0.172, 0.735, 0), torso)
	_ruff_l = pivot(Vector3(0.172, 0.735, 0), torso)
	_cape_r = pivot(Vector3(-0.17, 0.66, -0.2), torso)
	_cape_low_r = pivot(Vector3(-0.02, -0.6, -0.08), _cape_r)
	_cape_l = pivot(Vector3(0.17, 0.66, -0.2), torso)
	_cape_low_l = pivot(Vector3(0.02, -0.6, -0.08), _cape_l)
	_bells_r = pivot(Vector3(-0.02, 0.1, 0), arm_r)
	_bells_l = pivot(Vector3(0.02, 0.1, 0), arm_l)
	acts_recall = true
	foot_lift = 0.17


## The masks and caps are wider than a bare helmet: folded away, they shrink too.
func _fold(helm: Node3D, arm: Node3D, away: bool, side: float) -> void:
	super(helm, arm, away, side)
	helm.scale = Vector3.ONE * (0.02 if away else 1.0)


const PEG := Vector3(0, 0.16, 0.13)
var _opening: Transform3D
var _chest_start: Vector3
var _sword_start: Vector3
var _horn_start: Vector3
var _solo_near := false


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_opening = hips.transform
		_chest_start = torso.rotation
		_sword_start = arm_r.rotation
		_horn_start = arm_l.rotation
		_solo_near = not _helm_l.visible
	super(delta)
	if time <= 0.0 or dying:
		return
	_mask_r.position = PEG
	var run := minf(stride_scale, 1.0)
	var calm := 0.0 if stunned else 1.0 - maxf(cast_env(), maxf(ease01(windup_blend), ease01(attack_kick / 0.55)))
	var laugh := sin(time * 5.6)
	var sigh := sin(time * 1.73)
	var skip := gait_wave(0.48)
	var drag := gait_wave(-0.74)
	var still := idle_weight()
	var f := flourish_t()
	var bow := flourish() * _beat(f, 0.08, 0.43, 0.61)
	var tug := flourish() * _beat(f, 0.43, 0.64, 0.95)
	var lift := 0.5 + 0.5 * laugh
	# Comedy rises on the ball of one foot. Tragedy pulls the shared collar back.
	hips.position.y += calm * (0.034 * lift * still - 0.052 * bow)
	torso.rotation.x += calm * (0.69 * bow - 0.24 * tug + 0.09 * drag)
	torso.rotation.z += calm * (0.095 * laugh * still + 0.14 * skip + 0.15 * bow - 0.25 * tug)
	var right := Vector3(-0.15 - 0.17 * laugh * still + 0.35 * bow + 0.17 * skip, 0.23 * sigh + 0.57 * tug, 0.19 - 0.14 * skip)
	var left := Vector3(0.33 + 0.10 * sigh - 0.43 * bow - 0.22 * tug + 0.14 * drag, -0.16 - 0.7 * tug, -0.17 + 0.09 * drag)
	_helm_r.rotation = _helm_r.rotation.lerp(right, calm)
	_helm_l.rotation = _helm_l.rotation.lerp(left, calm)
	_helm_r.position.y += (0.043 * lift * still + 0.055 * maxf(skip, 0.0)) * calm * float(_helm_r.visible)
	_helm_l.position.y -= 0.024 * (1.0 + sigh) * calm * float(_helm_l.visible)
	_arm(arm_r, Vector3(-0.71 - 0.21 * laugh * still + 0.63 * skip - 0.44 * bow, -0.19, -0.47 - 0.41 * bow), calm)
	_arm(arm_l, Vector3(-1.12 + 0.43 * drag - 0.34 * tug, -0.66 + 0.41 * run, -0.18 + 0.51 * run), calm)
	_blade.rotation.x = lerpf(_blade.rotation.x, -0.12 - 0.31 * skip - 0.41 * bow, calm)
	_launcher.rotation.x = lerpf(_launcher.rotation.x, 0.65 + 0.23 * drag, calm)
	var kick := attack_kick + cast_env()
	_costume(-1.0, laugh * still + skip + 0.7 * kick, run, bow - tug)
	_costume(1.0, 0.55 * sigh * still + drag + 0.5 * kick, run, bow - tug)


func _beat(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(b, c, t))


func _costume(side: float, beat: float, run: float, dip: float) -> void:
	var far_side := side > 0.0
	var cape := _cape_l if far_side else _cape_r
	var hem := _cape_low_l if far_side else _cape_low_r
	var bells := _bells_l if far_side else _bells_r
	var horns := _horns_l if far_side else _horns_r
	var ruff := _ruff_l if far_side else _ruff_r
	var mask := _mask_l if far_side else _mask_r
	var lag := gait_wave(-1.05) * side + 0.23 * sin(time * 2.45 + side)
	cape.rotation = Vector3(0.13 + 0.48 * run - torso.rotation.x + 0.12 * lag, 0, side * (0.09 + 0.21 * run + 0.17 * gait_wave()))
	hem.rotation = Vector3(0.09 + 0.24 * lag, 0, side * (0.08 + 0.2 * gait_wave(-0.9)))
	ruff.position.y = 0.735 + 0.021 * beat
	ruff.rotation.z = 0.105 * beat
	bells.rotation = Vector3(0.32 * beat + 0.38 * dip, 0, 0.22 * lag)
	horns.rotation = Vector3(0.18 * lag + 0.32 * dip, 0, 0.17 * beat)
	mask.rotation = Vector3(0.045 * beat, 0, 0.05 * lag)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or not props.has("stage"):
		return
	var stage: Node3D = props["stage"]
	var curtain_l: Node3D = props["stage/curtain_l"]
	var curtain_r: Node3D = props["stage/curtain_r"]
	var t := recall_t
	var shut := w * (1.0 - smoothstep(0.81, 1.48, recall_left))
	var fold := w * (1.0 - smoothstep(0.04, 0.74, recall_left))
	var rise := w * smoothstep(0.0, 0.63, t) * (1.0 - fold)
	stage.visible = rise > 0.001
	stage.scale = Vector3(1.0 - 0.78 * fold, maxf(0.002, rise), 1.0 - 0.68 * fold) if stage.visible else Vector3.ONE
	stage.rotation.x = -1.35 * fold if stage.visible else 0.0
	curtain_l.scale.x = 1.0 + 2.0 * shut
	curtain_r.scale.x = curtain_l.scale.x
	hips.visible = shut < 0.88
	if fx != null:
		fx.visible = hips.visible
	if w <= 0.0:
		return
	# A false start, an overdue reply, then take the cue from one another.
	var early := _beat(t, 0.15, 0.84, 1.55)
	var late := _beat(t, 1.08, 1.87, 2.61)
	var glance := _beat(t, 2.07, 2.83, 3.53)
	var together := _beat(t, 3.18, 4.08, 4.92)
	var final_bow := _beat(recall_left, 0.62, 1.42, 2.13)
	var both := maxf(together, final_bow)
	var dip := 0.43 * (early + late) + 0.94 * both
	var sway := sin(t * 3.1)
	hips.position.y -= w * (0.06 * dip + 0.18 * shut)
	torso.rotation = torso.rotation.lerp(Vector3(dip, 0.22 * (early - late), 0.27 * (early - late) + 0.04 * sway), w)
	head.rotation = head.rotation.lerp(Vector3(-0.14 * dip, 0, 0), w)
	_helm_r.rotation = _helm_r.rotation.lerp(Vector3(0.64 * early - 0.53 * late + 0.23 * both, 0.99 * glance, 0.13 * sway), w)
	_helm_l.rotation = _helm_l.rotation.lerp(Vector3(0.66 * late - 0.51 * early + 0.23 * both, -0.99 * glance, -0.13 * sway), w)
	_arm(arm_r, Vector3(-0.47 - dip, 0.31, -0.26 - 0.57 * early), w)
	_arm(arm_l, Vector3(-0.56 - dip, -0.53, 0.25 + 0.49 * late), w)
	_blade.rotation = _blade.rotation.lerp(Vector3(0.06, -0.55, 0), w)
	_launcher.rotation.x = lerpf(_launcher.rotation.x, 0.62, w)
	_cape_r.rotation.x = lerpf(_cape_r.rotation.x, 0.15 - dip, w)
	_cape_l.rotation.x = lerpf(_cape_l.rotation.x, 0.15 - dip, w)
	_horns_r.rotation.x += w * (0.4 * early + 0.25 * both)
	_horns_l.rotation.x += w * (0.4 * late + 0.25 * both)


func _death_extra(d: float) -> void:
	super(d)
	if _solo_near:
		_helm_l.visible = false
		arm_l.visible = false
		_fold(_helm_l, arm_l, true, 1.0)
	var knee := smoothstep(0.02, 0.31, d)
	var sink := smoothstep(0.32, 0.61, d)
	var tip := smoothstep(0.54, 0.88, d)
	var clutch := _beat(d, 0.01, 0.29, 0.63)
	var catch_arm := _beat(d, 0.19, 0.39, 0.7)
	hips.position = _opening.origin.lerp(Vector3(0.11, 0.52, -0.15), knee).lerp(Vector3(0, 0.32, -0.34), sink)
	hips.rotation = _opening.basis.get_euler().lerp(Vector3.ZERO, knee)
	leg_r.rotation = Vector3(1.08 * knee - 2.37 * sink, 0, -0.26 * knee - 1.04 * sin(PI * sink))
	leg_l.rotation = Vector3(-0.98 * knee - 0.26 * sink, 0, 0.34 * knee)
	torso.rotation = _chest_start.lerp(Vector3(0.36, 0.13, -0.22), knee).lerp(Vector3(0.18 - 1.69 * tip + 0.06 * _beat(d, 0.85, 0.91, 0.99), 0, 0), sink)
	_helm_r.rotation = Vector3(-0.42 * clutch, 0.57 * catch_arm, 0.24 * tip)
	_helm_l.rotation = Vector3(0.29 * clutch, -0.78 * catch_arm, -0.26 * tip)
	arm_r.rotation = _sword_start.lerp(Vector3(-1.38, 0.69, 0.12), knee).lerp(Vector3(-0.18, 0, -1.24), sink)
	arm_l.rotation = _horn_start.lerp(Vector3(-1.18, -0.52, -0.08), knee).lerp(Vector3(-0.16, 0, 1.12), sink)
	arm_l.rotation.y -= 0.18 * catch_arm
	_blade.rotation = Vector3(0.54 + 0.99 * sink, -0.84 * clutch, 0)
	_launcher.rotation = Vector3(1.41, 0.54 * catch_arm, 0)
	_costume_fall(-1.0, knee, sink, tip)
	_costume_fall(1.0, knee, sink, tip)
	# Slide off the peg, turn face up and bounce once on the boards.
	if not half_only:
		var helmet := hips.transform * torso.transform * head.transform * _helm_r.transform
		var fall := clampf((d - 0.34) / 0.45, 0.0, 1.0)
		var slide := smoothstep(0.0, 1.0, fall)
		var loose := helmet * Transform3D(Basis.IDENTITY, PEG)
		var rest := Basis(Vector3.UP, -0.36) * Basis(Vector3.RIGHT, -PI * 0.5)
		loose.basis = loose.basis.orthonormalized().slerp(rest, slide)
		loose.origin.x = lerpf(loose.origin.x, -0.68, slide)
		loose.origin.z = lerpf(loose.origin.z, 0.48, slide)
		loose.origin.y = lerpf(loose.origin.y, 0.075, fall * fall) + 0.067 * _beat(d, 0.79, 0.84, 0.92)
		_mask_r.transform = helmet.affine_inverse() * loose


func _costume_fall(side: float, knee: float, sink: float, tip: float) -> void:
	var left := side > 0.0
	var cape := _cape_l if left else _cape_r
	var hem := _cape_low_l if left else _cape_low_r
	var bells := _bells_l if left else _bells_r
	var horns := _horns_l if left else _horns_r
	var ruff := _ruff_l if left else _ruff_r
	cape.rotation = Vector3(0.13 + 0.19 * knee + 0.25 * sink - 0.57 * tip, 0, side * (0.22 + 0.38 * sink))
	hem.rotation = Vector3(0.24 * knee - 0.24 * tip, 0, side * 0.19)
	bells.rotation = Vector3(-0.27 * knee, 0, side * 0.48 * tip)
	horns.rotation = Vector3(0.28 * knee - 0.58 * tip, 0, side * 0.28 * sink)
	ruff.position.y = 0.735
	ruff.rotation = Vector3.ZERO
	_mask_l.rotation = Vector3(0.1 * knee, 0, -0.14 * tip)


func on_revive() -> void:
	super()
	_solo_near = false
	_mask_r.transform = Transform3D(Basis.IDENTITY, PEG)
	_recall_pose(0.0)
