extends "res://entities/models/parsec.gd"
## Moon Rabbit, a skin for Parsec: pivots and moves of its own. The pivots hold
## parts of the skin's mesh (tools/voyager_meshes/skins). The moon on his back
## hangs on `_pack` and shines with every jump; his shield (`_shield`) is the
## mortar's lid. He keeps the mallet up in front of him while nothing happens.

var _ear_l: Node3D  ## Lower half of each ear: rotation.x < 0 lays it back.
var _ear_r: Node3D
var _ear_tip_l: Node3D  ## Upper halves, children of the lower: they droop and lag.
var _ear_tip_r: Node3D
var _mallet: Node3D  ## The mallet, held at its grip in the right fist, head along +Z.
var _tail: Node3D  ## The round tail under the coat.


func _build() -> void:
	super()
	_ear_l = pivot(Vector3(0.078, 0.185, -0.015), head)
	_ear_r = pivot(Vector3(-0.078, 0.185, -0.015), head)
	_ear_tip_l = pivot(Vector3(0, 0.2, 0), _ear_l)
	_ear_tip_r = pivot(Vector3(0, 0.2, 0), _ear_r)
	_ear_l.rotation = Vector3(-0.08, 0, -0.16)
	_ear_r.rotation = Vector3(-0.08, 0, 0.16)
	_ear_tip_l.rotation = Vector3(0.05, 0, -0.06)
	_ear_tip_r.rotation = Vector3(0.5, 0, 0.42)
	_mallet = pivot(Vector3(0, -0.02, 0.02), hand_r)
	_tail = pivot(Vector3(0, -0.03, -0.2), hips)
	acts_recall = true
	death_style = "power_down"
	foot_lift = 0.17
	lean = 0.16
	motion_style({
		"breath_rate": 2.6, "breath": 1.1, "sway_rate": 1.4, "sway": 0.7,
		"fidget": "nod", "fidget_every": 6.4, "fidget_len": 1.85,
		"bounce": 0.2, "hip_roll": 0.2, "swagger": 1.1, "nod": 0.4, "crouch": 0.3, "tilt": 0.1,
		"atk_lean": 0.0, "atk_twist": 0.0, "atk_recoil": 0.0, "atk_follow": 4.5,
		"cast_snap": 2.8, "cast_accent": "hop", "cast_amp": 0.3,
	})


func _pose(delta: float) -> void:
	super(delta)
	for j in _jets:
		j.visible = false
	var busy := maxf(maxf(windup_blend, ease01(attack_kick)), cast_env() if cast_pulse > 0.0 else 0.0)
	var ready := 1.0 - minf(busy, 1.0)
	arm_r.rotation += Vector3(-0.2, -0.75, -0.12) * ready
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	_mallet.position = Vector3(0, -0.02, 0.02)
	_mallet.rotation = Vector3.ZERO
	var run := minf(stride_scale, 1.0 - idle_weight())
	var hop := pow(absf(cos(gait_phase)), 1.5) * run
	var lag := cos(gait_phase * 2.0 - 1.15) * run
	var sample := ease01(flourish() * 1.9)
	var perk := smoothstep(0.42, 0.53, flourish_t()) * sample
	var rhythm := fmod(time + 0.14, 1.06)
	var hit := _beat(rhythm) * (1.0 - sample)
	var spring := _beat(fposmod(rhythm - 0.12, 1.06)) * (1.0 - sample)
	var still := (1.0 - run) * ready
	_ears(spring * still + busy * 0.5, run, lag, perk)
	_tail.position.y = -0.03 + 0.056 * lag + 0.043 * spring * still
	if dying or ready <= 0.0:
		return
	# Sink into a wide stance to get the mallet all the way down.
	var bend := (0.18 + 0.57 * hit - 0.16 * perk) * still
	leg_l.rotation.z += bend
	leg_r.rotation.z -= bend
	hips.position.y += 0.19 * hop * ready - hip_height * (1.0 - cos(bend))
	torso.rotation.x += (0.07 + 0.61 * hit - 0.16 * perk) * still
	head.rotation.x += (0.19 - 0.37 * hit + 0.23 * sample - 0.66 * perk) * still - 0.16 * lag * ready
	arm_l.rotation.z += 0.31 * still
	arm_l.rotation.x -= 0.34 * hit * still
	# He samples from his free paw and both ears stand to attention.
	reach_for(arm_l, Vector3(-0.09, 0.83 - 0.12 * perk, 0.2), sample * still)
	_shield.rotation.z -= 0.4 * sample * still
	var swing := Vector3(-1.28 + 0.6 * hit, 0.04, -0.08 - 0.24 * sample)
	arm_r.rotation = arm_r.rotation.lerp(swing.lerp(Vector3(-1.7 + 0.12 * lag, 0, -0.21), run), ready)
	var wrist := 0.64 * sin(TAU * rhythm / 1.06) * (1.0 - hit)
	_wrist(lerpf(-0.32 + 1.33 * hit, -2.88 + 0.1 * lag, run), wrist * (1.0 - run), ready)


