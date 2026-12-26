extends "res://entities/models/glass.gd"
## Midnight Masquerade, a skin for Glass: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The three-cornered hat and its feathers.
var _mask: Node3D  ## The gold half mask.
var _cape: Node3D  ## The cape.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.14, 0), head)
	_mask = pivot(Vector3(0, 0, 0.165), head)
	_cape = pivot(Vector3(0, 0.72, -0.24), torso)
	acts_recall = true
	death_style = "spin"
	step_scale = 0.93
	foot_lift = 0.126
	lean = 0.065
	arm_swing = 0.29
	motion_style({
		"breath_rate": 2.4, "breath": 0.7, "sway_rate": 1.4, "sway": 0.65,
		"fidget": "stretch", "fidget_every": 5.5, "fidget_len": 1.7,
		"bounce": 0.18, "hip_roll": 0.65, "swagger": 0.86, "nod": -0.6, "crouch": 0.18,
		"atk_lean": 0.2, "atk_twist": -0.6, "atk_follow": 6.5,
		"cast_snap": 3.8, "cast_accent": "snap", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if _cape == null or time <= 0.0:
		return
	hips.scale = Vector3.ONE
	_hat.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.14, 0))
	_mask.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.165))
	_cape.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.72, -0.24))
	if dying:
		return
	var walk := minf(stride_scale, 1.0)
	var stream := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - maxf(stream, maxf(windup_blend, ease01(attack_kick * 3.0)))
	var rest := free * (1.0 - walk)
	var sway := sin(time * 1.4)
	var salute := ease01(flourish())
	var tip := salute * ease01((flourish_t() - 0.22) / 0.23)
	hips.position.x -= (0.065 + 0.015 * sway) * rest
	leg_l.rotation.y += 0.62 * rest
	leg_l.rotation.x -= 0.19 * rest
	leg_r.rotation.z += 0.065 * rest
	# Narrow the track at footfall, leaving room for the passing knee.
	leg_l.rotation.z -= (0.116 - 0.052 * maxf(-cos(gait_phase), 0.0)) * walk * free
	leg_r.rotation.z += (0.116 - 0.052 * maxf(cos(gait_phase), 0.0)) * walk * free
	torso.rotation.y += (0.42 + 0.07 * sway) * rest
	torso.rotation.z -= 0.092 * rest
	head.rotation.y -= 0.34 * rest
	head.rotation.x += 0.24 * tip - 0.09 * rest
	_arm(arm_r, Vector3(0.12, 0.0, 0.12), rest)
	_arm(arm_r, Vector3(-2.56, -0.12, -0.22), salute)
	_arm(arm_l, Vector3(-0.88, 0.22, 0.63 + 0.1 * sway), rest)
	arm_l.rotation.z += 0.39 * walk * free
	_hat.rotation = Vector3(0.32 * tip - 0.09 * attack_kick, 0, -0.23 * tip + 0.06 * step)
	var trail := sin(gait_phase - 0.88) * walk
	_cape.rotation = Vector3(0.12 + 0.45 * walk + 0.05 * sway + 0.42 * stream + 0.22 * attack_kick,
			-0.36 * trail - 0.18 * windup_blend, 0.39 * trail + 0.09 * sway * rest)


func _recall_pose(w: float) -> void:
	var vanish := ease01((0.98 - recall_left) / 0.28) * w
	for card in _hover:
		card.visible = vanish < 0.99
	if fx != null:
		fx.visible = vanish < 0.99
	if w <= 0.0:
		return
	var bow := ease01((recall_t - 0.24) / 0.54) * (1.0 - ease01((recall_t - 1.0) / 0.56))
	var reach := ease01(recall_t / 0.29) * (1.0 - ease01((recall_t - 1.49) / 0.38))
	var sweep := ease01((recall_t - 0.29) / 0.48) * (1.0 - ease01((recall_t - 1.04) / 0.45))
	var dance := maxf(0.0, recall_t - 1.54 - maxf(0.55 - recall_left, 0.0))
	var beat := sin(dance * 3.2)
	var whirl := ease01((1.5 - recall_left) / 0.95)
	var flare := sin(PI * whirl)
	var drop := ease01((0.43 - recall_left) / 0.42) * w
	var turn := dance * 1.88 * ease01(dance / 0.62) + TAU * 1.65 * whirl
	hips.rotation.y = lerp_angle(hips.rotation.y, turn, w)
	hips.position.y += w * (-0.07 * bow + 0.055 * beat * beat + 0.16 * flare)
	torso.rotation = torso.rotation.lerp(Vector3(1.08 * bow, -0.29 * bow, 0.14 * beat), w)
	head.rotation = head.rotation.lerp(Vector3(0.25 * bow, 0.35 * beat, -0.12), w)
	leg_l.rotation.x -= (0.31 * bow + 0.38 * maxf(beat, 0.0)) * w
	leg_r.rotation.x += (0.27 * bow + 0.41 * maxf(-beat, 0.0)) * w
	_arm(arm_l, Vector3(0.36 * bow - 0.62, 0.0, 1.17 + 0.37 * beat - 0.87 * flare), w)
	_arm(arm_r, Vector3(-0.72, 0.0, -1.12 + 0.48 * beat), w)
	_arm(arm_r, Vector3(-2.56 + 1.86 * sweep, 0.0, -0.22 - 1.23 * sweep), reach * w)
	# Carry the brim through the entire sweep in the hand's frame.
	var palm := arm_r.transform * hand_r.transform
	var held := Transform3D(Basis.from_euler(Vector3(-0.7 * sweep, 0, 0.68 * sweep)),
			palm.origin + Vector3(0.19 - 0.35 * sweep, -0.24 + 0.24 * sweep, -0.26 + 0.26 * sweep))
	_hat.transform = _hat.transform.interpolate_with(head.transform.affine_inverse() * held, ease01((reach - 0.89) / 0.11) * w)
	_cape.rotation = _cape.rotation.lerp(Vector3(-0.81 * bow + 0.36 + 0.65 * flare,
			-0.42 - 0.52 * flare, 0.32 + 0.18 * beat), w)
	if vanish > 0.0:
		# The collar shares the torso bone. Draw the body into that point
		# and preserve the cloth in model space as the collar falls.
		var cloth := hips.transform * torso.transform * _cape.transform
		var hanging := Transform3D(Basis.from_euler(Vector3(0.08 + drop * 1.38, turn, 0.08)),
				Vector3(0, 1.72 - 1.63 * drop, 0))
		hanging.basis = hanging.basis * Basis.from_scale(Vector3(1.38, 1.38 - 0.32 * drop, 1.0))
		hips.position = hips.position.lerp(hanging.origin, vanish)
		hips.scale = Vector3.ONE * lerpf(1.0, 0.002, vanish)
		_cape.transform = (hips.transform * torso.transform).affine_inverse() * cloth.interpolate_with(hanging, vanish)
		for card in _hover:
			card.scale *= 1.0 - 0.999 * vanish


