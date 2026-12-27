extends "res://entities/models/knell.gd"
## Thousand Lanterns, a skin for Knell in three forms: One Lantern, The River,
## All Of Them. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/knell_thousand_lanterns.py) and rest at zero turn
## unless the line says otherwise. The first small lantern, on her left
## shoulder in every form, is Knell's own `_lantern`; the bell is `_bell`.

var _fan: Node3D  ## Form 3: the tail of lanterns behind her shoulders. Scale it to open it, turn x to lay it back. Empty in forms 1 and 2.
var _ribs: Array[Node3D] = []  ## Form 3: its five ribs, from her left (0) over the middle (2) to her right (4). Each rests with its own z turn and grows along +Y: turn z to spread or fold.
var _lights: Array[Node3D] = []  ## Hanging lanterns in three groups, left (0), right (1) and back (2): turn x and z to swing, scale to let them go out. Form 1: a small paper charm at each hip. Form 2: the lanterns that float on her hem. Form 3: the rows of lanterns on her robe.
var _robe_l: Node3D  ## The left side of the over-robe (every form): turn z to lift it (positive), x to swing.
var _robe_l_low: Node3D  ## Its lower half.
var _robe_r: Node3D  ## The right side: turn z to lift it (negative), x to swing.
var _robe_r_low: Node3D  ## Its lower half.
var _robe_back: Node3D  ## The back of the over-robe (the traveling cloak in form 1): turn x to lift it (positive), z to swing.
var _robe_back_low: Node3D  ## Its lower half.
var _ribbon: Node3D  ## The ribbons of her hat, from the back of its brim (a hat in forms 1 and 2, a gold hair-pin crown on the hood in form 3): turn x and z.

const RIB_AT := [68.0, 34.0, 0.0, -34.0, -68.0]


func _build() -> void:
	super()
	_fan = pivot(Vector3(0, 0.40, -0.23), torso)
	for i in 5:
		var r := pivot(Vector3.ZERO, _fan)
		r.rotation.z = deg_to_rad(-RIB_AT[i])
		_ribs.append(r)
	_robe_l = pivot(Vector3(0.18, 0.11, 0), hips)
	_robe_l_low = pivot(Vector3(0.10, -0.42, 0), _robe_l)
	_robe_r = pivot(Vector3(-0.18, 0.11, 0), hips)
	_robe_r_low = pivot(Vector3(-0.10, -0.42, 0), _robe_r)
	_robe_back = pivot(Vector3(0, 0.11, -0.15), hips)
	_robe_back_low = pivot(Vector3(0, -0.42, -0.10), _robe_back)
	_lights.append(pivot(Vector3(0.20, 0.08, 0.02), hips))
	_lights.append(pivot(Vector3(-0.20, 0.08, 0.02), hips))
	_lights.append(pivot(Vector3(0, 0.08, -0.17), hips))
	_ribbon = pivot(Vector3(0, 0.27, -0.16), head)
	acts_recall = true
	stride = 0.48
	arm_swing = 0.26
	motion_style({
		"breath_rate": 1.34, "breath": 0.83, "sway_rate": 0.72, "sway": 0.7,
		"fidget": "nod", "fidget_every": 9.6, "fidget_len": 3.2,
		"bounce": 0.0, "hip_roll": 0.0, "swagger": 0.55, "nod": 0.0, "tilt": 0.0,
		"atk_lean": 0.0, "atk_twist": 0.0, "atk_recoil": 0.0, "atk_follow": 3.0,
		"cast_snap": 2.2, "cast_accent": "dip", "cast_amp": 0.0,
	})


const HOOK := Vector3(0.235, 0.974, -0.02)


