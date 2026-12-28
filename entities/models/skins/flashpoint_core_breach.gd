extends "res://entities/models/flashpoint.gd"
## Core Breach (Flagship), a skin for Flashpoint: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

const CORE_AT := Vector3(0, 0.42, 0.0)

var _heart: Node3D  ## The open core (third form), in the middle of the chest.
## Ring shields round the core, one inside the other. Each turns round its own Y axis.
var _ring_a: Node3D
var _ring_b: Node3D
var _ring_c: Node3D
var _cover: Node3D  ## The taped chest cover (first form) and its broken half (second). Hinged at the top: rotation.x opens it (negative).
var _beacon: Node3D  ## The one warning light, on top of the pack. rotation.y turns its reflector.
var _plates_l: Node3D  ## The suit's left side, cracked off and floating (third form): move it outward.
var _plates_r: Node3D  ## The right side.
var _turned := 0.0  ## How far the rings have come round.


func _build() -> void:
	super()
	_heart = pivot(CORE_AT, torso)
	_ring_a = pivot(CORE_AT, torso)
	_ring_b = pivot(CORE_AT, torso)
	_ring_c = pivot(CORE_AT, torso)
	_cover = pivot(Vector3(0, 0.66, 0.26), torso)
	_beacon = pivot(Vector3(0, 1.02, -0.30), torso)
	_plates_l = pivot(Vector3(0.30, 0.62, 0), torso)
	_plates_r = pivot(Vector3(-0.30, 0.62, 0), torso)
	acts_recall = true
	death_style = "crumple"
	foot_lift = 0.075
	lean = 0.06


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := 1.0 - ease01(3.0 * maxf(spell, maxf(attack_kick, windup_blend)))
	var run := minf(stride_scale, 1.0)
	var drift := sin(time * 2.4)
	var phase := flourish_t()
	var first := sin(PI * smoothstep(0.09, 0.35, phase))
	var second := sin(PI * smoothstep(0.48, 0.74, phase))
	var tap := (first + second) * flourish()
	var kick := sin(PI * smoothstep(0.23, 0.48, phase)) * flourish()
	var jolt := pow(maxf(0.0, sin(time * 4.4)), 10.0) * sin(time * 44.0) if form == 2 else 0.0
	# Rebuild every pivot even when its mesh is absent in this form.
	_beacon.rotation = Vector3(0, time * 2.4 + 2.0 * kick, 0.36 * kick)
	_beacon.scale = Vector3.ONE * (1.0 + 0.42 * kick)
	_cover.rotation.x = -0.39 * kick - 0.14 * absf(jolt)
	_turned = time * 1.7
	var out := (0.08 + 0.047 * drift + 0.08 * spell) if form == 3 else 0.0
	_plates_l.position.x = 0.30 + out
	_plates_r.position.x = -0.30 - out
	_heart.scale = Vector3.ONE * (1.0 + 0.06 * sin(time * 5.0) + 0.21 * kick)
	_shell(_turned, 1.0 + 0.31 * run + 0.39 * spell, 1.0)
	match form:
		1:
			# Cross the cuffs at different heights above the tape.
			_arm(arm_l, Vector3(-1.34 + 0.08 * step, -0.19, -0.36), calm)
			_arm(arm_r, Vector3(-1.02 - 0.09 * step, 0.18, 0.38), calm)
			torso.rotation.y += (0.19 + 0.14 * step) * calm
			head.rotation += Vector3(-0.13, -0.22, 0.09 * drift) * calm
		2:
			_arm(arm_l, Vector3(-1.09 + 0.14 * jolt, -0.14, -0.32), calm)
			_arm(arm_r, Vector3(-0.28 + 0.64 * step, 0, -0.55 - 0.24 * jolt), calm)
			torso.rotation += Vector3(0.19 + 0.17 * jolt, -0.29, -0.16 + 0.11 * jolt) * calm
			head.rotation += Vector3(0.19, 0.42 + 0.29 * jolt, -0.26) * calm
		3:
			hips.position.y = lerpf(hips.position.y, 1.08 + 0.09 * drift, calm)
			hips.rotation.z += 0.11 * sin(time * 1.8) * calm
			_arm(leg_l, Vector3(0.13 + 0.41 * run, 0, 0.18), calm)
			_arm(leg_r, Vector3(-0.32 + 0.58 * run, 0, -0.19), calm)
			_arm(arm_l, Vector3(-0.28 + 0.67 * run, 0, 0.91 + 0.19 * drift), calm)
			_arm(arm_r, Vector3(-0.34 + 0.63 * run, 0, -0.94 + 0.19 * drift), calm)
			torso.rotation.x += (0.28 * run - 0.12) * calm
			head.rotation.z += 0.17 * drift * calm
	_arm(arm_r, Vector3(-1.71 + 0.62 * tap, 0.11, 0.12 + 0.26 * tap), flourish())
	head.rotation.x += 0.37 * flourish()
	head.rotation.z -= 0.31 * second * flourish()


