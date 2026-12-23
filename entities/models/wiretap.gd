extends ChampionModel
## Wiretap, Mage (The Lattice): a recorder that built itself a body out of
## telephone cable. A tan trench coat with a turned-up collar and wine-red
## lapels hangs on bundles of twisted cable; the head is one steel tape reel
## with a green lens at its center. Tape runs from the head to a second reel on
## the back and trails behind. The right hand holds a steel line clamp on a
## curly cord that plugs into the recorder on the left hip.
## Standing: the left hand rests on the recorder and the head reel creeps
## round. Each spell has its own pose:
##   Passive Recording: a hand goes up to listen, the head reel spins up and
##                      the red light comes on (listen()).
##   Q Say Again:    points the open clamp straight out, and the hand jumps
##                   twice, once for the pulse and once for its repeat.
##   W Busy Signal:  slaps a key on the hip recorder.
##   E Fast Forward: leans into a sprint, coat and tape streaming.
##   R Playback:     lifts the clamp and snaps it shut; the head reel runs
##                   backward and the lens flares.
## Death: the knees fold, both reels run down and the lens goes out.
## Arms are posed by hand target (_reach), since this one has real elbows.

const UPPER := 0.30
const FORE := 0.28
## The hands' rest in torso space (x is Wiretap's left, y up, z front).
const CLAMP_AT := Vector3(-0.37, 0.32, 0.31)
const KEYS_AT := Vector3(0.335, 0.125, 0.10)
const LENS := Color("B4FF7A")
const REC := Color("FF4530")
const LENS_GLOW := 1.7
const CORD := 7

var _lens_mat: StandardMaterial3D
var _screen_mat: StandardMaterial3D
var _rec_mat: StandardMaterial3D
var _fore_l: Node3D
var _fore_r: Node3D
## The head: a housing that stays put and the reel that turns in front of it.
var _dial: Node3D
var _reel: Node3D
## The take-up reel on the back, its tape ends and the aerial.
var _spool_mount: Node3D
var _spool: Node3D
var _tails: Array[Node3D] = []
var _tips: Array[Node3D] = []
var _aerial: Node3D
var _clamp: Node3D
var _jaw_l: Node3D
var _jaw_r: Node3D
var _recorder: Node3D
var _coat_l: Node3D
var _coat_r: Node3D
var _coat_b: Node3D
## Points along the curly cord from the recorder to the clamp (on hips).
var _cord: Array[Node3D] = []

