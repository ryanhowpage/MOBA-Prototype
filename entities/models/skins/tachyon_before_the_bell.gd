extends "res://entities/models/tachyon.gd"
## Before The Bell, a skin for Tachyon: a race starter, a racer whose next second
## runs ahead of her, a figure made of finish lines.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## tails of the coat are on Tachyon's own _coat, the stopwatch hand on _dial,
## the whistle on _fob. The coat tails are empty in form 3.

var _flag: Node3D  ## Form 1: the checkered flag on its pole, held on her back. Leans on rotation.z.
var _flag_cloth: Node3D  ## Form 1: the cloth, at the top of the pole. Waves on rotation.y.
var _ahead: Node3D  ## Form 2: the ghost of the next second, one step in front of her. It is see-through.
var _tape_l: Array[Node3D] = []  ## Form 2 and 3: the left ribbon of finish tape, three joints from her waist down, each a child of the one before. Plus on rotation.x trails up and back.
var _tape_r: Array[Node3D] = []  ## The right one.
var _trail_l: Node3D  ## Form 3: the light trails behind the left shoulder. They stream on rotation.x (plus is up and back).
var _trail_r: Node3D  ## The right ones.


func _build() -> void:
	super()
	_flag = pivot(Vector3(-0.10, 0.30, -0.19), torso)
	_flag_cloth = pivot(Vector3(0, 0.62, 0), _flag)
	_ahead = pivot(Vector3(0, 0, 0.42))
	for s in [1.0, -1.0]:
		var one: Array[Node3D] = [pivot(Vector3(0.09 * s, 0.20, -0.15), torso)]
		one.append(pivot(Vector3(0.03 * s, -0.27, -0.09), one[0]))
		one.append(pivot(Vector3(0.02 * s, -0.27, -0.08), one[1]))
		if s > 0.0:
			_tape_l = one
		else:
			_tape_r = one
	_trail_l = pivot(Vector3(0.14, 0.60, -0.12), torso)
	_trail_r = pivot(Vector3(-0.14, 0.60, -0.12), torso)
	acts_recall = true
	death_style = "power_down"
	stride = 0.71
	foot_lift = 0.19
	motion_style({
		"breath_rate": 4.5, "breath": 0.26, "sway_rate": 3.5, "sway": 0.2,
		"fidget": "tilt", "fidget_every": 5.7, "fidget_len": 2.15,
		"bounce": 0.0, "hip_roll": 0.17, "swagger": 1.38, "nod": 0.0,
		"atk_lean": 0.2, "atk_twist": -0.4, "atk_recoil": 0.5, "atk_follow": 6.4,
		"cast_snap": 3.7, "cast_accent": "snap", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	if time > 0.0:
		hips.scale = Vector3.ONE
		hand_r.scale = Vector3.ONE
		_flag.scale = Vector3.ONE
		for gun in _guns:
			gun.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	var loose := 1.0 - ease01(4.0 * maxf(cast_env(), maxf(attack_kick, windup_blend)))
	var still := idle_weight() * loose
	var up := ease01(flourish() * 1.7) * still
	var check := up * (1.0 - smoothstep(0.38, 0.56, flourish_t()))
	var yawn := up - check
	var hop := sin(time * 8.6) if form != 3 else 0.0
	var set_weight := still - up
	var pitch := (0.69 - 0.095 * hop) * set_weight
	# The glass runner is one rigid piece. Let her spring a fraction early.
	var early := sin((time + 0.19) * 8.6)
	_ahead.position = Vector3(-0.13, 0.05 * move_blend, 0.43 + 0.085 * early)
	_ahead.scale = Vector3(1, 1.0 - (0.21 - 0.058 * early) * set_weight, 1)
	_ahead.rotation = Vector3(0.13 * set_weight - 0.16 * yawn, 0.17 * gait_wave(0.76), 0.07 * early)
	_stream(maxf(move_blend, 0.92 if form == 3 else 0.0), time, pitch + 0.49 * move_blend)
	if dying or loose <= 0.0:
		return
	var split := 0.56 - 0.068 * hop
	hips.position.y = lerpf(hips.position.y, hip_height * cos(split), set_weight)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -split, set_weight)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, split, set_weight)
	torso.rotation.x = lerpf(torso.rotation.x, pitch + 0.49 * move_blend - 0.18 * yawn, loose)
	head.rotation.x = lerpf(head.rotation.x, -0.76 * pitch - 0.39 * move_blend + 0.59 * check - 0.44 * yawn, loose)
	head.rotation.y += 0.36 * check
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.54 - 0.85 * step - 0.72 * set_weight - 1.14 * check, 0, 0.17 + 0.61 * yawn), loose)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.54 + 0.85 * step + 0.85 * set_weight - 1.61 * yawn, 0, -0.2), loose)
	for gun in _guns:
		gun.scale = Vector3.ONE * (1.0 - 0.998 * up)
	reach_for(arm_r, Vector3(0, 0.79, 0.2), yawn)


