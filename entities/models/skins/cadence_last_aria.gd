extends "res://entities/models/cadence.gd"
## Last Aria, a skin for Cadence: an opera singer, a black swan, a voice of light.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Her
## hair or veil hangs on Cadence's own _braid; the gown bends with her legs.

## All forms unless noted. Forms change at levels 6 and 12.
var _train: Node3D  ## The train of the gown (feathers, light), from the back of the waist. Plus on rotation.x trails up and back.
var _train_mid: Node3D  ## Its middle, 0.36 down, a child of _train.
var _train_tip: Node3D  ## Its end, 0.70 down, a child of _train_mid.
var _wing_l: Node3D  ## Form 2: the left swan wing, folded close. Opens on rotation.y and rotation.z.
var _wing_r: Node3D  ## The right one.
var _fan_l: Node3D  ## Form 3: the left half of the fan of organ pipes. Opens and shuts on rotation.z.
var _fan_r: Node3D  ## The right half.
var _ribbon_l: Node3D  ## The long end of the stole (form 1) or the stave of music (form 3) behind the left shoulder. Empty in form 2.
var _ribbon_r: Node3D  ## The right one.
var _mask: Node3D  ## Form 2: the cracked mask over the visor. It can lift off.


func _build() -> void:
	super()
	_train = pivot(Vector3(0, 0.03, -0.13), hips)
	_train_mid = pivot(Vector3(0, -0.34, -0.12), _train)
	_train_tip = pivot(Vector3(0, -0.34, -0.07), _train_mid)
	_wing_l = pivot(Vector3(0.10, 0.52, -0.12), torso)
	_wing_r = pivot(Vector3(-0.10, 0.52, -0.12), torso)
	_fan_l = pivot(Vector3(0.02, 0.36, -0.20), torso)
	_fan_r = pivot(Vector3(-0.02, 0.36, -0.20), torso)
	_ribbon_l = pivot(Vector3(0.15, 0.60, -0.08), torso)
	_ribbon_r = pivot(Vector3(-0.15, 0.60, -0.08), torso)
	_mask = pivot(Vector3(0, 0, 0.12), head)
	acts_recall = true
	death_style = "crumple"
	stride = 0.5
	foot_lift = 0.065
	lean = 0.045


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	hips.scale = Vector3.ONE
	torso.scale = Vector3.ONE
	_lyre.scale = Vector3.ONE
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var accent := maxf(spell, maxf(windup_blend, attack_kick))
	var calm := 1.0 - ease01(3.0 * accent)
	var run := minf(stride_scale, 1.0)
	var swan := 1.0 if form == 2 else 0.0
	var open := 1.0 if form == 3 else 0.0
	var breath := sin(time * 1.84)
	var sway := gait_wave(-0.64)
	var note := flourish()
	var cut := smoothstep(0.62, 0.72, flourish_t()) * note
	var lift := note - 0.29 * cut
	# Inhale into the ribs before raising the hand. Keep the chin high on entry.
	torso.scale = Vector3(1.0 + 0.045 * breath * calm + 0.073 * lift, 1, 1.0 + 0.048 * breath * calm)
	torso.rotation += Vector3(-0.08 + 0.32 * swan - 0.17 * lift, -0.54 * swan + 0.14 * sway + 0.23 * lift, 0.12 * swan + 0.085 * sway) * calm
	head.rotation += Vector3(-0.15 + 0.38 * swan - 0.17 * run - 0.45 * lift, 0.43 * swan - 0.31 * lift, -0.11 * breath) * calm
	hips.position.x += (0.052 * sway - 0.035 * swan) * calm
	var left := Vector3(-0.58 - 0.09 * breath, -0.14, -0.29)
	var right := Vector3(-0.72 - 0.08 * breath, 0.17, 0.32)
	left = left.lerp(Vector3(-0.74, 0.08, 1.11 + 0.11 * breath), open)
	right = right.lerp(Vector3(-0.64, 0, -1.19 - 0.11 * breath), open)
	_arm(arm_l, left.lerp(Vector3(-0.8 + 0.18 * sway, 0, 0.46 + 0.48 * open), run), calm)
	_arm(arm_r, right.lerp(Vector3(0.07 - 0.35 * sway + 0.31 * swan, 0, -0.43 - 0.37 * open), run), calm)
	_arm(arm_r, Vector3(-2.81 + 0.31 * cut, -0.13, -0.49 + 0.32 * cut), note)
	hand_r.rotation.z = -0.48 * lift + 0.91 * cut
	_lyre.rotation = _lyre.rotation.lerp(Vector3(0.49 + 0.41 * run, 0.15, -0.22 - 0.48 * open), calm)
	_mask.rotation.x = -0.16 * lift
	_drape(time, run, sway, lift + 0.54 * accent, open)


