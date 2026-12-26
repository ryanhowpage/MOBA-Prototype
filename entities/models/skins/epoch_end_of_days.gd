extends "res://entities/models/epoch.gd"
## End Of Days (Flagship), a skin for Epoch: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _crown: Node3D  ## On the helmet: a loupe and cap, the sundial, then the spires of midnight. rotation.y turns the dial.
var _gnomon: Node3D  ## The sundial's pointer (second form) and the tall spire (third), on the crown.
## Behind the shoulders: coat tails, then the noon mantle, then the dial cloak.
## rotation.x swings it back (positive); the sides fold in round Y.
var _cloak: Node3D
var _cloak_l: Node3D
var _cloak_r: Node3D
## The clock hands on the dial cloak (third form; empty before). rotation.z turns one, 0 is twelve.
var _dial_hour: Node3D
var _dial_minute: Node3D
var _apron: Node3D  ## What hangs in front of the hips: apron, then stole. rotation.x swings it forward (negative).
var _chain: Node3D  ## The watch on its chain at the right hip. Hangs free.


func _build() -> void:
	super()
	_crown = pivot(Vector3(0, 0.15, 0), head)
	_cloak = pivot(Vector3(0, 0.74, -0.15), torso)
	_gnomon = pivot(Vector3(0, 0.08, 0), _crown)
	_cloak_l = pivot(Vector3(0.16, -0.04, 0), _cloak)
	_cloak_r = pivot(Vector3(-0.16, -0.04, 0), _cloak)
	_dial_hour = pivot(Vector3(0, -0.42, -0.16), _cloak)
	_dial_minute = pivot(Vector3(0, -0.42, -0.175), _cloak)
	_apron = pivot(Vector3(0, 0.08, 0.15), hips)
	_chain = pivot(Vector3(-0.20, 0.10, 0.10), hips)
	acts_recall = true
	motion_style({
		"breath": 0.0, "sway": 0.0, "fidget": "rock", "fidget_every": 10.0, "fidget_len": 2.0,
		"bounce": 0.0, "swagger": 0.5, "nod": 0.0, "hip_roll": 0.0, "tilt": 0.0, "crouch": 0.0,
		"atk_lean": 0.12, "atk_twist": 0.18, "atk_follow": 3.0,
		"cast_snap": 3.5, "cast_accent": "twist", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_restore_epoch()
	var free := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env())
	if _midnight > 0.0:
		free = 0.0
	var still := idle_weight() * free
	var run := move_blend * free
	var strike := smoothstep(0.08, 0.78, flourish())
	var tick := fposmod(time, 1.0)
	var wind := sin(TAU * smoothstep(0.0, 0.64, tick))
	var dawn := 1.0 if form == 1 else 0.0
	var glide := run if form == 3 else 0.0
	var pace := run - glide
	var swing := sin(gait_phase - 0.37) * pace
	var point := smoothstep(0.18, 0.49, flourish_t()) - smoothstep(0.64, 0.92, flourish_t())
	var listen := point * strike
	# Dawn brings the right hand to the watch on the left wrist. Noon
	# counts the beat at the hip. Midnight holds everything but the dial.
	var left := Vector3(-0.13, 0, 0.12)
	var right := Vector3(-0.13, 0, -0.12)
	var tilt := Vector3.ZERO
	if form == 1:
		left = Vector3(-1.36, -0.24, -0.17)
		right = Vector3(-1.51 + 0.074 * wind, 0.21, 0.12 + 0.045 * wind)
		tilt = Vector3(0.34, 0.16, 0.12)
		hand_r.rotation.z = 0.84 * wind * still * (1.0 - strike)
	elif form == 2:
		left = Vector3(-0.81, -0.23, -0.25)
		right = Vector3(-0.23 - 0.22 * exp(-9.0 * tick), 0, -0.24)
		_gnomon.rotation.y = -PI * 0.5 * (floorf(time) + smoothstep(0.88, 1.0, tick))
	if form != 2:
		_gnomon.rotation = Vector3.ZERO
	arm_l.rotation = arm_l.rotation.lerp(left.lerp(Vector3(-0.74, 0, 0.22), strike), still)
	arm_r.rotation = arm_r.rotation.lerp(right.lerp(Vector3(-2.79, 0.1, -0.36), strike), still)
	hand_r.rotation.x -= 0.51 * listen * still
	head.rotation = head.rotation.lerp(tilt.lerp(Vector3(-0.18, -0.54, 0.41), listen), still)
	torso.rotation = torso.rotation.lerp(Vector3(0.08 * dawn, -0.19 * listen, 0.045 * dawn * wind), still)
	hips.position.y += 0.017 * wind * dawn * still
	_dial_minute.rotation.z = -TAU * time / 5.0
	_dial_hour.rotation.z = -TAU * time / 60.0
	if form == 3 and halo_point < 0.0 and cast_pulse <= 0.0 and _midnight <= 0.0:
		halo_minute.rotation.z = 0.0
		halo_hour.rotation.z = 0.0
		halo.rotation.x = deg_to_rad(-28.0)
		halo.position.y = 0.92
		_core_mesh.scale = Vector3.ONE
		_caesium.emission_energy_multiplier = 2.4
		_hand_mat.emission_energy_multiplier = 3.4

	# Keep the planted stride. The lifted foot snaps through the middle
	# of its arc, while the last form travels without a visible footfall.
	for i in 2:
		var leg := leg_l if i == 0 else leg_r
		var phase := fposmod(gait_phase + i * PI - PI * 0.5, TAU) / PI
		if phase < 1.0:
			var beat := sin(PI * phase)
			leg.position.y += (0.1 - 0.04 * dawn) * beat * beat * pace
			leg.rotation.x += 0.14 * sin(TAU * phase) * beat * pace
		leg.position.y *= 1.0 - glide
		leg.rotation *= 1.0 - glide
	hips.position.y = lerpf(hips.position.y, hip_height + 0.065, glide)
	hips.position.x *= 1.0 - glide
	hips.rotation *= 1.0 - glide
	torso.rotation = torso.rotation.lerp(Vector3(0.08 * dawn, -0.13 * swing, -0.045 * swing), run)
	head.rotation *= 1.0 - run
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.16 - 0.56 * swing, 0, 0.16), run)
	arm_r.rotation = arm_r.rotation.lerp(Vector3(-0.16 + 0.56 * swing, 0, -0.16), run)
	var lash := 0.18 * maxf(attack_kick, cast_env())
	_chain.rotation = Vector3(0.13 * sin(time * PI) * dawn + 0.32 * swing + lash, 0, 0.12 * swing)
	_cloak.rotation = Vector3(0.19 * run + 0.06 * swing + lash, 0, 0.02 * wind * dawn)
	_cloak_l.rotation = Vector3(0.13 * run + 0.1 * swing, 0.14 * run, 0)
	_cloak_r.rotation = Vector3(0.13 * run - 0.1 * swing, -0.14 * run, 0)
	_apron.rotation.x = -0.18 * absf(swing)


