extends ChampionModel
## Epoch, The Master Clock (Mage, Home): a tall, upright walking clock. A long
## ivory coat with ceramic panels and brass trim over a near-black suit, a
## round watch-crystal visor, a caesium core in the chest that pulses once a
## second, and a brass winding key at the hip. A thin dial ring floats behind
## her shoulders like a halo, with two glowing hands on their own bones
## (`halo_minute`, `halo_hour`) that tick with the seconds and can be pointed
## at a timer through `halo_point` (0..1 round the dial, -1 to let them run).
## The coat tails hang from their own bones and swing like a pendulum.
##
## Clips: idle checks the watch on the back of her glove and taps the core in
## time with its pulse; walk swings the tails; the attack is a two-finger
## flick; Second Hand (Q) reaches back over her shoulder, plucks the long
## hand off the halo and darts it forward from an upright stance with a
## flick of the wrist, the other hand on her core (the hand grows back on
## the dial); Wind Up (W)
## turns the key in the air while the halo ratchets one notch; Leap Second (E)
## snaps her fingers and freezes mid-step; Midnight (R) raises both arms to
## twelve as the halo grows and its hands swing up to meet them over the 1 s
## delay; death spins the hands loose, slows the core's pulse to a stop and
## sinks her to her knees.

const IVORY := Color(0.93, 0.9, 0.82)
const BRASS := Color(0.86, 0.66, 0.32)
const SUIT := Color(0.06, 0.07, 0.09)
## Dial geometry (meters): ring radius, and the two hand lengths.
const DIAL_R := 0.52
const MINUTE_LEN := 0.44
const HOUR_LEN := 0.3
## How long Midnight's pose holds: the 1 s delay plus a short strike.
const MIDNIGHT_TIME := 1.3

## The halo ring and its two hand bones. The hands turn on rotation.z:
## 0 points straight up at twelve, more negative turns them clockwise.
## Leg width passed to humanoid(); _leg_reach() sizes the foot block from it.
const FOOT_LEG_W := 0.13

var halo: Node3D
var halo_minute: Node3D
var halo_hour: Node3D
## 0..1 round the dial to point the minute hand at (a clock's time left,
## say), or -1 to let both hands keep ticking on their own.
var halo_point := -1.0
## Coat tail bones, hanging from the back of the hips.
var tail_l: Node3D
var tail_r: Node3D

var _ivory: StandardMaterial3D
var _brass: StandardMaterial3D
var _suit: StandardMaterial3D
var _caesium: StandardMaterial3D
var _dial_mat: StandardMaterial3D
var _hand_mat: StandardMaterial3D
var _core_mesh: MeshInstance3D
var _key_hip: Node3D
var _key_air: Node3D