func _pose(delta: float) -> void:
	if time > 0.0 and not dying:
		hips.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	_lantern.scale = Vector3.ONE
	_lantern.position = HOOK - Vector3.UP * 0.274
	if dying:
		return
	var walk := minf(stride_scale, 1.0)
	var tired := 1.0 if form == 1 else 0.0
	var river := 1.0 if form == 2 else 0.0
	var royal := 1.0 if form == 3 else 0.0
	var breath := sin(time * 1.34)
	var eddy := sin(time * 1.15) * river
	var lag := gait_wave(-0.68)
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	var action := maxf(maxf(windup_blend, attack_kick), maxf(cast, _ring_w))
	var weight := 0.0 if stunned else 1.0 - smoothstep(0.0, 0.32, action)
	var u := flourish_t()
	var show := ease01(4.0 * flourish()) * (1.0 - _ring_w)
	var gather := show * smoothstep(0.0, 0.27, u) * (1.0 - smoothstep(0.74, 1.0, u))
	var cup := show * smoothstep(0.17, 0.39, u) * (1.0 - smoothstep(0.62, 0.84, u))
	# The ferrule plants before the left boot. The next two steps pass it.
	var plant := pow(maxf(0.0, cos(gait_phase + 0.88)), 4.0) * walk
	var lift := pow(maxf(0.0, -cos(gait_phase)), 3.0) * walk
	var lean_on := tired * (1.0 - 0.60 * walk) * (1.0 - gather)
	var pitch := 0.21 * lean_on + 0.033 * breath - 0.07 * royal + 0.09 * walk
	var sway := 0.13 * eddy + 0.07 * lag + 0.14 * lean_on
	torso.rotation = torso.rotation.lerp(Vector3(pitch + 0.055 * plant, -0.16 * lag + 0.15 * cup, sway - 0.08 * cup), weight)
	head.rotation = head.rotation.lerp(Vector3(0.19 * lean_on + 0.24 * cup - 0.07 * royal, 0.23 * sin(time * 0.62) * (1.0 - gather) + 0.39 * gather, -0.55 * sway - 0.12 * cup), weight)
	_arm(arm_r, Vector3(-0.63 - 0.40 * lift + 0.19 * plant - 0.20 * lean_on, 0, -0.48 - 0.14 * royal), weight)
	var sleeve := Vector3(-0.31 + 0.26 * lag - 0.23 * royal, 0.12 * eddy, 0.26 + 0.29 * royal + 0.17 * eddy)
	_arm(arm_l, sleeve.lerp(Vector3(-1.84 + 0.24 * cup, -0.13 * cup, 0.28 - 0.24 * cup), gather), weight)
	hand_l.rotation.z += 0.86 * gather * weight
	if weight > 0.0:
		var pendulum := (0.06 * breath - 0.28 * gait_wave(-1.05) + 0.13 * plant) * (1.0 - 0.78 * royal)
		var chime := _chime.lerp(Vector3(pendulum, 0.08 * lag, -0.45 * pendulum), weight)
		_hold(_shaft.get_euler(), chime.x, chime.y, chime.z, lerpf(_base_y, 0.065 * lift, weight), 1.0 - weight, 1.0)
	# Swing around the top loop, then carry the light forward in the left palm.
	_lantern.rotation += Vector3(0.21 * lag - 0.12 * tired * sin(time * 2.3), 0, 0.14 * sin(time * 1.7) + 0.16 * lag) * weight
	_lantern.position = _lantern.position.lerp(HOOK - _lantern.basis.y * 0.274, weight)
	_lantern.position = _lantern.position.lerp(Vector3(0.19, 0.65 + 0.022 * breath, 0.56), cup * weight)
	_silk(walk, breath, river, maxf(attack_kick, maxf(_ring_w, cast)), cup)


func _silk(walk: float, breath: float, river: float, stir: float, cup: float) -> void:
	var front := gait_wave(-0.51)
	var wake := gait_wave(-1.34)
	var drift := river * sin(time * 1.15 - 0.68)
	var open := 0.91 + 0.12 * breath + 0.13 * cup + 0.09 * stir
	_fan.rotation = Vector3(-0.23 - 0.19 * walk - 0.27 * stir, 0, 0.064 * wake)
	_fan.scale = Vector3.ONE * open
	for i in 5:
		var wave := 0.0 if dying else sin(time * 1.34 - 0.27 * i)
		_ribs[i].position = Vector3.ZERO
		_ribs[i].scale = Vector3.ONE
		_ribs[i].rotation = Vector3(0.08 * gait_wave(-0.4 * i), 0, deg_to_rad(-RIB_AT[i]) * (0.90 + 0.19 * wave - 0.14 * walk + 0.08 * stir))
	_robe_l.rotation = Vector3(0.13 * walk + 0.19 * front + 0.06 * drift, 0, 0.07 + 0.07 * drift + 0.08 * stir)
	_robe_r.rotation = Vector3(0.13 * walk - 0.19 * front - 0.06 * drift, 0, -0.07 + 0.07 * drift - 0.08 * stir)
	_robe_back.rotation = Vector3(0.08 + 0.25 * walk + 0.06 * breath + 0.17 * stir, 0, 0.12 * wake + 0.09 * drift)
	_robe_l_low.rotation = Vector3(0.14 * wake, 0, 0.07 * breath + 0.06 * drift)
	_robe_r_low.rotation = Vector3(-0.14 * wake, 0, -0.07 * breath + 0.06 * drift)
	_robe_back_low.rotation = Vector3(0.15 * walk + 0.06 * breath, 0, 0.12 * gait_wave(-1.87))
	_ribbon.rotation = Vector3(0.31 * walk + 0.13 * breath + 0.28 * stir, 0, 0.17 * wake + 0.16 * drift)
	_follow_hem(0.0)