var _spin := 0.0
var _speed := 0.0
var _listen := 0.0
## 0..1: how strongly the coat and tape stream behind (eases).
var _stream := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	kneel_pitch = 0.55
	humanoid({"hip": 0.92, "hip_w": 0.095, "leg_w": 0.1, "torso_w": 0.31, "torso_h": 0.54, "torso_d": 0.24, "head_r": 0.0, "arm_w": 0.1, "arm_len": 0.58})
	stride = 0.455
	arm_swing = 0.0
	lean = 0.19
	# Motion: loose cable under a heavy coat. Barely breathes, sweeps its head
	# round like something listening, walks light with a sway in the hips.
	motion_style({
		"breath_rate": 1.1, "breath": 0.45, "sway_rate": 0.85, "sway": 1.25,
		"fidget": "scan", "fidget_every": 5.6, "fidget_len": 2.1,
		"bounce": 0.38, "hip_roll": 0.54, "swagger": 1.38, "nod": -0.38,
		"atk_lean": 0.46, "atk_twist": 0.55, "atk_follow": 2.95,
		"cast_snap": 2.7, "cast_accent": "rise", "cast_amp": 0.4,
	})
	head.position = Vector3(0, 0.66, 0)
	_lens_mat = DarkRelay.glow_mat(LENS, LENS_GLOW)
	_screen_mat = DarkRelay.glow_mat(LENS, 1.0)
	_rec_mat = DarkRelay.glow_mat(REC, 0.5)
	# The coat over the hips.
	part(cyl(0.18, 0.34, 0.62, 12), mat_hull, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, hips)
	part(box(0.33, 0.05, 0.26), mat_team, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3.ONE, torso)
	_fore_l = pivot(Vector3(0, -UPPER, 0), arm_l)
	_fore_r = pivot(Vector3(0, -UPPER, 0), arm_r)
	hand_l = pivot(Vector3(0, -FORE, 0), _fore_l)
	hand_r = pivot(Vector3(0, -FORE, 0), _fore_r)
	# Head: the reel turns on the dial, which tips back a little.
	_dial = pivot(Vector3(0, 0.35, 0.055), head)
	_dial.rotation_degrees.x = -8.0
	_reel = pivot(Vector3.ZERO, _dial)
	part(cyl(0.255, 0.255, 0.07, 32), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _reel)
	part(cyl(0.03, 0.03, 0.03, 16), _lens_mat, Vector3(0, 0, 0.09), Vector3(90, 0, 0), Vector3.ONE, _dial)
	part(sphere(0.02, 8), _rec_mat, Vector3(0.15, 0.235, 0.0), Vector3.ZERO, Vector3.ONE, _dial)
	# Back reel, tape ends, aerial.
	_spool_mount = pivot(Vector3(0, 0.36, -0.245), torso)
	_spool = pivot(Vector3.ZERO, _spool_mount)
	part(cyl(0.215, 0.215, 0.07, 28), mat_trim, Vector3(0, 0, -0.03), Vector3(90, 0, 0), Vector3.ONE, _spool)
	for i in 2:
		var tail := pivot(Vector3(-0.13 if i == 0 else -0.05, 0.18, -0.29), torso)
		_tails.append(tail)
		_tips.append(pivot(Vector3(0, -0.36, -0.12), tail))
	_aerial = pivot(Vector3(-0.1, 0.52, -0.19), torso)
	# Clamp in the right fist, recorder on the left hip.
	_clamp = pivot(Vector3(0, -0.045, 0), hand_r)
	part(cyl(0.028, 0.028, 0.18, 10), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _clamp)
	_jaw_l = pivot(Vector3(0.012, 0, 0.12), _clamp)
	_jaw_r = pivot(Vector3(-0.012, 0, 0.12), _clamp)
	_recorder = pivot(Vector3(0.23, 0.02, 0.03), hips)
	part(box(0.1, 0.2, 0.27), mat_trim, Vector3(0.052, -0.08, 0.055), Vector3(0, -46, 0), Vector3.ONE, _recorder)
	part(box(0.02, 0.07, 0.15), _screen_mat, Vector3(0.085, -0.04, 0.09), Vector3(0, -46, 0), Vector3.ONE, _recorder)
	_coat_l = pivot(Vector3(0.13, 0.08, 0.02), hips)
	_coat_r = pivot(Vector3(-0.13, 0.08, 0.02), hips)
	_coat_b = pivot(Vector3(0, 0.08, -0.12), hips)
	for i in CORD:
		_cord.append(pivot(Vector3.ZERO, hips))


## Called when the passive picks up an enemy ultimate: a hand goes up to
## listen and the head reel spins up.
func listen() -> void:
	# A second sound in a row keeps the hand up instead of raising it again.
	_listen = maxf(_listen, 1.0 - minf(_listen * 4.0, 1.0) / 7.0)


func on_revive() -> void:
	super.on_revive()
	_listen = 0.0
	_speed = 0.0


# A cast can be interrupted halfway through a reach. Keep just the pose
# at that instant, before the shared rig resets the shoulders and feet.
var _held_parts: Array[Node3D] = []
var _held_pose: Array[Transform3D] = []
var _last_cast := ""
var _last_pulse := 0.0
var _last_kick := 0.0
var _stop_angle := 0.0
var _stop_speed := 0.0


func _hold_pose() -> void:
	if _held_parts.is_empty():
		_held_parts = [hips, torso, head, leg_l, leg_r, arm_l, arm_r, _fore_l, _fore_r,
			hand_l, hand_r, _jaw_l, _jaw_r, _recorder, _coat_l, _coat_r, _coat_b,
			_tails[0], _tails[1], _tips[0], _tips[1], _aerial]
	_held_pose.clear()
	for part in _held_parts:
		_held_pose.append(part.transform)


