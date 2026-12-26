extends "res://entities/models/coupler.gd"
## Ghost Train, a skin for Coupler: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _bell: Node3D  ## The brass bell on the boiler, hung from its yoke. Rings on rotation.x.
var _funnel: Node3D  ## The smokestack, from its foot. Smoke comes from its mouth, 0.44 up.
var _wheels: Array[Node3D] = []  ## Spoked driving wheels at the hips, right and left. Turn on rotation.x.
var _door: Node3D  ## The smokebox door with the lamp, hinged at its left edge (+X). Opens on rotation.y, positive.
## Its lamp, in the middle of that door. The lens is `_lamp_mat`: dim that to put it out.
var _lamp: Node3D
## The cab's lit windows with their passengers: front, his left (+X), his right,
## back. There is only dark behind them, so scale one to nothing and it is out.
var _panes: Array[Node3D] = []
var _cab: Node3D  ## The whole cab, from the middle of its floor. The windows ride on it.
var _catcher: Node3D  ## The cowcatcher, hung from the front beam. Tips up on rotation.x, negative.


func _build() -> void:
	super()
	_bell = pivot(Vector3(0, 1.06, 0.19), torso)
	_funnel = pivot(Vector3(0, 0.89, 0.44), torso)
	for s in [-1.0, 1.0]:
		_wheels.append(pivot(Vector3(0.36 * s, 0.24, -0.06), torso))
	_door = pivot(Vector3(0.3, 0.55, 0.62), torso)
	_lamp = pivot(Vector3(-0.3, 0.085, 0.035), _door)
	_cab = pivot(Vector3(0, 0.3, -0.45), torso)
	for at in [Vector3(0, 0.715, 0.195), Vector3(0.435, 0.715, 0), Vector3(-0.435, 0.715, 0), Vector3(0, 0.715, -0.195)]:
		_panes.append(pivot(at, _cab))
	_catcher = pivot(Vector3(0, 0.02, 0.36), hips)
	acts_recall = true
	motion_style({
		"breath_rate": 1.35, "breath": 0.65, "sway_rate": 1.1, "sway": 0.6,
		"fidget": "tilt", "fidget_every": 9.5, "fidget_len": 2.2,
		"bounce": 0.12, "hip_roll": 0.16, "swagger": 0.5, "nod": 0.1, "tilt": 0.25,
		"atk_lean": 0.9, "atk_follow": 2.4,
		"cast_snap": 1.7, "cast_accent": "lean", "cast_amp": 1.3,
	})