func _restore_epoch() -> void:
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	if props.has("clock"):
		props["clock"].visible = false


func _recall_pose(w: float) -> void:
	if w <= 0.0 or time <= 0.0 or not props.has("clock"):
		return
	var p := clampf(recall_t / maxf(0.1, recall_t + recall_left - 1.5), 0.0, 1.0)
	var open := smoothstep(0.0, 0.13, p)
	var spin := clampf((p - 0.15) / 0.57, 0.0, 1.0)
	# Positive Y runs backwards. Both hands hit VI on the same frame.
	var rewind := spin * spin
	var minute := 7.0 * PI * rewind
	var hour := 3.0 * PI * rewind
	var bow := smoothstep(0.73, 0.87, p) - smoothstep(0.91, 1.0, p)
	var step_in := 1.0 - smoothstep(0.89, 1.5, recall_left)
	var through := 1.0 - smoothstep(0.46, 1.22, recall_left)
	var point := 1.0 - smoothstep(0.22, 0.69, recall_left)
	var lift := 1.0 - smoothstep(0.0, 0.43, recall_left)
	var clock: Node3D = props["clock"]
	clock.visible = open > 0.0
	clock.scale = Vector3.ONE * maxf(0.001, w * open * (1.1 - 0.99 * point))
	clock.position.y = 0.018 + 1.2 * lift
	clock.rotation.x = 0.94 * point
	props["clock/hour"].rotation.y = hour
	props["clock/minute"].rotation.y = minute
	var follow := sin(minute)
	var point_arm := Vector3(-1.13 + 0.43 * cos(minute), 0.53 * follow, -0.46 + 0.47 * follow)
	arm_r.rotation = arm_r.rotation.lerp(point_arm.lerp(Vector3(0.1, 0, -0.95), bow), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.52 + 0.42 * cos(hour), 0.42 * sin(hour), 0.55 + 0.33 * bow), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.13 + 0.46 * bow, 0.33 * follow, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.34 + 0.29 * bow, 0.62 * follow, 0.08 * sin(hour)), w)
	_dial_minute.rotation.z = lerp_angle(_dial_minute.rotation.z, minute, w)
	_dial_hour.rotation.z = lerp_angle(_dial_hour.rotation.z, hour, w)
	hips.position.x += w * (0.11 * bow - 0.13 * sin(PI * step_in))
	hips.position.z += w * (0.29 * open * (1.0 - step_in))
	hips.position.y += (0.06 * open - 0.23 * bow - 1.21 * through) * w
	leg_l.rotation.x += w * (0.69 * bow - 0.52 * sin(PI * step_in))
	leg_r.rotation.x -= 0.66 * bow * w
	leg_l.position.y += 0.19 * sin(PI * step_in) * w
	_apron.rotation.x -= 0.6 * bow * w
	_cloak.rotation.x += 0.48 * bow * w
	hips.scale = Vector3.ONE * (1.0 - 0.999 * through * w)
	hips.visible = through < 0.95 or w < 0.999
	if fx != null:
		fx.visible = hips.visible


