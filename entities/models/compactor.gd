extends ChampionModel
## Compactor, Tank (Kestrel): a walking trash compactor from Dock Three. A
## tall, dented yellow-green steel hopper whose front is two toothed doors, a
## row of five work lamps for eyes, a cube of pressed scrap riding in the open
## top, heavy hydraulic arms with flat pressing plates and short piston legs.
## Idle: it chews slowly and looks about with its lamps. Walk: a rolling
## stomp that rattles the doors. Attack: a plate swung overhead and slapped
## down. Q Scrap Cube leans back and pops the doors as the ram spits a cube;
## W Climb In kneels and scoops an ally in; E Snap Shut spreads the doors and
## arms wide and slams them; R Full Load lunges over the target, shuts, and
## presses twice while it holds them. Death: the lamps go out one flicker at
## a time, the doors fall open and it sits down.

const LAMP := Color(1.0, 0.94, 0.72)
const WARN := Color(1.0, 0.5, 0.16)
const BAY := Color(0.9, 0.95, 0.35)

var _lamp_mat: StandardMaterial3D
var _warn_mat: StandardMaterial3D
## The lights inside the hopper, seen when the doors open.
var _bay_mat: StandardMaterial3D
## The doors, hinged on the outer front corners. The left one opens with a
## positive turn on Y, the right one with a negative turn.
var _door_l: Node3D
var _door_r: Node3D
## The press plate inside: slides forward along +Z, up to RAM_TRAVEL.
var _ram: Node3D
const RAM_TRAVEL := 0.33
## The scrap cube in the open top.
var _cube: Node3D
## The warning beacon on the roof (turns).
var _warn: Node3D
## The brass oil can hanging at its back.
var _can: Node3D
var _foot_l: Node3D
var _foot_r: Node3D