func _follow_hem(down: float) -> void:
	_robe_l.rotation.z += 0.43 * down
	_robe_r.rotation.z -= 0.43 * down
	_robe_back.rotation.x += 0.54 * down
	_robe_l_low.rotation.z += 0.36 * down
	_robe_r_low.rotation.z -= 0.36 * down
	_robe_back_low.rotation.x += 0.37 * down
	for i in 3:
		var panel := _robe_l if i == 0 else (_robe_r if i == 1 else _robe_back)
		var low := _robe_l_low if i == 0 else (_robe_r_low if i == 1 else _robe_back_low)
		_lights[i].rotation = panel.rotation + 0.37 * low.rotation
		_lights[i].scale = Vector3.ONE
		_lights[i].position = Vector3(0.20, 0.08, 0.02) if i == 0 else (Vector3(-0.20, 0.08, 0.02) if i == 1 else Vector3(0, 0.08, -0.17))


func _recall_pose(w: float) -> void:
	if not props.has("river"):
		return
	var river: Node3D = props["river"]
	river.visible = w > 0.0
	if fx != null:
		fx.visible = w < 0.99 or recall_t < 0.71
	if w <= 0.0:
		return
	var t := recall_t
	var unfold := smoothstep(0.0, 0.72, t)
	var take := smoothstep(0.08, 0.78, t)
	var lower := smoothstep(0.82, 1.97, t)
	var push := smoothstep(2.04, 2.75, t)
	var follow := 1.0 - smoothstep(1.60, 3.0, recall_left)
	var down := smoothstep(0.52, 1.78, t) * (1.0 - smoothstep(2.91, 3.77, t))
	var sail := 1.0 - smoothstep(0.33, 1.50, recall_left)
	var last := smoothstep(0.02, 0.38, recall_left)
	var step_out := sin(2.0 * PI * follow)
	var step_up := sin(PI * follow)
	var present := take * (1.0 - smoothstep(2.59, 3.30, t))
	var flow := 0.02 * sin(3.1 * t)
	# Reach low with an open palm. The staff stays planted until she steps off.
	hips.position.y = lerpf(hips.position.y, 1.0 - 0.49 * down + 0.046 * step_up, w)
	hips.position.z += w * (0.08 * down + 0.64 * follow + 0.14 * sail)
	hips.position.x += w * (-0.10 * follow + 0.48 * sail)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.78 * down - 0.43 * step_out, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.77 * down + 0.43 * step_out, w)
	leg_l.position.y += 0.10 * maxf(step_out, 0.0) * w
	leg_r.position.y += 0.10 * maxf(-step_out, 0.0) * w
	torso.rotation = torso.rotation.lerp(Vector3(0.13 + 0.79 * down + flow, -0.17 * down + 0.51 * follow, -0.17 * down), w)
	head.rotation = head.rotation.lerp(Vector3(0.34 - 0.43 * down - 0.37 * follow, 0.21 * take + 0.32 * push, -0.10 * present), w)
	_arm(arm_l, Vector3(-0.54 - 1.14 * present + 0.24 * lower, -0.22 * present + 0.14 * push, 0.33 + 0.42 * follow), w)
	_arm(arm_r, Vector3(-0.60 - 1.32 * down - 0.28 * step_up, 0, -0.54), w)
	hand_l.rotation.z = lerpf(hand_l.rotation.z, 0.90 * present, w)
	_follow_hem(w * down)
	_fan.rotation.x -= w * (1.03 * down + 0.16 * follow)
	_ribbon.rotation.x -= 0.65 * down * w
	var chime := _chime.lerp(Vector3(0.20 * step_out + flow, -0.10 * down, 0.11 * step_out), w)
	_hold(Vector3(-0.12 * down, CROOK_YAW, 0.09 * down), chime.x, chime.y, chime.z, 0.13 * step_up * w, w, 1.0)
	var size := 1.0 - 0.999 * sail * w
	hips.position.y *= size
	hips.scale = Vector3.ONE * size
	# Trade the shoulder light for the raft as her hand moves out over the bend.
	var pass_light := smoothstep(0.66, 0.90, t)
	_lantern.position = _lantern.position.lerp(Vector3(0.23, 0.65, 0.55), take * w * (1.0 - pass_light))
	_lantern.scale = Vector3.ONE * maxf(0.001, 1.0 - pass_light * w)
	river.position = Vector3(0, 0, 0.35)
	river.scale = Vector3(maxf(0.001, unfold * w), 1.0, maxf(0.001, unfold * w))
	var boat: Node3D = props["river/l1"]
	var near := Vector3(0.20, 1.24, 0.28).lerp(Vector3(0.14, 0.03, 0.34), lower)
	boat.position = near + Vector3(0.21 * push + 0.11 * follow, 0.009 * sin(t * 4.0), 0.16 * push - 0.06 * follow)
	boat.rotation = Vector3(flow, 0.2 + 0.92 * push, flow)
	boat.scale = Vector3.ONE * maxf(0.001, pass_light * (1.0 - sail) * w)
	var far: Node3D = props["river/l2"]
	far.position = Vector3(0.50 + 0.22 * push + 0.05 * follow, 0.03 + 0.008 * sin(4.0 * t - 1.2), 0.36 - 0.09 * push)
	far.scale = Vector3.ONE * maxf(0.001, 0.84 * w * smoothstep(0.34, 0.96, t) * smoothstep(0.58, 1.44, recall_left))
	var team: Node3D = props["river/l3"]
	team.position = Vector3(-0.43 + 0.16 * push + 0.47 * sail, 0.03 + 0.01 * sin(t * 3.4), 0.54 + 0.09 * push - 0.14 * sail)
	team.scale = Vector3.ONE * maxf(0.001, last * w)
	river.position.y = -0.06 * (1.0 - last)