func _death_extra(d: float) -> void:
	var jerk := smoothstep(0.13, 0.175, d) - smoothstep(0.18, 0.22, d)
	var tip := clampf((d - 0.31) / 0.55, 0.0, 1.0)
	var fall := 1.0 - pow(1.0 - tip, 2.0)
	var last := smoothstep(0.91, 0.945, d)
	position.y = 0.0
	rotation = Vector3.ZERO
	hips.position = Vector3(0, hip_height * cos(PI * 0.5 * fall) + 0.18 * fall, -0.19 * fall)
	hips.rotation = Vector3(PI * 0.5 * fall, 0, 0)
	torso.rotation = Vector3(0.18 * jerk, 0, 0)
	head.rotation = Vector3(0.14 * jerk, 0, -0.39 * fall)
	leg_l.rotation = Vector3(0, 0, 0.12 * fall)
	leg_r.rotation = Vector3(0, 0, -0.13 * fall)
	arm_l.rotation = Vector3(-0.84 + 1.04 * fall, 0, 0.44 + 0.33 * fall)
	arm_r.rotation = Vector3(-2.42 + 0.42 * jerk + 2.55 * fall, 0, -0.37 - 0.68 * fall)
	hand_r.rotation = Vector3(-0.49 * (1.0 - fall), 0, 0)
	_chain.rotation = Vector3(-0.21 * fall, 0, 0.09 * jerk)
	_apron.rotation.x = -0.09 * fall
	_cloak.rotation = Vector3(0.28 * sin(PI * fall), 0, 0)
	_cloak_l.rotation = Vector3(0, 0.39 * fall, 0)
	_cloak_r.rotation = Vector3(0, -0.39 * fall, 0)
	halo.position.y = 0.92
	halo.rotation = Vector3(-0.49 * (1.0 - fall), 0, 0)
	halo.scale = Vector3.ONE
	_gnomon.rotation.y = -1.08 * smoothstep(0.12, 0.46, d)
	var midnight := form == 3 and halo_point < 0.0
	halo_minute.rotation.z = (0.0 if midnight else _death_minute) - 1.8 * smoothstep(0.12, 0.36, d) - 0.52 * last
	halo_hour.rotation.z = (0.0 if midnight else _death_hour) - 0.94 * smoothstep(0.12, 0.54, d)
	var start := time - d * DEATH_TIME
	_dial_hour.rotation.z = lerp_angle(-TAU * start / 60.0, -1.07, smoothstep(0.12, 0.28, d))
	_dial_minute.rotation.z = lerp_angle(-TAU * start / 5.0, 2.37, smoothstep(0.12, 0.68, d))
	_core_mesh.scale = Vector3.ONE * (1.0 + 0.17 * jerk)


func on_revive() -> void:
	super()
	_restore_epoch()