func _stream(speed: float, clock: float, lean_angle: float) -> void:
	var wave := sin(clock * 11.2)
	_flag.rotation = Vector3(-lean_angle - 0.44 * speed, 0, 0.39 + 0.07 * wave)
	_flag_cloth.rotation.y = 0.45 * wave + 0.76 * speed
	_trail_l.rotation.x = 1.19 * speed - lean_angle + 0.12 * wave
	_trail_r.rotation.x = 1.19 * speed - lean_angle + 0.12 * cos(clock * 11.2)
	for i in 3:
		var root := 0.25 + 0.96 * speed - lean_angle if i == 0 else 0.0
		_tape_l[i].rotation = Vector3(root + 0.14 * sin(clock * 11.2 - i), 0, 0.08)
		_tape_r[i].rotation = Vector3(root + 0.14 * cos(clock * 11.2 - i), 0, -0.08)


func _recall_pose(w: float) -> void:
	var tape: Node3D = props["tape"]
	tape.visible = w > 0.0
	_ghost.scale = Vector3.ONE * (1.0 - 0.999 * w)
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var left := sin(PI * ease01(t / 0.86))
	var right := sin(PI * ease01((t - 0.82) / 0.86))
	var set_pose := ease01((t - 1.58) / 0.44) * (1.0 - ease01((t - 2.67) / 0.3))
	var snap := ease01((t - 2.26) / 0.26)
	var flutter := sin((t - 2.26) * 13.0) * snap * (1.0 - ease01((t - 2.5) / 0.94))
	var run := ease01((t - 2.68) / 0.76)
	var win := ease01((t - 2.88) / 0.57)
	var end := 1.5 - recall_left
	var lap := ease01(end / 0.84)
	var bow := sin(PI * ease01((end - 0.76) / 0.49))
	var fly := ease01((end - 1.16) / 0.34)
	var jog := ease01((t - 2.62) / 0.29) * (1.0 - ease01((end - 0.57) / 0.31))
	var angle := TAU * lap
	var beat := sin(t * 14.0) * jog
	var arms := win * (1.0 - ease01((end + 0.09) / 0.38))
	tape.position.z = 0.8
	tape.scale = Vector3.ONE * maxf(0.001, w * ease01(t / 0.54) * (1.0 - ease01((t - 3.5) / 0.49)))
	props["tape/l"].rotation = Vector3(0, -0.71 * snap, 1.49 * snap + 0.38 * flutter)
	props["tape/r"].rotation = Vector3(0, 0.91 * snap, -1.52 * snap - 0.31 * flutter)
	var z := -0.17 * set_pose + 1.03 * run - 0.84 * ease01((t - 3.55) / 0.89)
	var pos := Vector3(0.23 * (1.0 - cos(angle)), hip_height - 0.24 * set_pose + 0.97 * fly, z + 0.23 * sin(angle))
	pos.y -= 0.15 * absf(beat) + 0.12 * (left + right)
	hips.position = hips.position.lerp(pos, w)
	var turn := TAU * ease01((t - 3.29) / 1.22)
	hips.rotation.y = lerp_angle(hips.rotation.y, turn + angle, w)
	hips.scale = Vector3.ONE.lerp(Vector3(0.28, 1.48, 0.28), fly * w)
	torso.rotation = torso.rotation.lerp(Vector3(0.42 * (left + right) + 0.94 * set_pose + 0.21 * jog + 1.18 * bow, 0, 0.32 * (right - left)), w)
	head.rotation = head.rotation.lerp(Vector3(-0.56 * set_pose - 0.31 * arms + 0.23 * bow - 0.51 * fly, 0, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.69 * set_pose + 0.64 * beat, 0, 0.84 * left + 0.41 * right), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.69 * set_pose - 0.64 * beat, 0, -0.84 * right - 0.41 * left), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.41 - 0.64 * beat * (1.0 - arms) - 0.65 * set_pose - 2.55 * fly, 0, 0.23 + 2.21 * arms + right), w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.41 + 0.64 * beat * (1.0 - arms) + 0.93 * set_pose - 2.55 * fly, 0, -0.23 - 2.21 * arms - left), w)
	_ahead.scale *= 1.0 - 0.999 * w
	for gun in _guns:
		gun.scale *= 1.0 - 0.999 * w
	if fx != null:
		fx.visible = fly * w < 0.5