func _release_pose(weight: float) -> void:
	if weight >= 1.0:
		_held_pose.clear()
		return
	for i in _held_pose.size():
		var joint := _held_parts[i]
		joint.transform = _held_pose[i].interpolate_with(joint.transform, weight)


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_hold_pose()
		_stop_angle = _spin
		_stop_speed = _speed
		_listen = 0.0
		_stream = 0.0
	elif not dying and cast_pulse > 0.0 and (cast_key != _last_cast or cast_pulse > _last_pulse):
		if _last_pulse > 0.0 or _last_kick > 0.0:
			_hold_pose()
	_last_cast = cast_key
	_last_pulse = cast_pulse
	_last_kick = attack_kick
	pose_humanoid()
	if dying:
		# The shared kneel adds its drop and pitch to this still base.
		hips.position = Vector3(0, hip_height, 0)
		torso.rotation = Vector3.ZERO
		return
	# The mesh is bound with the arms straight and held off the coat.
	if time == 0.0 and attack_kick == 0.0 and windup_blend == 0.0 and cast_pulse == 0.0:
		arm_l.rotation = Vector3(0, 0, 0.55)
		arm_r.rotation = Vector3(0, 0, -0.55)
		for n in [_fore_l, _fore_r, hand_l, hand_r, _coat_l, _coat_r, _coat_b, _aerial, _tails[0], _tails[1], _tips[0], _tips[1], _reel, _spool, _jaw_l, _jaw_r]:
			n.rotation = Vector3.ZERO
		_place_cord(_cord_rest())
		return
	var still := idle_weight()
	var pace := minf(stride_scale, 1.0)
	_listen = move_toward(_listen, 0.0, delta / 1.6)
	var hear := ease01(_listen * 4.0) * ease01((1.0 - _listen) * 7.0)
	var quiet := still * (1.0 - hear)
	var tick := sin(time * 0.9) * quiet
	var tune := flourish() * (1.0 - hear)
	var ft := flourish_t()
	# Ratchet across three stations, overshoot the last one, then lock.
	var clicks := -0.24 + 0.24 * ease01((ft - 0.26) / 0.04) + 0.30 * ease01((ft - 0.43) / 0.045)
	clicks += 0.28 * ease01((ft - 0.61) / 0.04) - 0.35 * ease01((ft - 0.76) / 0.055)

	# Hands: the clamp held up like a torch, the left resting on the keys, both
	# swinging loose on the move.
	var rh := CLAMP_AT + Vector3(0.022 * tick, 0.018 * sin(time * 1.3) * quiet, 0.0)
	var lh := KEYS_AT + Vector3(0, 0.008 * absf(sin(time * 2.3)), 0) * quiet
	rh += Vector3(-0.032, 0.07, 0.045) * tune
	rh += Vector3(-0.025, -0.085 + 0.055 * step * step, -0.10 + 0.135 * step) * pace
	lh = lh.lerp(Vector3(0.34, 0.20 + 0.065 * step * step, 0.08 - 0.235 * step), pace)
	var aim := Vector3(-0.12, 1.0, 0.18)
	var open := 0.05 + 0.03 * tick
	var spin := 0.5
	var glow := 1.0
	var stream := pace * (0.35 + 0.65 * clampf((stride_scale - 1.0) / 0.12, 0.0, 1.0))
	head.rotation += Vector3(-0.05, 0.05 * sin(time * 0.45), 0.07 * sin(time * 0.62)) * quiet
	head.rotation += Vector3(-0.12, clicks, -0.46 * clicks) * tune
	torso.rotation.y += 0.17 * clicks * tune
	head.rotation.y += 0.11 * step
	head.rotation.x -= 0.09 * pace

	# Listening: the head turns to the sound, a hand cupped beside the reel.
	if hear > 0.0:
		var cup := sin(PI * ease01((1.0 - _listen) * 7.0))
		lh = lh.lerp(Vector3(0.31, 0.91, 0.16), hear) + Vector3(0.18, 0.02, 0.14) * cup
		rh = rh.lerp(Vector3(-0.43, 0.16, 0.22), hear)
		aim = aim.slerp(Vector3(-0.4, 0.44, 0.8), hear)
		torso.rotation = torso.rotation.lerp(Vector3(-0.035, -0.27, -0.09), hear)
		head.rotation = head.rotation.lerp(Vector3(-0.16, 0.38, -0.30), hear)
		# Hold the listening pose even if the shared idle scan comes due.
		var scan := cos(PI * ft) * ease01(flourish() * 2.0) * hear
		torso.rotation.y += 0.15 * scan
		head.rotation.y += 0.40 * scan
		spin = lerpf(spin, 18.0, hear)
		glow += 0.9 * hear
	_rec_mat.emission_energy_multiplier = 0.5 + 2.0 * maxf(hear, 0.0)

	# Basic attack: draw the clamp back, then jab it at the target.
	var kick := attack_kick
	var wind := ease01(windup_blend) * (1.0 - ease01(kick / 0.36))
	var hit := ease01(kick / 0.74)
	var kickback := sin(PI * ease01((0.85 - kick) / 0.43))
	var chamber := Vector3(-0.49, 0.55, 0.03)
	rh = rh.lerp(chamber, wind).lerp(Vector3(-0.29, 0.52 + 0.11 * kickback, 0.57 - 0.13 * kickback), hit)
	lh = lh.lerp(Vector3(0.37, 0.27, 0.28), wind).lerp(Vector3(0.42, 0.24, -0.19), hit)
	torso.rotation += Vector3(-0.085, -0.22, 0.09) * wind + Vector3(0.16, 0.17, -0.09) * hit
	head.rotation += Vector3(0.04, 0.38, -0.13) * wind - Vector3(0.1, 0.34, 0.0) * hit
	aim = aim.slerp(Vector3(0.38, -0.025, 0.92), wind)
	aim = aim.slerp(Vector3(-0.35, 0.13 + 0.28 * kickback, 0.93), hit)
	open += 0.36 * wind - 0.045 * hit + 0.12 * kickback
	glow += 0.8 * hit
	spin += 5.0 * hit

	var t := cast_t()
	var w := ease01(t / 0.16) * cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Two separate kinks in the cable: a hard jab, reset, then echo.
			var jump := sin(PI * ease01((t - 0.15) / 0.28)) + 0.86 * sin(PI * ease01((t - 0.48) / 0.30))
			rh = rh.lerp(Vector3(-0.27, 0.61 + 0.14 * jump, 0.56 - 0.18 * jump), w)
			lh = lh.lerp(Vector3(0.53, 0.39 - 0.09 * jump, -0.15), w)
			aim = aim.slerp(Vector3(-0.33, 0.15 + 0.38 * jump, 0.95), w)
			open = lerpf(open, 0.48 - 0.35 * jump, w)
			torso.rotation += Vector3(0.17 - 0.22 * jump, 0.34 - 0.12 * jump, -0.18) * w
			head.rotation += Vector3(-0.10 - 0.13 * jump, -0.30, 0.20) * w
			hips.position.z += (0.065 - 0.08 * jump) * w
			spin += 8.0 * w
			glow += 1.1 * w * jump
		"W":
			# Strike the recorder first. The burst throws the lens back a beat later.
			var up := ease01(t / 0.095)
			var slap := ease01((t - 0.095) / 0.105)
			var shock := sin(PI * ease01((t - 0.20) / 0.49))
			var down := sin(PI * ease01((t - 0.08) / 0.32))
			var at := Vector3(0.52, 0.55, 0.31).lerp(KEYS_AT + Vector3(0, -0.01, 0.02), slap)
			lh = lh.lerp(at, up * cast_env())
			rh = rh.lerp(Vector3(-0.59, 0.44 + 0.26 * shock, 0.06 - 0.18 * shock), w)
			aim = aim.slerp(Vector3(-0.58, 0.85, -0.18), w)
			torso.rotation += Vector3(0.31 * down - 0.18 * shock, 0.28 * slap, -0.27 * slap + 0.11 * shock) * w
			head.rotation += Vector3(0.22 * down - 0.55 * shock, -0.32 * shock, 0.38 * shock) * w
			lh = lh.lerp(torso.basis.inverse() * KEYS_AT, slap * w)
			hips.position.y -= 0.065 * down
			glow += (1.25 * shock - 0.55 * down) * w
			spin += 6.0 * shock
		"E":
			# The shoulders lead. One hand skims the keys before both trail.
			var launch := sin(PI * ease01(t / 0.47))
			torso.rotation += Vector3(0.45 + 0.17 * launch, -0.29 + 0.15 * launch, 0.19) * w
			head.rotation += Vector3(-0.39, 0.25, -0.15) * w
			hips.position.y -= 0.05 * launch
			lh = lh.lerp(Vector3(0.40, 0.26, -0.36 + 0.55 * launch), w)
			rh = rh.lerp(Vector3(-0.46, 0.33, -0.43), w)
			aim = aim.slerp(Vector3(-0.37, 0.20, -0.94), w)
			stream = maxf(stream, 1.22 * w)
			spin += 22.0 * w
		"R":
			# Throw the jaws open above the shoulder, bite down, then haul
			# the stolen sound across the body like a live wire.
			var lift := ease01(t / 0.155) * cast_env()
			var snap := ease01((t - 0.145) / 0.055)
			var yank := ease01((t - 0.18) / 0.2)
			var ring := sin(PI * ease01((t - 0.2) / 0.37))
			var sweep := sin(PI * ease01(t / 0.18))
			var high := Vector3(-0.53 - 0.18 * sweep, 0.98, 0.13)
			var pull := Vector3(-0.49 - 0.12 * ring, 0.73 + 0.08 * ring, 0.36)
			rh = rh.lerp(high.lerp(pull, yank), lift)
			lh = lh.lerp(Vector3(0.58, 0.32 + 0.35 * yank, -0.10 + 0.32 * ring), lift)
			aim = aim.slerp(Vector3(-0.47 + 0.36 * yank, 1.0, 0.10 + 0.67 * yank), lift)
			open = lerpf(open, 0.58 * (1.0 - snap) + 0.06 * ring, lift)
			torso.rotation += Vector3(-0.31 + 0.24 * yank, -0.40 + 0.78 * yank, 0.24 - 0.44 * yank) * lift
			head.rotation += Vector3(-0.12 + 0.26 * yank, 0.33 - 0.69 * yank, -0.22 + 0.49 * yank) * lift
			hips.position.x += (0.045 - 0.10 * yank) * lift
			hips.position.y -= 0.055 * ring * lift
			spin = lerpf(spin, -28.0 - 9.0 * ring, lift)
			glow += (1.3 * snap + 1.6 * ring) * lift
			stream = maxf(stream, (0.65 + 0.55 * ring) * lift)
	if stunned:
		spin = 0.0
		glow = 0.45 + 0.3 * absf(sin(time * 23.0))
		head.rotation.z += sin(time * 6.0) * 0.1

	_speed = lerpf(_speed, spin, 1.0 - exp(-delta * 9.0))
	_turn_reels(delta)
	_lens_mat.emission_energy_multiplier = LENS_GLOW * glow
	_screen_mat.emission_energy_multiplier = 0.8 + 0.5 * (glow - 1.0)

	_reach(arm_l, _fore_l, lh, Vector3(0.75, -0.25, -0.7))
	_reach(arm_r, _fore_r, rh, Vector3(-0.7, -0.45, -0.6))
	_point_clamp(aim.normalized(), delta)
	hand_l.rotation = Vector3(-0.45, 0, 0) * (1.0 - pace)
	_jaw_l.rotation = Vector3(0, open, 0)
	_jaw_r.rotation = Vector3(0, -open, 0)
	_recorder.rotation = Vector3(0.05 * step, 0, 0.05 * step * step)

	_stream = lerpf(_stream, stream, 1.0 - exp(-delta * 7.0))
	_cloth(hit - wind)
	if not _held_pose.is_empty():
		_release_pose(ease01(t / 0.16) if cast_pulse > 0.0 else 1.0)


