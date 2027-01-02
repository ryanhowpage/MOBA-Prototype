extends ChampionModel
## Klaxon, Engage (Kestrel): a hulking refinery alarm robot. A broad, boxy
## crimson body on thick legs, a squat head under a rotating red beacon dome
## with a white strobe, two flared alarm horns on its shoulders and heavy
## block fists. Idle: the beacon turns slowly and the horns tick. Walk: a
## heavy, rolling gait. Attack: a short hammer-fist punch. Q Siren Pulse
## braces and blares both horns forward; W Red Light crosses its arms as the
## beacon locks solid; E All Hands lowers a shoulder and charges; R Red Alert
## plants its feet, throws its arms wide and spins the beacon flat out.
## Death: the beacon flickers out and it topples back.

const ALARM := Color(1.0, 0.18, 0.16)
const STROBE := Color(1.0, 0.92, 0.85)

var _beacon: Node3D
var _beacon_mat: StandardMaterial3D
var _strobe_mat: StandardMaterial3D
var _horn_mat: StandardMaterial3D
var _horns: Array[Node3D] = []
## Pieces that swing or turn on their own (sculpted mesh only): the siren's
## hand crank on the left forearm (turns round X), the ring of muster tags on
## the left hip, the whip mast on the back, the windsock near its tip and the
## feet at the ankles.
var _crank: Node3D
var _tags: Node3D
var _mast: Node3D
var _sock: Node3D
var _foot_l: Node3D
var _foot_r: Node3D
var _turn := 0.0
## Seconds since Red Alert was cast (the beacon spins flat out while it rings).
var _alert_t := 99.0


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "back"
	var plate := mat_hull
	humanoid({"hip": 0.78, "hip_w": 0.22, "leg_w": 0.26, "torso_w": 0.86, "torso_h": 0.7, "torso_d": 0.56, "head_r": 0.0, "arm_w": 0.22, "arm_len": 0.66})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["shoulders", "shins"])
	stride = 0.64
	step_scale = 1.10
	arm_swing = 0.25
	lean = 0.06
	foot_lift = 0.07
	# Motion: a slow, heavy machine breath and a rolling, waddling stomp; now
	# and then a jittery sensor twitch of the head and horns, like an alarm
	# about to trip. Punches lean in and follow through long; every spell
	# throws its bulk forward.
	motion_style({
		"breath_rate": 1.4, "breath": 1.3, "sway_rate": 0.6, "sway": 0.6,
		"fidget": "tilt", "fidget_every": 6.0, "fidget_len": 1.4, "bounce": 0.6,
		"hip_roll": 0.5, "swagger": 0.6, "nod": -0.2, "tilt": 0.5, "atk_lean": 0.6,
		"atk_twist": 0.4, "atk_follow": 2.6, "cast_snap": 1.9, "cast_accent": "lean",
		"cast_amp": 0.45,
	})
	_beacon_mat = DarkRelay.glow_mat(ALARM, 2.2)
	_strobe_mat = DarkRelay.glow_mat(STROBE, 2.5)
	_horn_mat = DarkRelay.glow_mat(ALARM.lightened(0.15), 1.4)
	var steel := DarkRelay.hull_mat(Color(0.46, 0.46, 0.5))
	var dark := DarkRelay.hull_mat(Color(0.18, 0.17, 0.17))
	# Chest: a grille of speaker slats and a team band at the waist.
	for i in 4:
		part(box(0.5, 0.035, 0.02), mat_trim, Vector3(0, 0.26 + 0.08 * i, 0.29), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.6, 0.34, 0.015), _horn_mat, Vector3(0, 0.38, 0.282), Vector3.ZERO, Vector3(1, 1, 0.5), torso)
	part(box(0.82, 0.06, 0.54), mat_team, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Squat head with a visor slit, under the beacon dome.
	head.position = Vector3(0, 0.84, 0.03)
	part(box(0.4, 0.2, 0.36), plate, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	part(box(0.3, 0.045, 0.02), _strobe_mat, Vector3(0, 0.0, 0.185), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.16, 0.18, 0.06, 16), dark, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3.ONE, head)
	_beacon = pivot(Vector3(0, 0.2, 0), head)
	part(sphere(0.15, 14), _beacon_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.85, 1), _beacon)
	# The strobe reflector inside the dome turns with it.
	part(box(0.04, 0.16, 0.2), _strobe_mat, Vector3(0.07, 0, 0), Vector3.ZERO, Vector3.ONE, _beacon)
	part(cyl(0.04, 0.04, 0.05, 8), dark, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, _beacon)
	# Flared alarm horns on both shoulders, mouths forward.
	for side in [-1.0, 1.0]:
		var horn := pivot(Vector3(0.36 * side, 0.74, -0.02), torso)
		part(cyl(0.05, 0.16, 0.34, 12), steel, Vector3(0, 0, 0.12), Vector3(90, 0, 0), Vector3.ONE, horn)
		part(torus(0.13, 0.17, 16), _horn_mat, Vector3(0, 0, 0.29), Vector3(90, 0, 0), Vector3.ONE, horn)
		part(box(0.12, 0.08, 0.12), dark, Vector3(0, -0.06, -0.06), Vector3.ZERO, Vector3.ONE, horn)
		_horns.append(horn)
	# Heavy shoulder blocks and big block fists.
	for arm in [arm_l, arm_r]:
		part(box(0.3, 0.2, 0.32), plate, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3.ONE, arm)
		part(box(0.27, 0.22, 0.27), dark, Vector3(0, -0.68, 0.0), Vector3.ZERO, Vector3.ONE, arm)
		part(box(0.28, 0.04, 0.05), _horn_mat, Vector3(0, -0.62, 0.14), Vector3.ZERO, Vector3.ONE, arm)
	# Thick legs on wide, hazard-tipped feet.
	for leg in [leg_l, leg_r]:
		part(box(0.34, 0.12, 0.4), dark, Vector3(0, -0.74, 0.06), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.34, 0.04, 0.06), _horn_mat, Vector3(0, -0.7, 0.26), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.29, 0.24, 0.29), plate, Vector3(0, -0.32, 0.02), Vector3.ZERO, Vector3.ONE, leg)
	# A stubby antenna mast on the back.
	part(cyl(0.02, 0.03, 0.5, 6), steel, Vector3(-0.24, 0.92, -0.24), Vector3(-10, 0, 0), Vector3.ONE, torso)
	part(sphere(0.04, 8), _beacon_mat, Vector3(-0.24, 1.17, -0.28), Vector3.ZERO, Vector3.ONE, torso)
	_crank = pivot(Vector3(0.175, -0.45, 0.0), arm_l)
	_tags = pivot(Vector3(0.27, -0.03, 0.235), hips)
	_mast = pivot(Vector3(-0.21, 0.8, -0.24), torso)
	_sock = pivot(Vector3(0.0, 0.36, -0.045), _mast)
	_foot_l = pivot(Vector3(0, -0.7, 0), leg_l)
	_foot_r = pivot(Vector3(0, -0.7, 0), leg_r)


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if not dying and cast_key == "R":
		_alert_t = 0.0


