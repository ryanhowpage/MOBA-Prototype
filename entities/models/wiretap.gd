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
	stride = 0.5
	arm_swing = 0.0
	lean = 0.14
	# Motion: loose cable under a heavy coat. Barely breathes, sweeps its head
	# round like something listening, walks light with a sway in the hips.
	motion_style({
		"breath_rate": 1.1, "breath": 0.45, "sway_rate": 0.85, "sway": 1.25,
		"fidget": "scan", "fidget_every": 5.6, "fidget_len": 2.1,
		"bounce": 0.12, "hip_roll": 0.42, "swagger": 1.15, "nod": -0.1,
		"atk_lean": 0.22, "atk_twist": 0.34, "atk_follow": 3.3,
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
	_listen = 1.0


func on_revive() -> void:
	super.on_revive()
	_listen = 0.0
	_speed = 0.0


func _pose(delta: float) -> void:
	pose_humanoid()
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
	var hear := ease01(_listen * 3.0) * ease01((1.0 - _listen) * 6.0 + 0.25)
	var tick := sin(time * 0.9)

	# Hands: the clamp held up like a torch, the left resting on the keys, both
	# swinging loose on the move.
	var rh := CLAMP_AT + Vector3(0.012 * tick, 0.014 * sin(time * 1.3), 0.0) * still
	var lh := KEYS_AT + Vector3(0, 0.006 * absf(sin(time * 2.3)), 0) * still
	rh += Vector3(0.02, -0.07 + 0.02 * absf(step), 0.02 + 0.07 * step) * pace
	lh = lh.lerp(Vector3(0.30, 0.16, 0.05 - 0.22 * step), pace)
	var aim := Vector3(-0.12, 1.0, 0.18)
	var open := 0.05 + 0.03 * tick * still
	var spin := 0.5
	var glow := 1.0
	var stream := pace * (0.35 + 0.65 * clampf((stride_scale - 1.0) / 0.12, 0.0, 1.0))
	head.rotation += Vector3(-0.03, 0.05 * sin(time * 0.45), 0.07 * sin(time * 0.62)) * still

	# Listening: the head turns to the sound, a hand cupped beside the reel.
	if hear > 0.0:
		lh = lh.lerp(Vector3(0.36, 0.90, 0.13), hear)
		head.rotation.z -= 0.22 * hear
		head.rotation.y += 0.16 * hear
		spin = lerpf(spin, 15.0, hear)
		glow += 0.9 * hear
	_rec_mat.emission_energy_multiplier = 0.5 + 2.0 * maxf(hear, 0.0)

	# Basic attack: draw the clamp back, then jab it at the target.
	var kick := attack_kick
	var wind := windup_blend * (1.0 - ease01(kick / 0.42))
	var hit := ease01(kick / 0.8)
	rh = rh.lerp(Vector3(-0.30, 0.56, 0.10), wind).lerp(Vector3(-0.10, 0.60, 0.545), hit)
	aim = aim.slerp(Vector3(0.05, 0.12, 1.0), maxf(wind * 0.75, hit))
	open += 0.34 * wind - 0.05 * hit
	glow += 0.5 * hit
	spin += 4.0 * hit

	var t := cast_t()
	var w := ease01(t / 0.16) * cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Clamp straight out from the shoulder; it jumps twice.
			var jump := sin(PI * clampf(t / 0.28, 0.0, 1.0)) + 0.7 * sin(PI * clampf((t - 0.42) / 0.3, 0.0, 1.0))
			rh = rh.lerp(Vector3(-0.09, 0.64, 0.55 - 0.13 * jump), w)
			lh = lh.lerp(Vector3(0.40, 0.42, -0.16), w)
			aim = aim.slerp(Vector3(0.02, 0.16 + 0.22 * jump, 1.0), w)
			open = lerpf(open, 0.42 - 0.2 * jump, w)
			torso.rotation.y += 0.42 * w
			head.rotation.y -= 0.36 * w
			leg_l.rotation.x -= 0.2 * w
			leg_r.rotation.x += 0.26 * w
			spin += 8.0 * w
			glow += 0.6 * w * jump
		"W":
			# Up, then slap: the whole body drops onto the key.
			var up := ease01(t / 0.14)
			var slap := ease01((t - 0.18) / 0.12)
			var at := Vector3(0.42, 0.55, 0.30).lerp(KEYS_AT + Vector3(0.0, -0.015, 0.03), slap)
			lh = lh.lerp(at, up * cast_env())
			rh = rh.lerp(Vector3(-0.42, 0.62, 0.05), w)
			aim = aim.slerp(Vector3(-0.35, 1.0, -0.2), w)
			torso.rotation.z -= 0.15 * slap * w
			torso.rotation.x += 0.14 * slap * w
			head.rotation.z -= 0.14 * slap * w
			hips.position.y -= 0.035 * sin(PI * clampf((t - 0.18) / 0.4, 0.0, 1.0)) * w
			glow -= 0.5 * slap * w
		"E":
			# Head down and gone, arms swept back.
			torso.rotation.x += 0.42 * w
			head.rotation.x -= 0.34 * w
			lh = lh.lerp(Vector3(0.36, 0.26, -0.32), w)
			rh = rh.lerp(Vector3(-0.38, 0.28, -0.28), w)
			aim = aim.slerp(Vector3(-0.3, 0.2, -1.0), w)
			stream = maxf(stream, w)
			spin += 22.0 * w
		"R":
			# The clamp goes up and shuts; the reel runs backward.
			var lift := ease01(t / 0.2)
			var snap := ease01((t - 0.24) / 0.06)
			rh = rh.lerp(Vector3(-0.44, 0.93, 0.22), lift * cast_env())
			lh = lh.lerp(Vector3(0.43, 0.36, 0.22), w)
			aim = aim.slerp(Vector3(-0.18, 1.0, 0.12), w)
			open = lerpf(open, 0.5 * (1.0 - snap), w)
			torso.rotation.x -= 0.16 * w
			head.rotation.x -= 0.1 * w
			spin = lerpf(spin, -30.0, w)
			glow += 1.4 * snap * w
			stream = maxf(stream, 0.45 * w)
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
	_point_clamp(aim.normalized())
	hand_l.rotation = Vector3(-0.45, 0, 0) * (1.0 - pace)
	_jaw_l.rotation = Vector3(0, open, 0)
	_jaw_r.rotation = Vector3(0, -open, 0)
	_recorder.rotation = Vector3(0.05 * step, 0, 0.05 * absf(step))

	_stream = lerpf(_stream, stream, 1.0 - exp(-delta * 7.0))
	_cloth(hit - wind)


func _turn_reels(delta: float) -> void:
	_spin = fmod(_spin + _speed * delta, TAU * 4.0)
	_reel.rotation.z = -_spin
	_spool.rotation.z = _spin * 0.75


## Coat panels, tape ends and aerial, trailing the body.
func _cloth(turn: float) -> void:
	var pace := minf(stride_scale, 1.0)
	var trail := sin(gait_phase - 0.71) * pace
	var roll := sin(gait_phase - 1.07) * pace
	var drift := 0.025 * sin(1.4 * time) * idle_weight()
	var fly := _stream
	var flap := sin(time * 13.0) * 0.05 * fly
	_coat_l.rotation = Vector3(0.10 * fly + 0.13 * trail + drift, -0.08 * turn, 0.05 * pace + 0.12 * fly + 0.05 * roll)
	_coat_r.rotation = Vector3(0.10 * fly - 0.13 * trail + drift, -0.08 * turn, -0.05 * pace - 0.12 * fly + 0.05 * roll)
	_coat_b.rotation = Vector3(0.12 * pace + 0.50 * fly + drift + flap, -0.12 * turn, 0.1 * roll)
	for i in 2:
		var o := 1.7 * i
		var wave := sin(time * (2.0 + 9.0 * fly) + o)
		_tails[i].rotation = Vector3(0.72 * fly + 0.05 * wave, 0.10 * sin(time * 1.1 + o) - 0.1 * turn, 0.09 * roll + 0.04 * wave)
		_tips[i].rotation = Vector3(0.25 * fly + 0.16 * sin(time * (2.0 + 9.0 * fly) + o - 1.1), 0.12 * wave, 0.0)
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


## Turns the right wrist so the clamp points along `dir` (torso space).
func _point_clamp(dir: Vector3) -> void:
	var d := (arm_r.basis * _fore_r.basis).inverse() * dir
	var bend := clampf(atan2(-d.y, d.z), -0.7, 1.5)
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
	# The reels run down as the knees fold; the lens flickers out.
	var fall := ease01(d / 0.45)
	_speed = lerpf(-16.0, 0.0, ease01(d / 0.75))
	_turn_reels(get_process_delta_time() if is_inside_tree() else 0.016)
	head.rotation += Vector3(0.25 * fall, 0, 0.35 * ease01((d - 0.3) / 0.4) * death_side)
	_reach(arm_l, _fore_l, Vector3(0.24, 0.10, 0.22).lerp(Vector3(0.30, 0.06, 0.10), fall), Vector3(0.6, -0.2, -0.7))
	_reach(arm_r, _fore_r, Vector3(-0.31, 0.40, 0.32).lerp(Vector3(-0.30, 0.10, 0.16), fall), Vector3(-0.6, -0.2, -0.7))
	hand_r.rotation = Vector3(0.9 * fall, 0, 0)
	var fan := sin(PI * ease01(d / 0.7))
	_coat_l.rotation = Vector3(-0.22 * fall, 0, 0.18 * fall + 0.16 * fan)
	_coat_r.rotation = Vector3(-0.22 * fall, 0, -0.18 * fall - 0.16 * fan)
	_coat_b.rotation = Vector3(0.12 * fall + 0.22 * fan, 0, 0)
	for i in 2:
		_tails[i].rotation = Vector3(0.6 * fall - 0.3 * fan, 0, 0)
		_tips[i].rotation = Vector3(0.5 * fall, 0, 0)
	var out := 1.0 - ease01((d - 0.45) / 0.35)
	_lens_mat.emission_energy_multiplier = LENS_GLOW * out * (1.0 if d < 0.4 else 0.6 + 0.4 * sin(d * 90.0))
	_screen_mat.emission_energy_multiplier = 0.8 * out
	_rec_mat.emission_energy_multiplier = 0.5 * out