func _death_extra(d: float) -> void:
	transform = Transform3D.IDENTITY
	var knees := ease01(d / 0.28)
	_ghost.scale = Vector3.ONE * (1.0 - 0.999 * knees)
	var slide := ease01(d / 0.51)
	var clock := ease01((d - 0.24) / 0.21)
	var drop := ease01((d - 0.47) / 0.31)
	var fist := ease01((d - 0.81) / 0.12)
	var v := ease01(d / 0.21)
	hips.position = Vector3(0, hip_height - 0.15 - 0.39 * knees - 0.25 * drop, 0.46 * slide - 0.37 * drop)
	hips.rotation = Vector3.ZERO
	var fold := 1.16 * knees + 0.25 * drop
	# Swing the rigid legs around the hips without taking either foot through the floor.
	leg_l.rotation = Vector3(fold - 0.56 * (1.0 - knees), -2.89 * drop, 0.17 * knees)
	leg_r.rotation = Vector3(fold + 0.56 * (1.0 - knees), 2.85 * drop, -0.17 * knees)
	torso.rotation = Vector3(0.64 - 0.59 * knees - 0.26 * clock - 1.31 * drop, 0, 0)
	head.rotation = Vector3(-0.36 - 0.43 * clock + 0.84 * drop, 0.37 * clock * (1.0 - drop), 0)
	arm_l.rotation = Vector3(-1.19 * (1.0 - v), 0, 0.18 + 2.27 * v - 0.96 * drop)
	arm_r.rotation = Vector3(0.31 * (1.0 - v) - 0.6 * fist, 0, -0.19 - 2.32 * v + 0.97 * drop + 0.38 * fist)
	hand_r.scale = Vector3(1.0 + 0.14 * fist, 1.0 - 0.41 * fist, 1.0 + 0.16 * fist)
	for gun in _guns:
		gun.scale = Vector3.ONE * (1.0 - 0.999 * v)
	_ahead.scale = Vector3.ONE * (1.0 - 0.999 * knees)
	_ahead.rotation = Vector3.ZERO
	_ahead.position = Vector3(0, 0, 0.46 + 0.64 * knees)
	_stream(1.0 - slide, minf(d, 0.69) * 1.6, 0.0)
	_flag.rotation = Vector3(-0.39 * knees, 0, 0.38 + 0.51 * drop)
	_flag.scale = Vector3.ONE * (1.0 - 0.998 * drop)
	_trail_l.rotation.x += 1.42 * drop
	_trail_r.rotation.x += 1.42 * drop
	_tape_l[0].rotation.x += 1.24 * drop
	_tape_r[0].rotation.x += 1.24 * drop
	_dial.rotation.z = -TAU * slide
	_fob.rotation = Vector3(0.34 * knees + 1.12 * drop, 0, 0)
	for tail in _coat:
		tail.rotation.x = 0.59 * knees + 0.97 * drop
	if fx != null:
		fx.visible = d < 0.67

func on_revive() -> void:
	super()
	_recall_pose(0.0)