func _drape(t: float, walk: float, swing: float, note: float, pipes: float) -> void:
	_train.rotation = Vector3(0.09 + 0.27 * walk + 0.11 * note, 0.29 * swing, 0.11 * swing)
	_train_mid.rotation = Vector3(0.09 * sin(t * 1.7 - 0.73) + 0.19 * walk, 0.26 * swing, 0.14 * sin(t * 1.2))
	_train_tip.rotation = Vector3(0.13 * sin(t * 1.7 - 1.54), 0.19 * sin(t * 1.3), 0.13 * swing)
	_train.scale = Vector3(1.0 + 0.21 * note, 1, 1)
	for side: float in [-1.0, 1.0]:
		var wing := _wing_l if side > 0 else _wing_r
		var fan := _fan_l if side > 0 else _fan_r
		var ribbon := _ribbon_l if side > 0 else _ribbon_r
		wing.rotation = Vector3(0.13 * walk, side * (0.23 + 0.47 * note), -side * (0.11 + 0.26 * note + 0.09 * swing))
		fan.rotation.z = -side * (0.23 * pipes + 0.12 * note + 0.046 * sin(t * 1.84))
		ribbon.rotation = Vector3(0.18 + 0.47 * walk + 0.16 * sin(t * 1.79 + side), 0, 0.21 * swing + side * (0.14 + 0.37 * note))


func _recall_pose(w: float) -> void:
	if fx != null:
		fx.visible = true
	if not props.has("curtain"):
		return
	var stage: Node3D = props["curtain"]
	stage.visible = false
	if w <= 0.0:
		return
	var t := recall_t
	var left := recall_left
	var enter := smoothstep(0.0, 0.65, t)
	var l := sin(PI * smoothstep(0.45, 1.38, t))
	var r := sin(PI * smoothstep(1.33, 2.28, t))
	var center := sin(PI * smoothstep(2.22, 3.52, t))
	var bow := 0.62 * (l + r) + center
	var turn := l - r
	var gather := smoothstep(2.49, 3.91, t)
	var kiss := sin(PI * smoothstep(1.84, 2.67, left))
	var send := sin(PI * smoothstep(1.23, 1.98, left))
	var close := 1.0 - smoothstep(0.57, 1.5, left)
	var gone := smoothstep(0.63, 0.98, close)
	var rise := 1.0 - smoothstep(0.0, 0.64, left)
	hips.position = hips.position.lerp(Vector3(0.12 * turn, 1.0 - 0.28 * bow, -0.21 + 0.49 * enter - 0.28 * gather), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0.66 * turn, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.56 * bow - 0.15 * send, 0.24 * turn, -0.16 * turn), w)
	head.rotation = head.rotation.lerp(Vector3(0.32 * bow - 0.22 - 0.29 * send, 0.18 * turn, 0.21 * kiss), w)
	_arm(leg_l, Vector3(-0.69 * bow + 0.36 * sin(PI * enter), 0, -0.14 * bow), w)
	_arm(leg_r, Vector3(0.73 * bow - 0.36 * sin(PI * enter), 0, 0.18 * bow), w)
	_arm(arm_l, Vector3(-0.38, 0, 0.46 + 0.65 * bow - 0.31 * gather), w)
	var salute := Vector3(-0.52, 0, -0.61 - 0.59 * bow)
	salute = salute.lerp(Vector3(-1.93, 0.18, 0.39), kiss).lerp(Vector3(-1.91, -0.16, -0.67), send)
	_arm(arm_r, salute.lerp(Vector3(-0.46, 0, 0.26), smoothstep(0.04, 0.54, close)), w)
	_lyre.scale = Vector3.ONE * (1.0 - 0.999 * gather * w)
	_drape(t, 0.0, turn * w, bow * w, 1.0 - gather)
	_train.scale *= 1.0 - 0.83 * gather * w
	stage.visible = gather > 0.0
	stage.position = Vector3(0, 1.39 * rise, -0.19 * (1.0 - gather))
	var size := maxf(0.001, w * gather)
	stage.scale = Vector3(1.35, 1.25 - 0.49 * rise, 1.35) * size
	for side: float in [-1.0, 1.0]:
		var panel: Node3D = props["curtain/l" if side > 0 else "curtain/r"]
		panel.rotation.y = side * (deg_to_rad(100.0 - 19.0 * gather) * (1.0 - close))
	hips.scale = Vector3.ONE * (1.0 - 0.999 * gone * w)
	if fx != null:
		fx.visible = gone * w < 0.73


