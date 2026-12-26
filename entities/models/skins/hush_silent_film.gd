extends "res://entities/models/hush.gd"
## Silent Film, a skin for Hush: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Her
## headset and radio are gone, so _cups, _antenna, _cord and _scarf are empty.

var _cap: Node3D  ## Form 1: the flat cap, on the crown of the head. May be tipped.
var _film_l: Node3D  ## Form 2: the loose film off the left arm, from the elbow. Swings about X.
var _film_l_end: Node3D  ## Form 2: its far half, a child of _film_l.
var _film_r: Node3D  ## Form 2: the loose film off the right arm.
var _film_r_end: Node3D  ## Form 2: its far half.
var _reel_a: Node3D  ## Form 3: the front reel on the projector. Turns about X.
var _reel_b: Node3D  ## Form 3: the rear reel.
var _lens: Node3D  ## Form 3: the projector's lens. Slides along Z.
var _screen_l: Node3D  ## Form 3: the left half of the screen cloak, from the shoulder. Swings about X, opens about Y.
var _screen_r: Node3D  ## The right half.
var _coat_l: Node3D  ## All forms: the left skirt of the jacket, later of the long coat. Hangs on the thigh.
var _coat_r: Node3D  ## The right one.


func _build() -> void:
	super()
	_cap = pivot(Vector3(0, 0.12, -0.01), head)
	_film_l = pivot(Vector3(0.03, -0.24, -0.05), arm_l)
	_film_l_end = pivot(Vector3(0.05, -0.2, -0.16), _film_l)
	_film_r = pivot(Vector3(-0.03, -0.24, -0.05), arm_r)
	_film_r_end = pivot(Vector3(-0.05, -0.2, -0.16), _film_r)
	_reel_a = pivot(Vector3(0.02, 0.2, 0.05), head)
	_reel_b = pivot(Vector3(0.02, 0.18, -0.13), head)
	_lens = pivot(Vector3(0, 0.0, 0.14), head)
	_screen_l = pivot(Vector3(0.08, 0.56, -0.12), torso)
	_screen_r = pivot(Vector3(-0.08, 0.56, -0.12), torso)
	_coat_l = pivot(Vector3.ZERO, leg_l)
	_coat_r = pivot(Vector3.ZERO, leg_r)
	acts_recall = true
	motion_style({
		"breath_rate": 2.3, "breath": 0.67, "sway_rate": 1.45, "sway": 0.71,
		"fidget": "shift", "fidget_every": 6.2, "fidget_len": 1.2,
		"bounce": 0.2, "hip_roll": 0.41, "swagger": 0.96, "nod": -0.15,
		"crouch": 0.09, "atk_lean": 0.8, "atk_twist": 0.4, "atk_follow": 6.5,
		"cast_snap": 3.8, "cast_accent": "snap", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	head.scale = Vector3.ONE
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	var comic := 1.0 if form == 1 else 0.0
	var film := 1.0 if form == 2 else 0.0
	var tall := 1.0 if form == 3 else 0.0
	var free := 1.0 - maxf(cast_env(), ease01(2.4 * maxf(windup_blend, attack_kick)))
	var still := idle_weight() * free
	# Keep the feet continuous. Expose the comic takes at twelve frames
	# per second, easing into continuous motion for the projector.
	var frame := floorf(time * 12.0) / 12.0
	var scan := clampf(2.1 * sin(frame * 2.51), -1.0, 1.0)
	var look := lerpf(scan, sin(1.24 * time), tall)
	var take := pow(maxf(0, sin(frame * 2.51 - 1.75)), 7.0) * still * (1.0 - tall)
	var play := film * still * (0.5 + 0.5 * sin(time * 3.9))
	var u := flourish_t()
	var prop := (ease01(u / 0.31) - ease01((u - 0.68) / 0.21)) * still
	var slip := sin(PI * ease01((u - 0.41) / 0.34)) * still
	var recover := sin(PI * ease01((u - 0.69) / 0.29)) * still
	var lag := gait_wave(-0.8)
	var waddle := lerpf(lag, sin(floorf(gait_phase * 2.0) * 0.5 - 0.6) * move_blend, comic)
	var sway := sin(time * 1.86)
	var strike := cast_env() + sin(PI * attack_kick)
	hips.position.x += 0.08 * waddle * comic * free + 0.11 * prop
	torso.rotation = torso.rotation.lerp(Vector3(0.04 + 0.09 * move_blend - 0.21 * take + 0.22 * slip,
			0.21 * look * still - 0.31 * waddle, -0.32 * prop - 0.57 * slip + 0.25 * recover + 0.21 * comic * waddle), free)
	head.rotation = head.rotation.lerp(Vector3(-0.09 - 0.23 * take + 0.51 * slip + 0.28 * play,
			0.96 * look * idle_weight() + 0.38 * tall * sway - 0.53 * play, 0.23 * take - 0.25 * prop + 0.11 * waddle), free)
	var left := Vector3(-0.18 - 0.66 * waddle, 0.0, 0.24 + 0.23 * comic)
	var right := Vector3(-0.18 + 0.66 * waddle, 0.0, -0.24 - 0.23 * comic)
	left = left.lerp(Vector3(-0.26 - 0.52 * play, 0.22, -0.11 + 0.51 * take + 0.71 * play), idle_weight())
	right = right.lerp(Vector3(-0.26 - 0.86 * play, -0.22, 0.11 - 0.59 * take + 0.64 * play), idle_weight())
	_arm(arm_l, left.lerp(Vector3(-0.13, 0, 1.59 - 1.35 * slip), prop), free)
	_arm(arm_r, right + Vector3(-0.63 * slip, 0, -1.97 * slip - 0.82 * recover), free)
	var akimbo := still * (1.0 - take) * (1.0 - prop) * (1.0 - play) * (1.0 - tall)
	arm_l.scale.y = 1.0 - 0.31 * akimbo
	arm_r.scale.y = arm_l.scale.y
	leg_r.rotation.z -= 0.75 * slip
	leg_r.position.y += 0.11 * slip
	_cap.rotation = Vector3(-0.34 * take + 0.13 * move_blend, 0, 0.38 * slip - 0.24 * recover)
	_film_l.rotation = Vector3(0.46 * move_blend - 0.85 * play + 0.18 * sway, 0, 0.49 * play + 0.29 * strike)
	_film_l_end.rotation = Vector3(-1.15 * play + 0.32 * lag, -0.57 * play, 0.19 * sway)
	_film_r.rotation = Vector3(0.42 * move_blend + 0.24 * lag, 0, -0.29 * sway - 0.36 * strike)
	_film_r_end.rotation = Vector3(0.29 * sin(time * 1.86 - 0.9), 0, -0.42 * lag)
	_reel_a.rotation.x = 2.4 * time + 0.8 * strike
	_reel_b.rotation.x = 1.97 * time + 0.66 * strike
	_lens.position.z = 0.14 + 0.043 * sway + 0.069 * strike
	_screen_l.rotation = Vector3(0.38 * move_blend + 0.11 * sway, 0.24 * lag + 0.27 * strike, 0.19 * slip)
	_screen_r.rotation = Vector3(0.38 * move_blend - 0.11 * sway, 0.24 * lag - 0.27 * strike, -0.19 * slip)
	_coat_l.rotation = Vector3(0.21 * lag, 0, 0.12 * waddle)
	_coat_r.rotation = Vector3(-0.21 * lag, 0, 0.12 * waddle)
	for i in 2:
		_blades[i].scale = Vector3.ONE * (1.0 - 0.98 * free)
		_fists[i].rotation.z += (0.38 if i == 0 else -0.38) * still


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var iris: Node3D = props["iris"]
	var ring: Node3D = props["iris/ring"]
	iris.visible = false
	iris.transform = Transform3D.IDENTITY
	ring.scale = Vector3.ONE
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var u := clampf(t / maxf(0.1, t + recall_left - 1.5), 0.0, 1.0)
	arm_l.scale = arm_l.scale.lerp(Vector3.ONE, w)
	arm_r.scale = arm_r.scale.lerp(Vector3.ONE, w)
	var hello := ease01(t / 0.27) - ease01((u - 0.15) / 0.08)
	var kiss := ease01((u - 0.15) / 0.07) - ease01((u - 0.3) / 0.09)
	var send := ease01((u - 0.235) / 0.067)
	var turn := ease01((u - 0.33) / 0.115)
	var steps := clampf((u - 0.41) / 0.59, 0.0, 1.0) * 6.0
	var foot := sin(PI * steps)
	var away := (floorf(steps) + ease01(fposmod(steps, 1.0))) / 6.0
	var frame := ease01((u - 0.38) / 0.22)
	var small := ease01((1.56 - recall_left) / 0.38)
	var encore := ease01((1.19 - recall_left) / 0.24) - ease01((0.48 - recall_left) / 0.26)
	var shut := ease01((0.39 - recall_left) / 0.31)
	var wave := sin(15.6 * t) * (hello + encore)
	var size := (1.0 - 0.61 * away - 0.21 * small + 0.29 * encore) * (1.0 - 0.994 * shut)
	hips.scale = Vector3.ONE * lerpf(1.0, size, w)
	hips.position = hips.position.lerp(Vector3(0.073 * foot, 0.82 + 0.055 * absf(foot) + 0.17 * small, -0.16 * away), w)
	hips.rotation = Vector3(0, lerp_angle(hips.rotation.y, PI * turn * (1.0 - small), w), 0)
	torso.rotation = torso.rotation.lerp(Vector3(0.26 * kiss - 0.08 * turn, -0.17 * foot, 0.14 * wave), w)
	head.rotation = head.rotation.lerp(Vector3(-0.2 * hello + 0.25 * kiss - 0.43 * encore, 0.19 * foot, 0.21 * wave), w)
	head.scale = Vector3.ONE * (1.0 + 1.19 * small * w)
	_arm(arm_l, Vector3(-0.32 - 0.72 * foot - 1.84 * kiss + 0.69 * send * kiss, 0, 0.39 - 0.88 * kiss + 0.51 * send * kiss), w)
	_arm(arm_r, Vector3(-0.34 + 0.72 * foot - 0.61 * (hello + encore), 0, -0.36 - 1.91 * (hello + encore) + 0.51 * wave), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.58 * foot, 0, 0.09), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.58 * foot, 0, -0.09), w)
	_coat_l.rotation.x += 0.44 * foot * w
	_coat_r.rotation.x -= 0.44 * foot * w
	_cap.rotation.x -= 0.41 * encore * w
	hips.visible = shut * w < 0.98
	if fx != null:
		fx.visible = away * w < 0.61
	# Tilt the iris to the match camera and keep the centre fixed as the
	# aperture closes. The head leans back through it for the last wave.
	var radius := (0.97 - 0.32 * away - 0.48 * small + 0.28 * encore) * (1.0 - 0.997 * shut)
	iris.visible = frame * w > 0.001 and shut < 0.998
	iris.basis = Basis(Vector3.RIGHT, -0.79) * Basis.from_scale(Vector3.ONE * maxf(0.002, radius * frame * w))
	iris.position = Vector3(0, 0.89 + 0.22 * small + 0.13 * encore, 0.09 - 0.21 * small) - iris.basis * ring.position
	ring.scale = Vector3.ONE * (1.0 - 0.21 * small + 0.18 * encore - 0.71 * shut)