## Who is inside: 0 nobody, 1 an ally (Climb In), 2 an enemy (Full Load).
var holding := 0
## 0..1 how settled the held pose is.
var _hold_blend := 0.0
## Seconds since the last cast that opened the doors to let someone out, the
## last bite of the passive, and the last press on somebody held.
var _spit_t := 99.0
var _chew_t := 99.0
var _press_t := 99.0
var _turn := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	humanoid({"hip": 0.56, "hip_w": 0.27, "leg_w": 0.2, "torso_w": 1.0, "torso_h": 0.92, "torso_d": 0.76, "head_r": 0.0, "arm_w": 0.2, "arm_len": 0.7})
	stride = 0.6
	step_scale = 1.45
	arm_swing = 0.2
	lean = 0.05
	foot_lift = 0.07
	motion_style({
		"breath_rate": 1.3, "breath": 1.1, "sway_rate": 0.55, "sway": 0.7,
		"fidget": "rock", "fidget_every": 5.4, "fidget_len": 1.3, "bounce": 0.7,
		"hip_roll": 0.62, "swagger": 0.5, "nod": 0.12, "tilt": 0.35, "crouch": 0.02,
		"atk_lean": 0.5, "atk_twist": 0.3, "atk_recoil": 0.1, "atk_follow": 2.7,
		"cast_snap": 2.0, "cast_accent": "recoil", "cast_amp": 0.2,
	})
	_lamp_mat = DarkRelay.glow_mat(LAMP, 2.0)
	_warn_mat = DarkRelay.glow_mat(WARN, 1.0)
	_bay_mat = DarkRelay.glow_mat(BAY, 1.0)
	var steel := DarkRelay.hull_mat(Color(0.56, 0.58, 0.61))
	var dark := mat_trim
	arm_l.position = Vector3(0.61, 0.8, 0.0)
	arm_r.position = Vector3(-0.61, 0.8, 0.0)
	hand_l.position = Vector3(0.19, -0.68, 0.0)
	hand_r.position = Vector3(-0.19, -0.68, 0.0)
	# Hopper mouth, funnel and brow of lamps.
	part(box(0.84, 0.78, 0.02), dark, Vector3(0, 0.53, 0.385), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.8, 0.24, 0.64), mat_hull, Vector3(0, 1.17, -0.04), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.42, 0.03, 0.03), mat_team, Vector3(0, -0.02, 0.39), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.66, 0.52, 0.2), dark, Vector3(0, 0.53, -0.48), Vector3.ZERO, Vector3.ONE, torso)
	for side in [-1.0, 1.0]:
		part(cyl(0.05, 0.05, 0.62, 10), steel, Vector3(0.25 * side, 1.1, -0.56), Vector3.ZERO, Vector3.ONE, torso)
		part(box(0.02, 0.62, 0.03), _bay_mat, Vector3(0.4 * side, 0.53, 0.26), Vector3.ZERO, Vector3.ONE, torso)
	head.position = Vector3(0, 1.14, 0.35)
	part(box(0.76, 0.17, 0.16), dark, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	for i in 5:
		part(sphere(0.045 if i % 2 == 0 else 0.065, 10), _lamp_mat, Vector3(-0.29 + 0.145 * i, 0, 0.09), Vector3.ZERO, Vector3(1, 1, 0.5), head)
	for arm in [arm_l, arm_r]:
		var s := 1.0 if arm == arm_l else -1.0
		part(cyl(0.16, 0.16, 0.2, 14), mat_hull, Vector3.ZERO, Vector3(0, 0, 90), Vector3.ONE, arm)
		var hand: Node3D = hand_l if arm == arm_l else hand_r
		part(box(0.38, 0.36, 0.11), mat_hull, Vector3(0, -0.16, 0), Vector3.ZERO, Vector3.ONE, hand)
		part(box(0.3, 0.29, 0.05), steel, Vector3(0, -0.15, 0.07), Vector3.ZERO, Vector3.ONE, hand)
		part(cyl(0.09, 0.09, 0.24, 12), steel, Vector3(0.18 * s, -0.37, 0), Vector3(0, 0, 90), Vector3.ONE, arm)
	_door_l = pivot(Vector3(0.49, 0.53, 0.365), torso)
	_door_r = pivot(Vector3(-0.49, 0.53, 0.365), torso)
	part(box(0.47, 0.88, 0.07), mat_hull, Vector3(-0.245, 0, 0), Vector3.ZERO, Vector3.ONE, _door_l)
	part(box(0.47, 0.88, 0.07), mat_hull, Vector3(0.245, 0, 0), Vector3.ZERO, Vector3.ONE, _door_r)
	_ram = pivot(Vector3(0, 0.53, -0.27), torso)
	part(box(0.78, 0.74, 0.05), steel, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _ram)
	_cube = pivot(Vector3(0, 1.33, -0.04), torso)
	part(box(0.42, 0.42, 0.42), steel, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _cube)
	_warn = pivot(Vector3(-0.435, 1.09, 0.29), torso)
	part(sphere(0.045, 10), _warn_mat, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3.ONE, _warn)
	_can = pivot(Vector3(-0.4, 0.66, -0.5), torso)
	part(cyl(0.05, 0.06, 0.12, 10), steel, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3.ONE, _can)
	_foot_l = pivot(Vector3(0, -0.42, 0), leg_l)
	_foot_r = pivot(Vector3(0, -0.42, 0), leg_r)
	for foot in [_foot_l, _foot_r]:
		part(box(0.3, 0.13, 0.44), mat_hull, Vector3(0, -0.07, 0.04), Vector3.ZERO, Vector3.ONE, foot)


## Someone went in (1 an ally, 2 an enemy) or came out (0).
func set_holding(kind: int) -> void:
	if kind == holding:
		return
	if kind == 0:
		_spit_t = 0.0
	holding = kind


## The passive ate a scrap of something that died nearby.
func chew() -> void:
	_chew_t = 0.0


## The press closed on the enemy inside.
func press() -> void:
	_press_t = 0.0


func on_revive() -> void:
	super.on_revive()
	holding = 0
	_hold_blend = 0.0
	_spit_t = 99.0
	_chew_t = 99.0
	_press_t = 99.0
	_doors(0.0)
	_ram.position.z = -0.27
	_cube.position = Vector3(0, 1.33, -0.04)
	_cube.rotation = Vector3.ZERO


func _doors(open: float) -> void:
	_door_l.rotation.y = open
	_door_r.rotation.y = -open


func _pose(delta: float) -> void:
	if dying:
		if death_t == 0.0 or _shutdown.is_empty():
			_freeze_press()
			_blend_left = 0.0
			_prev_pulse = 0.0
		return
	if cast_pulse > _prev_pulse and _prev_pulse > 0.0:
		_remember()
		_blend_left = BLEND
	_prev_pulse = cast_pulse
	pose_humanoid()
	leg_l.position.z = -sin(leg_l.rotation.x) * hip_height * (step_scale - 1.0) if stride_scale > 0.0 else 0.0
	leg_r.position.z = -sin(leg_r.rotation.x) * hip_height * (step_scale - 1.0) if stride_scale > 0.0 else 0.0
	_spit_t += delta
	_chew_t += delta
	_press_t += delta
	_hold_blend = move_toward(_hold_blend, 1.0 if holding > 0 else 0.0, delta * 6.0)
	hand_l.rotation = Vector3.ZERO
	hand_r.rotation = Vector3.ZERO
	arm_l.rotation = Vector3.ZERO
	arm_r.rotation = Vector3.ZERO
	_ram.position.z = -0.27
	_cube.position = Vector3(0, 1.33, -0.04)
	_cube.rotation = Vector3.ZERO
	if time == 0.0:
		_doors(0.0)
		return
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var safe := ease01(_hold_blend) if holding == 1 else 0.0
	var busy := maxf(windup_blend, maxf(attack_kick, cast_pulse))
	var free := still * (1.0 - ease01(busy * 2.5)) * (1.0 - _hold_blend)
	var wave := gait_wave()
	var lag := gait_wave(-0.68)
	var land := gait_wave(-0.21)
	var stomp := land * land * (1.0 - 0.76 * safe)
	var chatter := lag * lag * (1.0 - safe)
	# The short pistons take the load first, the loose metal catches up.
	torso.rotation.z += 0.082 * wave * run * (1.0 - 0.82 * safe)
	torso.rotation.x += 0.046 * stomp
	hips.position.y -= 0.007 * stomp
	var breath := sin(time * 1.3) * free
	arm_l.rotation = Vector3(-0.26 - 0.25 * wave * run - 0.07 * breath, 0.0, 0.11 + 0.05 * run + 0.04 * breath)
	arm_r.rotation = Vector3(-0.26 + 0.25 * wave * run - 0.07 * breath, 0.0, -0.11 - 0.05 * run - 0.04 * breath)
	hand_l.rotation.x = 0.14 * lag * run
	hand_r.rotation.x = -0.14 * lag * run
	head.rotation.y += 0.26 * sin(time * 0.84) * free
	head.rotation.x -= 0.055 * stomp
	var bite := pow(0.5 + 0.5 * sin(time * 2.72), 3.0) * free
	var open := 0.04 + 0.24 * bite + 0.095 * chatter
	_ram.position.z += 0.06 * bite
	_cube.position.y += 0.035 * chatter - 0.044 * bite
	_cube.rotation.z = 0.08 * lag * run
	_can.rotation = Vector3(-0.39 * lag * run - 0.11 * run, 0.0, 0.26 * lag * run + 0.08 * sin(time * 1.7) * still)
	var f := flourish() * (1.0 - _hold_blend)
	if f > 0.0:
		# A reluctant scrap: shake it loose, take a big bite and latch.
		var u := flourish_t()
		var shake := sin(TAU * 3.0 * u) * f
		var close := ease01((u - 0.48) / 0.13)
		head.rotation.z += 0.17 * shake
		_cube.rotation.x += 0.27 * shake
		_cube.position.y += (0.13 * shake - 0.22 * close * f)
		torso.rotation.x += (0.37 * close - 0.17) * f
		arm_l.rotation.z += 0.42 * f
		arm_r.rotation.z -= 0.42 * f
		open = lerpf(open, 0.85 * (1.0 - close), f)
	open = _slap(open)
	if _chew_t < 0.5:
		var u := _chew_t / 0.5
		open = maxf(open, 0.55 * absf(sin(TAU * u)) * (1.0 - u * 0.5))
		_cube.position.y += 0.05 * sin(PI * u)
	var warn := 0.25
	if _hold_blend > 0.0:
		open = _hold(open)
		warn = lerpf(warn, 2.6 if holding == 2 else 1.4, _hold_blend)
	if _spit_t < 0.55:
		open = _spit(open)
	if cast_pulse > 0.0:
		open = _cast_pose(open)
		if cast_key == "R":
			warn = lerpf(warn, 2.6, cast_env())
	_ram.position.z = clampf(_ram.position.z, -0.27, -0.27 + RAM_TRAVEL)
	_doors(open)
	if _blend_left > 0.0:
		_blend_left = maxf(0.0, _blend_left - delta)
		var w := ease01(1.0 - _blend_left / BLEND)
		for i in _joints.size():
			_joints[i].transform = _from[i].interpolate_with(_joints[i].transform, w)
	_turn += delta * (2.0 + 9.0 * clampf(warn - 0.25, 0.0, 1.0))
	_warn.rotation.y = _turn
	_warn_mat.emission_energy_multiplier = warn * (0.75 + 0.35 * sin(_turn * 2.0))
	_bay_mat.emission_energy_multiplier = 0.5 + 2.0 * clampf(open, 0.0, 1.0)
	_lamp_mat.emission_energy_multiplier = 1.8 + 0.7 * windup_blend + 1.2 * cast_env() * float(cast_pulse > 0.0)
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.08
		_lamp_mat.emission_energy_multiplier *= 0.6 + 0.4 * sin(time * 23.0)
	_level_foot(leg_l, _foot_l)
	_level_foot(leg_r, _foot_r)


## The right plate rises behind the hopper. Plant the front boot and
## turn the shoulder through the swing so the fingers reach on release.
func _slap(open: float) -> float:
	if windup_blend <= 0.0 and attack_kick <= 0.0:
		return open
	var yield_to_cast := ease01(cast_t() / 0.14) * cast_env() if cast_pulse > 0.0 else 0.0
	var free := (1.0 - _hold_blend) * (1.0 - yield_to_cast)
	var hit := ease01(attack_kick / 0.78) * free
	var cock := ease01(windup_blend) * (1.0 - ease01(attack_kick * 2.0)) * free
	var follow := ease01((0.86 - attack_kick) / 0.38)
	var step_in := (0.4 * hit + 0.11 * cock) * idle_weight()
	hips.position.z += step_in
	hips.position.y -= 0.065 * hit
	leg_l.rotation.x += 0.95 * step_in
	leg_r.rotation.x -= 1.18 * step_in
	torso.rotation.x += (0.96 - 0.10 * follow) * hit - 0.22 * cock
	torso.rotation.y += (0.58 + 0.17 * follow) * hit - 0.36 * cock
	head.rotation.y += 0.22 * cock - 0.46 * hit
	head.rotation.x -= 0.34 * hit
	_arm(arm_r, Vector3(-2.87, -0.12, -0.31), cock)
	_arm(arm_l, Vector3(-0.72, -0.21, 0.32), cock)
	_arm(arm_l, Vector3(0.42, 0.0, 0.53), hit)
	# Keep the plate level in world pitch even as the shoulders roll.
	var flat := Basis.from_euler(Vector3(-1.24 + 0.16 * follow, -0.095, 0.26))
	var reach := (hips.basis * torso.basis).inverse() * flat
	if hit > 0.0:
		# Plain turns only: the body may be squashed a little here.
		arm_r.basis = arm_r.basis.orthonormalized().slerp(reach.orthonormalized(), hit)
	hand_r.rotation.x -= 0.38 * cock
	hand_r.rotation.x += (0.08 + 0.16 * follow) * hit
	_cube.position.y += 0.09 * sin(PI * follow) * hit
	_can.rotation.x -= 0.5 * hit
	return open + 0.16 * hit


## The same arms cradle an ally or fight to keep a struggling load in.
func _hold(open: float) -> float:
	var w := ease01(_hold_blend)
	var enemy := holding == 2
	var strain := pow(0.5 + 0.5 * sin(time * 15.0), 3.0) if enemy else 0.0
	var squeeze := 0.0
	if _press_t < 0.38:
		squeeze = ease01(_press_t / 0.095) * (1.0 - ease01((_press_t - 0.12) / 0.26))
		strain *= 1.0 - squeeze
	var hug := (0.61 + 0.21 * squeeze - 0.19 * strain) if enemy else 0.49
	_arm(arm_l, Vector3(-1.09, -hug, 0.05), w)
	_arm(arm_r, Vector3(-1.09, hug, -0.05), w)
	hand_l.rotation = hand_l.rotation.lerp(Vector3(0.2, -1.09, 0.0), w)
	hand_r.rotation = hand_r.rotation.lerp(Vector3(0.2, 1.09, 0.0), w)
	torso.rotation.x += (0.05 + 0.21 * squeeze - 0.09 * strain) * w
	torso.rotation.z += 0.09 * strain * w
	head.rotation.x += (0.13 + 0.17 * squeeze) * w
	_ram.position.z = lerpf(_ram.position.z, -0.27 + RAM_TRAVEL * squeeze, w)
	hips.position.y -= 0.078 * squeeze * w
	leg_l.rotation.z += 0.22 * squeeze * w
	leg_r.rotation.z -= 0.22 * squeeze * w
	_cube.position.y += (0.09 * strain - 0.12 * squeeze) * w
	_can.rotation.x -= 0.32 * squeeze * w
	return lerpf(open, 0.19 * strain, w)


## Let the doors clear the ejector before it fires.
func _spit(open: float) -> float:
	var u := _spit_t / 0.55
	var burst := ease01(u / 0.14) * (1.0 - ease01((u - 0.43) / 0.57))
	var punch := ease01((u - 0.07) / 0.14) * (1.0 - ease01((u - 0.32) / 0.44))
	_ram.position.z = lerpf(_ram.position.z, -0.27 + RAM_TRAVEL, punch)
	torso.rotation.x -= 0.29 * punch
	_arm(arm_l, Vector3(-0.35 + 0.39 * punch, 0.0, 1.11), burst)
	_arm(arm_r, Vector3(-0.35 + 0.39 * punch, 0.0, -1.11), burst)
	return lerpf(open, 1.86, burst)


func _cast_pose(open: float) -> float:
	var t := cast_t()
	var w := ease01(t / 0.18) * cast_env()
	var plant := idle_weight() * w
	match cast_key:
		"Q":
			# Unlock the mouth just ahead of the ram, then recoil on the heels.
			var pop := ease01(t / 0.13) * (1.0 - ease01((t - 0.43) / 0.38))
			var punch := ease01((t - 0.06) / 0.13) * (1.0 - ease01((t - 0.29) / 0.44))
			var recoil := ease01((t - 0.14) / 0.17) * (1.0 - ease01((t - 0.31) / 0.57))
			_ram.position.z += RAM_TRAVEL * punch
			torso.rotation.x -= 0.12 * pop + 0.24 * recoil
			hips.position.z -= 0.13 * recoil * idle_weight()
			leg_l.rotation.x -= 0.28 * recoil * idle_weight()
			leg_r.rotation.x += 0.18 * recoil * idle_weight()
			_arm(arm_l, Vector3(-0.43 + 0.83 * recoil, 0.0, 0.79), w)
			_arm(arm_r, Vector3(-0.43 + 0.83 * recoil, 0.0, -0.79), w)
			head.rotation.x += 0.27 * recoil
			_cube.position.y -= 0.35 * sin(PI * ease01(t / 0.88))
			_can.rotation.x += 0.52 * recoil
			return lerpf(open, 1.78, pop)
		"W":
			# Scoop low, draw both plates up to the hatch, close gently.
			var scoop := ease01((t - 0.17) / 0.43)
			var bow := 1.0 - 0.82 * scoop
			hips.position.y -= 0.15 * plant * bow
			torso.rotation.x += (0.42 * bow - 0.15 * scoop) * w
			head.rotation.x += 0.27 * w
			leg_l.rotation.z += 0.33 * plant
			leg_r.rotation.z -= 0.33 * plant
			var lift := lerpf(-0.89, -1.35, scoop)
			var fold := lerpf(0.32, -0.64, scoop)
			_arm(arm_l, Vector3(lift, fold, 0.44 * bow), w)
			_arm(arm_r, Vector3(lift, -fold, -0.44 * bow), w)
			hand_l.rotation.y = -1.17 * scoop * w
			hand_r.rotation.y = 1.17 * scoop * w
			return lerpf(open, 1.6 * (1.0 - ease01((t - 0.38) / 0.36)), w)
		"E":
			# Arms clear the doors first. The latch hits, the lamps ring.
			var slam := ease01((t - 0.23) / 0.15)
			var ring := clampf((t - 0.38) / 0.5, 0.0, 1.0)
			var shock := sin(TAU * 2.0 * ring) * (1.0 - ring)
			var span := lerpf(0.84, -0.65, slam)
			_arm(arm_l, Vector3(-1.24, span, 0.84 * (1.0 - slam)), w)
			_arm(arm_r, Vector3(-1.24, -span, -0.84 * (1.0 - slam)), w)
			hand_l.rotation.y = -1.41 * w
			hand_r.rotation.y = 1.41 * w
			torso.rotation.x += lerpf(-0.21, 0.34, slam) * w
			hips.position.z += 0.14 * slam * plant
			hips.position.y -= 0.058 * slam * w
			head.rotation.z += 0.23 * shock
			_cube.position.y += 0.13 * sin(PI * ring)
			_can.rotation.z -= 0.42 * shock
			return lerpf(open, 2.03 * (1.0 - slam) + 0.12 * shock * shock, w)
		"R":
			# Rear up, drop the whole hopper over the target, then clamp
			# at the kit's half-second swallow. The hold takes over here.
			var dive := ease01((t - 0.18) / 0.32)
			var latch := ease01((t - 0.51) / 0.16)
			var gather := lerpf(-2.39, -1.12, dive)
			var spread := lerpf(0.44, -0.66, latch)
			_arm(arm_l, Vector3(gather, spread, 0.73 * (1.0 - latch)), w)
			_arm(arm_r, Vector3(gather, -spread, -0.73 * (1.0 - latch)), w)
			hand_l.rotation.y = -1.03 * latch * w
			hand_r.rotation.y = 1.03 * latch * w
			torso.rotation.x += lerpf(-0.35, 0.69, dive) * w
			head.rotation.x += (0.23 - 0.48 * dive) * w
			hips.position.z += 0.37 * dive * plant
			hips.position.y -= 0.1 * dive * plant
			leg_l.rotation.x += 0.49 * dive * plant
			leg_r.rotation.x -= 0.54 * dive * plant
			_cube.position.y += 0.15 * sin(PI * dive) * w
			_can.rotation.x -= 0.68 * dive * w
			return lerpf(open, 2.09 * (1.0 - latch), w)
	return open


## Keeps a planted sole flat when the hips sink (see Klaxon).
func _level_foot(leg: Node3D, foot: Node3D) -> void:
	var reach := -foot.position.y * cos(leg.rotation.x)
	if dying or reach <= 0.001:
		foot.rotation.x = 0.0
		return
	var run := minf(stride_scale, 1.0)
	var floor_y := (hip_height + foot.position.y) * lerpf(1.0, cos(leg.rotation.x), run)
	var sink := floor_y - hips.position.y - leg.position.y + reach
	var over := maxf(sink - SculptedBody.SINK_FREE, 0.0)
	var rise := over - SculptedBody.SINK_GIVE * tanh(over / SculptedBody.SINK_GIVE)
	var bend := acos(clampf(1.0 - rise / reach, 0.0, 1.0))
	foot.rotation.x = -bend * lerpf(1.0, smoothstep(SculptedBody.SINK_FREE, 0.09, sink), run)


# The pose a new cast cut short, and how long it still shows through.
const BLEND := 0.1
var _joints: Array[Node3D] = []
var _from: Array[Transform3D] = []
var _blend_left := 0.0
var _prev_pulse := 0.0


func _remember() -> void:
	if _joints.is_empty():
		_joints.assign([hips, torso, head, arm_l, arm_r, hand_l, hand_r, leg_l, leg_r, _can, _cube, _door_l, _door_r, _ram])
		_from.resize(_joints.size())
	for i in _joints.size():
		_from[i] = _joints[i].transform


## Capture once before pose_humanoid resets an interrupted step or slap.
var _shutdown: Dictionary = {}


func _freeze_press() -> void:
	_shutdown.clear()
	for part_node in [hips, torso, head, arm_l, arm_r, hand_l, hand_r, leg_l, leg_r, _foot_l, _foot_r, _can, _cube, _door_l, _door_r, _ram]:
		# Plain turns: _settle blends them, and a part may be stretched mid-move.
		_shutdown[part_node] = Transform3D(part_node.basis.orthonormalized(), part_node.position)


func _settle(node: Node3D, angles: Vector3, weight: float) -> void:
	var start: Transform3D = _shutdown[node]
	node.basis = start.basis.slerp(Basis.from_euler(angles), weight)


## The pistons bleed down, the latch gives, then the loose scrap rolls
## against one lip. No running clock advances after the machine stops.
func _death_extra(d: float) -> void:
	scale = Vector3.ONE
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	var loose := ease01(d / 0.24)
	var sit := ease01((d - 0.1) / 0.33)
	var thud := sin(PI * clampf((d - 0.43) / 0.13, 0.0, 1.0))
	var tip := ease01((d - 0.42) / 0.29)
	var side := float(death_side)
	var start: Transform3D = _shutdown[hips]
	hips.position = start.origin.lerp(Vector3(0, hip_height - 0.36 * sit + 0.044 * thud, -0.13 * sit), loose)
	_settle(hips, Vector3.ZERO, loose)
	_settle(torso, Vector3(-0.14 * sit + 0.39 * tip, 0.0, 0.11 * tip * side), loose)
	_settle(head, Vector3(0.39 * tip + 0.1 * thud, -0.14 * side, 0.14 * tip * side), loose)
	_settle(leg_l, Vector3(-1.3 * sit, 0.22 * sit, 0.0), loose)
	_settle(leg_r, Vector3(-1.3 * sit, -0.22 * sit, 0.0), loose)
	var left: Transform3D = _shutdown[leg_l]
	var right: Transform3D = _shutdown[leg_r]
	leg_l.position = left.origin.lerp(Vector3(left.origin.x, 0, 0), loose)
	leg_r.position = right.origin.lerp(Vector3(right.origin.x, 0, 0), loose)
	_settle(_foot_l, Vector3.ZERO, loose)
	_settle(_foot_r, Vector3.ZERO, loose)
	_settle(arm_l, Vector3(-0.35 * sit - 0.24 * tip, 0.0, 0.37 * sit), loose)
	_settle(arm_r, Vector3(-0.42 * sit - 0.16 * tip, 0.0, -0.45 * sit), loose)
	_settle(hand_l, Vector3(0.45 * tip, 0.0, 0.0), loose)
	_settle(hand_r, Vector3(0.37 * tip, 0.0, 0.0), loose)
	var swing := ease01((d - 0.28) / 0.28)
	var swing_r := ease01((d - 0.39) / 0.27)
	_settle(_door_l, Vector3(0, 1.57 + 0.35 * sin(d * 29.0) * (1.0 - d), 0), swing)
	_settle(_door_r, Vector3(0, -1.27 + 0.49 * sin(d * 24.0) * (1.0 - d), 0), swing_r)
	var ram_start: Transform3D = _shutdown[_ram]
	_ram.position.z = lerpf(ram_start.origin.z, -0.27, loose)
	var roll := ease01((d - 0.44) / 0.38)
	var cube_start: Transform3D = _shutdown[_cube]
	_cube.position = cube_start.origin.lerp(Vector3(-0.1 * side * roll, 1.33 - 0.1 * roll + 0.12 * thud, -0.04 + 0.13 * roll), loose)
	_settle(_cube, Vector3(0.31 * roll, 0.16 * side * roll, 0.43 * side * roll), loose)
	_settle(_can, Vector3(-0.24 * tip + 0.52 * thud, 0.0, 0.0), loose)
	# The five lenses share one material. Lose power in five pulses.
	var power := clampf((d - 0.09) / 0.65, 0.0, 1.0)
	var flicker := 1.0 - 0.86 * pow(sin(PI * 5.0 * power), 4.0)
	_lamp_mat.emission_energy_multiplier = 1.8 * (1.0 - power) * flicker
	_warn_mat.emission_energy_multiplier = 0.4 * (1.0 - ease01(d / 0.23))
	_bay_mat.emission_energy_multiplier = 1.2 * (1.0 - ease01(d / 0.9))