func _shell(t: float, wobble: float, size: float) -> void:
	_ring_a.rotation = Vector3(0.76 * sin(t) * wobble, 1.3 * t, 0.29)
	_ring_b.rotation = Vector3(-0.54, -0.9 * t, 0.71 * cos(t) * wobble)
	_ring_c.rotation = Vector3(0.36 * cos(t) * wobble, 0.6 * t, -0.57 * sin(t) * wobble)
	for ring: Node3D in [_ring_a, _ring_b, _ring_c]:
		ring.scale = Vector3.ONE * size


func _recall_pose(w: float) -> void:
	if fx != null:
		fx.visible = w < 0.95 or recall_left > 1.5
	if not props.has("board"):
		return
	var board: Node3D = props["board"]
	var rings: Node3D = props["rings"]
	board.visible = false
	rings.visible = false
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var check := 0.0
	for i in 3:
		var start := 0.31 + 0.38 * i
		check += sin(PI * smoothstep(start, start + 0.32, t))
	var toss := smoothstep(1.46, 2.01, t)
	var reach := smoothstep(1.69, 2.29, t)
	var pull := smoothstep(2.38, 2.93, t)
	var brace := smoothstep(2.94, 3.35, t)
	var sink := 1.0 - smoothstep(0.38, 0.85, left)
	var launch := pow(1.0 - smoothstep(0.0, 0.39, left), 2.0)
	var lift := -0.14 * sink + 1.04 * launch
	var lock_time := minf(t, 4.44)
	hips.position = hips.position.lerp(Vector3(0, 0.83 + 0.16 * reach - 0.15 * pull + lift, 0), w)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, w)
	torso.rotation = torso.rotation.lerp(Vector3(0.13 * check - 0.18 * reach + 0.41 * pull - 0.28 * brace, 0.25 * (1.0 - reach) + 0.27 * toss * (1.0 - reach), 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.29 + 0.12 * check - 0.83 * reach + 0.84 * pull - 0.44 * brace, 0.09 + 0.68 * toss * (1.0 - reach), 0), w)
	for side: float in [-1.0, 1.0]:
		var arm := arm_r if side < 0 else arm_l
		var pen := Vector3(-1.66 + 0.4 * check, 0.26, 0.21 + 0.53 * check)
		var hold := Vector3(-1.22 - 0.57 * toss, -0.14, -0.16 + 1.48 * toss)
		var lever := Vector3(-2.74 + 2.29 * pull, 0, -side * 0.3)
		var close := Vector3(-1.17 + side * 0.14, -side * 0.17, -side * 0.34)
		_arm(arm, (pen if side < 0 else hold).lerp(lever, reach).lerp(close, brace), w)
		_arm(leg_r if side < 0 else leg_l, Vector3(side * 0.16 * pull, 0, side * 0.11), w)
	board.visible = toss < 1.0
	board.position = Vector3(0.24 + 0.69 * toss, 1.27 + 0.43 * sin(PI * toss) - 0.34 * toss - 0.046 * check, 0.52 - 0.26 * toss)
	board.rotation = Vector3(-0.49 + TAU * toss, 0.24, 0.09 + 0.2 * check - 3.8 * toss)
	board.scale = Vector3.ONE * maxf(0.001, 1.56 * w * (1.0 - toss * toss))
	rings.visible = t > 2.91
	# Continue from the idle phase. Only stop the clock once the core locks.
	var brake := (t - lock_time) * w
	_shell(_turned - 1.7 * brake, 1.0, 1.0 - 0.999 * brace * w)
	_beacon.rotation.y -= 2.4 * brake
	_heart.scale = Vector3.ONE * (1.0 + 0.09 * sin(lock_time * 5.0))
	_plates_l.position.x = lerpf(_plates_l.position.x, 0.3, brace * w)
	_plates_r.position.x = -_plates_l.position.x
	for i in 3:
		var ring: Node3D = props[["rings/a", "rings/b", "rings/c"][i]]
		var at := 2.91 + 0.43 * i
		var slide := smoothstep(at, at + 0.56, t)
		var catch := sin(PI * smoothstep(at + 0.38, at + 0.65, t))
		ring.position = Vector3(0, lerpf(2.23, 0.42 + i * 0.59, slide) - 0.09 * catch + lift, 0)
		ring.rotation = Vector3(0.34 * (1.0 - slide), (i + 1) * 1.8 * slide + 0.3 * catch, 0)
		ring.scale = Vector3.ONE * maxf(0.001, w * smoothstep(at, at + 0.16, t) * (1.0 - 0.15 * catch))