func _death_extra(d: float) -> void:
	super(d)
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	arm_l.scale = Vector3.ONE
	var swoon := ease01(d / 0.14)
	var stagger := ease01((d - 0.12) / 0.13) - 2.0 * ease01((d - 0.25) / 0.16) + ease01((d - 0.41) / 0.15)
	var spin := ease01((d - 0.39) / 0.29)
	var fall := ease01((d - 0.63) / 0.15)
	var thump := sin(PI * ease01((d - 0.78) / 0.11))
	var foot := ease01((d - 0.69) / 0.095) - ease01((d - 0.88) / 0.105)
	var flop := sin(PI * ease01((d - 0.965) / 0.035))
	hips.position = Vector3(0.28 * stagger, 0.82 - 0.66 * fall + 0.044 * thump, 0.12 * fall)
	hips.rotation = Vector3(-1.55 * fall + 0.1 * thump, TAU * spin, -0.23 * stagger)
	torso.rotation = Vector3(-0.24 * swoon * (1.0 - fall), 0, -0.26 * stagger)
	head.rotation = Vector3(-0.29 * swoon * (1.0 - fall) + 0.14 * fall, -0.43 * fall, 0.21 * stagger)
	var brow := swoon * (1.0 - fall)
	arm_r.rotation = Vector3(-0.23 - 2.31 * brow, 0.16 * brow, -0.17 + 0.58 * brow - 1.27 * fall)
	arm_r.scale.y = 1.0 - 0.21 * brow
	arm_l.rotation = Vector3(-0.32 * (1.0 - fall), 0, 0.36 + 0.73 * swoon + 0.34 * fall)
	leg_l.rotation = Vector3(-0.38 * stagger - 1.46 * foot - 0.12 * flop, 0, 0.27 * fall)
	leg_r.rotation = Vector3(0.46 * stagger, 0, -0.32 * fall)
	_cap.rotation = Vector3(-0.32 * thump, 0, 0.38 * fall)
	_film_l.rotation = Vector3(0, 0.49 * spin, 0.2 * thump)
	_film_l_end.rotation = Vector3(0.83 * fall, 0, 0)
	_film_r.rotation = Vector3(0, -0.49 * spin, -0.2 * thump)
	_film_r_end.rotation = Vector3(0.83 * fall, 0, 0)
	_screen_l.rotation = Vector3(-0.16 * fall, 0.57 * spin, 0.24 * fall)
	_screen_r.rotation = Vector3(-0.16 * fall, -0.57 * spin, -0.24 * fall)
	_reel_a.rotation.x = 8.0 * spin
	_reel_b.rotation.x = 6.0 * spin
	_lens.position.z = 0.14 + 0.09 * thump
	_coat_l.rotation = Vector3(1.28 * foot, 0, 0.12 * spin)
	_coat_r.rotation = Vector3.ZERO


func on_revive() -> void:
	super()
	_recall_pose(0.0)
