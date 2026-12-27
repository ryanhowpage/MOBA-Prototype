extends "res://entities/models/shear.gd"
## Samurai, a skin for Shear: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/shear_samurai.py).

## The gold crescent on the helmet's brow. At death it falls beside them.
var _crest: Node3D
var _cape: Node3D  ## The red war cloak. Its lower half also follows the legs a little.
## The laced shoulder guards, at the shoulders and moving with the arms.
## rotation.z lifts one off the arm (left: positive, right: negative).
var _sode_l: Node3D
var _sode_r: Node3D
var _swords: Node3D  ## The two sheathed swords at the left hip.


func _build() -> void:
	super()
	_crest = pivot(Vector3(0, 0.215, 0.175), head)
	_cape = pivot(Vector3(0, 0.62, -0.2), torso)
	_sode_l = pivot(Vector3(0.09, 0.1, 0), arm_l)
	_sode_r = pivot(Vector3(-0.09, 0.1, 0), arm_r)
	_swords = pivot(Vector3(0.24, 0.12, 0.02), hips)
	acts_recall = true
	death_style = "power_down"
	foot_lift = 0.038
	motion_style({
		"breath_rate": 1.52, "breath": 0.8, "sway_rate": 0.81, "sway": 0.2,
		"fidget": "nod", "fidget_every": 7.6, "fidget_len": 2.55, "bounce": 0.0,
		"hip_roll": 0.04, "swagger": 0.17, "nod": 0.0, "crouch": 0.0, "atk_lean": 0.4,
		"atk_twist": 0.55, "atk_follow": 3.35, "cast_snap": 2.25, "cast_accent": "recoil",
		"cast_amp": 0.42,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		# Preserve the sculpt's original guard angles, including signed zeroes.
		_cape.rotation = Vector3(0.04, 0, 0)
		_sode_l.rotation.z = 0.05
		_sode_r.rotation.z = -0.05
		return
	_crest.position = Vector3(0, 0.215, 0.175)
	_crest.rotation = Vector3.ZERO
	torso.position = Vector3.ZERO
	var run := move_blend
	var breath := sin(time * 1.52)
	var combat := maxf(maxf(_rev, _ram), maxf(windup_blend, attack_kick))
	var calm := ease01(time / 0.36) * (1.0 - ease01(combat / 0.39)) * (1.0 - cast_env())
	var t := flourish_t()
	var f := flourish()
	# A small draw across the body, a fast outward snap and a patient recovery.
	var draw := sin(PI * ease01((t - 0.05) / 0.29)) * f
	var snap := ease01((t - 0.25) / 0.095) * (1.0 - ease01((t - 0.41) / 0.48)) * f
	var ring := sin(PI * ease01((t - 0.31) / 0.21)) * f
	var lag := sin(gait_phase - 0.8) * run
	var clap := pow(absf(sin(gait_phase - 0.32)), 6.0) * run
	var wake := 0.38 * cast_env() + 0.27 * combat + 0.24 * ring
	var brace := 0.24 * (1.0 - run) * calm
	leg_l.rotation.z += brace
	leg_r.rotation.z -= brace
	hips.position.y -= 0.011 * (1.0 - run) * calm
	# Take the rise of a planted foot below the belt. Keep the brow level.
	torso.position.y = (hip_height - 0.105 - hips.position.y) * run * calm
	torso.rotation = torso.rotation.lerp(Vector3(0.05 + 0.035 * breath + 0.08 * run, 0.22 + 0.31 * draw - 0.52 * snap, 0), calm)
	head.rotation = head.rotation.lerp(Vector3(-torso.rotation.x, -0.23 - 0.18 * draw + 0.34 * snap, 0), calm)
	_mask.rotation.x *= 1.0 - calm
	_arm(arm_l, Vector3(-0.44 + 0.19 * lag + 0.22 * snap, -0.16, 0.36), calm)
	_arm(arm_r, Vector3(-0.49 - 0.22 * run - 0.54 * draw - 0.48 * snap, -0.84 + 1.36 * draw - 0.61 * snap, -0.16 - 0.34 * snap), calm)
	_cape.rotation = Vector3(0.055 + 0.46 * run + 0.07 * lag + wake, 0, 0.08 * lag + 0.15 * ring)
	_sode_l.rotation = Vector3(0.06 * lag, 0, 0.08 + 0.14 * clap + 0.32 * wake)
	_sode_r.rotation = Vector3(-0.06 * lag, 0, -0.08 - 0.14 * clap - 0.42 * wake)
	_swords.rotation = Vector3(0.09 * lag + 0.08 * ring, 0, 0.06 * clap)


# Keep the attached cutting edge near the ground as the shoulder bows.
func _lower_blade(w: float) -> void:
	var chest := hips.transform * torso.transform
	var height := (chest * arm_r.position).y
	var drop := clampf((height - 0.08) / 1.55, 0.0, 0.99)
	var across := sqrt(1.0 - drop * drop)
	var direction := Vector3(0.78 * across, -drop, 0.626 * across)
	var local := chest.basis.inverse() * direction
	arm_r.quaternion = arm_r.quaternion.normalized().slerp(Quaternion(Vector3.DOWN, local.normalized()), w)


# Project the folded figure onto the paper with the frame's existing ink.
# The render stage has no through-wall team silhouette.
func _ink(screen: Node3D, show: bool) -> void:
	if sculpted == null:
		return
	var body := sculpted.body
	if show and not body.has_meta(&"samurai_ink"):
		if body.material_override != null:
			body.set_meta(&"samurai_previous", body.material_override)
		body.material_override = (screen.get_child(0) as MeshInstance3D).material_override
		body.set_meta(&"samurai_ink", true)
	elif not show and body.has_meta(&"samurai_ink"):
		body.material_override = null
		if body.has_meta(&"samurai_previous"):
			body.material_override = body.get_meta(&"samurai_previous")
			body.remove_meta(&"samurai_previous")
		body.remove_meta(&"samurai_ink")


func _recall_pose(w: float) -> void:
	var screen: Node3D = props["screen"]
	var panel: Node3D = props["screen/panel"]
	hips.scale = Vector3.ONE
	_ink(screen, w > 0.98 and recall_left <= 1.52)
	screen.visible = w > 0.0 and recall_left < 3.24
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		screen.transform = Transform3D.IDENTITY
		panel.position.x = -0.42
		return
	var kneel := ease01(recall_t / 0.96)
	var lower := ease01((recall_t - 0.39) / 0.92)
	var bow := ease01((recall_t - 1.29) / 0.94) * (1.0 - ease01((3.9 - recall_left) / 0.95))
	var enter := ease01((3.24 - recall_left) / 0.87)
	var shut := ease01((2.37 - recall_left) / 0.87)
	var stand := ease01((1.5 - recall_left) / 0.82)
	var lift := ease01((0.85 - recall_left) / 0.85)
	var fold := kneel * (1.0 - stand)
	var cover := ease01((enter + shut) / 1.86)
	# The paper tips toward the high camera. Flatten the standing silhouette
	# against the paper as the last panel shuts.
	screen.scale.x = maxf(0.001, enter * w)
	screen.rotation.x = -0.62 * cover * w
	screen.position = Vector3(1.02 * (1.0 - enter * w), 0.87 * lift * w, 0) + Vector3(0, 0, 0.74) - screen.quaternion * Vector3(0, 0, 0.74)
	panel.position.x = 0.42 - 0.84 * shut * w
	var stance := Vector3(0, hip_height - 0.48 * fold, -0.16 * fold)
	var print_w := ease01((1.52 - recall_left) / 0.09) * ease01((w - 0.98) / 0.02)
	var shadow := screen.position + screen.quaternion * Vector3(0, 0.21 + 0.67 * stance.y, 0.49 + 0.314 * print_w)
	hips.position = hips.position.lerp(stance.lerp(shadow, cover), w)
	hips.rotation = hips.rotation.lerp(screen.rotation, w)
	hips.scale = Vector3.ONE.lerp(Vector3(0.65, 0.67, 0.16 - 0.148 * print_w), cover * w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(1.13 * fold, 0, 0.09 * fold), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(1.13 * fold, 0, -0.09 * fold), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.79 * bow, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.38 * bow + 0.09 * fold, 0, 0), w)
	_arm(arm_l, Vector3(-0.76 * fold, -0.25, 0.18), w)
	_arm(arm_r, Vector3(-0.55 - 0.39 * fold, -0.8, -0.2), w)
	_lower_blade(lower * (1.0 - cover) * w)
	_cape.rotation = _cape.rotation.lerp(Vector3(0.42 * fold - 0.43 * bow, 0, 0), w)
	_swords.rotation = _swords.rotation.lerp(Vector3(0.26 * fold, 0, 0), w)
	if fx != null:
		fx.visible = cover * w < 0.36


func _death_extra(d: float) -> void:
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var kneel := ease01((d - 0.21) / 0.35)
	var tip := ease01((d - 0.45) / 0.16)
	var fall := clampf((d - 0.56) / 0.25, 0.0, 1.0)
	var bounce := sin(PI * ease01((d - 0.81) / 0.105))
	var bow := ease01((d - 0.79) / 0.2)
	hips.position = Vector3(0, hip_height - 0.48 * kneel, -0.09 * kneel)
	hips.rotation = Vector3.ZERO
	torso.position = Vector3.ZERO
	torso.rotation = Vector3(0.13 * bow, 0, 0)
	head.rotation = Vector3(0.81 * bow, 0, 0)
	leg_l.rotation = Vector3(1.13 * kneel, 0, 0.09 * kneel)
	leg_r.rotation = Vector3(1.13 * kneel, 0, -0.09 * kneel)
	_arm(arm_l, Vector3(-0.44 - 0.22 * kneel, -0.16, 0.36 - 0.2 * kneel), 1.0)
	_arm(arm_r, Vector3(-0.49 - 0.41 * kneel - 0.11 * bow, -0.84, -0.16), 1.0)
	_cape.rotation = Vector3(0.055 + 0.4 * kneel, 0, 0)
	_sode_l.rotation = Vector3(0, 0, 0.08)
	_sode_r.rotation = Vector3(0, 0, -0.08)
	_swords.rotation = Vector3(0.27 * kneel, 0, 0)
	_mask.rotation = Vector3.ZERO
	_tags.rotation = Vector3.ZERO
	_tail_l.rotation = Vector3.ZERO
	_tail_r.rotation = Vector3.ZERO
	_apron_l.rotation = Vector3.ZERO
	_apron_r.rotation = Vector3.ZERO
	for spark in _sparks:
		spark.position = Vector3.ZERO
		spark.scale = Vector3.ZERO
	# The crescent slips sideways, lands face up and rocks to a stop.
	var neck := hips.transform * torso.transform * head.transform
	var point := neck * Vector3(0, 0.215, 0.175)
	point.x += 0.22 * tip + 0.53 * fall
	point.y = lerpf(point.y, 0.04 + 0.09 * bounce, fall * fall)
	point.z += 0.21 * fall
	_crest.position = neck.affine_inverse() * point
	_crest.basis = neck.basis.inverse() * Basis.from_euler(Vector3(-1.56 * fall + 0.13 * bounce, -0.48 * fall, -0.52 * tip * (1.0 - fall)))


func on_revive() -> void:
	super()
	_recall_pose(0.0)
