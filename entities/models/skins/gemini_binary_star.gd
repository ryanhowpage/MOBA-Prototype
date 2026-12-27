extends "res://entities/models/gemini.gd"
## Binary Star (Flagship), a skin for Gemini: pivots of its own. The pivots
## hold parts of the skin's mesh (tools/voyager_meshes/skins); each form fills
## only its own. The right half (_r) is the gold star, the left the violet one.

const EMBER := Color("FFB53A")
const PALE := Color("CDB4FF")

var _coal_r: Node3D  ## All forms: the light in each chest. Scale it to dim or swell it.
var _coal_l: Node3D
var _stream: Node3D  ## Form 2 on: the stream of light from one chest to the other. Hidden while a half is away.
var _ring: Node3D  ## Form 3: the thin ring round both, at the waist. Turns on rotation.y; keep the tilt.
var _planets: Array[Node3D] = []  ## Form 3: two small planets that ride the ring (its children). Each spins on y.
var _arc_r: Node3D  ## Form 3: the sun arcs that stand on each shoulder. Turn on x, breathe with scale.
var _arc_l: Node3D
var _coal_mat_r: StandardMaterial3D
var _coal_mat_l: StandardMaterial3D


func _build() -> void:
	super()
	_coal_mat_r = DarkRelay.glow_mat(EMBER, 1.5)
	_coal_mat_l = DarkRelay.glow_mat(PALE, 1.5)
	_coal_r = pivot(Vector3(-0.17, 0.47, 0.2), torso)
	_coal_l = pivot(Vector3(0.17, 0.47, 0.2), torso)
	_stream = pivot(Vector3(0, 0.47, 0.2), torso)
	_ring = pivot(Vector3(0, 0.34, 0), torso)
	_ring.rotation.z = 0.16
	for i in 2:
		var at := pivot(Vector3(0.62 if i == 0 else -0.62, 0, 0), _ring)
		_planets.append(at)
	_arc_r = pivot(Vector3(-0.03, 0.05, 0), arm_r)
	_arc_l = pivot(Vector3(0.03, 0.05, 0), arm_l)
	acts_recall = true
	stride = 0.79
	foot_lift = 0.105
	motion_style({
		"breath_rate": 1.42, "breath": 0.65, "sway_rate": 0.9, "sway": 0.5,
		"fidget": "nod", "fidget_every": 8.5, "fidget_len": 3.1,
		"bounce": 0.14, "swagger": 0.55, "hip_roll": 0.13, "nod": -0.24,
		"atk_follow": 2.5, "cast_accent": "brace", "cast_amp": 0.55, "cast_snap": 2.1,
	})


func _fold(helm: Node3D, arm: Node3D, away: bool, side: float) -> void:
	super(helm, arm, away, side)
	helm.scale = Vector3.ONE * (0.02 if away else 1.0)