func _death_extra(d: float) -> void:
	# Keep the ferrule under her hand. Follow the last lights up before bowing.
	transform = Transform3D.IDENTITY
	var settle := smoothstep(0.0, 0.19, d)
	var watch := smoothstep(0.0, 0.36, d) * (1.0 - smoothstep(0.47, 0.72, d))
	var sink := smoothstep(0.28, 0.72, d)
	var bow := smoothstep(0.56, 0.93, d)
	hips.position = Vector3(0.045 * watch, 1.0 - 0.51 * sink, 0.06 * sink)
	hips.scale = Vector3.ONE
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(1.13 * sink, 0, 0.06 * sink)
	leg_r.rotation = Vector3(1.16 * sink, 0, -0.06 * sink)
	torso.rotation = Vector3(-0.16 * watch + 0.91 * bow, 0.18 * watch, 0.11 * sink)
	head.rotation = Vector3(-0.59 * watch + 0.52 * bow, 0.35 * watch, -0.15 * watch)
	arm_l.rotation = Vector3(-0.56 - 1.54 * watch - 0.30 * bow, 0.17 * watch, 0.32 + 0.66 * watch)
	arm_r.rotation = Vector3(-0.63 - 0.45 * sink - 0.71 * bow, 0, -0.49)
	hand_l.rotation = Vector3(0, 0, 0.87 * watch)
	_lantern.rotation = Vector3(-0.73 * bow, 0, -0.10 * sink)
	_lantern.position = HOOK - _lantern.basis.y * 0.274
	_lantern.scale = Vector3.ONE
	if settle < 1.0:
		_blend_body(settle)
	_hold(Vector3(-0.13 * bow, CROOK_YAW, 0.12 * sink), 0.21 * sin(PI * sink), 0.05 * watch, -0.08 * watch, 0, 1.0, settle)
	robe.rotation.x = -0.91 * sink
	_silk(0, 0, 0, 0, 0)
	_follow_hem(sink)
	_ribbon.rotation.x = -0.74 * bow
	_fan.rotation.x -= 0.94 * bow
	for i in 3:
		var rise := smoothstep(0.04 + i * 0.09, 0.59 + i * 0.09, d)
		var side := 1.0 if i == 0 else (-1.0 if i == 1 else 0.0)
		_lights[i].position += Vector3(side * 0.44, 2.07, -0.27 + side * 0.13) * rise
		_lights[i].scale = Vector3.ONE * maxf(0.001, 1.0 - smoothstep(0.47, 1.0, rise))
	for i in 5:
		var rise := smoothstep(0.08 + 0.072 * i, 0.52 + 0.072 * i, d)
		_ribs[i].position = Vector3((2 - i) * 0.12, 1.32, -0.16) * rise
		_ribs[i].scale = Vector3.ONE * maxf(0.001, 1.0 - smoothstep(0.13, 1.0, rise))


func on_revive() -> void:
	# The interrupted cast captured on death no longer owns the new pose.
	_blend_start = -1.0
	_ring_w = 0.0
	_ring_time = 0.0
	super()
	hips.scale = Vector3.ONE
	_lantern.scale = Vector3.ONE
	if props.has("river"):
		props["river"].visible = false
	if fx != null:
		fx.visible = true