func _turn_reels(delta: float) -> void:
	_spin = fmod(_spin + _speed * delta, TAU * 4.0)
	_reel.rotation.z = -_spin
	_spool.rotation.z = _spin * 0.75


## Coat panels, tape ends and aerial, trailing the body.
func _cloth(turn: float) -> void:
	var pace := minf(stride_scale, 1.0)
	var trail := sin(gait_phase - 0.71) * pace
	var roll := sin(gait_phase - 1.07) * pace
	var drift := 0.025 * sin(1.4 * time) * idle_weight() * (1.0 - ease01(_listen * 4.0))
	var fly := _stream
	var flap := sin(time * 13.0) * 0.075 * fly
	var flare := 0.17 * fly + 0.085 * trail * trail
	_coat_l.rotation = Vector3(0.24 * fly + 0.19 * trail + drift, -0.14 * turn, 0.05 * pace + flare + 0.07 * roll)
	_coat_r.rotation = Vector3(0.24 * fly - 0.19 * trail + drift, -0.14 * turn, -0.05 * pace - flare + 0.07 * roll)
	_coat_b.rotation = Vector3(0.16 * pace + 0.72 * fly + drift + flap, -0.12 * turn, 0.1 * roll)
	for i in 2:
		var o := 1.7 * i
		# Crossfade fixed frequencies so a change of speed never jumps phase.
		var fast := minf(fly, 1.0)
		var loose := 1.0 - ease01(_listen * 4.0)
		var wave := lerpf(sin(time * 2.0 + o), sin(time * 11.0 + o), fast) * loose
		var tip := lerpf(sin(time * 2.0 + o - 1.1), sin(time * 11.0 + o - 1.1), fast) * loose
		_tails[i].rotation = Vector3(0.91 * fly + 0.10 * wave, 0.12 * wave - 0.18 * turn, 0.17 * roll + 0.07 * wave)
		_tips[i].rotation = Vector3(0.32 * fly + 0.23 * tip, 0.16 * wave, 0.13 * tip)
	_aerial.rotation = Vector3(-0.10 * fly + 0.03 * sin(2.0 * gait_phase) * pace, 0, 0.05 * roll + 0.02 * sin(time * 2.7))


