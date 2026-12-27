extends "res://entities/models/breach.gd"
## Titan Unchained (Flagship), a skin for Breach: pivots of its own. The mesh
## hangs on them (tools/voyager_meshes/skins/breach_titan_unchained.py).
## Every form uses all of them.

## The broken chain on each wrist: three joints, each a child of the last, hanging
## down -Y from the cuff at rest. Links on them in every form. Form 1: iron that
## hangs and drags. Form 2: hot and floating. Form 3: gold.
var _chain_l: Node3D
var _chain_l2: Node3D
var _chain_l3: Node3D
var _chain_r: Node3D
var _chain_r2: Node3D
var _chain_r3: Node3D
## The cuff on each wrist (every form). rotation.y turns it round the arm; the
## gap in it is on the outside in forms 1 and 2.
var _cuff_l: Node3D
var _cuff_r: Node3D
## The two ends off the neck collar. Form 1: down his chest. Form 2: up behind
## the shoulders. Form 3: one long gold chain that floats behind his back.
var _chain_neck: Node3D
## What stands on each shoulder: rough rock, then crags, then a mountain peak.
var _peak_l: Node3D
var _peak_r: Node3D
var _beard: Node3D  ## The carved beard under the helmet (every form).


func _build() -> void:
	super()
	_cuff_l = pivot(Vector3(0, -0.462, 0), arm_l)
	_cuff_r = pivot(Vector3(0, -0.462, 0), arm_r)
	_chain_l = pivot(Vector3(0.13, -0.47, -0.03), arm_l)
	_chain_l2 = pivot(Vector3(0, -0.14, 0), _chain_l)
	_chain_l3 = pivot(Vector3(0, -0.14, 0), _chain_l2)
	_chain_r = pivot(Vector3(-0.13, -0.47, -0.03), arm_r)
	_chain_r2 = pivot(Vector3(0, -0.14, 0), _chain_r)
	_chain_r3 = pivot(Vector3(0, -0.14, 0), _chain_r2)
	_chain_neck = pivot(Vector3(0, 0.72, 0), torso)
	_peak_l = pivot(Vector3(0.45, 0.80, 0), torso)
	_peak_r = pivot(Vector3(-0.45, 0.80, 0), torso)
	_beard = pivot(Vector3(0, -0.11, 0.10), head)
	acts_recall = true
	death_style = "kneel"
	stride = 0.52
	foot_lift = 0.115
	step_scale = 1.06
	motion_style({
		"breath_rate": 1.74, "breath": 1.5, "sway_rate": 0.87, "sway": 0.82,
		"fidget": "hunch", "fidget_every": 11.0, "fidget_len": 2.0, "bounce": 0.65,
		"hip_roll": 0.88, "swagger": 0.66, "nod": 0.53, "crouch": 0.31, "tilt": 0.81,
		"atk_lean": 0.9, "atk_twist": -0.7, "atk_recoil": 0.2, "atk_follow": 2.2,
		"cast_snap": 1.8, "cast_accent": "twist", "cast_amp": 0.45,
	})


func _fist(arm: Node3D, at: Vector3, w: float) -> void:
	var offset := at - arm.position
	arm.quaternion = arm.quaternion.slerp(Quaternion(Vector3.DOWN, offset.normalized()), w)
	arm.scale.y = lerpf(arm.scale.y, clampf(offset.length() / 0.62, 0.72, 1.13), w)


