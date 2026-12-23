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
	var free := still * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0)) * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - _hold_blend)
	var wave := gait_wave()
	var lag := gait_wave(-0.7)
	# A heavy box on short legs: it rolls over each planted foot.
	torso.rotation.z += 0.075 * wave * run
	hips.position.y -= 0.008 * wave * wave * run
	var breath := sin(time * 1.3) * free
	arm_l.rotation = Vector3(-0.22 - 0.2 * wave * run - 0.05 * breath, 0.0, 0.05 + 0.05 * run + 0.03 * breath)
	arm_r.rotation = Vector3(-0.22 + 0.2 * wave * run - 0.05 * breath, 0.0, -0.05 - 0.05 * run - 0.03 * breath)
	hand_l.rotation.x = 0.1 * lag * run
	hand_r.rotation.x = -0.1 * lag * run
	head.rotation.y += 0.16 * sin(time * 0.62) * free
	# It chews on nothing now and then, and the doors rattle as it walks.
	var bite := pow(maxf(0.0, sin(time * 1.05)), 6.0) * (0.5 + 0.5 * sin(time * 9.5))
	var open := 0.05 + 0.1 * bite * free + 0.035 * absf(lag) * run
	_cube.position.y += 0.012 * absf(wave) * run
	_cube.rotation.z = 0.05 * lag * run
	_can.rotation = Vector3(-0.3 * lag * run - 0.08 * run, 0.0, 0.24 * lag * run + 0.05 * sin(time * 1.7) * still)
	open = _slap(open)
	if _chew_t < 0.5 and not dying:
		var u := _chew_t / 0.5
		open = maxf(open, 0.55 * absf(sin(TAU * u)) * (1.0 - u * 0.5))
		_cube.position.y += 0.05 * sin(PI * u)
	var warn := 0.25
	if _hold_blend > 0.0 and not dying:
		open = _hold(open)
		warn = lerpf(warn, 2.6 if holding == 2 else 1.4, _hold_blend)
	if _spit_t < 0.55 and not dying:
		open = _spit(open)
	if cast_pulse > 0.0 and not dying:
		open = _cast_pose(open)
		if cast_key == "R":
			warn = 2.6
	_doors(open)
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


## Attack: the right plate goes up behind it and comes down flat in front.
func _slap(open: float) -> float:
	var hit := ease01(attack_kick / 0.8)
	var cock := ease01(windup_blend) * (1.0 - hit)
	var drop := sin(PI * ease01((1.0 - attack_kick) / 0.8))
	_arm(arm_r, Vector3(-2.75, 0.0, -0.18), cock)
	_arm(arm_l, Vector3(-0.7, 0.0, 0.3), cock)
	hand_r.rotation.x = lerpf(hand_r.rotation.x, -0.4, cock)
	_arm(arm_r, Vector3(-1.3 + 0.5 * drop, 0.0, 0.12), hit)
	_arm(arm_l, Vector3(0.35, 0.0, 0.3), hit)
	hand_r.rotation.x = lerpf(hand_r.rotation.x, 1.25 - 0.5 * drop, hit)
	torso.rotation.x += 0.2 * hit - 0.1 * cock
	torso.rotation.y += 0.3 * hit - 0.22 * cock
	head.rotation.y -= 0.24 * hit - 0.16 * cock
	hips.position.y -= 0.04 * hit
	return open + 0.3 * hit


## Carrying somebody: arms wrapped over the doors, which strain against them.
func _hold(open: float) -> float:
	var w := ease01(_hold_blend)
	var hug := 1.0 if holding == 2 else 0.55
	_arm(arm_l, Vector3(-1.0, -0.62 * hug, 0.02), w)
	_arm(arm_r, Vector3(-1.0, 0.62 * hug, -0.02), w)
	hand_l.rotation = hand_l.rotation.lerp(Vector3(0.2, -0.9 * hug, 0.0), w)
	hand_r.rotation = hand_r.rotation.lerp(Vector3(0.2, 0.9 * hug, 0.0), w)
	torso.rotation.x += 0.05 * w
	var jolt := 0.0
	if holding == 2:
		# They are kicking in there.
		jolt = maxf(0.0, sin(time * 21.0) * sin(time * 7.3))
		torso.rotation.z += 0.035 * sin(time * 17.0) * w
	if _press_t < 0.35:
		var u := _press_t / 0.35
		var squeeze := sin(PI * u)
		_ram.position.z += RAM_TRAVEL * squeeze * w
		torso.rotation.x += 0.1 * squeeze * w
		hips.position.y -= 0.05 * squeeze * w
		_cube.position.y += 0.05 * squeeze * w
		jolt = 0.0
	return lerpf(open, 0.02 + 0.1 * jolt, w)


## Letting somebody out: the doors burst open and the ram shoves.
func _spit(open: float) -> float:
	var u := _spit_t / 0.55
	var burst := ease01(u / 0.12) * (1.0 - ease01((u - 0.55) / 0.45))
	_ram.position.z += RAM_TRAVEL * burst
	torso.rotation.x -= 0.2 * burst
	_arm(arm_l, Vector3(-0.35, 0.0, 0.95), burst)
	_arm(arm_r, Vector3(-0.35, 0.0, -0.95), burst)
	return lerpf(open, 1.75, burst)