## Halo state: notches ratcheted by Wind Up (30 degrees each, eased in), the
## Midnight timer, and where the hands were when death began.
var _notch := 0.0
var _notch_shown := 0.0
var _midnight := 0.0
var _skipped := 0.0
var _minute_angle := 0.0
var _hour_angle := 0.0
var _death_minute := 0.0
var _death_hour := 0.0


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	kneel_pitch = 0.7  # the robe tears in a deeper slump
	humanoid({"hip": 1.02, "hip_w": 0.11, "leg_w": 0.13, "torso_w": 0.42, "torso_h": 0.62, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.1, "arm_len": 0.64})
	lean = 0.08
	arm_swing = 0.28
	stride = 0.5
	# Motion: upright and metronomic, breathing on a slow two-second beat,
	# head held level, shoulders barely turning as she walks; now and then
	# she rocks heel to toe like a pendulum, once a second in time with the
	# core. The flick snaps back at once, and every spell winds and unwinds
	# her through the hips like a spring.
	motion_style({
		"breath_rate": 3.14, "breath": 0.6, "sway_rate": 0.8, "sway": 0.5,
		"fidget": "rock", "fidget_every": 10.0, "fidget_len": 2.0,
		"bounce": 0.1, "swagger": 0.5, "nod": -0.5,
		"atk_lean": 0.12, "atk_twist": 0.18, "atk_follow": 3.0,
		"cast_snap": 3.5, "cast_accent": "twist", "cast_amp": 0.8,
	})
	_ivory = DarkRelay.hull_mat(IVORY.darkened(0.18))
	_ivory.metallic = 0.1
	_ivory.roughness = 0.4
	DarkRelay.add_rim(_ivory, team_color, 0.04, 2.4)
	_brass = DarkRelay.glow_mat(BRASS, 0.9)
	_brass.metallic = 0.8
	_brass.roughness = 0.35
	_suit = DarkRelay.hull_mat(SUIT)
	_caesium = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.35), 3.2)
	_dial_mat = DarkRelay.glow_mat(tint, 1.8)
	_hand_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.55), 3.4)

	# Near-black suit under the coat: legs and sleeves.
	for leg in [leg_l, leg_r]:
		part(box(0.14, 0.9, 0.14), _suit, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.15, 0.08, 0.26), mat_trim, Vector3(0, -0.98, 0.05), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.155, 0.02, 0.2), _brass, Vector3(0, -0.93, 0.05), Vector3.ZERO, Vector3.ONE, leg)

	# Long ivory coat: a tall body panel, a high collar and ceramic plates with
	# brass trim. The skirt is split into two tails that swing on their own.
	part(box(0.46, 0.66, 0.29), _ivory, Vector3(0, 0.48, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.04, 0.6, 0.3), _brass, Vector3(0, 0.48, 0.005), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.5, 0.04, 0.31), _brass, Vector3(0, 0.15, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.36, 0.08, 0.27), _ivory, Vector3(0, 0.8, -0.02), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.3, 0.1, 0.05), _ivory, Vector3(0, 0.85, -0.12), Vector3.ZERO, Vector3.ONE, torso)
	for s in [-1.0, 1.0]:
		part(box(0.12, 0.2, 0.04), _ivory, Vector3(0.13 * s, 0.6, 0.15), Vector3(0, 0, -6 * s), Vector3.ONE, torso)
		part(box(0.13, 0.025, 0.045), _brass, Vector3(0.13 * s, 0.7, 0.152), Vector3(0, 0, -6 * s), Vector3.ONE, torso)
		# Ceramic shoulder plates.
		part(box(0.16, 0.06, 0.24), _ivory, Vector3(0.25 * s, 0.76, 0), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
		part(box(0.17, 0.015, 0.25), _brass, Vector3(0.25 * s, 0.795, 0), Vector3(0, 0, -14 * s), Vector3.ONE, torso)
	# Caesium core in the chest, in a brass bezel with a team-colored rim.
	part(cyl(0.085, 0.085, 0.03, 16), _brass, Vector3(0, 0.56, 0.15), Vector3(90, 0, 0), Vector3.ONE, torso)
	part(cyl(0.095, 0.095, 0.012, 16), mat_team, Vector3(0, 0.56, 0.143), Vector3(90, 0, 0), Vector3.ONE, torso)
	_core_mesh = part(sphere(0.062, 12), _caesium, Vector3(0, 0.56, 0.16), Vector3.ZERO, Vector3.ONE, torso)
	for side in [-1.0, 1.0]:
		var tail := pivot(Vector3(0.11 * side, 0.12, -0.04), hips)
		part(box(0.2, 0.62, 0.05), _ivory, Vector3(0, -0.31, -0.08), Vector3(-5, 0, 0), Vector3.ONE, tail)
		part(box(0.21, 0.025, 0.055), _brass, Vector3(0, -0.6, -0.1), Vector3(-5, 0, 0), Vector3.ONE, tail)
		part(box(0.03, 0.6, 0.06), _brass, Vector3(0.1 * side, -0.31, -0.08), Vector3(-5, 0, 0), Vector3.ONE, tail)
		if side > 0.0:
			tail_l = tail
		else:
			tail_r = tail
	# Front coat flaps over the thighs, so the coat reads as long from ahead.
	for leg in [leg_l, leg_r]:
		part(box(0.18, 0.5, 0.04), _ivory, Vector3(0, -0.24, 0.1), Vector3(4, 0, 0), Vector3.ONE, leg)

	# Head: a dark helm with a round watch-crystal visor and a brass bezel.
	part(cyl(0.11, 0.11, 0.035, 20), _brass, Vector3(0, 0.0, 0.125), Vector3(90, 0, 0), Vector3.ONE, head)
	part(cyl(0.095, 0.095, 0.04, 20), glass_mat(tint, 0.55, 1.4), Vector3(0, 0.0, 0.135), Vector3(90, 0, 0), Vector3.ONE, head)
	# The crystal reflects a clock face at one minute to twelve.
	part(box(0.01, 0.075, 0.01), mat_core, Vector3(0.004, 0.036, 0.158), Vector3(0, 0, 6), Vector3.ONE, head)
	part(box(0.014, 0.048, 0.01), mat_core, Vector3(0.001, 0.023, 0.159), Vector3(0, 0, 1), Vector3.ONE, head)
	for i in 4:
		var a := TAU * i / 4.0
		part(box(0.01, 0.01, 0.01), mat_core, Vector3(sin(a), cos(a), 0) * 0.078 + Vector3(0, 0, 0.158), Vector3.ZERO, Vector3.ONE, head)
	part(cyl(0.04, 0.03, 0.05, 8), _brass, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3.ONE, head)

	# Sleeves: ivory cuffs, dark gloves, a watch face on the back of the left
	# glove and brass fingertip rings on the right for the hand bolts.
	for h in [hand_l, hand_r]:
		part(box(0.13, 0.08, 0.13), _ivory, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3.ONE, h)
		part(box(0.135, 0.02, 0.135), _brass, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, h)
		part(box(0.09, 0.12, 0.1), mat_trim, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3.ONE, h)
	part(cyl(0.035, 0.035, 0.02, 14), _hand_mat, Vector3(0.05, 0.0, 0.0), Vector3(0, 0, 90), Vector3.ONE, hand_l)
	for i in 2:
		part(cyl(0.012, 0.012, 0.03, 8), _brass, Vector3(-0.015 + 0.03 * i, -0.09, 0.03), Vector3.ZERO, Vector3.ONE, hand_r)

	# Brass winding key: one at the hip, and one held in the air during Wind Up.
	_key_hip = _winding_key(pivot(Vector3(0.24, 0.08, 0.02), hips))
	_key_hip.rotation_degrees = Vector3(0, 0, 90)
	_key_air = _winding_key(pivot(Vector3(0, -0.12, 0.08), hand_r))
	_key_air.visible = false

	# The dial halo, behind the shoulders and tipped back so the camera reads it.
	halo = pivot(Vector3(0, 0.92, -0.3), torso)
	halo.rotation_degrees = Vector3(-28, 0, 0)
	part(torus(DIAL_R - 0.025, DIAL_R, 40), _dial_mat, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, halo)
	part(torus(DIAL_R - 0.09, DIAL_R - 0.075, 40), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, halo)
	for i in 12:
		var a := TAU * i / 12.0
		var big := i % 3 == 0
		part(box(0.03 if big else 0.018, 0.09 if big else 0.05, 0.02), _dial_mat if big else _brass,
			Vector3(sin(a), cos(a), 0) * (DIAL_R - 0.07), Vector3(0, 0, -rad_to_deg(a)), Vector3.ONE, halo)
	part(sphere(0.04, 10), _brass, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, halo)
	halo_minute = pivot(Vector3(0, 0, 0.02), halo)
	part(box(0.026, MINUTE_LEN, 0.016), _hand_mat, Vector3(0, MINUTE_LEN * 0.5, 0), Vector3.ZERO, Vector3.ONE, halo_minute)
	part(prism(0.06, 0.07, 0.016), _hand_mat, Vector3(0, MINUTE_LEN + 0.03, 0), Vector3.ZERO, Vector3.ONE, halo_minute)
	halo_hour = pivot(Vector3(0, 0, 0.035), halo)
	part(box(0.04, HOUR_LEN, 0.018), _hand_mat, Vector3(0, HOUR_LEN * 0.5, 0), Vector3.ZERO, Vector3.ONE, halo_hour)
	part(prism(0.08, 0.07, 0.018), _hand_mat, Vector3(0, HOUR_LEN + 0.03, 0), Vector3.ZERO, Vector3.ONE, halo_hour)


## A small brass key (bow, shaft and bit) on `p`, pointing down -Y.
func _winding_key(p: Node3D) -> Node3D:
	part(torus(0.025, 0.045, 12), _brass, Vector3(0, 0.0, 0), Vector3(90, 0, 0), Vector3.ONE, p)
	part(cyl(0.012, 0.012, 0.12, 6), _brass, Vector3(0, -0.08, 0), Vector3.ZERO, Vector3.ONE, p)
	part(box(0.04, 0.025, 0.012), _brass, Vector3(0.015, -0.13, 0), Vector3.ZERO, Vector3.ONE, p)
	return p


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	if dying:
		return
	match cast_key:
		"W":
			_notch += 1.0
		"E":
			_skipped += 1.0
		"R":
			_midnight = MIDNIGHT_TIME


func on_death() -> void:
	if dying:
		return
	super.on_death()
	_death_minute = _minute_angle
	_death_hour = _hour_angle
	_midnight = 0.0


func on_revive() -> void:
	if not dying:
		return
	super.on_revive()
	halo.scale = Vector3.ONE
	halo.position = Vector3(0, 0.92, -0.3)
	halo_minute.position = Vector3(0, 0, 0.02)
	halo_hour.position = Vector3(0, 0, 0.035)
	_core_mesh.scale = Vector3.ONE


## Set the master clock to ten past ten. Each arm locks on its own tick.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var hour := ease01((t - 0.13) / 0.23)
	var minute := ease01((t - 0.29) / 0.26)
	var stop := sin(PI * ease01((t - 0.5) / 0.15))
	var beat := sin(PI * ease01((t - 0.94) / 0.17))
	var breath := sin(5.0 * (t - 0.54)) * minute
	torso.rotation.x += (0.16 - 0.22 * hour + 0.025 * breath) * w
	head.rotation = head.rotation.lerp(Vector3(0.26 - 0.34 * minute + 0.11 * beat,
			0.46 * (hour - minute), 0.08 * (1.0 - hour)), w)
	_arm(arm_l, Vector3(-0.96 * (1.0 - hour), 0.0, -0.43 + 2.53 * hour), w)
	_arm(arm_r, Vector3(-1.12 * (1.0 - minute), 0.0, 0.43 - 2.53 * minute - 0.11 * stop), w)
	hand_r.rotation.x += (0.37 * stop - 0.29 * beat) * w
	halo.rotation.x = lerpf(halo.rotation.x, -0.18, hour * w)
	halo.position.y += (0.11 * hour + 0.012 * breath) * w
	halo_hour.rotation.z = lerp_angle(halo_hour.rotation.z, PI / 3.0, hour * w)
	halo_minute.rotation.z = lerp_angle(halo_minute.rotation.z, -PI / 3.0 - 0.09 * stop, minute * w)
	var swing := sin(PI * ease01((t - 0.24) / 0.57))
	tail_l.rotation.z += (0.24 * swing + 0.09 * minute) * w
	tail_r.rotation.z -= (0.24 * swing + 0.09 * minute) * w


func _pose(delta: float) -> void:
	pose_humanoid()
	hand_r.rotation = Vector3.ZERO
	_midnight = maxf(_midnight - delta, 0.0)
	var beat := fposmod(time, 1.0)   # once a second, like the caesium core
	var pulse := exp(-beat * 7.0)

	# Coat tails swing like a pendulum against the stride, and trail behind
	# while she moves.
	if time > 0.0:
		var trail := gait_wave(-0.72)
		var pendulum := gait_wave(PI * 0.5) * 0.18
		var flare := 0.04 + 0.045 * move_blend
		tail_l.rotation = Vector3(0.16 * move_blend + 0.17 * trail, 0, pendulum + flare)
		tail_r.rotation = Vector3(0.16 * move_blend - 0.17 * trail, 0, pendulum - flare)
		torso.rotation.z -= 0.055 * gait_wave(PI * 0.5)
		head.rotation.z = -0.65 * torso.rotation.z
		arm_l.rotation.z += 0.14 * move_blend
		arm_r.rotation.z -= 0.14 * move_blend
	else:
		tail_l.rotation = Vector3(0, 0, 0.04)
		tail_r.rotation = Vector3(0, 0, -0.04)

	# Check the watch during the pendulum flourish, then resume tapping.
	var still := idle_weight()
	var look := ease01(flourish()) if time > 0.0 else 0.0
	_arm(arm_l, Vector3(-1.86, 0.12, 0.22), look)
	head.rotation.x = 0.28 * look
	head.rotation.y = 0.46 * look
	torso.rotation.y += 0.18 * look
	var tap := still * (1.0 - look) * 0.6
	# Lead the beat with the hand so contact still coincides with the core flash.
	var touch := ease01((beat - 0.9) / 0.1) if beat > 0.9 else 1.0 - ease01(beat / 0.3)
	_arm(arm_r, Vector3(-0.85 - 0.12 * touch, 0, 0.55), tap)

	# Core: one pulse a second, brighter on a cast.
	_caesium.emission_energy_multiplier = 2.4 + pulse * 2.6 + cast_pulse * 2.0
	_core_mesh.scale = Vector3.ONE * (1.0 + pulse * 0.18)

	# Halo hands: the long hand ticks one hour mark a second (Leap Second
	# skips one), the short hand creeps; or the long hand points at halo_point.
	var ticks := floorf(time) + _skipped
	var tick_ease := ease01(beat / 0.12)
	_minute_angle = -TAU * (ticks + tick_ease) / 12.0
	if halo_point >= 0.0:
		_minute_angle = -TAU * clampf(halo_point, 0.0, 1.0)
	_hour_angle = -TAU * time / 240.0
	_notch_shown = move_toward(_notch_shown, _notch, delta * 6.0)
	halo.rotation.z = -TAU / 12.0 * _notch_shown
	halo.rotation.x = deg_to_rad(-28.0) + sin(time * 1.3) * 0.04
	halo.position.y = 0.92 + sin(time * 1.6) * 0.015
	var grow := 1.0
	_dial_mat.emission_energy_multiplier = 1.8 + cast_pulse * 1.5
	_key_air.visible = false
	_key_hip.visible = true

	# Draw a wide arc to cock the wrist, then snap through the target.
	# Suppress the lingering wind-up during release, even on back-to-back hits.
	var cock := ease01(windup_blend) * (1.0 - ease01(attack_kick * 3.0))
	var flick := ease01(attack_kick / 0.78)
	var recoil := sin(PI * attack_kick) * flick
	_arm(arm_r, Vector3(-1.12, -0.86, -0.42), cock)
	_arm(arm_r, Vector3(-1.68 + 0.36 * recoil, -0.74 + 0.52 * recoil, -0.12), flick)
	_arm(arm_l, Vector3(-0.6, 0.35, 0.55), 0.65 * cock)
	_arm(arm_l, Vector3(0.46, 0.1, 0.52), flick)
	hand_r.rotation.x = -0.95 * cock + 0.72 * flick - 0.52 * recoil
	torso.rotation.y += -0.29 * cock + 0.32 * flick
	torso.rotation.x += 0.16 * flick - 0.06 * cock
	head.rotation.y -= torso.rotation.y * 0.72 * maxf(cock, flick)
	tail_l.rotation.z -= 0.105 * cock + 0.12 * recoil
	tail_r.rotation.z -= 0.125 * cock + 0.14 * recoil

	var t := cast_t()
	var w := cast_env() * ease01(t / (0.07 if cast_key == "Q" else 0.16))
	halo_minute.scale = Vector3.ONE
	if cast_pulse > 0.0:
		match cast_key:
			"Q":
				# Second Hand: reaches back over the right shoulder to the
				# halo, plucks the long hand off it and darts it forward at
				# eye level with a flick of the wrist, standing upright with
				# the left hand over the core; the hand grows back on the dial.
				var dart := ease01((t - 0.07) / 0.12)
				var sweep := ease01((t - 0.2) / 0.47)
				_arm(arm_r, Vector3(lerpf(-2.95, -1.68, dart), -0.64 * dart - 0.38 * sweep, -0.22), w)
				hand_r.rotation.x = lerpf(-0.9, 0.85 - 0.55 * sweep, dart) * w
				_arm(arm_l, Vector3(-1.05, -0.68, -0.26), w)
				torso.rotation.x += 0.16 * dart * w
				torso.rotation.y += (0.35 * dart - 0.16 * sweep) * w
				tail_l.rotation.z -= 0.15 * sweep * w
				tail_r.rotation.z -= 0.15 * sweep * w
				if head != null:
					head.rotation.y = lerpf(head.rotation.y, 0.0, w)
					head.rotation.x = lerpf(head.rotation.x, -0.1 * (1.0 - dart), w)
				var plucked := ease01((t - 0.04) / 0.04) * (1.0 - ease01((t - 0.45) / 0.4))
				halo_minute.scale = Vector3(1.0, maxf(1.0 - plucked, 0.02), 1.0)
			"W":
				# Turns the brass key in the air, one hard quarter-turn at a
				# time, while the halo ratchets a notch.
				_key_air.visible = true
				_key_hip.visible = false
				var turns := minf(t * 5.0, 4.0)
				var ratchet := ease01(fposmod(turns, 1.0) / 0.62)
				var crank := sin(PI * ratchet)
				_arm(arm_r, Vector3(-1.4 - 0.24 * crank, -0.94, -0.35), w)
				_arm(arm_l, Vector3(-0.52, 0.32, 1.25), w)
				hand_r.rotation.y = wrapf(PI * 0.5 * (floorf(turns) + ratchet), -PI, PI)
				torso.rotation.z -= 0.14 * w
				torso.rotation.y -= (0.24 + 0.08 * crank) * w
				_dial_mat.emission_energy_multiplier += 1.5 * w
			"E":
				# Snaps the fingers by the face, then holds frozen mid-step.
				var snap := ease01((t - 0.09) / 0.09)
				_arm(arm_r, Vector3(-2.48, 0.18, -0.34), w)
				hand_r.rotation.x = (-0.85 + 1.48 * snap) * w
				var mid := ease01(t / 0.19) * cast_env()
				leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.66, mid)
				leg_l.position.y += 0.08 * mid
				leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.16, mid)
				leg_r.position.y *= 1.0 - mid
				_arm(arm_l, Vector3(1.08, 0.25, 0.76), mid)
				torso.rotation.x += 0.26 * mid
				torso.rotation.y -= 0.36 * mid
				hips.position.x -= 0.09 * mid
				tail_l.rotation.x += 0.07 * mid
				tail_r.rotation.x += 0.18 * mid
				var gait_height := hips.position.y
				_plant_feet()
				hips.position.y = lerpf(gait_height, hips.position.y, mid)
	if cast_pulse > 0.0 and cast_key != "R":
		_midnight = 0.0
	if _midnight > 0.0:
		# Open wide on cast. Close to twelve and hammer down at one second.
		var elapsed := MIDNIGHT_TIME - _midnight
		var up := ease01(elapsed / 0.145)
		var hold := 1.0 - ease01((elapsed - 1.08) / 0.22)
		var k := up * hold
		var meet := ease01(elapsed)
		var strike := ease01((elapsed - 0.91) / 0.09)
		var arc := 1.18 - 1.12 * meet + 0.54 * strike
		var lift := -PI + 0.08 + 1.74 * strike
		_arm(arm_l, Vector3(lift, 0, arc), k)
		_arm(arm_r, Vector3(lift, 0, -arc), k)
		torso.rotation.x += (-0.18 + 0.56 * strike) * k
		head.rotation.x = lerpf(head.rotation.x, -0.42 + 0.65 * strike, k)
		var flare := (0.09 + 0.13 * strike) * k
		tail_l.rotation.z += flare
		tail_r.rotation.z -= flare
		# Choose the same revolution throughout, even if a tick passes six.
		var start := time - elapsed
		if halo_point < 0.0:
			var minute_rev := roundf((floorf(start) + _skipped) / 12.0)
			_minute_angle = lerpf(_minute_angle, -TAU * minute_rev, meet * hold)
		_hour_angle = lerpf(_hour_angle, -TAU * roundf(start / 240.0), meet * hold)
		grow += (0.42 + 0.26 * meet - 0.16 * strike) * k
		_dial_mat.emission_energy_multiplier += (2.5 * meet + 4.0 * strike) * k
		halo.rotation.x = lerpf(halo.rotation.x, deg_to_rad(-60.0 + 22.0 * strike), k)
	halo.scale = Vector3.ONE * grow
	halo_minute.rotation.z = _minute_angle
	halo_hour.rotation.z = _hour_angle
	_hand_mat.emission_energy_multiplier = 3.4 + pulse * 0.8