func _death_extra(d: float) -> void:
	var high := smoothstep(0.0, 0.17, d)
	var shake := sin(d * 93.0) * high * (1.0 - smoothstep(0.39, 0.59, d))
	var knees := smoothstep(0.46, 0.77, d)
	var settle := smoothstep(0.66, 0.87, d)
	var last := smoothstep(0.77, 0.99, d)
	var spin := smoothstep(0.44, 0.84, d)
	hips.position = Vector3(0.12 * sin(spin * PI), 1.0 + 0.10 * high - 0.89 * knees, 0)
	hips.rotation = Vector3(0, TAU * spin - 0.37 * settle, 0)
	torso.rotation = Vector3(-0.29 * high + 1.02 * settle, 0.053 * shake, 0.05 * shake + 0.39 * settle)
	head.rotation = Vector3(-0.61 * high + 0.99 * settle, 0.26 * high, 0.17 * settle)
	leg_l.rotation = Vector3(1.36 * knees, 0, 0.28 * knees)
	leg_r.rotation = Vector3(1.39 * knees, 0, -0.24 * knees)
	arm_l.rotation = Vector3(-0.74 + 0.63 * settle, 0, 0.92 - 0.41 * settle)
	arm_r.rotation = Vector3(-0.76 - 2.03 * high - 0.89 * settle + 2.49 * last, 0, -0.51 + 0.08 * shake - 0.24 * last)
	hand_r.rotation.z = 0.16 * shake + 0.49 * last
	_lyre.scale = Vector3.ONE * (1.0 - 0.999 * knees)
	_mask.rotation.x = 0.21 * settle
	_drape(2.0 * d, 0, sin(spin * PI), high - settle, 1.0 - settle)
	_train.rotation = Vector3(0.16 + 0.95 * knees, -0.73 * sin(PI * spin), 0)
	_train_mid.rotation = Vector3(-0.12 * settle, 0, 0)
	_train_tip.rotation = Vector3(-0.11 * settle, 0, 0)
	_train.scale = Vector3(1.0 + 0.57 * knees, 1, 1)
	_hang_braid()


func on_revive() -> void:
	super()
	hips.scale = Vector3.ONE
	_lyre.scale = Vector3.ONE
	if props.has("curtain"):
		props["curtain"].visible = false
	if fx != null:
		fx.visible = true
