extends "res://entities/models/photon.gd"
## Last Light, a Flagship skin for Photon. First a keeper with a hand lamp,
## then the lamp room itself on her back, then a lighthouse of light with a
## beam that turns round her head like a halo.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins); each
## form fills only its own.

var _hat: Node3D  ## The keeper's cap, the roof on her helmet, then the tower's gallery.
var _hand_lamp: Node3D  ## Form 1: the lamp on her belt, at its hook. It swings.
var _room: Node3D  ## Between her shoulders. Form 2: the lamp room. Form 3: the great ring lens. Empty in form 1.
var _lens: Node3D  ## Forms 2 and 3: the lens inside it, which turns round Y.
var _vane: Node3D  ## Form 2: the weather vane on its roof, which turns with the wind.
var _halo: Node3D  ## Form 3: the turning beam, round her head (rotation.y).
## The coat's skirt, front and back: the keeper's, the striped tower's, then the tower of light.
var _skirt_f: Node3D
var _skirt_b: Node3D


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.10, 0.0), head)
	_hand_lamp = pivot(Vector3(0.21, 0.14, 0.02), torso)
	_room = pivot(Vector3(0, 0.50, -0.21), torso)
	_lens = pivot(Vector3(0, 0.30, -0.16), _room)
	_vane = pivot(Vector3(0, 0.74, -0.16), _room)
	_halo = pivot(Vector3(0, 0.05, -0.02), head)
	_skirt_f = pivot(Vector3(0, 0.12, 0.10), hips)
	_skirt_b = pivot(Vector3(0, 0.12, -0.10), hips)
	acts_recall = true
	foot_lift = 0.093
	stride = 0.57
	arm_swing = 0.21


func _clear_watch() -> void:
	hips.scale = Vector3.ONE
	_hand_lamp.position = Vector3(0.21, 0.14, 0.02)
	_hand_lamp.scale = Vector3.ONE
	_rifle.scale = Vector3.ONE
	_halo.scale = Vector3.ONE
	_room.scale = Vector3.ONE
	var lamp: Node3D = props["lamp"]
	var beam: Node3D = props["lamp/beam"]
	lamp.visible = false
	lamp.transform = Transform3D.IDENTITY
	beam.rotation = Vector3.ZERO
	beam.scale = Vector3.ONE


func _pose(delta: float) -> void:
	if time > 0.0:
		_clear_watch()
	super(delta)
	if time <= 0.0:
		return
	var walk := minf(stride_scale, 1.0)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var free := 1.0 - ease01(3.0 * maxf(cast, maxf(windup_blend, attack_kick)))
	var scan := sin(0.84 * time) * (1.0 - 0.78 * walk)
	var ft := motion.fidget_t(time)
	var care := minf(1.0, 3.0 * flourish()) * free
	var wipe := care * (1.0 - smoothstep(0.47, 0.66, ft))
	var inspect := care * smoothstep(0.52, 0.71, ft)
	var sweep := scan * (1.0 - care)
	var sway := 0.091 * gait_wave(-0.46)
	var breath := sin(1.57 * time)
	var tower := form == 2
	var high := form == 3
	if high:
		hips.position.y = lerpf(hips.position.y, 1.13 + 0.066 * breath, free)
		leg_l.rotation = leg_l.rotation.lerp(Vector3(0.21 + 0.19 * walk, 0, 0.12), free)
		leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.16 + 0.32 * walk, 0, -0.12), free)
	var yaw := 0.05 * sweep if tower else 0.63 * sweep
	torso.rotation = torso.rotation.lerp(Vector3(0.065 * walk + 0.22 * wipe - 0.14 * inspect, yaw, sway - 0.09 * inspect), free)
	head.rotation = head.rotation.lerp(Vector3(0.09 + 0.31 * wipe - 0.29 * inspect, -0.41 + 0.38 * sweep, -sway + 0.17 * inspect), free)
	_arm(arm_r, Vector3(-1.34 + 0.09 * breath - 0.28 * inspect, 0.72 + 0.36 * sweep + 0.27 * sin(ft * 20.0) * wipe, -0.07), free)
	# The shared two-handed stance places the other sleeve at the lens.
	var hook := Vector3(0.13 - 0.24 * wipe, 0.48 + 0.23 * inspect + 0.055 * breath, 0.53 - 0.17 * wipe)
	_hand_lamp.position = _hand_lamp.position.lerp(hook, free)
	_hand_lamp.rotation = Vector3(0.13 * breath + 0.19 * gait_wave(-1.02), 0, 0.13 * sweep + sway)
	_room.rotation = Vector3(0.04 * gait_wave(-0.87) + 0.05 * attack_kick, 0.17 * sweep, -0.63 * sway)
	_lens.rotation.y = fmod(time * 1.6, TAU)
	_halo.rotation.y = fmod(time * 1.1, TAU) - head.rotation.y - torso.rotation.y
	_vane.rotation.y = 0.6 * sin(time * 0.7) + 0.3 * sin(time * 1.9)
	_skirt_f.rotation = Vector3(-0.03 - 0.19 * walk, 0, 0.05 * gait_wave(-0.71))
	_skirt_b.rotation = Vector3(0.04 + 0.24 * move_blend + 0.061 * breath + 0.12 * cast, 0, 0.09 * gait_wave(-1.05))