## The ability poses, over the walk and idle. Returns how far the doors open.
func _cast_pose(open: float) -> float:
	var t := cast_t()
	var w := ease01(t / 0.1) * cast_env()
	match cast_key:
		"Q":
			# Doors pop, the ram kicks the cube out, and it rocks back.
			var pop := ease01(t / 0.08) * (1.0 - ease01((t - 0.5) / 0.4))
			var shove := ease01(t / 0.12) * (1.0 - ease01((t - 0.3) / 0.4))
			_ram.position.z += RAM_TRAVEL * shove
			torso.rotation.x -= 0.24 * sin(PI * ease01(t / 0.7)) * w
			_arm(arm_l, Vector3(-0.1, 0.0, 0.72), w)
			_arm(arm_r, Vector3(-0.1, 0.0, -0.72), w)
			# The next cube drops in from the top and a new one settles.
			_cube.position.y -= 0.34 * sin(PI * ease01(t / 0.9))
			return lerpf(open, 1.5, pop)
		"W":
			# Kneels, opens up, scoops with both plates, closes gently.
			var scoop := ease01((t - 0.15) / 0.4)
			hips.position.y -= 0.12 * w
			torso.rotation.x += 0.16 * w
			_arm(arm_l, Vector3(-1.05, lerpf(0.35, -0.55, scoop), lerpf(0.55, 0.05, scoop)), w)
			_arm(arm_r, Vector3(-1.05, lerpf(-0.35, 0.55, scoop), lerpf(-0.55, -0.05, scoop)), w)
			hand_l.rotation = hand_l.rotation.lerp(Vector3(0.0, -1.1 * scoop, 0.0), w)
			hand_r.rotation = hand_r.rotation.lerp(Vector3(0.0, 1.1 * scoop, 0.0), w)
			return lerpf(open, 1.45 * (1.0 - ease01((t - 0.45) / 0.35)), w)
		"E":
			# Everything flung wide, then slammed together.
			var wide := ease01(t / 0.16)
			var slam := ease01((t - 0.24) / 0.12)
			var ring := sin(PI * clampf((t - 0.36) / 0.3, 0.0, 1.0))
			_arm(arm_l, Vector3(-1.2, lerpf(0.75, -0.62, slam), lerpf(0.6, 0.0, slam)), w)
			_arm(arm_r, Vector3(-1.2, lerpf(-0.75, 0.62, slam), lerpf(-0.6, 0.0, slam)), w)
			hand_l.rotation = hand_l.rotation.lerp(Vector3(0.0, -1.4, 0.0), w)
			hand_r.rotation = hand_r.rotation.lerp(Vector3(0.0, 1.4, 0.0), w)
			torso.rotation.x += (0.24 * slam - 0.16 * wide * (1.0 - slam)) * w
			hips.position.z += 0.1 * slam * w
			hips.position.y -= 0.05 * slam * w
			_cube.position.y += 0.07 * ring * w
			return lerpf(open, 1.9 * wide * (1.0 - slam) + 0.06 * ring, w)
		"R":
			# Rears back with the doors gaping, then drops over the target.
			var gape := ease01(t / 0.2)
			var gulp := ease01((t - 0.55) / 0.13)
			_arm(arm_l, Vector3(lerpf(-2.1, -1.0, gulp), lerpf(0.2, -0.6, gulp), lerpf(0.5, 0.02, gulp)), w)
			_arm(arm_r, Vector3(lerpf(-2.1, -1.0, gulp), lerpf(-0.2, 0.6, gulp), lerpf(-0.5, -0.02, gulp)), w)
			torso.rotation.x += (lerpf(-0.26, 0.42, gulp)) * gape * w
			head.rotation.x += 0.2 * gulp * w
			hips.position.z += 0.26 * gulp * w
			hips.position.y -= 0.07 * gulp * w
			return lerpf(open, 2.0 * gape * (1.0 - ease01((t - 0.6) / 0.14)), w)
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


## Death: it sits down on its own legs, the doors swing open and the lamps
## gutter out.
func _death_extra(d: float) -> void:
	scale = Vector3.ONE
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	var sit := ease01(d / 0.34)
	var tip := ease01((d - 0.34) / 0.3)
	var thud := sin(PI * clampf((d - 0.32) / 0.12, 0.0, 1.0))
	hips.position = Vector3(0, hip_height - 0.36 * sit + 0.03 * thud, -0.06 * sit)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(-1.3 * sit, 0.22 * sit, 0.0)
	leg_r.rotation = Vector3(-1.3 * sit, -0.22 * sit, 0.0)
	leg_l.position.y = 0.0
	leg_r.position.y = 0.0
	torso.rotation = Vector3(0.24 * tip - 0.04 * thud, 0.0, 0.07 * tip * death_side)
	head.rotation = Vector3(0.3 * tip, 0.0, 0.05 * tip)
	arm_l.rotation = Vector3(-0.35 * sit - 0.24 * tip, 0.0, 0.24 * sit)
	arm_r.rotation = Vector3(-0.35 * sit - 0.24 * tip, 0.0, -0.24 * sit)
	hand_l.rotation = Vector3(0.45 * tip, 0.0, 0.0)
	hand_r.rotation = Vector3(0.45 * tip, 0.0, 0.0)
	var swing := ease01((d - 0.4) / 0.22)
	_door_l.rotation.y = 1.5 * swing + 0.12 * sin(d * 24.0) * swing * (1.0 - d)
	_door_r.rotation.y = -1.15 * swing + 0.1 * sin(d * 21.0) * swing * (1.0 - d)
	_cube.position = Vector3(0, 1.33 - 0.1 * tip + 0.05 * thud, -0.04)
	_cube.rotation.x = 0.14 * tip
	_can.rotation = Vector3(-0.24 * tip + 0.4 * thud, 0.0, 0.0)
	var left := 1.0 - ease01(d / 0.8)
	var gutter := 1.0 if sin(d * 47.0) + sin(d * 31.0) > -0.5 else 0.15
	_lamp_mat.emission_energy_multiplier = 1.8 * left * gutter
	_warn_mat.emission_energy_multiplier = 0.4 * left
	_bay_mat.emission_energy_multiplier = 1.2 * left