const LENS := Vector3(-0.3, 0.085, 0.035)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var action := maxf(maxf(windup_blend, attack_kick), cast_env() if cast_pulse > 0.0 else 0.0)
	var calm := smoothstep(1.05, 1.4, _r_t) * (1.0 - ease01(action * 3.0))
	var run := move_blend
	var sway := sin(time * 1.35)
	var crank := gait_phase * 2.0
	var chuff := pow(0.5 + 0.5 * cos(2.0 * crank), 3.0) * run
	var whistle := flourish()
	var pull := smoothstep(0.28, 0.41, flourish_t())
	var jolt := sin(PI * smoothstep(0.29, 0.51, flourish_t())) * whistle
	var rock := 0.071 * sway * (1.0 - run) + 0.045 * gait_wave()
	torso.rotation = torso.rotation.lerp(Vector3(0.025 * cos(time * 1.35) + 0.18 * run + 0.064 * chuff - 0.23 * jolt, 0.05 * sway, rock), calm)
	torso.position.y = (-0.044 * chuff + 0.074 * jolt) * calm
	head.rotation.x = lerpf(head.rotation.x, -0.45 * whistle, calm)
	_arm(arm_l, Vector3(-0.29 - 0.22 * sin(crank) * run - (2.37 - 1.43 * pull) * whistle, 0, 0.24 + 0.12 * cos(crank) * run + 0.38 * whistle), calm)
	_arm(arm_r, Vector3(-0.29 + 0.22 * sin(crank) * run, 0, -0.24 + 0.12 * cos(crank) * run - 0.24 * jolt), calm)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_wheels[i].rotation.x = crank + side * 0.15
		_hang[i].rotation.z += (0.26 * sin(time * 1.35 - 0.7 - i) + 0.18 * gait_wave(-0.8)) * calm
		_buffers[i].position.z += 0.083 * side * sin(crank - 0.9) * run * calm
	_bell.rotation.x = 0.18 * sway + 0.42 * sin(crank - 0.6) * run + 1.07 * sin(flourish_t() * 23.0) * whistle
	_funnel.rotation.x = -0.11 * chuff + 0.19 * jolt + 0.11 * action
	_cab.rotation = Vector3(-0.047 * chuff + 0.09 * jolt, 0, -0.49 * rock)
	_catcher.rotation.x = -0.15 * chuff - 0.25 * action - 0.2 * jolt
	_door.rotation.y = 0.08 + 0.074 * sin(time * 1.22) + 0.17 * whistle
	_lamp.transform = Transform3D(Basis.from_euler(Vector3(-0.08 - 0.39 * jolt, 0.52 * sin(time * 1.12 - 0.62) * (1.0 - run), -rock)), LENS)
	_lamp_mat.emission_energy_multiplier += 3.7 * jolt
	# A passenger crosses the front, left, rear and right windows.
	for i in 4:
		var order := 3 if i == 2 else 2 if i == 3 else i
		var light := smoothstep(-0.32, 0.76, cos(time * 1.55 - order * PI * 0.5))
		_panes[i].scale = Vector3.ONE * (0.005 + 0.995 * maxf(light, action))


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var tunnel: Node3D = props["tunnel"]
	tunnel.visible = w > 0.0
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		tunnel.transform = Transform3D.IDENTITY
		return
	var t := recall_t
	var left := recall_left
	var reach := smoothstep(0.0, 0.4, t)
	var yank := smoothstep(0.38, 0.59, t)
	var whistle := reach * (1.0 - smoothstep(0.73, 1.16, t))
	var jolt := sin(PI * smoothstep(0.36, 0.77, t))
	var emerge := smoothstep(0.43, 1.91, t)
	var glance := smoothstep(0.96, 1.67, t) * (1.0 - smoothstep(1.92, 2.81, t))
	var lift := 1.0 - smoothstep(0.0, 1.18, left)
	# Six separate reverse strokes. End against the clock for both maps.
	var progress := clampf((t - 2.25) / maxf(0.4, t + left - 3.45), 0.0, 1.0)
	var stroke := progress * 6.0
	var phase := fposmod(stroke, 1.0)
	var retreat := (floorf(stroke) + smoothstep(0.04, 0.78, phase)) / 6.0
	var chuff := sin(PI * smoothstep(0.0, 0.84, phase))
	var dark := smoothstep(0.08, 0.98, retreat)
	var vanish := smoothstep(0.48, 1.0, retreat)
	var size := 1.0 - w * (0.51 * retreat + 0.483 * vanish)
	tunnel.position = Vector3(0, 1.04 * lift, -0.7 * (1.0 - emerge)) * w
	tunnel.scale = Vector3.ONE * maxf(0.001, w * emerge)
	hips.position = hips.position.lerp(Vector3(0, hip_height + 0.06 * jolt + 0.094 * chuff + 1.04 * lift, -0.71 * retreat), w)
	hips.scale = Vector3.ONE * size
	if fx != null:
		fx.visible = dark * w < 0.56
	torso.rotation = torso.rotation.lerp(Vector3(-0.31 * jolt - 0.24 * glance - 0.17 * chuff, 0.84 * glance, 0.06 * chuff), w)
	torso.position.y *= 1.0 - w
	_arm(arm_l, Vector3(-0.28 - (2.4 - 1.51 * yank) * whistle - 0.4 * chuff, 0, 0.27 + 0.31 * whistle), w)
	_arm(arm_r, Vector3(-0.23 + 0.29 * chuff, 0, -0.28 - 0.31 * jolt), w)
	_funnel.rotation.x = lerpf(_funnel.rotation.x, 0.26 * jolt - 0.15 * chuff, w)
	_bell.rotation.x = lerpf(_bell.rotation.x, sin(t * 16.0) * whistle + 0.56 * chuff, w)
	_cab.rotation = _cab.rotation.lerp(Vector3(0.15 * chuff, 0, 0), w)
	for wheel in _wheels:
		wheel.rotation.x = lerp_angle(wheel.rotation.x, -TAU * retreat * 2.0, w)
	for pane in _panes:
		pane.scale *= 1.0 - 0.997 * dark * w
	_door.rotation.y = lerpf(_door.rotation.y, 1.13 * glance, w)
	_lamp.rotation = _lamp.rotation.lerp(Vector3(-0.34 * jolt, 0.82 * glance, 0), w)
	# The brass lens is parented to the door. Let the engine disappear
	# behind it without losing the last light in the black arch.
	var door := hips.transform * torso.transform * _door.transform
	var rim := door * LENS
	# Keep the lens in front of the receding door until the hull clears it.
	var target := Vector3(0, 0.89 + 1.04 * lift, maxf(-0.59, rim.z + 0.018))
	_lamp.position = LENS.lerp(door.affine_inverse() * target, vanish * w)
	_lamp.scale = Vector3.ONE * lerpf(1.0, 0.55 / size, vanish * w)
	_lamp_mat.emission_energy_multiplier = lerpf(_lamp_mat.emission_energy_multiplier, 3.0 + 3.4 * jolt + 2.5 * vanish, w)
	_glow_mat.emission_energy_multiplier *= 1.0 - dark * w
	_stack_mat.emission_energy_multiplier *= 1.0 - dark * w