func _links(drop: float, wrap: float, strain: float) -> void:
	var drift := sin(time * 1.83) * (1.0 - drop)
	var float_w := (0.0 if form == 1 else 1.0 if form == 2 else 0.64) * (1.0 - drop)
	for i in 2:
		var q := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var root := _chain_l if i == 0 else _chain_r
		var mid := _chain_l2 if i == 0 else _chain_r2
		var end := _chain_l3 if i == 0 else _chain_r3
		var lag := q * move_blend * sin(gait_phase - 1.14)
		var swing := 0.21 + 0.97 * float_w + 0.27 * drift * float_w + 0.54 * strain
		var hang := Basis.from_euler(Vector3(0.59 * lag + 0.13 * drift, 0, q * (swing + 0.42 * lag)))
		var parent := hips.basis * torso.basis * arm.basis
		root.basis = parent.orthonormalized().inverse() * hang
		root.quaternion = root.quaternion.slerp(Quaternion(Vector3.BACK, 1.61 * q), wrap)
		mid.rotation = Vector3(0.31 * lag, 0, q * (0.77 * float_w + 0.21 * drift + 1.19 * wrap))
		end.rotation = Vector3(0.22 * lag, 0, q * (0.61 * float_w - 0.23 * drift + 1.27 * wrap))
	_chain_neck.rotation = Vector3(0.1 * drift - 0.26 * move_blend, 0, 0.13 * drift)
	_beard.rotation.x = 0.07 * drift - 0.12 * absf(sin(gait_phase)) * move_blend


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var live := 1.0 - ease01(death_t / 0.32) if dying else 1.0
	var free := live * (1.0 - attack_kick) * (1.0 - windup_blend) * (1.0 - spell)
	var bound := 1.0 if form == 1 else 0.39 if form == 2 else 0.0
	var breath := sin(time * 1.63)
	var t := flourish_t()
	var f := flourish() * live
	var strain := (ease01((t - 0.14) / 0.47) - ease01((t - 0.67) / 0.15)) * f
	var exhale := sin(PI * ease01((t - 0.65) / 0.35)) * f
	var stamp := pow(absf(sin(gait_phase)), 8.0) * move_blend
	var walk := cos(gait_phase) * move_blend
	arm_l.scale = Vector3.ONE
	arm_r.scale = Vector3.ONE
	_ram.scale = Vector3.ONE
	var arch := 0.45 * bound - 0.17 + 0.22 * exhale - 0.27 * strain
	torso.rotation.x += free * (arch + 0.07 * breath * bound + 0.13 * stamp)
	torso.rotation.z += 0.12 * walk * free
	head.rotation.x += (0.19 * bound - 0.09 - 0.32 * strain + 0.18 * exhale) * free
	_peak_l.rotation.z = -0.1 * walk - 0.18 * strain
	_peak_r.rotation.z = -0.1 * walk + 0.18 * strain
	if form == 1:
		leg_r.position.y *= 1.0 - 0.9 * free
		leg_r.rotation.x += 0.16 * maxf(0.0, -leg_r.rotation.x) * free
	elif form == 3:
		hips.position.y -= 0.034 * stamp * free
		_peak_l.rotation.z -= 0.15 * stamp
		_peak_r.rotation.z += 0.15 * stamp
	var close := lerpf(bound, 1.0, f)
	var span := 0.56 - 0.448 * close + 0.79 * strain
	var level := 0.04 + 0.37 * close + 0.23 * strain - 0.16 * exhale
	var reach := 0.12 + 0.38 * close - 0.16 * strain
	_fist(arm_l, Vector3(span, level, reach + 0.25 * walk * (1.0 - close)), free)
	_fist(arm_r, Vector3(-span, level, reach - 0.25 * walk * (1.0 - close)), free)
	_cuff_l.rotation.y = 0.81 * strain - 0.21 * close
	_cuff_r.rotation.y = -_cuff_l.rotation.y
	_ram.scale *= 1.0 - 0.58 * close * free
	_links(0.0, 0.0, strain)


