extends "res://entities/models/coupler.gd"
## Transcontinental, a skin for Coupler: a yard engine, an express, a star engine.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). His lamp
## is the default's _lantern and the rods are the default's, in all three forms.

var _wheel_l: Node3D  ## The drive wheel on his left shoulder: turns round X.
var _wheel_r: Node3D  ## The one on his right shoulder.
var _bell: Node3D  ## The bell on the cab roof, hanging from its pin: swings round Z. Empty in form 3.
var _stack: Node3D  ## The smokestack, on the boiler behind his head: tips on any axis. All forms.
var _pilot: Node3D  ## The buffer beam (form 1) and cow catcher (forms 2, 3) in front of his hips: lifts round X.
var _track: Node3D  ## Form 3: the loop of glowing track round his knees. Tips a little; turns round Y.
var _cars: Node3D  ## Form 3: the tiny train that runs on the loop. Turns round Y inside _track.
var _miles := 0.0


func _build() -> void:
	super()
	_wheel_l = pivot(Vector3(0.16, -0.005, 0), arm_l)
	_wheel_r = pivot(Vector3(-0.16, -0.005, 0), arm_r)
	_bell = pivot(Vector3(0, 0.345, -0.05), head)
	_stack = pivot(Vector3(0, 0.7, -0.235), torso)
	_pilot = pivot(Vector3(0, 0.05, 0.3), hips)
	_track = pivot(Vector3(0, 0.6, 0.04))
	_track.rotation = Vector3(0.09, 0, 0.05)
	_cars = pivot(Vector3.ZERO, _track)
	motion_style({
		"breath_rate": 1.0, "breath": 1.0, "sway_rate": 0.9, "sway": 0.6,
		"fidget": "bob", "fidget_every": 9.5, "fidget_len": 2.2,
		"bounce": 0.3, "hip_roll": 0.25, "swagger": 0.5, "nod": 0.2, "tilt": 0.8,
		"atk_lean": 0.9, "atk_follow": 2.4,
		"cast_snap": 1.7, "cast_accent": "lean", "cast_amp": 1.3,
	})
	acts_recall = true


# A fractional gear ratio must keep the extra turn after the stride wraps.
var _wheel_phase := 0.0
var _last_stride := 0.0


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var pace := minf(stride_scale, 1.0)
	var free := 1.0 - ease01(4.0 * maxf(cast_pulse, maxf(attack_kick, windup_blend)))
	if _r_t < 1.4 or dying:
		free = 0.0
	var cycle := time * (5.2 + 1.8 * form)
	var puff := pow(maxf(0, sin(cycle)), 4) * (1.0 - pace)
	_wheel_phase = fposmod(_wheel_phase + angle_difference(_last_stride, gait_phase) * (0.8 + 0.2 * form), TAU)
	_last_stride = gait_phase
	var turn := _wheel_phase
	var stroke := sin(turn) + (3 - form) * 0.09 * sin(3.0 * turn)
	var drive := stroke * pace + sin(cycle) * 0.22 * (1.0 - pace)
	var pump := 0.24 * cos(turn) * pace
	_arm(arm_l, Vector3(-0.28 - 0.36 * drive, 0, 0.27 + pump), free)
	_arm(arm_r, Vector3(-0.28 + 0.36 * drive, 0, -0.27 + pump), free)
	torso.rotation.x += (0.045 * puff - 0.12 * pace) * free
	torso.rotation.z += 0.04 * drive * free
	_stack.rotation.x = 0.13 * puff - 0.16 * pace + 0.21 * attack_kick
	_pilot.rotation.x = -0.08 * absf(drive) - 0.19 * cast_env()
	_bell.rotation.z = 0.21 * drive + 0.08 * sin(time * 1.9)
	_miles = time * (0.26 + 0.19 * form) + 0.5 * move_blend
	_cars.rotation.y = _miles
	_track.rotation = Vector3(0.09 + 0.06 * sin(time * 1.6), 0, 0.05 + 0.08 * drive)
	_track.position = Vector3(0, 0.6, 0.04)
	var spin := turn + (2.7 * time if form == 3 else 0.16 * sin(cycle))
	_wheel_l.rotation.x = spin
	_wheel_r.rotation.x = spin + 0.28 * drive
	_check_time(flourish_t(), flourish() * free)


# The round buffer on the right forearm serves as the watch. The jaw
# springs open, waits through the stare, then snaps shut.
func _check_time(t: float, w: float) -> void:
	if w <= 0.0:
		return
	var stare := ease01((t - 0.39) / 0.19)
	var shut := ease01((t - 0.69) / 0.06)
	_arm(arm_r, Vector3(-1.42 + 0.23 * shut, 0.32, -0.12), w)
	head.rotation = head.rotation.lerp(Vector3(0.45 * (1.0 - stare) - 0.14 * stare, -0.46 * (1.0 - stare), 0.09 * stare), w)
	torso.rotation.y = lerpf(torso.rotation.y, -0.19 * (1.0 - stare), w)
	_jaws[1].rotation.x = lerpf(_jaws[1].rotation.x, 0.88 * (1.0 - shut), w)
	_buffers[1].position.z += 0.13 * w * (1.0 - shut)
	_bell.rotation.z += sin(PI * ease01((t - 0.69) / 0.21)) * 0.42 * w