## Two-bone reach: puts the wrist of `arm` at `target` (torso space), the elbow
## out toward `pole`.
func _reach(arm: Node3D, fore: Node3D, target: Vector3, pole: Vector3) -> void:
	var s := arm.position
	var to := target - s
	var d := clampf(to.length(), 0.08, UPPER + FORE - 0.004)
	var u := to.normalized()
	var a := acos(clampf((UPPER * UPPER + d * d - FORE * FORE) / (2.0 * UPPER * d), -1.0, 1.0))
	var p := pole - u * pole.dot(u)
	p = p.normalized() if p.length() > 0.01 else Vector3.BACK
	var elbow := u * cos(a) * UPPER + p * sin(a) * UPPER
	var f := (u * d - elbow) / FORE
	var y := -elbow / UPPER
	var z := f - y * f.dot(y)
	z = z.normalized() if z.length() > 0.001 else -p
	arm.basis = Basis(y.cross(z), y, z)
	fore.rotation = Vector3(-acos(clampf(-f.dot(y), -1.0, 1.0)), 0, 0)


## How fast a cast may turn the right wrist (radians a second).
const WRIST_RATE := 20.0
var _bend := 0.0


## Turns the right wrist so the clamp points along `dir` (torso space).
func _point_clamp(dir: Vector3, delta := 0.0) -> void:
	var d := (arm_r.basis * _fore_r.basis).inverse() * dir
	# The clamp's handle sits across the palm. Allow the extra wrist
	# extension at full reach so the jaws don't dip below the shot.
	var bend := clampf(atan2(-d.y, d.z), -0.7, 2.06)
	# A cast can carry the aim round behind the hand, from one limit to the
	# other. Turn the wrist through instead of flipping it.
	if delta > 0.0 and cast_pulse > 0.0:
		bend = move_toward(_bend, bend, WRIST_RATE * delta)
	_bend = bend
	hand_r.basis = Basis(Vector3.RIGHT, bend) * Basis(Vector3.UP, clampf(asin(clampf(d.x, -1.0, 1.0)), -0.7, 0.7))