var _start_hips: Transform3D
var _start_ring: Vector3
var _lost_left := false
var _start_pose: Array[Vector3] = []


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_start_hips = hips.transform
		_start_ring = _ring.rotation
		_lost_left = not _helm_l.visible
		_start_pose.clear()
		for part_node in [torso, head, _helm_r, _helm_l, arm_r, arm_l, leg_r, leg_l]:
			_start_pose.append(part_node.rotation)
	if time > 0.0:
		hips.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	# These two script materials live only on the sculpted surfaces. Each
	# form gets a fresh light list for the shared death fade and revival.
	if sculpted != null:
		for coal in [_coal_mat_r, _coal_mat_l]:
			if not sculpted.lights.has(coal):
				sculpted.lights.append(coal)
	if dying and _lost_left:
		for node in _left_half:
			node.visible = false
		_fold(_helm_l, arm_l, true, 1.0)
	var gone_l := not _helm_l.scale.is_equal_approx(Vector3.ONE)
	var gone_r := not _helm_r.scale.is_equal_approx(Vector3.ONE)
	_stream.visible = not gone_l and not gone_r
	var phase := time * 1.54
	var pulse := sin(phase)
	var lead := gait_wave()
	var strength := float(form - 1) / 2.0
	var act := maxf(attack_kick, maxf(windup_blend, cast_env() if cast_pulse > 0.0 else 0.0))
	var calm := 0.0 if stunned or dying else 1.0 - ease01(4.0 * act)
	_coal_l.scale = Vector3.ONE * (0.4 if gone_l else 1.06 + 0.23 * pulse)
	_coal_r.scale = Vector3.ONE * (0.4 if gone_r else 1.06 - 0.23 * pulse)
	_coal_mat_l.emission_energy_multiplier = 0.2 if gone_l else 1.9 + 1.18 * pulse + 0.4 * _form
	_coal_mat_r.emission_energy_multiplier = 0.2 if gone_r else 2.3 - 1.18 * pulse - 0.4 * _form
	_stream.scale = Vector3(1, 1.18 + 0.48 * cos(phase * 2.0), 1.0)
	_stream.rotation.x = 0.48 * cos(phase)
	_ring.rotation = Vector3(0.12 * sin(phase) + 0.24 * move_blend, time * 0.94, 0.16 + 0.38 * lead)
	_ring.scale = Vector3.ONE
	for i in 2:
		_planets[i].rotation.y = time * (1.6 + i)
	_arc_r.scale = Vector3.ONE * (1.08 - 0.13 * pulse)
	_arc_l.scale = Vector3.ONE * (1.08 + 0.13 * pulse)
	_arc_r.rotation.x = 0.38 + 0.24 * sin(phase - 0.5) + 0.35 * act
	_arc_l.rotation.x = 0.38 - 0.24 * sin(phase - 0.5) + 0.35 * act
	if calm <= 0.0:
		return
	var sway := sin(time * 0.98)
	var small := 1.0 - strength
	var turn := (0.105 if form == 1 else 0.36) * sway * idle_weight() - 0.35 * lead
	var lift := strength * (0.12 + 0.053 * sin(phase * 0.81)) + 0.085 * move_blend
	hips.position.x = lerpf(hips.position.x, 0.072 * sway * strength + 0.044 * lead, calm)
	hips.position.y = lerpf(hips.position.y, lerpf(gait_hip(), hip_height, 0.65) + lift, calm)
	torso.rotation = torso.rotation.lerp(Vector3(0.18 * small - 0.075 * strength, turn, 0.07 * pulse), calm)
	# Violet takes a beat to realise they picked opposite directions.
	var glance := minf(1.0, flourish() * 1.38)
	var correct := ease01((flourish_t() - 0.38) / 0.22)
	var inward := 0.38 * small * idle_weight() if _stream.visible else 0.0
	var tilt := 0.22 * small - 0.1 * strength
	_helm_r.rotation = _helm_r.rotation.lerp(Vector3(tilt + 0.1 * pulse, inward + 0.92 * glance - turn * 0.55, -0.1 * small), calm)
	_helm_l.rotation = _helm_l.rotation.lerp(Vector3(tilt - 0.1 * pulse, -inward + glance * lerpf(-0.92, 1.47, correct) - turn * 0.55, 0.1 * small), calm)
	var open := 0.13 + 0.42 * strength + 0.09 * pulse
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.95 + 0.31 * lead, -0.14, -open), calm)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.55 - 0.36 * lead, 0.13, open), calm)
	_blade.rotation.x = lerpf(_blade.rotation.x, -0.23 + 0.19 * pulse, calm)