func _recall_pose(w: float) -> void:
	var rail: Node3D = props["track"]
	var bend: Node3D = props["track/bend"]
	var end := ease01((0.39 - recall_left) / 0.34) * w
	rail.visible = w > 0.0 and recall_t > 1.45
	rail.scale = Vector3.ONE
	bend.scale = Vector3.ONE
	hips.scale = Vector3.ONE * maxf(0.01, 1.0 - end)
	hips.visible = end < 0.995
	_track.scale = hips.scale
	_track.visible = hips.visible
	if fx != null:
		fx.visible = hips.visible
	if w <= 0.0:
		return
	var check := recall_t / 1.42
	_check_time(check, ease01(check / 0.2) * (1.0 - ease01((check - 0.76) / 0.24)) * w)
	var t := clampf((recall_t - 1.35) / maxf(0.1, recall_t + recall_left - 2.85), 0, 1)
	var reach := ease01(t / 0.078) * (1.0 - ease01((t - 0.49) / 0.11))
	var pull := pow(maxf(0.0, sin(TAU * (t - 0.06) / 0.15)), 2) * (1.0 - ease01((t - 0.44) / 0.06)) * reach
	_arm(arm_l, Vector3(-2.89 + 1.52 * pull, 0, 0.44), reach * w)
	head.rotation.x += (-0.37 * reach + 0.39 * pull) * w
	_stack.rotation.x += 0.34 * pull * w
	_bell.rotation.z += 0.69 * pull * w
	var lay := ease01(t / 0.36)
	var climb := ease01((t - 0.27) / 0.54)
	var heading := -2.38 + 1.91 * climb
	rail.rotation.y = heading
	rail.scale = Vector3(maxf(0.01, w * lay), 1.0, maxf(0.01, lay * w))
	bend.rotation.x = -1.03 * climb
	bend.scale.z = maxf(0.01, ease01((t - 0.18) / 0.27))
	var drive := ease01((t - 0.52) / 0.27)
	var depart := ease01((1.5 - recall_left) / 1.5)
	var slip := maxf(0.0, t - 0.49)
	var phase := 4.0 * slip + 55.0 * slip * slip + 21.0 * maxf(0.0, 1.5 - recall_left)
	var pump := 0.55 * sin(phase)
	_arm(arm_l, Vector3(-0.43 - pump, 0, 0.36 + 0.19 * cos(phase)), drive * w)
	_arm(arm_r, Vector3(-0.43 + pump, 0, -0.36 + 0.19 * cos(phase)), drive * w)
	_wheel_l.rotation.x = lerp_angle(_wheel_l.rotation.x, phase * 1.7, drive * w)
	_wheel_r.rotation.x = _wheel_l.rotation.x
	_cars.rotation.y += phase * 0.61 * w
	var rise := ease01((depart - 0.36) / 0.64)
	var path := Basis(Vector3.UP, heading) * Vector3(0, 0.08 * lay + 0.94 * rise, 1.06 * depart - 0.24 * rise)
	hips.position += path * w
	hips.rotation.y += heading * drive * w
	torso.rotation.x += (0.24 * drive - 0.65 * rise) * w
	_track.position += path * w
	_track.rotation.x -= 0.35 * rise * w
	if end > 0.0:
		rail.scale *= maxf(0.01, 1.0 - end)


func _death_extra(d: float) -> void:
	# Brake against the load before the steam runs out.
	super(d)
	rotation.x = 0.0
	rotation.z = 0.0
	position.y = 0.0
	var brake := ease01(d / 0.19)
	var slide := ease01(d / 0.41)
	var stop := sin(PI * ease01((d - 0.33) / 0.15))
	var sink := ease01((d - 0.41) / 0.44)
	var strain := sin(54.0 * d) * brake * (1.0 - slide)
	var swing := sin(20.0 * d) * (1.0 - ease01((d - 0.36) / 0.62))
	hips.position = Vector3(0, 0.8 - 0.43 * sink, 0.43 * slide - 0.09 * stop)
	torso.rotation = Vector3(-0.38 * brake + 0.68 * sink + 0.08 * strain, 0, 0)
	head.rotation = Vector3(-0.12 * brake + 0.41 * sink, 0, 0)
	leg_l.rotation = Vector3(1.52 * sqrt(sink), 0, 0.12 * sink)
	leg_r.rotation = Vector3(1.48 * sqrt(sink), 0, -0.12 * sink)
	arm_l.rotation = Vector3(-0.31 - 0.77 * brake + 0.33 * sink + 0.08 * strain, 0, 0.31)
	arm_r.rotation = Vector3(-0.31 - 0.62 * brake + 0.24 * sink - 0.08 * strain, 0, -0.31)
	_wheel_l.rotation.x = 0.24 * brake
	_wheel_r.rotation.x = 0.24 * brake
	_stack.rotation.x = -0.26 * brake + 0.47 * sink
	_pilot.rotation.x = -0.35 * sink
	_bell.rotation.z = 0.64 * swing
	_lantern.rotation = Vector3(-torso.rotation.x + 0.61 * swing, 0, 0.33 * swing)
	_track.position = Vector3(0, 0.6 - 0.45 * sink, 0.04 + hips.position.z)
	_track.rotation = Vector3(0.09, 0, 0.05) * (1.0 - sink)
	_cars.rotation.y = 1.3 * slide
	_stack_mat.emission_energy_multiplier *= 1.0 - sink
	_lamp_mat.emission_energy_multiplier *= 1.0 - sink


func on_revive() -> void:
	super()
	_last_stride = gait_phase
	_wheel_phase = 0.0
	_recall_pose(0.0)