# Quick downstroke, short compression, long rebound.
func _beat(t: float) -> float:
	return smoothstep(0.12, 0.42, t) * (1.0 - smoothstep(0.49, 0.94, t))


func _ears(press: float, run: float, lag: float, perk: float) -> void:
	var fold := 0.64 * run - 0.33 * lag
	_ear_l.rotation = Vector3(-0.11 - fold + 0.61 * press, 0, -0.26 + 0.18 * perk)
	_ear_r.rotation = Vector3(-0.19 - fold + 0.52 * press, 0, 0.32 - 0.24 * perk)
	_ear_tip_l.rotation = Vector3(0.13 + 0.37 * press - 0.47 * lag - 0.13 * perk, 0, -0.11 + 0.11 * perk)
	_ear_tip_r.rotation = Vector3(0.8 + 0.35 * press - 0.64 * run - 0.38 * lag - 0.81 * perk, 0, 0.38 - 0.38 * perk)


# Drive the head angle in the rabbit's forward plane, keeping the grip in his fist.
func _wrist(pitch: float, roll: float, weight: float) -> void:
	var arm := torso.basis * arm_r.basis * hand_r.basis
	var want := arm.orthonormalized().transposed() * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	_mallet.quaternion = _mallet.quaternion.normalized().slerp(want.get_rotation_quaternion(), weight)


func _recall_pose(w: float) -> void:
	var moon: Node3D = props["moon"]
	var bowl: Node3D = props["mortar"]
	moon.visible = w > 0.0
	bowl.visible = w > 0.0
	if sculpted != null and sculpted.body.material_override == mat_trim:
		sculpted.body.material_override = null
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var dawn := ease01(recall_t / 1.25)
	var place := ease01((recall_t - 0.14) / 0.65)
	var first := _beat(recall_t - 0.94)
	var second := _beat(recall_t - 2.0)
	var wipe := ease01((recall_t - 3.03) / 0.38) * ease01((4.19 - recall_t) / 0.43)
	var gather := ease01((2.08 - recall_left) / 0.55) * ease01((recall_left - 1.18) / 0.22)
	var t := clampf((1.4 - recall_left) / 0.74, 0.0, 1.0)
	var leap := ease01(t)
	var arc := 4.0 * t * (1.0 - t)
	var rise := ease01((0.75 - recall_left) / 0.75)
	var hit := first + second + _beat((0.72 - recall_left) * 1.41)
	var bend := 0.42 * hit + 0.75 * gather + 0.41 * arc
	var size := 1.0 - 0.56 * leap
	var set_down := sin(PI * place)
	# Tip the lunar face toward the match camera, rotating about its centre.
	_moon_at(moon, -1.96 * (1.0 - dawn) + 0.59 * rise, w)
	bowl.position = Vector3(-0.35 * place, 0.76 * (1.0 - place), 0.48 + 0.49 * place)
	bowl.scale = Vector3.ONE * maxf(0.002, 1.26 * w * ease01(recall_t / 0.32) * (1.0 - leap))
	bowl.scale.y *= 1.19 - 0.055 * (first + second)
	hips.scale = Vector3.ONE * lerpf(1.0, size, w)
	var y := hip_height * cos(bend) * size + arc * 0.94 + leap * (0.85 + 0.59 * rise)
	hips.position = hips.position.lerp(Vector3(0.11 * arc + 0.19 * leap, y, -0.58 * leap), w)
	hips.rotation.y = lerpf(hips.rotation.y, -0.98 * leap, w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.57 * arc, 0, bend), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.82 * arc, 0, -bend), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.49 * hit + 0.36 * set_down + 0.59 * gather - 0.32 * arc, 0, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.24 - 0.37 * hit - 0.46 * wipe - 0.59 * arc, 0.26 * wipe, 0.16 * wipe), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.79 - 0.35 * arc, 0, 0.36), w)
	reach_for(arm_l, Vector3(-0.25, 0.22, 0.49), set_down * w)
	reach_for(arm_l, Vector3(0.39 - 0.65 * smoothstep(3.3, 3.82, recall_t), 1.02, 0.37), wipe * w)
	_shield.rotation.z = lerpf(_shield.rotation.z, 0.42 * wipe - 1.37 * set_down, w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-1.85 + 1.36 * hit + 1.28 * wipe - 0.54 * arc, 0, -0.32 * wipe), w)
	_wrist(-0.98 + 1.47 * hit + 1.42 * wipe - 0.91 * arc, 0.0, w)
	_ear_l.rotation.x += w * (0.49 * hit - 0.82 * arc)
	_ear_r.rotation.x += w * (0.58 * hit - 0.69 * arc)
	_ear_tip_r.rotation.x += w * 0.31 * sin(recall_t * 6.0)
	if leap * w > 0.84:
		if sculpted != null:
			sculpted.body.material_override = mat_trim
		if fx != null:
			fx.visible = false