func _recall_pose(w: float) -> void:
	var orbit: Node3D = props.get("orbit")
	if orbit == null:
		return
	orbit.visible = w > 0.0
	if w <= 0.0:
		return
	var line: Node3D = props["orbit/line"]
	var gold: Node3D = props["orbit/gold"]
	var violet: Node3D = props["orbit/violet"]
	var draw := ease01(recall_t / 1.62)
	var turn := ease01((recall_t - 0.24) / 1.74)
	var meet := ease01((1.5 - recall_left) / 0.82)
	var rise := ease01((0.68 - recall_left) / 0.65)
	var progress := recall_t / maxf(0.01, recall_t + recall_left - 0.68)
	var angle := TAU * (0.42 * progress + 3.58 * progress * progress * progress)
	var radius := 0.9 * (1.0 - meet)
	var level := 0.12 + turn * (0.87 + 0.14 * sin(angle)) + meet * 0.22 + rise * 1.32
	gold.position = Vector3(-cos(angle) * radius, level, sin(angle) * radius)
	violet.position = Vector3(-gold.position.x, level, -gold.position.z)
	gold.scale = Vector3.ONE * (1.25 + meet * 0.86 - rise * 0.95) * w
	violet.scale = Vector3.ONE * 1.25 * w * (1.0 - 0.999 * meet)
	gold.rotation.z = angle
	violet.rotation.z = -angle
	line.scale = Vector3.ONE * (1.0 - 0.999 * meet)
	for i in line.get_child_count():
		line.get_child(i).visible = i < roundi(48.0 * draw * w)
	# The two pilots share one spine. Step round it while looking outwards.
	var spin := TAU * ease01(progress)
	var beat := sin(spin * 4.0)
	var size := 1.0 - 0.999 * meet * w
	hips.position = hips.position.lerp(Vector3(0, hip_height + 0.085 * absf(beat) + 0.22 * meet, 0), w)
	hips.basis = Basis(Vector3.UP, wrapf(spin, -PI, PI) * w) * hips.basis.orthonormalized().scaled(Vector3.ONE * size)
	torso.rotation = torso.rotation.lerp(Vector3(0, 0.13 * beat, 0), w)
	head.rotation *= 1.0 - w
	_helm_r.rotation = _helm_r.rotation.lerp(Vector3(-0.14, -1.52, 0), turn * w)
	_helm_l.rotation = _helm_l.rotation.lerp(Vector3(-0.14, 1.52, 0), turn * w)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.66, -0.83, -0.92), turn * w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.66, 0.83, 0.92), turn * w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.31 * beat, 0, -0.13), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.31 * beat, 0, 0.13), w)
	_ring.rotation.y += wrapf(angle, -PI, PI) * w


func _death_extra(d: float) -> void:
	super(d)
	transform = Transform3D.IDENTITY
	var fade_r := ease01(d / 0.23)
	var fade_l := ease01((d - 0.31) / 0.27)
	var sink := ease01((d - 0.29) / 0.62)
	var release := ease01(d / 0.56)
	hips.position = _start_hips.origin.lerp(Vector3.UP * hip_height, release) - Vector3.UP * 0.72 * sink
	hips.basis = _start_hips.basis.orthonormalized().slerp(Basis.IDENTITY, release)
	torso.rotation = _start_pose[0] * (1.0 - release) + Vector3(0.17, 0, 0) * sink
	head.rotation = _start_pose[1] * (1.0 - release)
	_helm_r.rotation = _start_pose[2].lerp(Vector3(0.46, -1.46, 0), ease01(d / 0.42))
	_helm_l.rotation = _start_pose[3].lerp(Vector3(0.46, 1.46, 0), fade_l)
	arm_r.rotation = _start_pose[4].lerp(Vector3(-0.65, -0.47, -0.46), release)
	arm_l.rotation = _start_pose[5].lerp(Vector3(-0.65, 0.47, 0.46), release)
	leg_r.rotation = _start_pose[6] * (1.0 - release) + Vector3(-1.4, 0.0, -0.53) * sink
	leg_l.rotation = _start_pose[7] * (1.0 - release) + Vector3(-1.4, 0.0, 0.53) * sink
	_blade.rotation.x = 0.83 * sink - 0.23
	_launcher.rotation.x = 1.4
	_coal_mat_r.emission_energy_multiplier = lerpf(2.4, 0.18, fade_r) if not half_only else 0.05
	_coal_mat_l.emission_energy_multiplier = lerpf(2.4, 0.18, fade_l) if not _lost_left else 0.05
	_coal_r.scale = Vector3.ONE * (0.38 if half_only else 1.14 - 0.47 * fade_r)
	_coal_l.scale = Vector3.ONE * (0.38 if _lost_left else 1.14 - 0.47 * fade_l)
	_stream.scale = Vector3.ONE * (1.0 - 0.999 * fade_r)
	_stream.rotation = Vector3.ZERO
	_ring.rotation = _start_ring + Vector3.UP * (0.32 * fade_l) if fade_l < 1.0 else Vector3.ZERO
	_ring.scale = Vector3.ONE * (1.0 - 0.999 * fade_l)
	for planet in _planets:
		planet.rotation = Vector3.ZERO
	_arc_r.scale = Vector3.ONE * (1.0 - 0.999 * fade_r)
	_arc_l.scale = Vector3.ONE * (1.0 - 0.999 * fade_l)
	_arc_r.rotation.x = 0.38 - fade_r
	_arc_l.rotation.x = 0.38 - fade_l


func on_revive() -> void:
	super()
	_lost_left = false
	_recall_pose(0.0)