func fit_robe() -> void:
	super.fit_robe()
	# After the motion style and the death pose have moved the arms.
	if not _cord.is_empty():
		_place_cord(_cord_now())


## The cord's two ends in hips space right now, and the sag between them.
func _cord_now() -> PackedVector3Array:
	var hand := torso.transform * arm_r.transform * _fore_r.transform * hand_r.transform * _clamp.transform
	return _curve(_recorder.transform * Vector3(-0.005, -0.15, 0.17), hand * Vector3(0, 0, -0.10))


func _cord_rest() -> PackedVector3Array:
	return _curve(Vector3(0.225, -0.13, 0.20), Vector3(-0.36, 0.22, 0.34))


func _curve(a: Vector3, b: Vector3) -> PackedVector3Array:
	# Longer reach, less sag; it always hangs in front of the coat.
	var sag := clampf(0.34 - 0.22 * a.distance_to(b), 0.05, 0.3)
	var mid := (a + b) * 0.5 + Vector3(0, -sag, 0)
	mid.z = maxf(mid.z, 0.24) + 0.04
	var c := mid * 2.0 - (a + b) * 0.5
	var out := PackedVector3Array()
	for i in CORD:
		var t := float(i) / (CORD - 1)
		out.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	return out


func _place_cord(p: PackedVector3Array) -> void:
	for i in CORD:
		var along := (p[mini(i + 1, CORD - 1)] - p[maxi(i - 1, 0)]).normalized()
		var side := along.cross(Vector3.BACK)
		side = side.normalized() if side.length() > 0.05 else Vector3.UP
		_cord[i].transform = Transform3D(Basis(along, side, along.cross(side)), p[i])