func _death_extra(d: float) -> void:
	super(d)
	var spin := ease01(d / 0.46)
	rotation.y = -TAU * 1.125 * spin
	_cape.rotation = Vector3(0.85 * sin(PI * spin), -0.48 * sin(PI * spin), 0.18 * spin)
	var release := ease01((d - 0.21) / 0.16)
	var fall := clampf((d - 0.21) / 0.34, 0.0, 1.0)
	var roll := clampf((d - 0.55) / 0.42, 0.0, 1.0)
	var flat := ease01(roll)
	var yaw := TAU * (fall + 2.3 * roll * (2.0 - roll))
	var tilt := -PI * 0.5 * flat + 0.24 * sin(roll * TAU * 3.0) * (1.0 - flat)
	var floor_y := 0.045 + 0.095 * absf(sin(tilt))
	var point := Vector3(-0.69 - 0.19 * roll, lerpf(1.88, floor_y, fall * fall), 0.68)
	var carrier := Transform3D(basis, Vector3(0, position.y, 0)) * hips.transform * torso.transform * head.transform
	var coin := Transform3D(Basis.from_euler(Vector3(tilt, yaw, 0)), point)
	_mask.transform = _mask.transform.interpolate_with(carrier.affine_inverse() * coin, release)
	_drop_cards(d)
	_lay_cape(ease01((d - 0.42) / 0.3))


## The two hovering cards flutter down flat beside the body. The root tips over
## with the body, so their way to the floor is worked out in the root's parent.
func _drop_cards(d: float) -> void:
	var root := Transform3D(basis, Vector3(0, position.y, 0))
	for i in _hover.size():
		var side := -1.0 if i == 0 else 1.0
		var drop := clampf((d - 0.12 - 0.14 * i) / 0.42, 0.0, 1.0)
		var swing := sin(drop * TAU * 1.5) * (1.0 - drop)
		var from := Vector3(0.55 * side, 1.3, 0.1 * side)
		var to := Vector3(0.66 * side, 0.03 + 0.01 * i, 0.5 - 0.95 * i)
		var center := Vector3(lerpf(from.x, to.x, drop) + 0.16 * swing, lerpf(from.y, to.y, drop * drop),
				lerpf(from.z, to.z, drop))
		var turn := Basis.from_euler(Vector3(0.5 * swing, 2.6 * drop * side, 0.4 * swing))
		var falling := Transform3D(turn, center - turn.x * 0.55)
		_hover[i].transform = _hover[i].transform.interpolate_with(root.affine_inverse() * falling, ease01(d / 0.12))


## The cape spreads on the floor behind the body, its red side up.
func _lay_cape(down: float) -> void:
	if down <= 0.0:
		return
	var carrier := Transform3D(basis, Vector3(0, position.y, 0)) * hips.transform * torso.transform
	var along := -carrier.basis.y
	var behind := -carrier.basis.z
	along = (Vector3(along.x, 0, along.z).normalized() + 0.45 * Vector3(behind.x, 0, behind.z)).normalized()
	var collar := carrier * _cape.position
	var y_axis := -along
	var z_axis := Vector3.DOWN
	var floor_cape := Transform3D(Basis(y_axis.cross(z_axis), y_axis, z_axis), Vector3(collar.x, 0.09, collar.z))
	_cape.transform = _cape.transform.interpolate_with(carrier.affine_inverse() * floor_cape, down)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