func _moon_at(moon: Node3D, height: float, amount: float) -> void:
	moon.rotation.x = -0.42
	moon.scale = Vector3.ONE * maxf(amount, 0.002)
	moon.position = Vector3(0, 1.2 + height, -0.97) - moon.basis * Vector3(0, 1.2, -0.95)


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var droop := ease01(d / 0.26)
	var slip := ease01((d - 0.12) / 0.34)
	var sit := ease01((d - 0.23) / 0.36)
	var rock := sin(PI * ease01((d - 0.53) / 0.22))
	var sink := ease01((d - 0.56) / 0.41)
	hips.position = Vector3(0, 0.18 + 0.78 * cos(1.57 * sit), -0.25 * sit)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(-1.51 * sit, 0.18 * sit, 0.1 * sit)
	leg_r.rotation = Vector3(-1.51 * sit, -0.18 * sit, -0.1 * sit)
	torso.rotation = Vector3(0.27 * droop - 0.88 * sit - 0.18 * rock, 0, 0)
	head.rotation = Vector3(0.22 * droop + 1.02 * sink, 0, -0.22 * sink)
	_ear_l.rotation = Vector3(0.39 * droop, 0, -0.21 - 0.95 * droop)
	_ear_r.rotation = Vector3(0.29 * droop, 0, 0.23 + 1.04 * droop)
	_ear_tip_l.rotation = Vector3(0.58, 0, -1.37 * droop)
	_ear_tip_r.rotation = Vector3(0.52, 0, 1.12 * droop)
	_tail.position.y = -0.03
	arm_l.rotation = Vector3(-0.96 * sit, 0, 0.68 * sit)
	arm_r.rotation = Vector3(-1.15 + 1.05 * slip - 0.34 * sit, 0, -0.26 - 0.52 * sit)
	_ribbon.rotation = Vector3.ZERO
	_strap_l.rotation = Vector3.ZERO
	_strap_r.rotation = Vector3.ZERO
	_flap_l.rotation = Vector3.ZERO
	_flap_r.rotation = Vector3.ZERO
	var hand := hips.transform * torso.transform * arm_r.transform * hand_r.transform
	var bounce := 0.08 * sin(PI * ease01((d - 0.46) / 0.15))
	var flat := Basis(Vector3.UP, -0.58) * Basis(Vector3.BACK, 1.57)
	var pose := hand * _mallet.transform
	pose.origin = pose.origin.lerp(Vector3(-0.51, 0.11 + bounce, 0.42), slip)
	pose.basis = pose.basis.orthonormalized().slerp(flat, slip)
	_mallet.transform = hand.affine_inverse() * pose
	var moon: Node3D = props["moon"]
	moon.visible = d < 0.98
	_moon_at(moon, -2.52 * sink, ease01(d / 0.18) * (1.0 - sink))


func on_revive() -> void:
	super()
	_recall_pose(0.0)