func on_revive() -> void:
	super.on_revive()
	_alert_t = 99.0
	_beacon.rotation.y = 0.0


## Lock the brakes, swing out the barrier arm and open the two siren bells.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var brace := smoothstep(0.12, 0.4, t)
	var bar := smoothstep(0.27, 0.53, t)
	var latch := smoothstep(0.42, 0.61, t)
	var recoil := bar - latch
	var hum := 0.025 * sin(9.0 * (t - 0.61))
	leg_l.rotation.x -= 0.32 * w
	leg_r.rotation.x += 0.32 * w
	hips.position.y -= (0.115 - 0.065 * brace + 0.025 * recoil) * w
	_level_foot(leg_l, _foot_l)
	_level_foot(leg_r, _foot_r)
	torso.rotation += Vector3(0.27 - 0.34 * brace, -0.44 * brace, -0.09 * recoil) * w
	head.rotation.y += 0.38 * latch * w
	_arm(arm_l, Vector3(-0.44, 0.42 * brace, 0.37 + 1.18 * bar + 0.16 * recoil), w)
	_arm(arm_r, Vector3(-0.43 - 0.89 * brace, 0.94 * brace, -0.12), w)
	for i in _horns.size():
		_horns[i].rotation.y += (2 * i - 1) * 0.52 * latch * w
		_horns[i].rotation.x -= (0.29 * bar + hum) * w
	_mast.rotation.z += 0.33 * recoil * w
	_tags.rotation.x -= 0.42 * recoil * w