func _death_extra(d: float) -> void:
	var wait := smoothstep(0.0, 0.13, d)
	var fold := smoothstep(0.24, 0.51, d)
	var side := smoothstep(0.41, 0.73, d)
	var bounce := sin(PI * smoothstep(0.71, 0.83, d))
	hips.position = Vector3(-0.37 * side, 0.82 - 0.43 * side + 0.06 * bounce, 0)
	hips.rotation = Vector3(0, 0, -1.53 * side)
	if form == 3:
		var start := time - d * DEATH_TIME
		var hover := 1.0 - ease01(d * DEATH_TIME / 0.15)
		hips.position.y = lerpf(hips.position.y, 1.08 + 0.09 * sin(start * 2.4), hover)
		hips.rotation.z += 0.11 * sin(start * 1.8) * hover
	torso.rotation = Vector3(0.86 * fold, 0, 0.13 * fold)
	head.rotation = Vector3(-0.16 * wait + 0.72 * fold, 0, 0.16 * wait)
	leg_l.rotation = Vector3(-0.88 * fold, 0, 0.09 * fold)
	leg_r.rotation = Vector3(-0.42 * fold, 0, -0.11 * fold)
	arm_r.rotation = Vector3(-1.01 - 1.96 * wait + 2.22 * fold, 0, -0.54 + 1.12 * fold)
	arm_l.rotation = Vector3(-1.04, -0.24, -0.41)
	_shell(4.0 * fold, 0.42, 1.0 - 0.999 * fold)
	_heart.scale = Vector3.ONE * (1.0 - 0.999 * fold)
	_beacon.scale = _heart.scale
	_beacon.rotation = Vector3.ZERO
	_plates_l.position.x = 0.3
	_plates_r.position.x = -0.3
	_cover.rotation.x = 0.0
	if not props.has("rings"):
		return
	var rings: Node3D = props["rings"]
	rings.visible = d > 0.35
	for i in 3:
		var ring: Node3D = props[["rings/a", "rings/b", "rings/c"][i]]
		var at := 0.35 + 0.093 * i
		var fall := clampf((d - at) / 0.19, 0.0, 1.0)
		var spin := smoothstep(at + 0.16, at + 0.45, d)
		var tilt := 0.73 * (1.0 - spin)
		var angle := 3.5 * i + spin * 12.1
		var radius := 0.55 + i * 0.1
		var spread := Vector3(cos(2.1 * i), 0, sin(2.1 * i)) * 0.36 * spin
		ring.position = spread + Vector3(0, lerpf(1.48, 0.115 + 0.011 * i + radius * sin(tilt), fall * fall), 0)
		ring.rotation = Vector3(tilt, angle, 0)
		ring.scale = Vector3.ONE * maxf(0.001, smoothstep(at, at + 0.07, d))


func on_revive() -> void:
	super()
	if fx != null:
		fx.visible = true
	if props.has("rings"):
		props["rings"].visible = false
		props["board"].visible = false