## Death: the halo hands spin, come loose and fall away; the core's pulse
## slows and stops (the base fade dims every light).
func _death_extra(d: float) -> void:
	var spin := ease01(d / 0.5)
	halo_minute.rotation.z = _death_minute - TAU * 3.0 * spin
	halo_hour.rotation.z = _death_hour - TAU * 1.5 * spin
	var drop := ease01((d - 0.35) / 0.5)
	halo_minute.position = Vector3(0.12 * drop, -0.9 * drop * drop, 0.02 + 0.1 * drop)
	halo_hour.position = Vector3(-0.1 * drop, -0.8 * drop * drop, 0.035 + 0.08 * drop)
	halo.position.y = 0.92 - 0.25 * drop
	halo.scale = Vector3.ONE * (1.0 - 0.3 * drop)
	# One last ratchet and a delayed fall of the coat as the knees buckle.
	var ratchet_stop := ease01((d - 0.49) / 0.06) * (1.0 - ease01((d - 0.55) / 0.13))
	halo_minute.rotation.z += 0.42 * ratchet_stop
	halo.rotation.x = lerpf(halo.rotation.x, -0.88 + 0.16 * ratchet_stop, ease01(d / 0.32))
	var spread := ease01(d / 0.32) * (1.0 - ease01((d - 0.44) / 0.4))
	tail_l.rotation = Vector3(-0.23 * spread, 0, 0.04 + 0.085 * spread)
	tail_r.rotation = Vector3(-0.23 * spread, 0, -0.04 - 0.085 * spread)
	var stop := ease01(d / 0.38)
	torso.rotation.y *= 1.0 - stop
	hips.position.y = lerpf(hips.position.y, hip_height * 0.55, ease01((d - 0.42) / 0.23))
	head.rotation.y *= 1.0 - stop
	head.rotation.z *= 1.0 - stop
	var last_beat := 0.5 + 0.5 * cos(TAU * (3.0 * d - 1.8 * d * d))
	_core_mesh.scale = Vector3.ONE * (1.0 + 0.24 * last_beat * (1.0 - ease01(d / 0.8)))


func _plant_feet() -> void:
	hips.position.y = maxf(hips.position.y, maxf(_leg_reach(leg_l), _leg_reach(leg_r)))


## The hip height that keeps this leg's whole foot block on or above the
## floor: every corner of it (toe, heel and both sides, from the humanoid()
## foot size), not just the ankle, so a leg swung forward or out never
## sinks its toe into the floor.
func _leg_reach(leg: Node3D) -> float:
	var b := leg.basis
	var lowest := 0.0
	for i in 4:
		var c := Vector3((0.525 if i & 1 else -0.525) * FOOT_LEG_W, -hip_height, (1.25 if i & 2 else -0.55) * FOOT_LEG_W)
		lowest = minf(lowest, (b * c).y)
	return -lowest - leg.position.y