func _pose(delta: float) -> void:
	pose_humanoid()
	# Carry the extra travel of the longer step so the planted boot stays put.
	leg_l.position.z = -sin(leg_l.rotation.x) * hip_height * (step_scale - 1.0) if stride_scale > 0.0 else 0.0
	leg_r.position.z = -sin(leg_r.rotation.x) * hip_height * (step_scale - 1.0) if stride_scale > 0.0 else 0.0
	_alert_t += delta
	var run := minf(stride_scale, 1.0)
	var still := idle_weight()
	var alert := _alert_t < 4.0
	# Heavy rolling gait: the body sways side to side on each step.
	hips.position.y -= 0.008 * gait_wave() * gait_wave() * run
	torso.rotation.z += 0.06 * gait_wave() * run
	arm_l.rotation = Vector3(-0.2 - gait_wave() * 0.11 * run, 0.0, 0.18)
	arm_r.rotation = Vector3(-0.2 + gait_wave() * 0.25 * run, 0.0, -0.18)
	# Idle: the horns tick back and forth, scanning.
	var idle_w := still * (1.0 - windup_blend) * (1.0 - minf(attack_kick * 2.0, 1.0)) * (1.0 - minf(cast_pulse * 3.0, 1.0))
	# A rapid sensor twitch rides the head tilt. Keep the reversals continuous.
	var fw := flourish()
	var twitch := sin(TAU * 5.0 * flourish_t()) * fw
	head.rotation.y += 0.10 * twitch
	for i in _horns.size():
		_horns[i].scale = Vector3.ONE
		_horns[i].rotation.x = 0.0
		_horns[i].rotation.y = 0.12 * sin(time * 1.6 + i * PI) * idle_w + 0.22 * twitch
	if time > 0.0:
		var breath := sin(time * 1.4) * idle_w
		var roll := gait_wave(-0.42)
		# Keep the crank arm inside the elbow bend limits throughout the step.
		arm_l.rotation.x -= 0.07 * gait_wave(-0.35) + 0.1 * breath + 0.025 * run
		arm_r.rotation.x += 0.13 * gait_wave(-0.35) - 0.1 * breath
		arm_l.rotation.z += 0.055 * breath + 0.19 * fw
		arm_r.rotation.z -= 0.055 * breath
		_crank.rotation.x = 0.18 * roll + 0.36 * fw
		_tags.rotation = Vector3(-0.32 * roll, 0.0, 0.16 * gait_wave())
		_sock.rotation = Vector3(-0.32 * run, 0.22 * sin(time * 3.0), 0.25 * gait_wave(-0.9))
		_mast.rotation.z = 0.16 * roll + 0.12 * twitch
		for horn in _horns:
			horn.rotation.x = -0.09 * breath
		_hammer()
	var glow := 1.8 + 0.6 * windup_blend
	if cast_pulse > 0.0:
		glow += _cast_pose()
	# The beacon turns slowly, flat out during Red Alert.
	var lock := cast_env() * ease01(cast_t() / 0.12) if cast_key == "W" else 0.0
	if not dying:
		_turn += delta * (2.2 + (16.0 if alert else 0.0)) * (1.0 - lock)
	_beacon.rotation.y = _turn
	var flash := 0.5 + 0.5 * sin(_turn * 2.0)
	_beacon_mat.emission_energy_multiplier = glow * (0.7 + 0.6 * flash) * (1.5 if alert else 1.0)
	_strobe_mat.emission_energy_multiplier = 1.5 + 2.0 * flash
	_horn_mat.emission_energy_multiplier = 1.2 + 0.4 * glow
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.08
	_level_foot(leg_l, _foot_l)
	_level_foot(leg_r, _foot_r)


## Keeps a planted sole flat when the hips sink (a brace, a heavy step): the
## sculpted leg crouches by folding at the knee, which tips the shin forward.
func _level_foot(leg: Node3D, foot: Node3D) -> void:
	# How far below its rest height the ankle would sit on a straight leg.
	var reach := -foot.position.y * cos(leg.rotation.x)
	if dying or reach <= 0.001:
		foot.rotation.x = 0.0
		return
	# Follow the same walking floor and bend envelope as SculptedBody._knee.
	var run := minf(stride_scale, 1.0)
	var floor_y := (hip_height + foot.position.y) * lerpf(1.0, cos(leg.rotation.x), run)
	var sink := floor_y - hips.position.y - leg.position.y + reach
	var over := maxf(sink - SculptedBody.SINK_FREE, 0.0)
	var rise := over - SculptedBody.SINK_GIVE * tanh(over / SculptedBody.SINK_GIVE)
	var bend := acos(clampf(1.0 - rise / reach, 0.0, 1.0))
	foot.rotation.x = -bend * lerpf(1.0, smoothstep(SculptedBody.SINK_FREE, 0.09, sink), run)