func _death_extra(d: float) -> void:
	super(d)
	# Brake before the weight of the boiler comes down. The feet fold
	# back under the cab and the buffers catch the final forward pitch.
	rotation = Vector3.ZERO
	position.y = 0.0
	var brake := 1.0 - pow(1.0 - clampf(d / 0.29, 0.0, 1.0), 2.0)
	var sink := smoothstep(0.17, 0.56, d)
	var knock := sin(PI * clampf((d - 0.56) / 0.14, 0.0, 1.0))
	var swing := sin(18.0 * d) * (1.0 - smoothstep(0.22, 0.95, d))
	var fade := 1.0 - smoothstep(0.72, 0.99, d)
	var pitch := 1.28 * sink
	hips.position = Vector3(0, hip_height * cos(pitch) + 0.17 * sin(pitch) + 0.035 * knock, 0.23 * brake)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(pitch, 0.06 * sink, 0)
	leg_r.rotation = Vector3(pitch, -0.06 * sink, 0)
	torso.position.y = 0.0
	torso.rotation = Vector3(0.14 * brake + 0.21 * sink - 0.07 * knock, 0, 0)
	head.rotation = Vector3(0.23 * sink, 0, 0)
	arm_l.rotation = Vector3(-0.29 - 1.13 * sink, 0, 0.24 + 0.19 * sink)
	arm_r.rotation = Vector3(-0.29 - 1.13 * sink, 0, -0.24 - 0.19 * sink)
	for i in 2:
		_wheels[i].rotation.x = 0.36 * smoothstep(0.0, 0.08, d)
		_hang[i].rotation = Vector3(0.51 * sink + 0.26 * swing, 0, 0)
	_bell.rotation.x = 0.74 * swing
	_cab.rotation = Vector3(-0.12 * knock, 0, 0)
	_funnel.rotation.x = 0.14 * sink + 0.12 * knock
	_catcher.rotation.x = -0.32 * sink
	_door.rotation.y = 0.38 * brake + 0.28 * swing
	_lamp.rotation = Vector3(0.31 * sink, 0.75 * swing, 0.22 * swing)
	for i in 4:
		var off := 0.22 + 0.14 * i
		_panes[i].scale = Vector3.ONE * (1.0 - 0.997 * smoothstep(off, off + 0.11, d))
	_glow_mat.emission_energy_multiplier = 1.6 * (1.0 - smoothstep(0.65, 0.79, d))
	_stack_mat.emission_energy_multiplier = 1.4 * (1.0 - smoothstep(0.29, 0.63, d))
	_lamp_mat.emission_energy_multiplier = (2.3 + 0.35 * swing) * fade
	_lamp_mat.albedo_color = Color(0.025, 0.03, 0.045).lerp(_lamp_mat.emission, fade)


func on_revive() -> void:
	super()
	_lamp_mat.albedo_color = _lamp_mat.emission
	_recall_pose(0.0)
