extends "res://entities/models/gyre.gd"
## Whirling Dancer, a skin for Gyre: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## silks fly on `_ring_parts` and her finger cymbals sit on `_vortex`.

## The three skirts, top to bottom, turning round Y at the waist. A larger
## scale in x and z opens them, a smaller one in y lifts the hem.
var _skirts: Array[Node3D] = []
var _hat: Node3D  ## The felt hat, on the crown of the head.
var _hat_tail: Node3D  ## The loose end of its band, down her back (on the hat).
var _sash: Node3D  ## The two fringed ends of the sash, at her left hip.


func _build() -> void:
	super()
	for i in 3:
		_skirts.append(pivot(Vector3(0, 0.09 - 0.05 * i, 0), hips))
	_hat = pivot(Vector3(0, 0.16, -0.01), head)
	_hat_tail = pivot(Vector3(0.02, 0.04, -0.2), _hat)
	_sash = pivot(Vector3(0.215, 0.19, 0.14), hips)
	acts_recall = true
	motion_style({
		"breath_rate": 1.68, "breath": 0.52, "sway_rate": 1.1, "sway": 0.24,
		"fidget": "chest", "fidget_every": 7.2, "fidget_len": 1.4,
		"bounce": 0.12, "hip_roll": 0.18, "swagger": 0.32, "nod": 0.0,
		"crouch": 0.0, "tilt": 0.11, "atk_lean": 0.5, "atk_twist": 0.6,
		"atk_recoil": 0.1, "atk_follow": 3.8, "cast_snap": 2.4,
		"cast_accent": "sway", "cast_amp": 1.3,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	torso.scale = Vector3.ONE
	hips.scale = Vector3.ONE
	leg_l.scale = Vector3.ONE
	leg_r.scale = Vector3.ONE
	_hat.rotation = Vector3.ZERO
	_sash.scale = Vector3.ONE
	var busy := maxf(cast_env(), ease01(3.1 * maxf(attack_kick, windup_blend)))
	var free := 1.0 - busy
	var fl := flourish()
	var step_wave := gait_wave(-0.42)
	var pulse := sin(2.4 * time)
	# One more revolution in the flourish. Wrap only whole turns, never
	# multiply elapsed time by a changing speed or a blend weight.
	var yaw := 1.72 * time + TAU * ease01(flourish_t()) + 0.078 * step_wave
	var turn := lerp_angle(yaw, 0.0, busy)
	torso.rotation.y += turn
	torso.rotation.x *= busy
	torso.rotation.z *= busy
	head.rotation = head.rotation.lerp(Vector3(0.14, 0.16 * sin(1.72 * time), -0.06), free)
	_arm(arm_l, Vector3(-0.23, -0.14, 1.91 + 0.12 * pulse + 0.19 * fl), free)
	_arm(arm_r, Vector3(-0.21, 0.19, -1.27 + 0.1 * pulse - 0.22 * fl), free)
	hand_l.rotation = Vector3(-0.19, 1.21, 0.18) * free
	hand_r.rotation = Vector3(0.15, -0.42, 0.26) * free

	# Keep the feet on the travel line. At rest pivot on the inside boot,
	# the other toe tracing a tight circle under the skirt.
	var pivot_w := idle_weight() * free
	leg_l.position.x = 0.16 * (1.0 - pivot_w)
	leg_l.position.z = 0.0
	leg_l.rotation.y = lerp_angle(0.0, turn, pivot_w)
	leg_r.position.x = lerpf(-0.16, -0.24 * cos(turn), pivot_w)
	leg_r.position.z = 0.24 * sin(turn) * pivot_w
	leg_r.position.y += (0.055 + 0.044 * fl) * pivot_w
	leg_r.rotation.y = leg_l.rotation.y
	leg_r.rotation.x += 0.31 * pivot_w
	var fan := (0.17 + 0.51 * move_blend + 0.81 * fl) * free + 0.26 * busy
	for i in 3:
		var skirt := _skirts[i]
		var wide := 1.0 + (0.39 + 0.043 * i) * fan
		var tilt := 0.18 * move_blend + 0.028 * pulse
		var angle := yaw - (0.17 + 0.25 * fan) * i + 0.24 * _spin + gait_phase
		skirt.position.y = 0.09 - 0.05 * i
		skirt.basis = Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, angle) * Basis.from_scale(
				Vector3(wide, 1.0 - 0.88 * fan, wide))
	_hat_tail.rotation = Vector3(-0.24 - 0.81 * fan, -0.31 * fan, 0.27 * pulse + 0.2 * busy)
	_sash.position = Vector3(0.215, 0.19, 0.14).rotated(Vector3.UP, turn)
	_sash.rotation = Vector3(0.2 * step_wave, turn, 0.25 + 0.75 * fan + 0.08 * pulse)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var cross := ease01(t / 0.43)
	var bow := ease01((t - 0.28) / 0.46) - ease01((t - 0.83) / 0.51)
	var unfurl := ease01((t - 0.98) / 0.77)
	var run := maxf(0.0, t - 1.16)
	var duration := maxf(1.0, t + recall_left - 2.66)
	var ramp := minf(run, duration)
	var spin := TAU * (ramp * ramp / duration + 2.0 * (run - ramp))
	var spread := ease01(run / (duration * 0.86))
	var rise := ease01((1.5 - recall_left) / 1.22)
	var fold := ease01((1.21 - recall_left) / 0.86)
	var gone := ease01((0.43 - recall_left) / 0.39)
	var wrap := fold * w
	var tuck := ease01((1.16 - recall_left) / 0.76) * w
	var weight := w * cross
	hips.rotation *= 1.0 - w
	hips.position = hips.position.lerp(Vector3(0, 0.88 - 0.08 * bow + 0.79 * rise, 0), w)
	var waist := 1.0 - 0.94 * tuck * tuck
	hips.scale = Vector3.ONE * (1.0 - 0.998 * gone * w) * waist
	hips.visible = gone * w < 0.995
	if fx != null:
		fx.visible = tuck < 0.47
	var yaw := lerp_angle(torso.rotation.y, spin, w)
	torso.rotation = Vector3(lerpf(torso.rotation.x, 0.64 * bow, w), yaw, torso.rotation.z * (1.0 - w))
	head.rotation = head.rotation.lerp(Vector3(0.14 + 0.23 * bow - 0.24 * spread, 0, 0), w)
	_arm(arm_l, Vector3(-1.85, 0, -0.83).lerp(Vector3(-0.19, 0, 1.86 + 0.67 * fold), unfurl), weight)
	_arm(arm_r, Vector3(-1.11, 0, 0.83).lerp(Vector3(-0.19, 0, -1.65 - 0.88 * fold), unfurl), weight)
	hand_l.rotation *= 1.0 - weight * (1.0 - unfurl)
	hand_r.rotation *= 1.0 - weight * (1.0 - unfurl)
	torso.scale = Vector3.ONE * (1.0 - 0.997 * tuck)
	_sash.scale = torso.scale
	_sash.position = _sash.position.lerp(Vector3(0.215, 0.19, 0.14).rotated(Vector3.UP, yaw) * torso.scale.x, w)
	_sash.rotation = Vector3(0, yaw, 0.18 + 1.04 * spread)
	_hat_tail.rotation = _hat_tail.rotation.lerp(Vector3(-1.27 * spread, 0, -0.5 * unfurl), w)
	leg_l.position = leg_l.position.lerp(Vector3(0.09, 0.07 * bow, 0).rotated(Vector3.UP, yaw), w)
	leg_r.position = leg_r.position.lerp(Vector3(-0.12, 0.07 * bow + 0.045 * unfurl, 0).rotated(Vector3.UP, yaw), w)
	leg_l.rotation = Vector3(leg_l.rotation.x * (1.0 - w), yaw, 0)
	leg_r.rotation = Vector3(lerpf(leg_r.rotation.x, 0.24 * unfurl, w), yaw, 0)
	leg_l.scale = Vector3.ONE * (1.0 - 0.998 * w * ease01(rise * 2.2))
	leg_r.scale = leg_l.scale
	# The three lined hems pass through horizontal in succession. Keep
	# the waist fixed while the hem changes from hanging to cupping up.
	for i in 3:
		var skirt := _skirts[i]
		var cup := ease01((fold - 0.075 * i) / 0.85)
		var radius := 1.0 + (0.42 + i * 0.056) * spread - (0.89 + 0.06 * i) * cup
		var height := 1.0 - 0.91 * spread - (2.13 - 0.35 * i) * cup
		var size := skirt.scale.lerp(Vector3(radius, height, radius), w)
		if absf(size.y) < 0.003:
			size.y = 0.003
		# Turn a full half-circle about Z as the hem rises. Reflecting
		# just Y would turn the visible faces of the silk inside out.
		if size.y < 0.0:
			size.x *= -1.0
		var angle := lerp_angle(skirt.rotation.y, spin * (1.0 + 0.11 * i) - 0.26 * i, w)
		skirt.basis = Basis(Vector3.UP, angle) * Basis.from_scale(size / waist)
		skirt.position.y = (skirt.position.y + (0.075 * i - 0.09) * wrap) / waist


func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	rotation = Vector3.ZERO
	var start := 1.72 * _death_start + TAU * ease01(motion.fidget_t(_death_start))
	var stop := clampf(d / 0.68, 0.0, 1.0)
	var yaw := start + (2.0 * TAU + angle_difference(start, 0.0)) * (2.0 * stop - stop * stop)
	var drop := ease01((d - 0.54) / 0.34)
	var lower := ease01((d - 0.34) / 0.48)
	var bow := ease01((d - 0.76) / 0.19)
	var tip := ease01((d - 0.86) / 0.14)
	hips.position = Vector3(0, 0.88 - 0.7 * drop, 0)
	hips.rotation = Vector3(0, yaw, 0)
	torso.rotation = Vector3(0.38 * bow, 0, 0)
	head.rotation = Vector3(0.12 + 0.45 * bow, 0, -0.08 * tip)
	_hat.rotation.x = 0.35 * tip
	_hat_tail.rotation = Vector3(-1.07 * (1.0 - stop) + 0.69 * tip, 0, -0.28 * bow)
	arm_l.rotation = Vector3(-0.34, 0, 1.91 - 1.04 * lower)
	arm_r.rotation = Vector3(-0.34, 0, -1.29 + 0.42 * lower)
	leg_l.position = Vector3(0.09, 0, 0)
	leg_r.position = Vector3(-0.13, 0, 0)
	leg_l.rotation = Vector3.ZERO
	leg_r.rotation = Vector3.ZERO
	leg_l.scale.y = 1.0 - 0.84 * drop
	leg_r.scale.y = leg_l.scale.y
	_sash.position = Vector3(0.215, 0.19, 0.14)
	_sash.rotation = Vector3(-0.12, 0, 0.91 - 0.47 * drop)
	_rings.position.y = 0.25 - 0.29 * drop
	_rings.rotation = Vector3(-0.38 * bow, 0, 0)
	_rings.scale = Vector3.ONE * (1.0 - 0.45 * drop)
	for v in _vortex:
		v.rotation.y = _spin
	for i in 3:
		var settle := ease01((d - 0.56 - 0.047 * i) / 0.32)
		var width := 1.12 + 0.28 * sin(PI * stop) + (0.28 + i * 0.045) * settle
		_skirts[i].rotation = Vector3(0, (0.68 - i * 0.22) * settle, 0)
		_skirts[i].scale = Vector3(width, 0.8 - 0.53 * drop - 0.04 * settle, width)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