## The ability poses, over the walk and idle. Returns extra beacon glow.
func _cast_pose() -> float:
	var t := cast_t()
	var w := ease01(t / 0.18) * cast_env()
	var ring := sin(TAU * (t - 0.16) * 1.6) * w
	_mast.rotation.x += -0.3 * ring
	_tags.rotation.x += 0.42 * ring
	match cast_key:
		"Q":
			# Crank up the siren. The bells aim level as the chest rocks back.
			var blast := sin(PI * ease01(t / 0.38))
			_crank.rotation.x += TAU * ease01(t / 0.78)
			_arm(arm_l, Vector3(-1.16, 0.14, 0.65), w)
			_arm(arm_r, Vector3(-0.68, 0.0, -0.95), w)
			torso.rotation.x -= 0.21 * blast
			hips.position.y -= 0.052 * w
			for horn in _horns:
				horn.rotation.x = -torso.rotation.x * w - 0.06 * ring
				horn.rotation.y *= 1.0 - w
			return 3.0 * blast + w
		"W":
			# Stagger the fists vertically so one clears the other.
			_arm(arm_l, Vector3(-1.68, -1.03, 0.08), w)
			_arm(arm_r, Vector3(-1.12, 1.04, -0.08), w)
			hips.position.y -= 0.055 * w
			head.rotation.x += 0.19 * w
			torso.rotation.z += 0.06 * ring
			return 2.5 * w
		"E":
			# Lead with the right shoulder, left arm and sock swept aft.
			torso.rotation.y += 0.77 * w
			torso.rotation.x += 0.37 * w
			torso.rotation.z -= 0.2 * w
			head.rotation.y -= 0.53 * w
			head.rotation.x -= 0.26 * w
			_arm(arm_l, Vector3(0.85, 0.0, 0.6), w)
			_arm(arm_r, Vector3(-1.02, -0.18, -0.47), w)
			_sock.rotation.x -= 0.53 * w
			return 1.5 * w
		"R":
			# Throw both fists high, then spread out as the alarm rings.
			var fan := 1.86 + 0.29 * sin(TAU * t)
			_arm(arm_l, Vector3(-0.32, -0.15, fan), w)
			_arm(arm_r, Vector3(-0.32, 0.15, -fan), w)
			head.rotation.x -= 0.28 * w
			torso.rotation.x -= 0.25 * w
			for i in _horns.size():
				_horns[i].rotation.x = -0.29 * w
				_horns[i].rotation.y += (i * 2.0 - 1.0) * 0.48 * w
			hips.position.y -= 0.064 * w
			return 4.0 * w
	return 0.0


## Death: the beacon flickers and goes dark as it topples back.
func _death_extra(d: float) -> void:
	# Cut the idle drives, let the aerial whip once when the back hits.
	var fall := ease01((d - 0.25) / 0.45)
	var bounce := sin(PI * ease01((d - 0.7) / 0.24))
	hips.position.y = hip_height - 0.25 * ease01(d / 0.4)
	torso.rotation.y = 0.0
	torso.rotation.z = 0.0
	head.rotation.z = 0.0
	_mast.rotation = Vector3(0.55 * fall - 0.36 * bounce, 0.0, 0.32 * fall)
	_sock.rotation = Vector3(0.74 * fall, 0.0, 0.48 * bounce)
	_tags.rotation = Vector3(0.62 * fall + 0.28 * bounce, 0.0, 0.0)
	_crank.rotation.x = PI * ease01(d / 0.91)
	for horn in _horns:
		horn.rotation = Vector3(0.38 * fall - 0.24 * bounce, 0.0, 0.0)
	var slump := ease01((d - 0.62) / 0.46)
	_arm(arm_l, Vector3(-0.34, 0.0, 1.28), slump)
	_arm(arm_r, Vector3(-0.45, 0.0, -0.94), slump)
	var fade := 1.0 - ease01(d / 1.1)
	var flicker := 1.0 if fmod(d * 9.0, 1.0) > 0.35 else 0.2
	_beacon_mat.emission_energy_multiplier = 3.0 * fade * flicker
	_strobe_mat.emission_energy_multiplier = 2.0 * fade * flicker
	_horn_mat.emission_energy_multiplier = 1.5 * fade


func _hammer() -> void:
	# Cock the hammer outboard. The shoulder turns through on contact, then
	# the fist drags down and out as the gearbox winds back to neutral.
	var hit := ease01(attack_kick / 0.83)
	var cock := ease01(windup_blend) * (1.0 - hit)
	var drop := sin(PI * ease01((1.0 - attack_kick) / 0.76))
	_arm(arm_r, Vector3(-2.18, -0.22, -0.52), cock)
	_arm(arm_l, Vector3(-0.88, -0.22, 0.34), cock)
	_arm(arm_r, Vector3(-1.79 + 0.65 * drop, -0.31, -0.08 - 0.24 * drop), hit)
	_arm(arm_l, Vector3(0.38, 0.0, 0.48), hit)
	torso.rotation.y += 0.47 * hit - 0.24 * cock
	torso.rotation.x += 0.24 * hit - 0.14 * cock
	head.rotation.y -= 0.42 * hit - 0.21 * cock
	hips.position.y -= 0.04 * hit
	_mast.rotation.x = -0.26 * hit + 0.18 * drop