func _recall_pose(w: float) -> void:
	var chains: Node3D = props["chains"]
	chains.visible = w > 0.0
	if w <= 0.0:
		return
	var t := recall_t
	var descend := ease01(t / 0.72)
	var grip := ease01((t - 0.61) / 0.56)
	var wrap := ease01((t - 1.09) / 0.52)
	var test := sin(PI * ease01((t - 1.59) / 0.61))
	var first := sin(PI * ease01((t - 2.26) / 0.88))
	var second := sin(PI * ease01((t - 3.31) / 0.96))
	var effort := 0.21 * test + 0.81 * first + second
	var end := maxf(0.0, 1.5 - recall_left)
	var exit_w := ease01(end / 1.5)
	var haul := ease01(end / 0.26)
	var hand := sin(TAU * end * 1.47) * haul
	var sway := sin(t * 3.45) * wrap
	var height := 0.32 * first + 0.43 * second + 0.072 * wrap + 1.85 * exit_w
	hips.position += Vector3(0.096 * hand, height, 0.053 * sway) * w
	hips.rotation.z += 0.109 * hand * w
	torso.rotation = torso.rotation.lerp(Vector3(0.15 - 0.35 * grip + 0.36 * effort, -0.16 * hand, 0.037 * sway), w)
	head.rotation = head.rotation.lerp(Vector3(-0.66 * descend + 0.28 * effort, 0.32 * sin(t * 3.2) * (1.0 - grip), 0), w)
	leg_l.rotation.x += (-0.53 * effort - 0.33 * hand - 0.29 * haul) * w
	leg_r.rotation.x += (0.23 * effort + 0.33 * hand - 0.25 * haul) * w
	_ram.scale = _ram.scale.lerp(Vector3.ONE * 0.002, w * descend)
	_cuff_l.rotation.y += 2.87 * wrap * w
	_cuff_r.rotation.y -= 2.87 * wrap * w
	chains.scale = Vector3.ONE
	for i in 2:
		var q := 1.0 if i == 0 else -1.0
		var arm := arm_l if i == 0 else arm_r
		var rope: Node3D = props["chains/l"] if i == 0 else props["chains/r"]
		var y := 0.96 - 0.42 * effort + 0.075 * sway - 0.17 * haul + q * 0.31 * hand
		_fist(arm, Vector3(q * (0.33 + 0.069 * test), y, 0.46), w * grip)
		var palm := hips.transform * torso.transform * arm.transform * Vector3(0, -0.593, 0)
		var tip := Vector3(q * (0.35 + 0.06 * sin(t * 5.0)), 3.06 - 1.43 * descend, 0.44)
		tip = tip.lerp(palm, grip)
		# The terminal band is 1.0406 m below its pivot. Keep it on the
		# moving fist while the length paid out above changes.
		var top := Vector3(q * 0.36, 2.75 + 1.35 * (1.0 - descend) + 1.64 * exit_w, 0.43)
		var cord := tip - top
		rope.position = top
		rope.basis = Basis(Quaternion(Vector3.DOWN, cord.normalized())) * Basis(Vector3.UP, q * wrap * PI)
		rope.scale = Vector3(1.27, cord.length() / 1.0406, 1.27) * maxf(0.001, w)
	_links(0.0, wrap * w, effort * w)


func _death_extra(d: float) -> void:
	var knee := ease01((d - 0.055) / 0.38)
	var close := ease01((d - 0.26) / 0.34)
	var lock := ease01((d - 0.55) / 0.12)
	var bow := ease01((d - 0.56) / 0.23)
	var release := ease01((d - 0.76) / 0.21)
	rotation.x = 0.0
	position.y = 0.0
	hips.position.y += hip_height * 0.45 * ease01(d / 0.4)
	hips.position = hips.position.lerp(Vector3(-0.07, 0.455, -0.14), knee)
	hips.rotation = Vector3(0, 0.18 * knee, -0.076 * knee)
	leg_l.rotation = Vector3(-1.18 * knee, 0.38 * knee, 0)
	leg_r.rotation = Vector3(1.21 * knee, 0, 0)
	torso.rotation = Vector3(0.12 + 0.21 * knee + 0.28 * bow, 0, 0)
	head.rotation = Vector3(0.16 * knee + 0.69 * bow, 0, 0)
	_peak_l.rotation.z = -0.19 * knee
	_peak_r.rotation.z = 0.19 * knee
	var span := 0.59 - 0.48 * close
	var at := Vector3(span, 0.07 + 0.29 * close, 0.12 + 0.39 * close)
	_fist(arm_l, at, ease01(d / 0.23))
	_fist(arm_r, Vector3(-span, at.y, at.z), ease01(d / 0.23))
	_ram.scale = Vector3.ONE * (1.0 - 0.998 * knee)
	_cuff_l.rotation.y = -1.59 * lock
	_cuff_r.rotation.y = 1.59 * lock
	_cuff_l.scale = Vector3.ONE * (1.0 + 0.21 * sin(PI * lock))
	_cuff_r.scale = _cuff_l.scale
	_links(release, 0.0, close * (1.0 - release))
	_chain_l3.rotation.x += 0.51 * sin(PI * release)
	_chain_r3.rotation.x -= 0.51 * sin(PI * release)
	_apron.rotation = Vector3(-0.29 * knee, 0, 0)
	_tags.rotation = Vector3(-0.23 * knee, 0, 0.25 * release)
	_tow.rotation = Vector3(0.18 * knee, 0, -0.43 * release)


func on_revive() -> void:
	super()
	props["chains"].visible = false
	_ram.scale = Vector3.ONE
	_cuff_l.scale = Vector3.ONE
	_cuff_r.scale = Vector3.ONE
