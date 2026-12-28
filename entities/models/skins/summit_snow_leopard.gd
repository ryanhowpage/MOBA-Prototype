extends "res://entities/models/summit.gd"
## Snow Leopard, a skin for Summit: a leopard hood, ice claws and a tail to
## balance with. Pivots of its own, for the animators:
##   _hood            the leopard's head over her helmet, from the nape
##   _ear_l, _ear_r   its ears (on _hood): rotation.y turns them, x lays them back
##   _tail[0..5]      the tail from the root to the tip, each on the one before;
##                    rotation.y swings it sideways, rotation.x lifts it

const TAIL := [Vector3(0, 0.0, -0.17), Vector3(0, -0.13, -0.14), Vector3(0, -0.11, -0.18), Vector3(0, 0.0, -0.22), Vector3(0, 0.12, -0.18), Vector3(0, 0.19, -0.08)]

var _hood: Node3D
var _ear_l: Node3D
var _ear_r: Node3D
var _tail: Array[Node3D] = []


func _build() -> void:
	super()
	_hood = pivot(Vector3(0, -0.02, -0.08), head)
	_ear_l = pivot(Vector3(0.122, 0.225, 0.05), _hood)
	_ear_r = pivot(Vector3(-0.122, 0.225, 0.05), _hood)
	var on: Node3D = hips
	for at: Vector3 in TAIL:
		on = pivot(at, on)
		_tail.append(on)
	acts_recall = true
	foot_lift = 0.085
	lean = 0.28
	motion_style({
		"breath_rate": 1.8, "breath": 1.1, "sway_rate": 1.0, "sway": 0.5,
		"fidget": "stretch", "fidget_every": 7.0, "fidget_len": 2.0,
		"bounce": 0.1, "hip_roll": 0.2, "swagger": 0.85, "nod": 0.1, "crouch": 0.1,
		"atk_lean": 0.6, "atk_twist": 0.5, "atk_follow": 3.2,
		"cast_snap": 2.3, "cast_accent": "lean",
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var action := maxf(windup_blend, attack_kick)
	if cast_pulse > 0.0:
		action = maxf(action, cast_env())
	var free_w := (1.0 - _stun_blend) * (1.0 - ease01(action / 0.35))
	if _act != "" or _r_phase != 0 or _sw_t < PASSIVE_LAYER:
		free_w = 0.0
	var walk := minf(stride_scale, 1.0)
	var ft := flourish_t()
	var bow := flourish() * (1.0 - ease01((ft - 0.53) / 0.19))
	var shake := flourish() * ease01((ft - 0.64) / 0.09)
	var ripple := sin(32.0 * ft) * shake
	if free_w > 0.0:
		# A narrow track. Leave the forward stride and lift to the planted gait.
		var still := 1.0 - walk
		var roll := gait_wave(-1.1)
		var watch := sin(1.36 * time) * still
		hips.position.x += free_w * (0.046 * roll - 0.04 * still + 0.035 * watch)
		hips.position.y -= free_w * (0.055 * still + 0.014 * walk - 0.038 * bow)
		leg_l.rotation.z = lerpf(leg_l.rotation.z, 0.19 * still - 0.118 * walk, free_w)
		leg_r.rotation.z = lerpf(leg_r.rotation.z, -0.22 * still + 0.118 * walk, free_w)
		leg_l.rotation.x -= 0.26 * still * free_w * (1.0 - bow)
		leg_r.rotation.x += 0.29 * still * free_w * (1.0 - bow)
		torso.rotation = torso.rotation.lerp(Vector3(0.34 + 0.09 * walk + 0.92 * bow + 0.033 * sin(time * 1.8),
				-0.23 * step + 0.16 * watch + 0.32 * ripple, -0.12 * roll + 0.19 * ripple), free_w)
		head.rotation = head.rotation.lerp(Vector3(-0.31 - 0.1 * walk - 0.13 * bow,
				0.45 * watch + 0.16 * step + 0.56 * sin(ft * 32.0 + 0.9) * shake, -0.1 * watch), free_w)
		_arm(arm_l, Vector3(-0.86 - 0.45 * step - 1.55 * bow, -0.17, 0.46 - 0.28 * bow), free_w)
		_arm(arm_r, Vector3(-1.09 + 0.44 * step - 1.31 * bow, 0.2, -0.33 + 0.15 * bow), free_w)
		_axe.rotation.x = lerpf(_axe.rotation.x, 1.32 + 0.27 * step + 0.98 * bow, free_w)
	# Each joint follows the previous one. The tip keeps moving past each reversal.
	for i in _tail.size():
		var lag := 0.56 * i
		var sweep := 0.27 * sin(1.46 * time - lag) + 0.14
		var balance := -0.245 * gait_wave(-0.32 - lag * 0.78)
		var lash := 0.23 * action + 0.22 * shake * sin(32.0 * ft - lag)
		_tail[i].rotation = Vector3(0.063 * sin(time * 1.9 - lag) + (0.26 * bow if i < 2 else -0.09 * bow),
				sweep * (1.0 - walk) + balance + lash, 0)
	var listen := ease01((sin(time * 3.3) - 0.77) / 0.23)
	_ear_l.rotation = Vector3(-0.52 * action - 0.32 * listen, -0.66 * listen, 0.17 * ripple)
	_ear_r.rotation = Vector3(-0.52 * action - 0.25 * shake, 0.38 * sin(time * 2.6), -0.25 * ripple)


func _recall_pose(w: float) -> void:
	if w <= 0.0:
		return
	var t := recall_t
	var load := ease01((t - 0.08) / 0.72)
	var spring := ease01((1.2 - recall_left) / 0.36)
	var rise := clampf((1.04 - recall_left) / 1.04, 0.0, 1.0)
	var low := load * (1.0 - spring)
	var wiggle := sin(10.4 * t) * low * (0.56 + 0.44 * sin(3.2 * t))
	var tuck := low * (0.74 + 0.16 * ease01((1.66 - recall_left) / 0.46))
	hips.position = hips.position.lerp(Vector3(0.093 * wiggle, hip_height * cos(tuck) + 0.97 * rise * (2.0 - rise), -0.09 * low), w)
	hips.rotation = hips.rotation.lerp(Vector3(0, 0.23 * wiggle, 0), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-tuck + 0.11 * spring, 0, 0.14 * low), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(tuck + 0.27 * spring, 0, -0.14 * low), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.27 + 0.46 * low - 0.4 * spring, -0.23 * wiggle, -0.08 * wiggle), w)
	head.rotation = head.rotation.lerp(Vector3(-0.81 - 0.44 * low + 0.3 * spring, 0, 0.05 * low), w)
	_arm(arm_l, Vector3(-1.24 - 1.78 * spring, 0, 0.36 - 0.09 * spring), w)
	_arm(arm_r, Vector3(-1.12 - 1.66 * spring, 0, -0.38 + 0.24 * spring), w)
	_axe.rotation = _axe.rotation.lerp(Vector3(1.03 + 1.96 * spring, 0, 0), w)
	_ear_l.rotation = _ear_l.rotation.lerp(Vector3(-0.72 * spring, -0.2, 0), w)
	_ear_r.rotation = _ear_r.rotation.lerp(Vector3(-0.72 * spring, 0.2, 0), w)
	for i in _tail.size():
		var follow := ease01((1.06 - recall_left - 0.12 * i) / 0.42)
		var flick := sin(12.0 * t - 0.8 * i) * (0.045 if i < 3 else 0.36)
		var trail := -0.55 if i < 2 else -0.25
		_tail[i].rotation = _tail[i].rotation.lerp(Vector3(lerpf(0.11, trail, follow),
				(0.15 + flick - 0.17 * wiggle) * (1.0 - follow) + 0.38 * sin(PI * follow) + 0.22 * follow * cos(0.67 * i), 0), w)