func _beacon_at(where: Vector3, size: float, angle: float, power: float) -> void:
	var lamp: Node3D = props["lamp"]
	var beam: Node3D = props["lamp/beam"]
	lamp.visible = size > 0.002
	lamp.position = where
	lamp.scale = Vector3.ONE * maxf(0.001, size)
	beam.rotation.y = angle
	beam.scale = Vector3(1.39, 1.21, 1.18) * maxf(0.001, power)


func _recall_pose(w: float) -> void:
	if time <= 0.0 or w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var place := smoothstep(0.08, 1.04, t)
	var crouch := place * (1.0 - smoothstep(1.1, 1.85, t))
	var transfer := smoothstep(0.46, 0.86, t)
	var spot := Vector3(0.56, 0, 0.41)
	# Phase zero is the first crossing. Pin the third to 1.2 s left
	# on either recall clock and make one final turn after the keeper goes.
	var span := (t + left - 3.04) * 0.5
	var phase := 2.0 - (left - 1.2) / span if left >= 1.2 else 2.0 + smoothstep(1.2, 0.31, left)
	var salute := smoothstep(0.66, 0.94, phase) * (1.0 - smoothstep(1.42, 1.85, phase))
	var gone := smoothstep(1.23, 1.07, left)
	var last := smoothstep(0.60, 0.02, left)
	var dim := smoothstep(0.34, 0.015, left)
	var level := smoothstep(0.86, 1.23, t) * (1.0 - dim)
	var at := Vector3(0.29, 0.84, 0.54).lerp(spot, place) + Vector3.UP * 1.61 * last
	_beacon_at(at, transfer * w * (1.0 - 0.999 * dim), atan2(-spot.x, -spot.z) + TAU * phase, level)
	_hand_lamp.scale *= 1.0 - 0.999 * transfer * w
	_rifle.scale *= 1.0 - 0.999 * place * w
	hips.position = hips.position.lerp(Vector3(0.18 * crouch, (hip_height - 0.43 * crouch) * (1.0 - gone), 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.59 * crouch, 0.76 + 0.17 * crouch, -0.084 * salute), w)
	head.rotation = head.rotation.lerp(Vector3(0.27 + 0.34 * crouch - 0.46 * salute, 0.11 - 0.54 * salute, 0.13 * salute), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.01 * crouch, 0, 0.1), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(1.04 * crouch, 0, -0.1), w)
	var reach := -0.26 + 0.57 * crouch - 2.17 * salute
	_arm(arm_r, Vector3(reach, 0, 0.91 * crouch - 0.78 * salute), w)
	_rifle.rotation.x = lerpf(_rifle.rotation.x, -reach - 0.59 * crouch, w)
	for mirror in _mirrors:
		mirror.scale *= 1.0 - 0.999 * place * w
	hips.scale = Vector3.ONE * (1.0 - 0.999 * gone * w)


func on_death() -> void:
	if not dying:
		set_meta(&"_fall_from", hips.position)
	super()


func _death_extra(d: float) -> void:
	super(d)
	position.y = 0.0
	rotation = Vector3.ZERO
	var knee := smoothstep(0.0, 0.34, d)
	var lie := smoothstep(0.3, 0.78, d)
	var drop := smoothstep(0.0, 0.29, d)
	var settle := sin(PI * smoothstep(0.71, 0.89, d))
	var spot := Vector3(0.51, 0, 0.36)
	var target := Vector3(-0.34, 0, 0.13) - spot
	var angle := atan2(target.x, target.z) - TAU * (1.0 - smoothstep(0.09, 0.97, d))
	_beacon_at(spot + Vector3.UP * 0.74 * (1.0 - drop), smoothstep(0.0, 0.18, d), angle, smoothstep(0.09, 0.25, d))
	_hand_lamp.scale = Vector3.ONE * (1.0 - 0.999 * drop)
	_rifle.scale = Vector3.ONE * (1.0 - 0.999 * knee)
	_halo.scale = Vector3.ONE * (1.0 - 0.999 * knee)
	_room.rotation = Vector3.ZERO
	_lens.rotation.y = TAU * smoothstep(0.0, 0.69, d)
	_vane.rotation.y = 0.54 * lie
	hips.position = Vector3(0.31 * lie, 1.0 - 0.59 * knee - 0.18 * lie - 0.038 * settle, 0)
	if form == 3 and d * DEATH_TIME < 0.15:
		var start: Vector3 = get_meta(&"_fall_from", hips.position)
		hips.position = start.lerp(hips.position, ease01(d * DEATH_TIME / 0.15))
	hips.rotation = Vector3(0, 0, 1.51 * lie)
	torso.rotation = Vector3(0.41 * knee - 0.24 * lie, 0, 0.06 * lie)
	head.rotation = Vector3(0.29 * knee, 0.37 * knee, 0.14 * lie)
	leg_l.rotation = Vector3(-1.14 * knee + 0.31 * lie, 0, 0.06)
	leg_r.rotation = Vector3(1.23 * knee - 2.34 * lie, 0, -0.11)
	leg_l.position.y = 0
	leg_r.position.y = 0
	arm_l.rotation = Vector3(-0.42 - 0.63 * knee, 0, 0.14 - 0.61 * lie)
	arm_r.rotation = Vector3(-0.19 - 1.48 * lie, 0, -0.17 + 0.39 * lie)
	_skirt_f.rotation = Vector3(-0.57 * knee, 0, 0)
	_skirt_b.rotation = Vector3(0.58 * knee, 0, -0.29 * lie)


func on_revive() -> void:
	super()
	_clear_watch()