func _death_extra(d: float) -> void:
	# Integrate a smooth stop from the actual winding direction at death.
	var u := minf(d / 0.72, 1.0)
	_spin = _stop_angle
	_speed = _stop_speed
	_turn_reels(DEATH_TIME * 0.72 * (u - u * u * u + 0.5 * u * u * u * u))
	_speed = _stop_speed * (1.0 - ease01(u))
	var fall := ease01(d / 0.46)
	var slump := ease01((d - 0.39) / 0.42)
	var catch := sin(PI * ease01((d - 0.14) / 0.34))
	head.rotation += Vector3(0.19 * fall - 0.24 * catch, -0.24 * slump, (0.45 * slump - 0.23 * catch) * death_side)
	_reach(arm_l, _fore_l, KEYS_AT.lerp(Vector3(0.38, 0.09, 0.17), fall), Vector3(0.6, -0.2, -0.7))
	_reach(arm_r, _fore_r, CLAMP_AT.lerp(Vector3(-0.43, 0.13, 0.26), fall), Vector3(-0.6, -0.2, -0.7))
	_point_clamp(Vector3(-0.50, 0.78 - 1.17 * fall, 0.72).normalized())
	hand_l.rotation = Vector3(-0.4 + 0.6 * fall, 0, 0)
	_jaw_l.rotation.y = 0.08 + 0.37 * fall
	_jaw_r.rotation.y = -_jaw_l.rotation.y
	_recorder.rotation = Vector3(0.0, 0.0, -0.20 * fall)
	_aerial.rotation = Vector3(-0.45 * catch + 0.22 * slump, 0.0, -0.29 * slump)
	var fan := sin(PI * ease01(d / 0.7))
	_coat_l.rotation = Vector3(-0.22 * fall, 0, 0.18 * fall + 0.28 * fan)
	_coat_r.rotation = Vector3(-0.22 * fall, 0, -0.18 * fall - 0.28 * fan)
	_coat_b.rotation = Vector3(0.12 * fall + 0.34 * fan, 0, 0)
	# One loose strand whips over the shoulder, the other catches on the spool.
	for i in 2:
		var spill := ease01((d - 0.24 - 0.10 * i) / 0.43)
		var drop := ease01((d - 0.51 - 0.08 * i) / 0.35)
		_tails[i].rotation = Vector3((2.7 - 1.65 * i) * spill, 0.25 * fan, -0.51 * spill)
		_tips[i].rotation = Vector3(1.54 * drop - 0.32 * fan, 0.44 * spill, 0.28 * drop)
	var out := 1.0 - ease01((d - 0.38) / 0.33)
	_lens_mat.emission_energy_multiplier = LENS_GLOW * out * (1.0 - 0.74 * catch)
	_screen_mat.emission_energy_multiplier = 0.8 * out
	_rec_mat.emission_energy_multiplier = 0.5 * out
	_release_pose(ease01(d / 0.16))