func _death_extra(d: float) -> void:
	# Replace Summit's sideways topple and dropped gear with a single turn.
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	var turn := ease01(d / 0.51)
	var sink := ease01((d - 0.29) / 0.35)
	var curl := ease01((d - 0.46) / 0.29)
	var cover := ease01((d - 0.67) / 0.31)
	var paw := sin(3.0 * TAU * turn) * (1.0 - sink)
	hips.position = Vector3(-0.12 * curl, 0.865 - 0.59 * sink - 0.17 * cover, -0.16 * curl)
	hips.rotation = Vector3(0, TAU * turn, 0.1 * paw)
	hips.scale = Vector3.ONE * (1.0 - 0.22 * curl - 0.63 * cover)
	leg_l.rotation = Vector3(-0.29 - 0.28 * paw - 1.17 * sink, -0.41 * curl, 0.12 * (1.0 - sink))
	leg_r.rotation = Vector3(0.25 + 0.28 * paw - 1.68 * sink, -0.76 * curl, -0.14 * (1.0 - sink))
	leg_l.position.y = maxf(0.0, paw) * 0.13
	leg_r.position.y = maxf(0.0, -paw) * 0.13
	torso.rotation = Vector3(0.37 + 1.15 * sink, 0.89 * curl, -0.78 * curl)
	head.rotation = Vector3(-0.29 + 0.81 * curl, 0.46 * sin(PI * turn) + 1.12 * curl, 0.34 * curl)
	arm_l.rotation = Vector3(-0.93 - 1.43 * sink, -0.34 * curl, 0.31 * (1.0 - sink))
	arm_r.rotation = Vector3(-1.06 - 1.28 * sink, 0.24 * curl, -0.3 * (1.0 - sink))
	_axe.rotation = Vector3(1.3 + 0.76 * curl, 0, 0)
	_ear_l.rotation = Vector3(-0.85 * sink, -0.22, 0)
	_ear_r.rotation = Vector3(-0.85 * sink, 0.22, 0)
	for i in _tail.size():
		var wrap := ease01((d - 0.34 - 0.035 * i) / 0.28)
		var drag := sin(PI * ease01((d - 0.02 * i) / 0.48))
		_tail[i].rotation = Vector3(0.11 * drag, 0.42 * drag - (1.26 if i == 0 else 0.58) * wrap, 0)
	var snow: Node3D = props["snow"]
	snow.visible = cover > 0.0
	snow.scale = Vector3(1.28 + 0.22 * cover, 0.001 + 1.14 * cover + 0.12 * sin(PI * cover), 1.35)
	hips.visible = cover < 0.94
	if fx != null:
		fx.visible = cover < 0.55


func on_revive() -> void:
	super()
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	var snow: Node3D = props["snow"]
	snow.visible = false
	snow.scale = Vector3.ONE
